import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/daily_content.dart';
import 'data/places.dart';
import 'data/prayer_api.dart';
import 'data/religious_days.dart';
import 'data/weather.dart';
import 'models.dart';
import 'services/notifications.dart';
import 'services/planner.dart';

enum Fast { kept, owed }

class AppState extends ChangeNotifier {
  AppState({
    required this.prefs,
    required this.places,
    required this.api,
    this.notifications,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _restore();
  }

  final SharedPreferences prefs;
  final PlaceIndex places;
  final PrayerApi api;

  /// Testlerde null; bildirim ve widget devre dışı kalır.
  final Notifications? notifications;
  final DateTime Function() _clock;

  Place? place;
  List<PrayerDay> days = [];
  List<PrayerDay> ramadan = [];
  Settings settings = Settings();
  Map<String, Fast> fasts = {};
  int dhikr = 0, dhikrTarget = 33;
  List<DhikrRecord> dhikrLog = [];
  bool loading = false, offline = false;
  bool notificationsEnabled = true, exactAllowed = true;
  Weather? weather;
  DateTime? _fetchedAt, _weatherAt;

  DateTime get now => _clock();

  /// Türkiye'deki bugünün anahtarı
  String get todayKey => dateKey(todayInTurkey(now));

  PrayerDay? get today {
    for (final d in days) {
      if (d.date == todayKey) return d;
    }
    return null;
  }

  int get owedCount => fasts.values.where((f) => f == Fast.owed).length;
  int get keptCount => fasts.values.where((f) => f == Fast.kept).length;

  T? _read<T>(String key, T Function(dynamic) parse) {
    final raw = prefs.getString(key);
    if (raw == null) return null;
    try {
      return parse(jsonDecode(raw));
    } catch (e) {
      debugPrint('$key okunamadı: $e');
      return null;
    }
  }

  static List<PrayerDay> _parseDays(dynamic j) => [
    for (final d in j as List) PrayerDay.fromJson(d as Map<String, dynamic>),
  ];

  /// Tanıtım sayfaları bir kez gösterilir.
  bool get welcomed => prefs.getBool('v3.welcomed') ?? false;

  Future<void> finishWelcome() async {
    await prefs.setBool('v3.welcomed', true);
    notifyListeners();
  }

  void _restore() {
    settings = _read('v3.settings', (j) => Settings.fromJson(j)) ?? Settings();
    place =
        _read('v3.place', (j) => Place.fromJson(j)) ??
        // 2.x sürümünde seçilmiş il ve ilçe
        places.match(prefs.getString('country'), prefs.getString('town'));
    days = _read('v3.days', _parseDays) ?? [];
    ramadan = _read('v3.ramadan', _parseDays) ?? [];
    fasts =
        _read(
          'v3.fasts',
          (j) => (j as Map<String, dynamic>).map(
            (k, v) => MapEntry(k, Fast.values.byName(v as String)),
          ),
        ) ??
        {};
    dhikr = prefs.getInt('v3.dhikr') ?? 0;
    dhikrTarget = prefs.getInt('v3.dhikrTarget') ?? 33;
    dhikrLog =
        _read(
          'v3.dhikrLog',
          (j) => [
            for (final r in j as List)
              DhikrRecord.fromJson(r as Map<String, dynamic>),
          ],
        ) ??
        [];
    final at = prefs.getInt('v3.fetchedAt');
    if (at != null) _fetchedAt = DateTime.fromMillisecondsSinceEpoch(at);
  }

  bool get _stale =>
      today == null ||
      days.any((d) => d.approximate) ||
      _fetchedAt == null ||
      now.difference(_fetchedAt!) > const Duration(days: 3);

  /// Açılışta ve uygulamaya dönünce çağrılır.
  Future<void> resume() async {
    await refreshPermissions();
    final p = place;
    if (p != null) unawaited(loadWeather());
    if (p != null && !loading && _stale) {
      try {
        await setPlace(p);
        return;
      } catch (_) {
        // Kayıtlı vakitlerle devam edilir; ekranda çevrimdışı uyarısı çıkar.
      }
    }
    await _publish();
  }

  /// Vakitler alınamazsa önceki konum korunur ve hata yükselir.
  Future<void> setPlace(Place p) async {
    loading = true;
    notifyListeners();
    try {
      final loaded = await api.load(p, todayInTurkey(now));
      final moved = place?.id != p.id;
      if (moved) {
        ramadan = [];
        weather = null;
        _weatherAt = null;
      }
      place = p;
      if (moved) unawaited(loadWeather());
      days = loaded;
      offline = false;
      _fetchedAt = now;
      await Future.wait([
        prefs.setString('v3.place', jsonEncode(p.toJson())),
        prefs.setString('v3.days', jsonEncode(days)),
        prefs.setInt('v3.fetchedAt', now.millisecondsSinceEpoch),
      ]);
    } catch (_) {
      offline = true;
      rethrow;
    } finally {
      loading = false;
      notifyListeners();
    }
    await _publish();
    unawaited(loadRamadan());
  }

  /// Ramazan tablosu: Diyanet'in yayımladığı günler kesin, kalanı hesaplanmış.
  Future<void> loadRamadan() async {
    final p = place;
    final r = upcomingRamadan(todayInTurkey(now));
    if (p == null || r == null) return;
    bool inRange(PrayerDay d) =>
        d.date.compareTo(r.first) >= 0 && d.date.compareTo(r.last) <= 0;
    final known = {
      for (final d in ramadan.where(inRange)) d.date: d,
      for (final d in days.where(inRange)) d.date: d,
    };
    final first = DateTime.parse(r.first), last = DateTime.parse(r.last);
    final length =
        DateTime.utc(
          last.year,
          last.month,
          last.day,
        ).difference(DateTime.utc(first.year, first.month, first.day)).inDays +
        1;
    if (known.length < length) {
      try {
        final months = await Future.wait([
          for (
            var m = DateTime(first.year, first.month);
            !m.isAfter(last);
            m = DateTime(m.year, m.month + 1)
          )
            api.calculated(p, m.year, m.month),
        ]);
        for (final d in months.expand((m) => m).where(inRange)) {
          known.putIfAbsent(d.date, () => d);
        }
      } catch (e) {
        debugPrint('Ramazan tablosu alınamadı: $e');
      }
    }
    if (place?.id != p.id) return;
    ramadan = [
      for (final e
          in known.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))
        // Hicri gün Diyanet takviminden sayılır; hesap kaynağı farklı olabilir.
        PrayerDay(
          date: e.key,
          times: e.value.times,
          hijriDay:
              DateTime.parse('${e.key}T00:00:00Z')
                  .difference(DateTime.parse('${r.first}T00:00:00Z'))
                  .inDays +
              1,
          hijriMonth: ramadanMonth,
          hijriYear: r.hijriYear,
          approximate: e.value.approximate,
        ),
    ];
    await prefs.setString('v3.ramadan', jsonEncode(ramadan));
    notifyListeners();
  }

  /// Hava durumu süstür: alınamazsa sessizce gizli kalır.
  Future<void> loadWeather() async {
    final p = place, last = _weatherAt;
    if (p == null ||
        last != null && now.difference(last) < const Duration(minutes: 30)) {
      return;
    }
    try {
      final w = await api.weather(p);
      if (place?.id != p.id) return;
      weather = w;
      _weatherAt = now;
    } catch (e) {
      debugPrint('Hava durumu alınamadı: $e');
      // Saatler öncesinin havasını göstermektense gizle.
      if (last != null && now.difference(last) > const Duration(hours: 3)) {
        weather = null;
      }
    }
    notifyListeners();
  }

  Future<void> updateSettings(void Function(Settings) change) async {
    change(settings);
    notifyListeners();
    await prefs.setString('v3.settings', jsonEncode(settings.toJson()));
    await _publish();
  }

  Future<void> refreshPermissions() async {
    final n = notifications;
    if (n == null) return;
    notificationsEnabled = await n.enabled();
    exactAllowed = await n.exactAllowed();
    notifyListeners();
  }

  /// Boş → tuttum → kaza → boş
  Future<void> cycleFast(String date) async {
    switch (fasts[date]) {
      case null:
        fasts[date] = Fast.kept;
      case Fast.kept:
        fasts[date] = Fast.owed;
      case Fast.owed:
        fasts.remove(date);
    }
    notifyListeners();
    await _saveFasts();
  }

  /// En eski kaza borcunu tutulmuş sayar.
  Future<void> settleOwed() async {
    final owed = fasts.keys.where((k) => fasts[k] == Fast.owed).toList()
      ..sort();
    if (owed.isEmpty) return;
    fasts[owed.first] = Fast.kept;
    notifyListeners();
    await _saveFasts();
  }

  Future<void> _saveFasts() => prefs.setString(
    'v3.fasts',
    jsonEncode(fasts.map((k, v) => MapEntry(k, v.name))),
  );

  /// Hedefe ulaşıldıysa true döner.
  bool countDhikr() {
    dhikr++;
    prefs.setInt('v3.dhikr', dhikr);
    notifyListeners();
    return dhikr % dhikrTarget == 0;
  }

  void resetDhikr() {
    dhikr = 0;
    prefs.setInt('v3.dhikr', 0);
    notifyListeners();
  }

  /// Sayacı kayda geçirir ve sıfırlar. En yeni kayıt başta durur.
  void saveDhikr(String name) {
    if (dhikr == 0) return;
    dhikrLog.insert(0, DhikrRecord(name, dhikr, now));
    _saveDhikrLog();
    resetDhikr();
  }

  void deleteDhikr(DhikrRecord record) {
    dhikrLog.remove(record);
    _saveDhikrLog();
    notifyListeners();
  }

  void _saveDhikrLog() => prefs.setString('v3.dhikrLog', jsonEncode(dhikrLog));

  void setDhikrTarget(int target) {
    dhikrTarget = target;
    prefs.setInt('v3.dhikrTarget', target);
    notifyListeners();
  }

  /// Widget'ları ve bildirim panelini uygulamadaki son duruma getirir.
  Future<void> refreshSurfaces() async {
    if (notifications == null || !Platform.isAndroid) return;
    try {
      await const MethodChannel('iftariye/surfaces').invokeMethod('refresh');
    } catch (e) {
      debugPrint('Widget yenilenemedi: $e');
    }
  }

  /// Ana ekrandaki widget'tan çekilen zikirleri alır.
  Future<void> syncDhikr() async {
    await prefs.reload();
    final count = prefs.getInt('v3.dhikr') ?? 0;
    if (count == dhikr) return;
    dhikr = count;
    notifyListeners();
  }

  /// Bildirimleri ve ana ekran widget'ını eldeki vakitlerle günceller.
  Future<void> _publish() async {
    final n = notifications, p = place;
    if (n == null || p == null || days.isEmpty) return;
    await n.replaceAll(
      planNotifications(
        days: days,
        settings: settings,
        content: dailyContent,
        now: now,
        limit: Notifications.limit,
      ),
    );
    try {
      final today = dateKey(todayInTurkey(now));
      final schedule = [
        for (final d in days.where((d) => d.date.compareTo(today) >= 0))
          {
            't': [
              for (var i = 0; i < prayerNames.length; i++)
                d.at(i).millisecondsSinceEpoch,
            ],
            'h': d.times,
            'n': [
              for (var i = 0; i < prayerNames.length; i++)
                i == aksam && d.isRamadan ? 'İftar' : prayerNames[i],
            ],
            'to': [
              for (var i = 0; i < prayerNames.length; i++)
                countdownLabel((day: d, prayer: i, time: d.at(i))),
            ],
          },
      ];
      await HomeWidget.saveWidgetData('schedule', jsonEncode(schedule));
      await HomeWidget.saveWidgetData('place', p.district);
      await HomeWidget.saveWidgetData('panel', settings.panel);
      await refreshSurfaces();
    } catch (e) {
      debugPrint('Widget güncellenemedi: $e');
    }
  }
}

DateTime todayInTurkey(DateTime now) {
  final t = now.toUtc().add(const Duration(hours: 3));
  return DateTime(t.year, t.month, t.day);
}
