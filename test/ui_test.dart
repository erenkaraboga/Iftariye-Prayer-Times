import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:iftariye_v2/app_state.dart';
import 'package:iftariye_v2/data/places.dart';
import 'package:iftariye_v2/data/prayer_api.dart';
import 'package:iftariye_v2/data/weather.dart';
import 'package:iftariye_v2/main.dart';
import 'package:iftariye_v2/models.dart';
import 'package:iftariye_v2/ui/pill_nav.dart';
import 'package:iftariye_v2/ui/mahya_text.dart';
import 'package:iftariye_v2/ui/settings_page.dart';
import 'package:iftariye_v2/ui/tesbih.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

String read(String p) => File(p).readAsStringSync();

void main() {
  tzdata.initializeTimeZones();
  final index = PlaceIndex.parse(read('assets/data/regions.json'));

  setUpAll(() async {
    await initializeDateFormatting('tr');
    for (final (family, file) in [
      ('Reem Kufi', 'ReemKufi'),
      ('Figtree', 'Figtree'),
    ]) {
      final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  Future<AppState> make({bool withPlace = true, bool welcomed = true}) async {
    SharedPreferences.setMockInitialValues({'v3.welcomed': welcomed});
    final s = AppState(
      prefs: await SharedPreferences.getInstance(),
      places: index,
      api: PrayerApi(
        MockClient(
          (r) async => http.Response.bytes(
            utf8.encode(
              read(switch (r.url.host) {
                'api.open-meteo.com' => 'test/weather_sample.json',
                'api.aladhan.com' => 'test/aladhan_sample.json',
                _ => 'test/diyanet_sample.json',
              }),
            ),
            200,
          ),
        ),
      ),
      clock: () => tz.TZDateTime(turkey, 2026, 12, 28, 16, 45),
    );
    if (withPlace) await s.setPlace(index.match('İstanbul', 'Kartal')!);
    return s;
  }

  test('geri sayım saat, dakika, saniye gösterir', () {
    expect(
      clockText(const Duration(hours: 1, minutes: 5, seconds: 9)),
      '01:05:09',
    );
    expect(clockText(const Duration(minutes: 59, seconds: 59)), '00:59:59');
    expect(clockText(const Duration(seconds: -3)), '00:00:00');
  });

  test('zikir kaydı saklanır', () async {
    final s = await make(withPlace: false);
    s.countDhikr();
    s.countDhikr();
    s.saveDhikr('Salavat');
    expect(s.dhikr, 0);
    final again = AppState(prefs: s.prefs, places: index, api: s.api);
    expect(again.dhikrLog.single.count, 2);
    expect(again.dhikrLog.single.name, 'Salavat');
  });

  test('widgetten çekilen zikir uygulamaya geçer', () async {
    final s = await make(withPlace: false);
    s.countDhikr();
    // Widget aynı kayda uygulamanın dışından yazar.
    SharedPreferences.setMockInitialValues({'v3.dhikr': 5});
    await s.syncDhikr();
    expect(s.dhikr, 5);
  });

  test('uzun tesbihte her 33 tanede bir nişane var', () {
    expect([33, 99, 100].map(Tesbih.stopsFor), [0, 2, 3]);
  });

  test('hava durumu okunur', () {
    final w = Weather.parse(jsonDecode(read('test/weather_sample.json')));
    expect(w.at('2026-12-28', '17:50'), w.hourly['2026-12-28T18']);
    expect(w.hourly.length, 48);
    expect(w.days.length, 5);
    expect(w.days.first, (date: '2026-12-28', code: 61, max: 7.1, min: 5.5));
  });

  for (final (name, size, scale) in [
    ('küçük telefon', const Size(320, 640), 1.0),
    ('telefon, büyük yazı', const Size(390, 844), 1.6),
    ('tablet', const Size(1280, 800), 1.0),
  ]) {
    testWidgets('her ekran taşmadan açılır: $name', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearAllTestValues);
      final s = (await t.runAsync(make))!;
      await t.pumpWidget(IftariyeApp(state: s));
      await t.pump(const Duration(milliseconds: 1200));
      await t.pump(const Duration(milliseconds: 1500));
      expect(find.text('Akşama kalan'), findsOneWidget);
      if (size.height > 700) {
        // Ana ekran kaydırmadan sığar.
        expect(find.byType(SingleChildScrollView), findsNothing);
        expect(
          t.getBottomLeft(find.text('Yatsı')).dy,
          lessThan(t.getTopLeft(find.byType(PillNav)).dy),
        );
      }
      for (final tab in ['İmsakiye', 'Zikir', 'Kıble', 'Oruç']) {
        await t.tap(
          find.descendant(of: find.byType(PillNav), matching: find.text(tab)),
        );
        await t.pump(const Duration(milliseconds: 600));
        expect(t.takeException(), isNull, reason: tab);
      }
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('zikir sayar, oruç işaretlenir', (t) async {
    final s = (await t.runAsync(make))!;
    await t.pumpWidget(IftariyeApp(state: s, intro: false));
    await t.tap(find.text('Zikir'));
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.text('0'));
    await t.pump(const Duration(milliseconds: 500));
    expect(s.dhikr, 1);
    await t.tap(find.text('Oruç'));
    await t.pump(const Duration(milliseconds: 500));
    await t.ensureVisible(find.text('28').last);
    await t.pump();
    await t.tap(find.text('28').last);
    await t.pump(const Duration(milliseconds: 500));
    expect(s.fasts.values, [Fast.kept]);
    await t.pumpWidget(const SizedBox());
  });

  for (final (size, scale) in [
    (const Size(320, 640), 1.6),
    (const Size(412, 915), 1.0),
    (const Size(1280, 800), 1.0),
  ]) {
    testWidgets('tanıtım sayfaları bir kez gösterilir: $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearAllTestValues);
      final s = (await t.runAsync(
        () => make(withPlace: false, welcomed: false),
      ))!;
      await t.pumpWidget(IftariyeApp(state: s, intro: false));
      Future<void> settle() async {
        for (var i = 0; i < 5; i++) {
          await t.pump(const Duration(milliseconds: 600));
        }
      }

      await settle();
      await t.tap(find.text('Devam'));
      await settle();
      expect(find.text('Tesbih ve pusula yanınızda'), findsOneWidget);
      // Geri tuşu önceki sayfaya döner.
      await t.binding.handlePopRoute();
      await settle();
      expect(find.text('Vakitler minareler arasında'), findsOneWidget);
      await t.tap(find.text('Geç'));
      await settle();
      await t.tap(find.text('Bildirimleri aç'));
      await settle();
      expect(find.text('İlinizi seçin'), findsOneWidget);
      expect(s.welcomed, isTrue);
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('ilk açılışta ilçe seçilir', (t) async {
    final s = (await t.runAsync(() => make(withPlace: false)))!;
    await t.pumpWidget(IftariyeApp(state: s, intro: false));
    await t.pump();
    await t.enterText(find.byType(TextField), 'istan');
    await t.pump();
    await t.tap(find.text('İstanbul'));
    await t.pump();
    // Geri dönünce il listesi yeniden gelir.
    await t.binding.handlePopRoute();
    await t.pump();
    expect(find.text('Adana'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'istan');
    await t.pump();
    await t.tap(find.text('İstanbul'));
    await t.pump();
    expect(find.text('Adana'), findsNothing);
    await t.enterText(find.byType(TextField), 'sile');
    await t.pump();
    await t.tap(find.text('Şile'));
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(s.place?.district, 'Şile');
    expect(find.text('Akşama kalan'), findsOneWidget);
    // Dua ricası bir kez gelir; sonraki açılışta ve konum değişince gelmez.
    await t.pump(const Duration(seconds: 2));
    await t.tap(find.text('Âmin'));
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Âmin'), findsNothing);
    await t.tap(find.text('Şile, İstanbul'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.enterText(find.byType(TextField), 'ankara');
    await t.pump();
    await t.tap(find.text('Ankara'));
    await t.pump();
    await t.tap(find.text('Ankara'));
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(s.place?.province, 'Ankara');
    expect(find.text('Âmin'), findsNothing);
    await t.pumpWidget(const SizedBox());
    final again = AppState(
      prefs: s.prefs,
      places: index,
      api: s.api,
      clock: () => s.now,
    );
    await t.pumpWidget(IftariyeApp(state: again, intro: false));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Akşama kalan'), findsOneWidget);
    expect(find.text('Âmin'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('ayarlar açılır ve kaydedilir', (t) async {
    final s = (await t.runAsync(make))!;
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('tr')],
        home: SettingsPage(state: s),
      ),
    );
    await t.tap(find.text('30 dk').first);
    await t.pump();
    expect(s.settings.iftarSoonMinutes, 30);
  });
}
