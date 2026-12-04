import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/peach_theme.dart';

String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// Icônes custom Peachy (pêche, booty, onglets), dessinées en SVG.
abstract final class PeachSvg {
  static String peach({Color body = Peach.peach}) =>
      '''
<svg viewBox="0 0 48 48" xmlns="http://www.w3.org/2000/svg">
<path d="M24 12c-9-6-20 0-20 13 0 11 9 19 20 19s20-8 20-19c0-13-11-19-20-13z" fill="${_hex(body)}"/>
<ellipse cx="13" cy="24" rx="3" ry="5" fill="#FFFFFF" opacity="0.45"/>
<path d="M24 13c-3 8-3 19 0 30" stroke="#E0703F" stroke-width="2" fill="none" stroke-linecap="round"/>
<path d="M24 12c1-4 3-7 7-8" stroke="#5E7F45" stroke-width="2.5" fill="none" stroke-linecap="round"/>
<path d="M27 8c4-4 10-4 12-1-3 3-8 4-12 1z" fill="#8FC27A"/>
</svg>''';

  static const peachMini = '''
<svg viewBox="0 0 48 48" xmlns="http://www.w3.org/2000/svg">
<path d="M24 12c-9-6-20 0-20 13 0 11 9 19 20 19s20-8 20-19c0-13-11-19-20-13z" fill="#FFFFFF"/>
<path d="M24 13c-3 8-3 19 0 30" stroke="#E0703F" stroke-width="2.5" fill="none"/>
<path d="M27 8c4-4 10-4 12-1-3 3-8 4-12 1z" fill="#5E7F45"/>
</svg>''';

  static String booty(Color fill) =>
      '''
<svg viewBox="0 0 48 48" xmlns="http://www.w3.org/2000/svg">
<path d="M24 14c-4-5-17-4-18 9-.6 8 5 13 11 13 3.4 0 5.6-1.4 7-3.4 1.4 2 3.6 3.4 7 3.4 6 0 11.6-5 11-13-1-13-14-14-18-9z" fill="${_hex(fill)}"/>
<ellipse cx="14" cy="21" rx="2.5" ry="4" fill="#FFFFFF" opacity="0.5"/>
<path d="M24 16v16" stroke="#E0703F" stroke-width="2" stroke-linecap="round"/>
</svg>''';

  /// Schéma fessiers + jambes avec la zone ciblée en rose.
  static String bootyMap({required Color main, required Color side, required Color legs}) =>
      '''
<svg viewBox="0 0 96 120" xmlns="http://www.w3.org/2000/svg">
<path d="M22 50c-2 22 0 46 4 66h16c1-18 3-34 6-46 3 12 5 28 6 46h16c4-20 6-44 4-66z" fill="${_hex(legs)}" stroke="#E0703F" stroke-width="2"/>
<path d="M48 12c-6-7-30-7-32 14-1 14 8 26 19 26 6 0 10-2.5 13-6 3 3.5 7 6 13 6 11 0 20-12 19-26-2-21-26-21-32-14z" fill="${_hex(main)}" stroke="#E0703F" stroke-width="2"/>
<path d="M16 18c-4 4-6 10-5 16 3-2 6-6 7-12z" fill="${side.a == 0 ? 'none' : _hex(side)}"/>
<path d="M80 18c4 4 6 10 5 16-3-2-6-6-7-12z" fill="${side.a == 0 ? 'none' : _hex(side)}"/>
<path d="M48 16v28" stroke="#E0703F" stroke-width="2" stroke-linecap="round"/>
<ellipse cx="30" cy="26" rx="4" ry="7" fill="#FFFFFF" opacity="0.4"/>
</svg>''';

  static String tabHome(Color c) =>
      '''
<svg viewBox="0 0 24 24" fill="none" stroke="${_hex(c)}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" xmlns="http://www.w3.org/2000/svg">
<path d="M12 6.5C8 3.5 3 6 3 11.5 3 16.5 7 20.5 12 20.5s9-4 9-9c0-5.5-5-8-9-5z"/><path d="M12 7c-1.4 4-1.4 9 0 13.5"/><path d="M12 6.5c.5-2 1.6-3.3 3.5-4"/></svg>''';

  static String tabPrograms(Color c) =>
      '''
<svg viewBox="0 0 24 24" fill="none" stroke="${_hex(c)}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" xmlns="http://www.w3.org/2000/svg">
<rect x="3" y="5" width="18" height="16" rx="4"/><path d="M8 3v4M16 3v4"/><path d="M12 17.5s-3.5-2-3.5-4.3a1.8 1.8 0 0 1 3.5-.6 1.8 1.8 0 0 1 3.5.6c0 2.3-3.5 4.3-3.5 4.3z"/></svg>''';

  static String tabExercises(Color c) =>
      '''
<svg viewBox="0 0 24 24" fill="none" stroke="${_hex(c)}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" xmlns="http://www.w3.org/2000/svg">
<path d="M8.5 9a3.5 3.5 0 0 1 7 0"/><path d="M12 10c-3-2-7-.5-7 4 0 3.6 3 6.5 7 6.5s7-2.9 7-6.5c0-4.5-4-6-7-4z"/><path d="M12 10.5c-1 3-1 6 0 9.5"/></svg>''';

  static String tabProgress(Color c) =>
      '''
<svg viewBox="0 0 24 24" fill="none" stroke="${_hex(c)}" stroke-width="2" stroke-linecap="round" xmlns="http://www.w3.org/2000/svg">
<path d="M3 20h18"/><path d="M5 16l4-4 3 2 5-6"/><path d="M19 2.5v4M17 4.5h4"/></svg>''';

  static String tabProfile(Color c) =>
      '''
<svg viewBox="0 0 24 24" fill="none" stroke="${_hex(c)}" stroke-width="2" stroke-linecap="round" xmlns="http://www.w3.org/2000/svg">
<circle cx="12" cy="11" r="4"/><path d="M5 21c0-3.5 3-5.5 7-5.5s7 2 7 5.5"/><path d="M12 5.5 8.8 3.8v3.4zM12 5.5l3.2-1.7v3.4z"/></svg>''';

  static String flame(Color c) =>
      '''
<svg viewBox="0 0 24 24" fill="none" stroke="${_hex(c)}" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" xmlns="http://www.w3.org/2000/svg">
<path d="M12 3c1 4 6 6 6 11a6 6 0 0 1-12 0c0-3 2-4 2-7 2 1 3 3 3 4 1-2 1-5 1-8z"/></svg>''';

  static String heart(Color c) =>
      '''
<svg viewBox="0 0 24 24" fill="${_hex(c)}" xmlns="http://www.w3.org/2000/svg">
<path d="M12 21s-7-4.5-9.5-9A5 5 0 0 1 12 6a5 5 0 0 1 9.5 6c-2.5 4.5-9.5 9-9.5 9z"/></svg>''';

  static String trophy(Color c) =>
      '''
<svg viewBox="0 0 24 24" fill="none" stroke="${_hex(c)}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" xmlns="http://www.w3.org/2000/svg">
<path d="M8 4h8v5a4 4 0 0 1-8 0z"/><path d="M8 6H5a3 3 0 0 0 3 4M16 6h3a3 3 0 0 1-3 4"/><path d="M12 13v4M8.5 20h7M10 17h4"/></svg>''';

  static String watch(Color c) =>
      '''
<svg viewBox="0 0 24 24" fill="none" stroke="${_hex(c)}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" xmlns="http://www.w3.org/2000/svg">
<rect x="7" y="5" width="10" height="14" rx="3"/><path d="M9 5V2h6v3M9 19v3h6v-3"/><path d="M12 9v3l2 1"/></svg>''';
}

/// Affiche une icône SVG Peachy.
class PeachIcon extends StatelessWidget {
  const PeachIcon(this.svg, {super.key, this.size = 24, this.semanticLabel});

  final String svg;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    svg,
    width: size,
    height: size,
    semanticsLabel: semanticLabel,
    excludeFromSemantics: semanticLabel == null,
  );
}
