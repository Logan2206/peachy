import 'package:material_ui/material_ui.dart';

import '../theme/peach_theme.dart';
import 'animations.dart';

/// Fond dégradé pêche → rose de toutes les pages.
class PeachBackground extends StatelessWidget {
  const PeachBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(gradient: Peach.background),
    child: child,
  );
}

/// Page simple avec bouton retour et titre.
class PeachPage extends StatelessWidget {
  const PeachPage({super.key, required this.title, required this.children, this.bottom, this.actions});

  final String title;
  final List<Widget> children;
  final Widget? bottom;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => PeachBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: Peach.ink,
        title: Text(title, style: PeachText.display(size: 20)),
        actions: actions,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          for (var i = 0; i < children.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == children.length - 1 ? 0 : 16),
              child: children[i],
            ),
        ],
      ),
      bottomNavigationBar: bottom,
    ),
  );
}

class PeachCard extends StatelessWidget {
  const PeachCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = Colors.white,
    this.radius = 22,
    this.onTap,
    this.gradient,
    this.shadow = false,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final double radius;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Material(
      color: gradient == null ? color : Colors.transparent,
      borderRadius: r,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          color: gradient == null ? color : null,
          gradient: gradient,
          borderRadius: r,
          boxShadow: shadow
              ? const [BoxShadow(color: Color(0x40FF8FAB), blurRadius: 28, offset: Offset(0, 10))]
              : const [BoxShadow(color: Color(0xFFF7DCCB), offset: Offset(0, 1))],
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Gros bouton pilule (CTA principal), avec reflet animé en option.
class PeachButton extends StatelessWidget {
  const PeachButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = Peach.accent,
    this.textColor = Peach.ink,
    this.shine = false,
    this.height = 54,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  final Color textColor;
  final bool shine;
  final double height;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(999));
    final button = SizedBox(
      height: height,
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: textColor,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontFamily: 'NunitoSans', fontWeight: FontWeight.w800, fontSize: 16),
          elevation: color == Peach.accent ? 4 : 0,
          shadowColor: const Color(0x55FF6F91),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
    return shine ? Shine(borderRadius: radius, child: button) : button;
  }
}

/// Pastille sélectionnable (filtres, objectifs, ressenti).
class PeachChip extends StatelessWidget {
  const PeachChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.selectedColor = Peach.ink,
    this.selectedText = Colors.white,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color selectedColor;
  final Color selectedText;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected ? selectedColor : Colors.white,
      shape: StadiumBorder(side: BorderSide(color: selected ? selectedColor : Peach.line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: selected ? selectedText : Peach.ink),
            ),
          ),
        ),
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
      ),
      ?trailing,
    ],
  );
}

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.sub});
  final String label;
  final String value;
  final String? sub;

  @override
  Widget build(BuildContext context) => PeachCard(
    radius: 20,
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: PeachText.label()),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: PeachText.display(size: 24)),
        ),
        if (sub != null) ...[
          const SizedBox(height: 2),
          Text(sub!, style: PeachText.label(size: 12, color: Peach.brick)),
        ],
      ],
    ),
  );
}

/// Graphique en barres animé (charges par séance).
class PeachBarChart extends StatelessWidget {
  const PeachBarChart({super.key, required this.values, this.height = 120, this.labels});

  final List<double> values;
  final List<String>? labels;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox.shrink();
    final max = values.reduce((a, b) => a > b ? a : b);
    return SizedBox(
      height: height + 64,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      _fmt(values[i]),
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Peach.muted),
                    ),
                    const SizedBox(height: 4),
                    GrowBar(
                      delay: Duration(milliseconds: 60 * i),
                      child: Container(
                        height: (max == 0 ? 0 : values[i] / max) * height + 8,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: i == values.length - 1 ? null : const Color(0xFFFFD3C0),
                          gradient: i == values.length - 1 ? Peach.barGradient : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      labels?[i] ?? (i == values.length - 1 ? 'Dern.' : 'S${i + 1}'),
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Peach.muted),
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  static String _fmt(double v) =>
      (v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1)).replaceAll('.', ',');
}

/// Emplacement de média (vidéo ou image) en attente de la base de connaissance.
class MediaPlaceholder extends StatelessWidget {
  const MediaPlaceholder({super.key, required this.label, this.height = 190, this.color = Peach.peachPale});
  final String label;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(22)),
    alignment: Alignment.center,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: const Icon(Icons.play_arrow_rounded, color: Peach.accent, size: 34),
        ),
        const SizedBox(height: 10),
        Text(label, style: PeachText.label(color: Peach.brick)),
      ],
    ),
  );
}

class EmptyHint extends StatelessWidget {
  const EmptyHint(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => PeachCard(
    child: Text(
      text,
      style: const TextStyle(color: Peach.muted, fontWeight: FontWeight.w600, height: 1.4),
    ),
  );
}
