import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/peach_theme.dart';
import 'peach_icons.dart';

bool _reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// La pêche qui se dandine (logo, cartes).
class Jiggle extends StatefulWidget {
  const Jiggle({super.key, required this.child, this.period = const Duration(milliseconds: 2600)});

  final Widget child;
  final Duration period;

  @override
  State<Jiggle> createState() => _JiggleState();
}

class _JiggleState extends State<Jiggle> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.period)..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion(context)) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = _c.value;
        // Oscillation amortie sur les 75 premiers % du cycle.
        final damp = t < 0.75 ? (1 - t / 0.75) : 0.0;
        final angle = math.sin(t * math.pi * 8) * 0.12 * damp;
        final sx = 1 + math.sin(t * math.pi * 8) * 0.06 * damp;
        return Transform(
          alignment: const Alignment(0, 0.7),
          transform: Matrix4.identity()
            ..rotateZ(angle)
            ..scaleByDouble(sx, 2 - sx, 1, 1),
          child: child,
        );
      },
    );
  }
}

/// Petit battement de cœur.
class HeartBeat extends StatefulWidget {
  const HeartBeat({super.key, required this.child});
  final Widget child;

  @override
  State<HeartBeat> createState() => _HeartBeatState();
}

class _HeartBeatState extends State<HeartBeat> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion(context)) return widget.child;
    return ScaleTransition(
      scale: TweenSequence<double>([
        TweenSequenceItem(tween: Tween(begin: 1, end: 1.22), weight: 25),
        TweenSequenceItem(tween: Tween(begin: 1.22, end: 1), weight: 25),
        TweenSequenceItem(tween: Tween(begin: 1, end: 1.12), weight: 15),
        TweenSequenceItem(tween: Tween(begin: 1.12, end: 1), weight: 35),
      ]).animate(_c),
      child: widget.child,
    );
  }
}

/// « Pop » quand un élément apparaît (coche de série validée).
class PopIn extends StatelessWidget {
  const PopIn({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.5, end: 1),
    duration: const Duration(milliseconds: 400),
    curve: Curves.elasticOut,
    builder: (context, v, child) => Transform.scale(scale: v, child: child),
    child: child,
  );
}

/// Fondu + glissement à l'arrivée d'un écran ou d'une carte.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.child, this.delay = Duration.zero});
  final Widget child;
  final Duration delay;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 450) + delay,
    curve: Interval(delay.inMilliseconds / (450 + delay.inMilliseconds), 1, curve: Curves.easeOut),
    builder: (context, v, child) => Opacity(
      opacity: v,
      child: Transform.translate(offset: Offset(0, 12 * (1 - v)), child: child),
    ),
    child: child,
  );
}

/// Barre qui pousse depuis le bas (graphiques).
class GrowBar extends StatelessWidget {
  const GrowBar({super.key, required this.child, this.delay = Duration.zero});
  final Widget child;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final total = const Duration(milliseconds: 800) + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(delay.inMilliseconds / total.inMilliseconds, 1, curve: const Cubic(0.2, 0.8, 0.2, 1)),
      builder: (context, v, child) =>
          Transform(alignment: Alignment.bottomCenter, transform: Matrix4.diagonal3Values(1, v, 1), child: child),
      child: child,
    );
  }
}

/// Reflet qui passe sur un bouton.
class Shine extends StatefulWidget {
  const Shine({super.key, required this.child, required this.borderRadius});
  final Widget child;
  final BorderRadius borderRadius;

  @override
  State<Shine> createState() => _ShineState();
}

class _ShineState extends State<Shine> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion(context)) return widget.child;
    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: Stack(
        children: [
          widget.child,
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  final t = (_c.value / 0.6).clamp(0.0, 1.0);
                  return FractionalTranslation(
                    translation: Offset(-1 + 2.2 * t, 0),
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment(-1, -0.3),
                          end: Alignment(1, 0.3),
                          colors: [Color(0x00FFFFFF), Color(0x99FFFFFF), Color(0x00FFFFFF)],
                          stops: [0.3, 0.5, 0.7],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cœurs qui flottent vers le haut (carte « Booty du jour »).
class FloatingHearts extends StatefulWidget {
  const FloatingHearts({super.key, this.count = 5});
  final int count;

  @override
  State<FloatingHearts> createState() => _FloatingHeartsState();
}

class _FloatingHeartsState extends State<FloatingHearts> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 5500))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) {
          return AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Stack(
              children: List.generate(widget.count, (i) {
                final t = (_c.value + i / widget.count) % 1.0;
                final x = box.maxWidth * (0.58 + 0.08 * i);
                final y = box.maxHeight - 10 - 160 * t;
                final opacity = t < 0.15 ? t / 0.15 * 0.95 : (1 - t) * 0.95;
                return Positioned(
                  left: x.clamp(0, box.maxWidth - 14),
                  top: y,
                  child: Opacity(
                    opacity: opacity.clamp(0, 1),
                    child: Transform.rotate(
                      angle: t * 0.45,
                      child: PeachIcon(PeachSvg.heart(i.isEven ? Colors.white : Peach.pink), size: 10.0 + (i % 3) * 3),
                    ),
                  ),
                );
              }),
            ),
          );
        },
      ),
    );
  }
}

/// Pluie de pêches et de cœurs (bilan de séance, records).
class PeachRain extends StatefulWidget {
  const PeachRain({super.key, this.count = 18, this.loop = true});
  final int count;
  final bool loop;

  @override
  State<PeachRain> createState() => _PeachRainState();
}

class _PeachRainState extends State<PeachRain> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));
  final _rand = math.Random(7);
  late final List<({double x, double delay, double size, bool heart, double spin})> _drops = List.generate(
    widget.count,
    (i) => (
      x: _rand.nextDouble(),
      delay: _rand.nextDouble(),
      size: 18 + _rand.nextDouble() * 16,
      heart: i % 3 == 0,
      spin: (_rand.nextBool() ? 1 : -1) * (4 + _rand.nextDouble() * 4),
    ),
  );

  @override
  void initState() {
    super.initState();
    widget.loop ? _c.repeat() : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) {
          return AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                for (final d in _drops)
                  Builder(
                    builder: (context) {
                      final t = widget.loop
                          ? (_c.value + d.delay) % 1.0
                          : (_c.value * 1.4 - d.delay * 0.4).clamp(0.0, 1.0);
                      if (t <= 0 || t >= 1) return const SizedBox.shrink();
                      return Positioned(
                        left: d.x * (box.maxWidth - d.size),
                        top: -80 + (box.maxHeight + 100) * t,
                        child: Opacity(
                          opacity: t < 0.1 ? t * 10 : 1,
                          child: Transform.rotate(
                            angle: t * d.spin,
                            child: PeachIcon(d.heart ? PeachSvg.heart(Peach.pink) : PeachSvg.peach(), size: d.size),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
