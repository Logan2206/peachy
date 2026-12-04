import 'package:material_ui/material_ui.dart';

/// Palette Peachy : pêche, abricot, rose et vert feuille, texte brun.
abstract final class Peach {
  static const accent = Color(0xFFFF8A5B);
  static const peach = Color(0xFFFF9E6D);
  static const peachDark = Color(0xFFE0703F);
  static const apricot = Color(0xFFFFB38A);
  static const pink = Color(0xFFFF6F91);
  static const pinkSoft = Color(0xFFFF8FAB);
  static const rose = Color(0xFFD6436C);
  static const leaf = Color(0xFF8FC27A);
  static const leafDark = Color(0xFF5E7F45);
  static const leafSoft = Color(0xFFD9EFD0);

  static const ink = Color(0xFF3B1C14);
  static const inkSoft = Color(0xFF5E3526);
  static const muted = Color(0xFF7A4E3F);
  static const brick = Color(0xFFA3401C);
  static const tabIdle = Color(0xFF8A5A48);

  static const cream = Color(0xFFFFF4EC);
  static const blush = Color(0xFFFFE4EC);
  static const sand = Color(0xFFFFE3CC);
  static const peachPale = Color(0xFFFFE7D9);
  static const peachLight = Color(0xFFFFD3B6);
  static const butter = Color(0xFFFFE9B8);
  static const line = Color(0xFFF7CBB2);
  static const lineSoft = Color(0xFFF8E6DA);
  static const border = Color(0xFFF2B08F);
  static const locked = Color(0xFFF3E6DE);

  static const background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFF1E6), Color(0xFFFFEEF3)],
  );

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [peachLight, Color(0xFFFFB1C6)],
  );

  static const barGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [pinkSoft, accent],
  );
}

abstract final class PeachText {
  /// Logo « Peachy » en écriture script.
  static TextStyle logo({double size = 24}) =>
      TextStyle(fontFamily: 'Pacifico', fontSize: size, color: Peach.rose, height: 1.3);

  /// Titres et gros chiffres.
  static TextStyle display({double size = 24, Color color = Peach.ink}) => TextStyle(
    fontFamily: 'BricolageGrotesque',
    fontSize: size,
    fontWeight: FontWeight.w800,
    color: color,
    letterSpacing: -0.4,
    height: 1.1,
  );

  static TextStyle label({double size = 13, Color color = Peach.muted}) =>
      TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: color);

  static TextStyle overline({Color color = Peach.brick}) =>
      TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1, color: color);
}

ThemeData buildPeachTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Peach.accent,
      primary: Peach.accent,
      onPrimary: Peach.ink,
      secondary: Peach.pink,
      surface: Colors.white,
      onSurface: Peach.ink,
    ),
    scaffoldBackgroundColor: Colors.transparent,
    fontFamily: 'NunitoSans',
  );
  final text = base.textTheme.apply(bodyColor: Peach.ink, displayColor: Peach.ink);
  return base.copyWith(
    textTheme: text,
    splashFactory: InkSparkle.splashFactory,
    snackBarTheme: const SnackBarThemeData(backgroundColor: Peach.ink, behavior: SnackBarBehavior.floating),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Peach.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Peach.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Peach.accent, width: 2),
      ),
    ),
  );
}
