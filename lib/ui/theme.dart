import 'package:material_ui/material_ui.dart';

/// "Mahya" tasarım dili: gece laciverti, ampul ışığı, İznik çinisi.
abstract final class Mahya {
  static const night = Color(0xFF0C1233);
  static const ink = Color(0xFF151C45);
  static const bulb = Color(0xFFFFCB66);
  static const bulbCore = Color(0xFFFFF3D1);
  static const turquoise = Color(0xFF2BA6A4);
  static const coral = Color(0xFFE5604D);
  static const display = 'Reem Kufi';
}

const tabular = [FontFeature.tabularFigures()];

ThemeData mahyaTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF3A4BA8),
        brightness: brightness,
      ).copyWith(
        primary: dark ? Mahya.bulb : const Color(0xFF2B3A8F),
        onPrimary: dark ? Mahya.night : Colors.white,
        secondary: dark ? const Color(0xFF6FD3CF) : const Color(0xFF0E6F70),
        error: dark ? const Color(0xFFFF9C8C) : const Color(0xFFB3382A),
        surface: dark ? Mahya.night : const Color(0xFFF1F4FC),
        onSurface: dark ? const Color(0xFFEDF0FF) : Mahya.ink,
        onSurfaceVariant: dark
            ? const Color(0xFFAFB8E0)
            : const Color(0xFF4C5684),
        surfaceContainer: dark ? const Color(0xFF151D48) : Colors.white,
        surfaceContainerHigh: dark ? const Color(0xFF1D2759) : Colors.white,
        outlineVariant: dark
            ? const Color(0xFF2B3670)
            : const Color(0xFFD3DAF0),
        secondaryContainer: dark
            ? const Color(0xFF2B3778)
            : const Color(0xFFDCE3FF),
        onSecondaryContainer: dark ? Mahya.bulb : const Color(0xFF2B3A8F),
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
