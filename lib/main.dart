import 'dart:async';

import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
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
import 'ui/onboarding.dart';
import 'ui/pill_nav.dart';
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
      theme: mahyaTheme(),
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
  StreamSubscription<Uri?>? _clicks;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(widget.state.resume());
    if (widget.state.notifications != null) {
      unawaited(HomeWidget.initiallyLaunchedFromHomeWidget().then(_openFrom));
      _clicks = HomeWidget.widgetClicked.listen(_openFrom);
    }
  }

  /// Zikirmatik widget'ından gelindiyse o sekme açılır.
  void _openFrom(Uri? uri) {
    if (mounted && uri?.host == 'zikir') setState(() => _tab = 2);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final s = widget.state;
    if (state == AppLifecycleState.resumed) {
      unawaited(s.syncDhikr());
      unawaited(s.resume());
    } else if (state == AppLifecycleState.paused) {
      unawaited(s.refreshSurfaces());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_clicks?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.state,
    builder: (context, _) {
      final s = widget.state;
      if (!s.welcomed) return Onboarding(state: s);
      if (s.place == null) return PlacePicker(state: s);
      final pages = [
        HomePage(state: s),
        CalendarPage(state: s),
        DhikrPage(state: s),
        QiblaPage(state: s, active: _tab == 3),
        FastPage(state: s),
      ];
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          body: IndexedStack(
            index: _tab,
            children: [
              for (final (i, page) in pages.indexed)
                TickerMode(enabled: i == _tab, child: page),
            ],
          ),
          extendBody: true,
          bottomNavigationBar: PillNav(
            fade: _tab == 0 ? null : Theme.of(context).colorScheme.surface,
            index: _tab,
            onSelect: (i) => setState(() => _tab = i),
            items: const [
              (icon: Icons.mosque, label: 'Vakitler'),
              (icon: Icons.calendar_month, label: 'İmsakiye'),
              (icon: null, label: 'Zikir'),
              (icon: Icons.explore, label: 'Kıble'),
              (icon: Icons.nights_stay, label: 'Oruç'),
            ],
          ),
        ),
      );
    },
  );
}
