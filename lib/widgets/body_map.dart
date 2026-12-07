import 'package:material_ui/material_ui.dart';

import '../data/muscles.dart';
import '../theme/peach_theme.dart';

/// Le pantin : silhouette de face ou de dos, chaque muscle coloré à part.
/// Touche un muscle pour [onTap].
class BodyMap extends StatelessWidget {
  const BodyMap({super.key, required this.view, required this.colorOf, this.selected, this.onTap, this.height = 380});

  final BodyView view;
  final Color Function(Muscle) colorOf;
  final Muscle? selected;
  final ValueChanged<Muscle>? onTap;
  final double height;

  /// Le muscle sous un point de la zone dessinée, s'il y en a un.
  static Muscle? hit(BodyView view, Size size, Offset local) {
    final (scale, dx) = _fit(size);
    final p = Offset((local.dx - dx) / scale, local.dy / scale);
    for (final (m, path) in BodyShapes.regions(view).reversed) {
      if (path.contains(p)) return m;
    }
    return null;
  }

  static (double, double) _fit(Size size) {
    final scale = (size.width / BodyShapes.width).clamp(0.0, size.height / BodyShapes.height);
    return (scale, (size.width - BodyShapes.width * scale) / 2);
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: LayoutBuilder(
      builder: (context, c) {
        final size = Size(c.maxWidth, height);
        final names = BodyShapes.regions(view).map((r) => r.$1.label).toSet().join(', ');
        return Semantics(
          label: 'Silhouette ${view == BodyView.face ? 'de face' : 'de dos'} : $names',
          child: GestureDetector(
            onTapUp: onTap == null
                ? null
                : (d) {
                    final m = hit(view, size, d.localPosition);
                    if (m != null) onTap!(m);
                  },
            child: CustomPaint(size: size, painter: _BodyPainter(view, colorOf, selected)),
          ),
        );
      },
    ),
  );
}

class _BodyPainter extends CustomPainter {
  _BodyPainter(this.view, this.colorOf, this.selected);
  final BodyView view;
  final Color Function(Muscle) colorOf;
  final Muscle? selected;

  @override
  void paint(Canvas canvas, Size size) {
    final (scale, dx) = BodyMap._fit(size);
    canvas
      ..save()
      ..translate(dx, 0)
      ..scale(scale);
    final skin = Paint()
      ..color = Peach.sand
      ..style = PaintingStyle.fill;
    final soft = Paint()
      ..color = Peach.sand
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeJoin = StrokeJoin.round;
    for (final part in BodyShapes.silhouette()) {
      canvas
        ..drawPath(part, skin)
        ..drawPath(part, soft);
    }
    final line = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round;
    for (final (m, path) in BodyShapes.regions(view)) {
      final fill = Paint()..color = colorOf(m);
      canvas
        ..drawPath(path, fill)
        ..drawPath(path, line);
    }
    final sel = selected;
    if (sel != null) {
      final ring = Paint()
        ..color = Peach.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round;
      for (final (m, path) in BodyShapes.regions(view)) {
        if (m == sel) canvas.drawPath(path, ring);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BodyPainter old) => true;
}

/// Les formes du pantin, dessinées sur une grille de 200 × 440 puis mises à
/// l'échelle. Chaque forme est dessinée à gauche puis recopiée en miroir.
class BodyShapes {
  static const width = 200.0;
  static const height = 440.0;

  static Path _poly(List<(double, double)> pts) => Path()..addPolygon([for (final (x, y) in pts) Offset(x, y)], true);

  static Path _oval(double cx, double cy, double rx, double ry) =>
      Path()..addOval(Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2));

  static Path _rrect(double l, double t, double r, double b, [double radius = 5]) =>
      Path()..addRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(radius)));

  static final _flip = Matrix4.identity()
    ..translateByDouble(width, 0, 0, 1)
    ..scaleByDouble(-1, 1, 1, 1);

  /// La forme et son miroir, en un seul tracé.
  static Path _both(Path left) => Path()
    ..addPath(left, Offset.zero)
    ..addPath(left.transform(_flip.storage), Offset.zero);

  static List<Path>? _silhouette;
  static final Map<BodyView, List<(Muscle, Path)>> _regions = {};

  static List<Path> silhouette() => _silhouette ??= [
    _oval(100, 34, 19, 23),
    _rrect(90, 52, 110, 72, 4),
    _both(_poly([(100, 68), (66, 72), (60, 100), (70, 150), (72, 196), (62, 226), (100, 228)])),
    _both(_oval(60, 88, 16, 16)),
    _both(_poly([(46, 84), (62, 92), (55, 170), (38, 166)])),
    _both(_poly([(38, 166), (55, 170), (45, 250), (31, 246)])),
    _both(_oval(37, 262, 8, 13)),
    _both(_poly([(62, 216), (99, 224), (95, 332), (70, 332)])),
    _both(_poly([(70, 330), (95, 330), (91, 410), (76, 410)])),
    _both(_oval(84, 420, 11, 8)),
  ];

  static List<(Muscle, Path)> regions(BodyView view) => _regions[view] ??= switch (view) {
    BodyView.face => [
      (Muscle.epaules, _both(_oval(60, 88, 13, 14))),
      (Muscle.pectoraux, _both(_poly([(73, 80), (98, 82), (98, 116), (81, 121), (68, 106)]))),
      (Muscle.biceps, _both(_poly([(48, 102), (60, 106), (56, 150), (44, 147)]))),
      (Muscle.avantBras, _both(_poly([(40, 174), (53, 177), (46, 234), (34, 231)]))),
      (Muscle.obliques, _both(_poly([(72, 127), (84, 125), (84, 196), (76, 204), (73, 170)]))),
      (
        Muscle.abdominaux,
        _both(
          Path()
            ..addPath(_rrect(87, 124, 98, 146), Offset.zero)
            ..addPath(_rrect(87, 149, 98, 171), Offset.zero)
            ..addPath(_rrect(87, 174, 98, 200), Offset.zero),
        ),
      ),
      (Muscle.flechisseurs, _both(_poly([(78, 208), (90, 212), (96, 228), (85, 228)]))),
      (Muscle.quadriceps, _both(_poly([(66, 234), (85, 234), (88, 300), (84, 322), (74, 322), (68, 292)]))),
      (Muscle.adducteurs, _both(_poly([(89, 234), (98, 234), (97, 276), (91, 292), (88, 268)]))),
      (Muscle.mollets, _both(_poly([(74, 344), (82, 342), (82, 396), (77, 398)]))),
    ],
    BodyView.dos => [
      (Muscle.trapezes, _both(_poly([(100, 58), (100, 128), (86, 108), (70, 80), (92, 66)]))),
      (Muscle.epaules, _both(_oval(60, 88, 13, 14))),
      (Muscle.triceps, _both(_poly([(46, 98), (60, 102), (56, 150), (42, 146)]))),
      (Muscle.avantBras, _both(_poly([(40, 174), (53, 177), (46, 234), (34, 231)]))),
      (Muscle.dorsaux, _both(_poly([(72, 98), (86, 110), (98, 132), (98, 160), (80, 178), (72, 150), (68, 116)]))),
      (Muscle.lombaires, _both(_rrect(87, 164, 98, 204))),
      (Muscle.moyenFessier, _both(_poly([(66, 208), (87, 205), (92, 222), (72, 232), (64, 222)]))),
      (Muscle.grandFessier, _both(_oval(84, 243, 15, 19))),
      (Muscle.ischios, _both(_poly([(68, 266), (97, 266), (94, 318), (76, 322), (68, 296)]))),
      (Muscle.mollets, _both(_oval(82, 362, 9, 24))),
    ],
  };
}

/// Couleurs de la récupération : vert = prêt, pêche = récupère, rose = travaillé.
class Recovery {
  static Color color(double fatigue) {
    if (fatigue < 0.05) return Peach.leaf;
    if (fatigue < 0.5) return Color.lerp(Peach.butter, Peach.apricot, fatigue / 0.5)!;
    return Color.lerp(Peach.apricot, Peach.rose, (fatigue - 0.5) / 0.5)!;
  }

  static String label(double fatigue) => fatigue < 0.05
      ? 'Prêt'
      : fatigue < 0.35
      ? 'Presque prêt'
      : fatigue < 0.7
      ? 'En récupération'
      : 'Travaillé';

  /// Part récupérée, en %.
  static int percent(double fatigue) => ((1 - fatigue) * 100).round();
}
