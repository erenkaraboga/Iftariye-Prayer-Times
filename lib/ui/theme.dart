import 'package:material_ui/material_ui.dart';

/// "Mahya" tasarım dili: gece laciverti, ampul ışığı, İznik çinisi.
abstract final class Mahya {
  static const night = Color(0xFF0C1233);
  static const ink = Color(0xFF151C45);
  static const bulb = Color(0xFFFFCB66);
  static const bulbCore = Color(0xFFFFF3D1);
  static const coral = Color(0xFFE5604D);
  static const display = 'Reem Kufi';
}

const tabular = [FontFeature.tabularFigures()];

/// Uygulamanın tek teması koyudur.
ThemeData mahyaTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF3A4BA8),
        brightness: Brightness.dark,
      ).copyWith(
        primary: Mahya.bulb,
        onPrimary: Mahya.night,
        secondary: const Color(0xFFE9C98B),
        error: const Color(0xFFFF9C8C),
        surface: Mahya.night,
        onSurface: const Color(0xFFEDF0FF),
        onSurfaceVariant: const Color(0xFFAFB8E0),
        surfaceContainer: const Color(0xFF151D48),
        surfaceContainerHigh: const Color(0xFF1D2759),
        outlineVariant: const Color(0xFF2B3670),
        secondaryContainer: const Color(0xFF2B3778),
        onSecondaryContainer: Mahya.bulb,
      );
  final base = ThemeData(
    colorScheme: scheme,
    fontFamily: 'Figtree',
    scaffoldBackgroundColor: scheme.surface,
  );
  TextStyle display(double size) => TextStyle(
    fontFamily: Mahya.display,
    fontSize: size,
    height: 1.15,
    fontWeight: FontWeight.w500,
    color: scheme.onSurface,
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      displayLarge: display(68),
      headlineLarge: display(34),
      headlineMedium: display(26),
      titleLarge: display(21),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: display(28),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      elevation: 0,
      height: 68,
    ),
  );
}

bool reduceMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);
