// Mağaza ekranlarını uygulamanın kendisinden üretir:
//   flutter test --update-goldens tool/store/screens_test.dart
//   python3 tool/store/compose.py
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:iftariye_v2/app_state.dart';
import 'package:iftariye_v2/data/places.dart';
import 'package:iftariye_v2/data/prayer_api.dart';
import 'package:iftariye_v2/main.dart';
import 'package:iftariye_v2/models.dart';
import 'package:iftariye_v2/services/qibla.dart';
import 'package:iftariye_v2/ui/ticker_text.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

String read(String p) => File(p).readAsStringSync();

/// Hesaplanmış vakitler, uygulamanın o gün göstereceği düzende.
class _Api extends PrayerApi {
  _Api(super.client);

  @override
  Future<List<PrayerDay>> diyanet(Place place) async => [
    for (final m in [2, 3])
      for (final d in parseAladhan(
        jsonDecode(read('tool/store/aladhan_2027_$m.json')),
      ))
        PrayerDay(
          date: d.date,
          times: d.times,
          hijriDay: d.hijriDay,
          hijriMonth: d.hijriMonth,
          hijriYear: d.hijriYear,
        ),
  ];
}

String _weather(DateTime day) {
  String date(int i) => dateKey(DateTime(day.year, day.month, day.day + i));
  return jsonEncode({
    'current': {'temperature_2m': 9.2, 'weather_code': 2},
    'hourly': {
      'time': [
        for (var h = 0; h < 24; h++)
          '${date(0)}T${h.toString().padLeft(2, '0')}:00',
      ],
      'temperature_2m': [for (var h = 0; h < 24; h++) 8.0],
    },
    'daily': {
      'time': [for (var i = 0; i < 5; i++) date(i)],
      'weather_code': [2, 0, 3, 61, 71],
      'temperature_2m_max': [10, 12, 9, 7, 3],
      'temperature_2m_min': [4, 5, 4, 2, -1],
    },
  });
}

void main() {
  tzdata.initializeTimeZones();
  final index = PlaceIndex.parse(read('assets/data/regions.json'));

  setUpAll(() async {
    await initializeDateFormatting('tr');
    final icons =
        '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/'
        'material_fonts/MaterialIcons-Regular.otf';
    for (final (family, file) in [
      ('Reem Kufi', 'assets/fonts/ReemKufi.ttf'),
      ('Figtree', 'assets/fonts/Figtree.ttf'),
      ('MaterialIcons', icons),
    ]) {
      final bytes = File(file).readAsBytesSync();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  void shot(
    String name,
    DateTime Function() clock,
    Future<void> Function(WidgetTester t, AppState s) act, {
    bool welcomed = true,
  }) => testWidgets(name, (t) async {
    t.view
      ..physicalSize = const Size(412 * 3, 806 * 3)
      ..devicePixelRatio = 3
      ..padding = const FakeViewPadding(top: 26 * 3);
    addTearDown(t.view.reset);
    final bearing = qiblaBearing(41.01, 28.95);
    t.binding.defaultBinaryMessenger.setMockStreamHandler(
      const EventChannel('iftariye/compass'),
      MockStreamHandler.inline(onListen: (_, sink) => sink.success(bearing)),
    );
    final now = clock();
    final s = (await t.runAsync(() async {
      SharedPreferences.setMockInitialValues({'v3.welcomed': welcomed});
      final s = AppState(
        prefs: await SharedPreferences.getInstance(),
        places: index,
        api: _Api(
          MockClient(
            (r) async => http.Response.bytes(
              utf8.encode(
                r.url.host == 'api.open-meteo.com'
                    ? _weather(now)
                    : read(
                        'tool/store/aladhan_2027_'
                        '${r.url.pathSegments.last}.json',
                      ),
              ),
              200,
            ),
          ),
        ),
        clock: () => now,
      );
      await s.setPlace(index.match('İstanbul', 'İstanbul')!);
      await s.loadRamadan();
      return s;
    }))!;
    await t.pumpWidget(IftariyeApp(state: s, intro: false));
    await t.pump(const Duration(seconds: 1));
    await act(t, s);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 600));
    }
    await expectLater(
      find.byType(IftariyeApp),
      matchesGoldenFile('raw/$name.png'),
    );
    await t.pumpWidget(const SizedBox());
  });

  DateTime Function() at(int day, int h, int m, [int s = 0]) =>
      () => tz.TZDateTime(turkey, 2027, 2, day, h, m, s);
  Future<void> tab(WidgetTester t, String name) async {
    await t.tap(find.text(name).last);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
  }

  shot('1', at(8, 17, 52, 18), (t, s) async {});
  shot('2', at(8, 17, 52), (t, s) async {
    await tab(t, 'İmsakiye');
    await t.tap(find.text('Ramazan 2027'));
  });
  shot('3', at(8, 17, 52), welcomed: false, (t, s) async {
    await t.tap(find.text('Geç'));
    await t.pump();
  });
  shot('4', at(8, 17, 52), (t, s) async {
    await tab(t, 'Zikir');
    for (var i = 0; i < 21; i++) {
      s.countDhikr();
    }
  });
  shot('5', at(8, 17, 52), (t, s) => tab(t, 'Kıble'));
  shot('6', at(25, 20, 10), (t, s) async {
    for (var d = 8; d <= 25; d++) {
      s.cycleFast('2027-02-${d.toString().padLeft(2, '0')}');
      if (d == 16) s.cycleFast('2027-02-16');
    }
    await tab(t, 'Oruç');
  });
  shot('7', at(8, 12, 30), (t, s) async {
    await t.tap(find.byType(TickerText));
    await t.pump();
  });
  shot('8', at(8, 17, 52), (t, s) async {
    await tab(t, 'İmsakiye');
    await t.tap(find.text('Dini günler'));
  });
}
