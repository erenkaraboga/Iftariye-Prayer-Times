import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:iftariye_v2/app_state.dart';
import 'package:iftariye_v2/data/daily_content.dart';
import 'package:iftariye_v2/data/places.dart';
import 'package:iftariye_v2/data/prayer_api.dart';
import 'package:iftariye_v2/data/religious_days.dart';
import 'package:iftariye_v2/models.dart';
import 'package:iftariye_v2/services/planner.dart';
import 'package:iftariye_v2/services/qibla.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

String read(String p) => File(p).readAsStringSync();
http.Response ok(String body) => http.Response.bytes(utf8.encode(body), 200);

void main() {
  tzdata.initializeTimeZones();
  final index = PlaceIndex.parse(read('assets/data/regions.json'));
  final diyanetJson = read('test/diyanet_sample.json');
  final aladhanJson = read('test/aladhan_sample.json');
  final days = parseDiyanet(jsonDecode(diyanetJson));
  final feb = parseAladhan(jsonDecode(aladhanJson));
  tz.TZDateTime at(int mo, int d, int h, int mi, [int y = 2026]) =>
      tz.TZDateTime(turkey, y, mo, d, h, mi);

  test('Diyanet verisi okunur', () {
    final d = days.firstWhere((d) => d.date == '2026-12-28');
    expect(d.times, ['06:49', '08:21', '13:10', '15:29', '17:50', '19:16']);
    expect([d.hijriDay, d.hijriMonth, d.hijriYear], [19, 7, 1448]);
    expect(PrayerDay.fromJson(jsonDecode(jsonEncode(d))).times, d.times);
  });

  test('Aladhan imsakı Fajr alanından gelir', () {
    final d = feb.firstWhere((d) => d.date == '2027-02-08');
    expect(d.times[imsak], '06:34');
    expect(d.isRamadan, isTrue);
    expect(d.approximate, isTrue);
  });

  test('yatsıdan sonra ertesi günün imsakına geçer', () {
    final n = nextPrayer(days, at(12, 28, 22, 0))!;
    expect(n.day.date, '2026-12-29');
    expect(n.prayer, imsak);
  });

  test('gece yarısından sonra ve tam vakitte doğru', () {
    expect(nextPrayer(days, at(12, 29, 0, 30))!.day.date, '2026-12-29');
    expect(nextPrayer(days, at(12, 28, 17, 50))!.prayer, 5);
    expect(nextPrayer(days, at(12, 1, 0, 0, 2030)), isNull);
  });

  test('konum listesi: 81 il, her ilin merkezi eşleşir', () {
    expect(index.all.map((p) => p.province).toSet().length, 81);
    expect(
      index.match('Istanbul', 'Kartal')!.id,
      index.all.firstWhere((p) => p.district == 'Kartal').id,
    );
    expect(index.match('Ankara', 'Çankaya')!.district, 'Ankara');
    expect(index.match('Bavaria', 'München'), isNull);
    expect(index.provinces().length, 81);
    expect(index.provinces('IĞDIR').single.name, 'Iğdır');
    expect(index.provinces('sile').first, (name: 'İstanbul', district: 'Şile'));
    final d = index.districts('İstanbul');
    expect(d.first.isCentre, isTrue);
    expect(d.every((p) => p.province == 'İstanbul'), isTrue);
    expect(index.districts('İstanbul', 'sile').single.district, 'Şile');
  });

  group('bildirimler', () {
    List<Planned> plan(Settings s, List<PrayerDay> d, DateTime now) =>
        planNotifications(
          days: d,
          settings: s,
          content: dailyContent,
          now: now,
          limit: 400,
        );

    test('iftara 1 saat kala, geri sayımlı', () {
      final p = plan(Settings(), feb, at(2, 8, 12, 30, 2027));
      final soon = p.firstWhere((p) => p.countTo != null);
      expect(soon.title, 'İftara 1 saat kaldı');
      expect(soon.when, at(2, 8, 17, 36, 2027));
      expect(soon.countTo, at(2, 8, 18, 36, 2027));
      expect(p.any((p) => p.title == 'İftar vakti'), isTrue);
    });

    test('Ramazan dışında iftar bildirimi yok, istenirse var', () {
      final now = at(12, 28, 8, 0);
      expect(
        plan(Settings(), days, now).any((p) => p.channel == Channel.iftar),
        isFalse,
      );
      final p = plan(Settings()..ramadanOnly = false, days, now);
      expect(
        p.first.title == 'Akşama 1 saat kaldı' ||
            p.any((p) => p.title == 'Akşama 1 saat kaldı'),
        isTrue,
      );
    });

    test('akşam vakti iki kez bildirilmez, geçmiş planlanmaz', () {
      final now = at(2, 8, 12, 0, 2027);
      final p = plan(Settings()..prayers = List.filled(6, true), feb, now);
      final evening = p.where((p) => p.when == at(2, 8, 18, 36, 2027));
      expect(evening.length, 1);
      expect(p.every((p) => p.when.isAfter(now)), isTrue);
    });

    test('kandil bildirimi ve sınır', () {
      final p = plan(Settings(), days, at(12, 28, 8, 0));
      expect(p.any((p) => p.title == 'Bu gece: Miraç Kandili'), isTrue);
      expect(
        planNotifications(
          days: days,
          settings: Settings(),
          content: dailyContent,
          now: at(12, 28, 8, 0),
          limit: 5,
        ).length,
        5,
      );
    });

    test('günde 5 içerik, gündüz saatlerinde, tekrarsız', () {
      final p = plan(Settings(), days, at(12, 28, 0, 0))
          .where(
            (p) =>
                p.when.day == 29 &&
                p.when.month == 12 &&
                p.channel == Channel.daily,
          )
          .toList();
      expect(p.length, 5);
      expect(p.map((p) => p.body).toSet().length, 5);
      expect(p.every((p) => p.when.hour >= 9 && p.when.hour <= 21), isTrue);
    });

    test('kimlikler çakışmaz', () {
      final p = plan(
        Settings()
          ..prayers = List.filled(6, true)
          ..ramadanOnly = false,
        days,
        at(12, 23, 0, 0),
      );
      final ids = p
          .map(
            (p) => p.when.millisecondsSinceEpoch ~/ 60000 * 3 + p.channel.index,
          )
          .toList();
      expect(ids.toSet().length, ids.length);
      expect(ids.every((i) => i < 1 << 31), isTrue);
    });
  });

  test('kıble açısı', () {
    expect(qiblaBearing(41.0082, 28.9784), closeTo(151.6, 0.5));
    expect(qiblaBearing(39.92, 32.85), closeTo(160.4, 1));
  });

  test('dini günler sıralı', () {
    final d = religiousDays.map((r) => r.date).toList();
    expect(d, [...d]..sort());
  });

  group('AppState', () {
    final kartal = index.match('İstanbul', 'Kartal')!;
    DateTime clock() => at(12, 28, 12, 0);
    Future<AppState> make(
      MockClientHandler h, [
      Map<String, Object> saved = const {},
    ]) async {
      SharedPreferences.setMockInitialValues(saved);
      return AppState(
        prefs: await SharedPreferences.getInstance(),
        places: index,
        api: PrayerApi(MockClient(h)),
        clock: clock,
      );
    }

    test('2.x sürümündeki konum taşınır', () async {
      final s = await make((_) async => http.Response('', 500), {
        'country': 'İstanbul',
        'town': 'Kartal',
      });
      expect(s.place!.id, kartal.id);
    });

    test('Diyanet çökünce yedeğe geçer ve yaklaşık işaretler', () async {
      final month = aladhanJson
          .replaceAll('-02-2027', '-12-2026')
          .replaceAllMapped(
            RegExp(r'"date": "(\d\d)-12-2026"'),
            (m) => '"date": "${int.parse(m[1]!) + 20}-12-2026"',
          );
      final s = await make(
        (r) async =>
            r.url.host.contains('emushaf') ? http.Response('', 503) : ok(month),
      );
      await s.setPlace(kartal);
      expect(s.today, isNotNull);
      expect(s.today!.approximate, isTrue);
    });

    test('internet yokken kayıtlı vakitler kalır', () async {
      final s = await make(
        (r) async => r.url.host.contains('emushaf')
            ? ok(diyanetJson)
            : http.Response('', 503),
      );
      await s.setPlace(kartal);
      final saved = {for (final k in s.prefs.getKeys()) k: s.prefs.get(k)!};
      final again = await make(
        (_) async => throw const SocketException('x'),
        saved,
      );
      expect(again.today!.times[aksam], '17:50');
      await expectLater(
        again.setPlace(index.match('Ankara', null)!),
        throwsA(anything),
      );
      expect(again.place!.id, kartal.id);
      expect(again.offline, isTrue);
    });

    test('oruç işareti döner', () async {
      final s = await make((_) async => http.Response('', 500));
      await s.cycleFast('2027-02-08');
      expect(s.keptCount, 1);
      await s.cycleFast('2027-02-08');
      expect(s.owedCount, 1);
      await s.cycleFast('2027-02-08');
      expect(s.fasts, isEmpty);
    });
  });
}
