import 'package:material_ui/material_ui.dart';

class CouleursCarbon {
  static const bleu60 = Color(0xFF0F62FE);
  static const bleu70 = Color(0xFF0043CE);
  static const bleu20 = Color(0xFFD0E2FF);
  static const rouge60 = Color(0xFFDA1E28);
  static const rouge80 = Color(0xFFA2191F);
  static const rouge20 = Color(0xFFFFD7D9);
  static const vert60 = Color(0xFF198038);
  static const gris100 = Color(0xFF161616);
  static const gris80 = Color(0xFF393939);
  static const gris70 = Color(0xFF525252);
  static const gris50 = Color(0xFF8D8D8D);
  static const gris20 = Color(0xFFE0E0E0);
  static const gris10 = Color(0xFFF4F4F4);
  static const blanc = Color(0xFFFFFFFF);
}

class Espacement {
  static const double xs = 8;
  static const double s = 16;
  static const double m = 24;
  static const double l = 32;
}

const _carre = RoundedRectangleBorder(borderRadius: BorderRadius.zero);

ThemeData themeCarbon() {
  const couleurs = ColorScheme.light(
    primary: CouleursCarbon.bleu60,
    onPrimary: CouleursCarbon.blanc,
    secondary: CouleursCarbon.bleu60,
    onSecondary: CouleursCarbon.blanc,
    error: CouleursCarbon.rouge60,
    surface: CouleursCarbon.blanc,
    onSurface: CouleursCarbon.gris100,
  );

  return ThemeData(
    colorScheme: couleurs,
    scaffoldBackgroundColor: CouleursCarbon.gris10,
    appBarTheme: const AppBarTheme(
      backgroundColor: CouleursCarbon.gris100,
      foregroundColor: CouleursCarbon.blanc,
      centerTitle: false,
      toolbarHeight: 48,
      titleTextStyle: TextStyle(
        color: CouleursCarbon.blanc,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: CouleursCarbon.bleu60,
      foregroundColor: CouleursCarbon.blanc,
      shape: _carre,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: _carre,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: Espacement.m),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: _carre,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: Espacement.m),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: _carre,
        minimumSize: const Size(0, 48),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        shape: _carre,
        backgroundColor: CouleursCarbon.blanc,
        selectedBackgroundColor: CouleursCarbon.gris100,
        selectedForegroundColor: CouleursCarbon.blanc,
      ),
    ),
    checkboxTheme: const CheckboxThemeData(shape: _carre),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: CouleursCarbon.gris10,
      border: UnderlineInputBorder(),
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: CouleursCarbon.gris50),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: CouleursCarbon.bleu60, width: 2),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: CouleursCarbon.gris100,
      actionTextColor: Color(0xFF78A9FF),
      shape: _carre,
      behavior: SnackBarBehavior.fixed,
    ),
    dividerTheme: const DividerThemeData(
      color: CouleursCarbon.gris20,
      space: 1,
      thickness: 1,
    ),
  );
}
