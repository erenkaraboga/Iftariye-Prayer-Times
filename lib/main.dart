import 'dart:async';

import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'app_state.dart';
import 'data/places.dart';
import 'data/prayer_api.dart';
import 'services/notifications.dart';
import 'ui/calendar_page.dart';
import 'ui/dhikr_page.dart';
import 'ui/fast_page.dart';
import 'ui/home_page.dart';
import 'ui/intro.dart';
import 'ui/place_picker.dart';
import 'ui/qibla_page.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  final notifications = Notifications();
  final (prefs, regions, _, _) = await (
    SharedPreferences.getInstance(),
    rootBundle.loadString('assets/data/regions.json'),
    initializeDateFormatting('tr'),
    notifications.init(),
  ).wait;
  final state = AppState(
    prefs: prefs,
    places: PlaceIndex.parse(regions),
    api: PrayerApi(),
    notifications: notifications,
  );
  runApp(IftariyeApp(state: state));
}

class IftariyeApp extends StatelessWidget {
  const IftariyeApp({super.key, required this.state, this.intro = true});

  final AppState state;
  final bool intro;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          title: 'İftariye',
          debugShowCheckedModeBanner: false,
          locale: const Locale('tr'),
          supportedLocales: const [Locale('tr')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: mahyaTheme(Brightness.light),
          darkTheme: mahyaTheme(Brightness.dark),
          themeMode: ThemeMode.values.byName(state.settings.theme),
          home: intro ? Intro(child: Shell(state: state)) : Shell(state: state),
        ),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key, required this.state});

  final AppState state;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(widget.state.resume());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(widget.state.resume());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          final s = widget.state;
          if (s.place == null) return PlacePicker(state: s);
          final pages = [
            HomePage(state: s),
            CalendarPage(state: s),
            DhikrPage(state: s),
            QiblaPage(state: s, active: _tab == 3),
            FastPage(state: s),
          ];
          final dark = _tab == 0 ||
              Theme.of(context).brightness == Brightness.dark;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
            child: Scaffold(
              body: IndexedStack(
                index: _tab,
                children: [
                  for (final (i, page) in pages.indexed)
                    TickerMode(enabled: i == _tab, child: page),
                ],
              ),
              bottomNavigationBar: Theme(
                data: dark ? mahyaTheme(Brightness.dark) : Theme.of(context),
                child: NavigationBar(
                  selectedIndex: _tab,
                  onDestinationSelected: (i) => setState(() => _tab = i),
                  destinations: const [
                    NavigationDestination(
                        icon: Icon(Icons.mosque_outlined),
                        selectedIcon: Icon(Icons.mosque),
                        label: 'Vakitler'),
                    NavigationDestination(
                        icon: Icon(Icons.calendar_month_outlined),
                        selectedIcon: Icon(Icons.calendar_month),
                        label: 'İmsakiye'),
                    NavigationDestination(
                        icon: Icon(Icons.radio_button_unchecked),
                        selectedIcon: Icon(Icons.radio_button_checked),
                        label: 'Zikir'),
                    NavigationDestination(
                        icon: Icon(Icons.explore_outlined),
                        selectedIcon: Icon(Icons.explore),
                        label: 'Kıble'),
                    NavigationDestination(
                        icon: Icon(Icons.nights_stay_outlined),
                        selectedIcon: Icon(Icons.nights_stay),
                        label: 'Oruç'),
                  ],
                ),
              ),
            ),
          );
        },
      );
}
