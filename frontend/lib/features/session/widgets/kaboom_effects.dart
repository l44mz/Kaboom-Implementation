import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/robot_face.dart';

/// The 3-second warning before the KABOOM: the screen edges pulse red and a big
/// 3, 2, 1 counts down. Back to Focused in time and the backend cancels it.
///
/// A new warning needs a new key (the session screen uses the time it started),
/// so the count starts again from 3.
class KaboomCountdown extends StatefulWidget {
  const KaboomCountdown({super.key});

  static const seconds = 3;

  @override
  State<KaboomCountdown> createState() => _KaboomCountdownState();
}

class _KaboomCountdownState extends State<KaboomCountdown>
    with SingleTickerProviderStateMixin {
  // An AnimationController counts from 0 to 1 over its duration and redraws on
  // every frame, like a stopwatch the widget can read.
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: KaboomCountdown.seconds),
  )..forward();

  int _shown = KaboomCountdown.seconds;

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
    _clock.addListener(() {
      final number = _numberAt(_clock.value);
      if (number != _shown) {
        _shown = number;
        HapticFeedback.heavyImpact(); // a buzz on every number
      }
    });
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  /// 3, 2, 1. Stays on 1 until the backend says KABOOM or saved.
  static int _numberAt(double t) =>
      (KaboomCountdown.seconds - (t * KaboomCountdown.seconds).floor()).clamp(
        1,
        KaboomCountdown.seconds,
      );

  @override
  Widget build(BuildContext context) {
    // IgnorePointer: the buttons under the warning still work (End, Pause).
    // Material gives the text its style; the warning sits above the Scaffold.
    return IgnorePointer(
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: _clock,
          builder: (context, _) {
            final t = _clock.value * KaboomCountdown.seconds;
            final beat =
                1 - (t - t.floor()); // 1 at each new number, then fades
            final number = _numberAt(_clock.value);
            return Stack(
              fit: StackFit.expand,
              children: [
                // Red glow from the screen edges, strongest on each beat.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      radius: 1.1,
                      colors: [
                        Colors.transparent,
                        AppColors.away.withValues(alpha: 0.25 + 0.45 * beat),
                      ],
                      stops: const [0.55, 1],
                    ),
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.scale(
                        scale: 1 + 0.5 * beat * beat,
                        child: Container(
                          width: 150,
                          height: 150,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withValues(alpha: 0.55),
                            border: Border.all(color: AppColors.away, width: 5),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.away.withValues(
                                  alpha: 0.4 + 0.5 * beat,
                                ),
                                blurRadius: 30 + 30 * beat,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: Text(
                            '$number',
                            style: const TextStyle(
                              fontSize: 88,
                              height: 1,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // The call to act, at the top, so it doesn't cover the timer.
                SafeArea(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(56, 8, 56, 0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.away,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          'Focus now to save Sparky!'.tr,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Sparky explodes: a white flash, the screen shakes, shock waves and debris fly
/// out, a comic burst with "KABOOM!" slams in, then the news that the session is
/// over. Runs for [duration], then calls [onDone] (the session screen then opens
/// the summary).
class KaboomExplosion extends StatefulWidget {
  const KaboomExplosion({
    super.key,
    required this.onDone,
    this.duration = const Duration(milliseconds: 5500),
  });

  final VoidCallback onDone;
  final Duration duration;

  @override
  State<KaboomExplosion> createState() => _KaboomExplosionState();
}

class _KaboomExplosionState extends State<KaboomExplosion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  // The moments (0 to 1 of the whole animation) of each boom, for the buzz.
  static const _booms = [0.0, 0.12, 0.28];
  int _nextBoom = 0;

  @override
  void initState() {
    super.initState();
    _clock
      ..addListener(_buzz)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onDone();
      })
      ..forward();
  }

  void _buzz() {
    while (_nextBoom < _booms.length && _clock.value >= _booms[_nextBoom]) {
      _nextBoom++;
      HapticFeedback.heavyImpact();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  /// 0 before [start], 1 after [end], and in between in a straight line.
  static double _part(double t, double start, double end) =>
      ((t - start) / (end - start)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    // Material gives the text its default style; the overlay sits above the Scaffold.
    return Material(
      type: MaterialType.transparency,
      child: AnimatedBuilder(
        animation: _clock,
        builder: (context, _) {
          final t = _clock.value;

          // Shaking: hard at first, calm after about 2.5 seconds.
          final shake = 22 * (1 - _part(t, 0, 0.45));
          final shakeOffset = Offset(
            math.sin(t * 190) * shake,
            math.cos(t * 150) * shake * 0.7,
          );

          // Two white flashes: the big boom, then a smaller one.
          final flash = math.max(
            1 - _part(t, 0, 0.08),
            0.55 * (1 - _part(t, 0.12, 0.2)) * (t >= 0.12 ? 1 : 0),
          );

          final burstIn = Curves.elasticOut.transform(_part(t, 0.06, 0.3));
          final textIn = Curves.elasticOut.transform(_part(t, 0.1, 0.35));
          final newsIn = Curves.easeOut.transform(_part(t, 0.45, 0.6));

          return Stack(
            fit: StackFit.expand,
            children: [
              // The screen goes dark red, like smoke after the blast.
              Opacity(
                opacity: _part(t, 0, 0.06),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      radius: 1.2,
                      colors: [Color(0xFF7A1406), Color(0xFF1A0503)],
                    ),
                  ),
                ),
              ),
              // Shock waves and flying debris.
              CustomPaint(painter: _BlastPainter(t)),
              Transform.translate(
                offset: shakeOffset,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.scale(
                        scale: 0.6 + 0.4 * burstIn,
                        child: const RobotFace(
                          expression: RobotExpression.kaboom,
                          width: 220,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: 340,
                        height: 170,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // The comic burst behind the word, turning slowly.
                            Transform.rotate(
                              angle: t * 0.6,
                              child: Transform.scale(
                                scale: burstIn,
                                child: const CustomPaint(
                                  size: Size(330, 170),
                                  painter: _BurstPainter(),
                                ),
                              ),
                            ),
                            Transform.rotate(
                              angle: -0.08,
                              child: Transform.scale(
                                scale: textIn,
                                child: const _KaboomWord(),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Opacity(
                        opacity: newsIn,
                        child: Transform.translate(
                          offset: Offset(0, 20 * (1 - newsIn)),
                          child: Column(
                            children: [
                              Text(
                                'Sparky exploded! The session is over.'.tr,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'The coins you earned so far still count.'.tr,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: Color(0xFFFFD7C2),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // The flash covers everything.
              IgnorePointer(
                child: Opacity(
                  opacity: flash.clamp(0.0, 1.0),
                  child: const ColoredBox(color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// "KABOOM!" in thick yellow letters with a dark red outline.
class _KaboomWord extends StatelessWidget {
  const _KaboomWord();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 62,
      height: 1,
      fontWeight: FontWeight.w900,
      letterSpacing: 2,
    );
    final word = 'KABOOM!'.tr;
    // Two copies on top of each other: the outline, then the yellow fill.
    return Stack(
      children: [
        Text(
          word,
          style: style.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 10
              ..color = const Color(0xFF5A0A00),
          ),
        ),
        Text(
          word,
          style: style.copyWith(
            color: const Color(0xFFFFE14D),
            shadows: const [Shadow(color: Color(0xFFFF6A00), blurRadius: 18)],
          ),
        ),
      ],
    );
  }
}

/// A spiky comic "boom" shape: orange with a yellow middle.
class _BurstPainter extends CustomPainter {
  const _BurstPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    Path star(double outer, double inner) {
      const spikes = 14;
      final path = Path();
      for (var i = 0; i < spikes * 2; i++) {
        final r = i.isEven ? outer : inner;
        final a = i * math.pi / spikes;
        // Wider than tall, like a comic panel.
        final p =
            center + Offset(math.cos(a) * r * 1.0, math.sin(a) * r * 0.55);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      return path..close();
    }

    final r = size.width / 2;
    canvas
      ..drawPath(star(r, r * 0.68), Paint()..color = const Color(0xFFE53A0F))
      ..drawPath(
        star(r * 0.8, r * 0.55),
        Paint()..color = const Color(0xFFFF8A00),
      )
      ..drawPath(
        star(r, r * 0.68),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0xFF5A0A00),
      );
  }

  @override
  bool shouldRepaint(_BurstPainter old) => false;
}

/// Shock-wave rings and debris flying out from the middle of the screen.
class _BlastPainter extends CustomPainter {
  _BlastPainter(this.t);

  /// How far the animation is, 0 to 1.
  final double t;

  // The same debris every time: a fixed seed for the random numbers.
  static final List<(double, double, double, Color)> _debris = () {
    final random = math.Random(7);
    const colors = [
      Color(0xFFFFE14D),
      Color(0xFFFF8A00),
      Color(0xFFE53A0F),
      Color(0xFF8A8FB8),
      Color(0xFFFFFFFF),
    ];
    return [
      for (var i = 0; i < 48; i++)
        (
          random.nextDouble() * 2 * math.pi, // direction
          0.35 + random.nextDouble() * 0.75, // speed
          3 + random.nextDouble() * 7, // size
          colors[random.nextInt(colors.length)],
        ),
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final reach = size.longestSide;

    // Three rings, one after the other.
    const rings = [
      (0.0, Color(0xFFFFE14D)),
      (0.08, Color(0xFFFF8A00)),
      (0.16, Color(0xFFE53A0F)),
    ];
    for (final (start, color) in rings) {
      final p = ((t - start) / 0.4).clamp(0.0, 1.0);
      if (p <= 0 || p >= 1) continue;
      final eased = Curves.easeOut.transform(p);
      canvas.drawCircle(
        center,
        reach * 0.7 * eased,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 26 * (1 - p) + 2
          ..color = color.withValues(alpha: 1 - p),
      );
    }

    // Debris: flies out fast, falls a little, and fades.
    final p = (t / 0.75).clamp(0.0, 1.0);
    if (p >= 1) return;
    final travel = Curves.easeOut.transform(p);
    for (final (angle, speed, side, color) in _debris) {
      final distance = reach * 0.6 * speed * travel;
      final position =
          center +
          Offset(
            math.cos(angle) * distance,
            math.sin(angle) * distance + 160 * p * p,
          );
      canvas
        ..save()
        ..translate(position.dx, position.dy)
        ..rotate(angle + p * 8)
        ..drawRect(
          Rect.fromCenter(center: Offset.zero, width: side, height: side * 0.6),
          Paint()..color = color.withValues(alpha: 1 - p),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_BlastPainter old) => old.t != t;
}

/// Shakes its child a little, without stopping: Sparky trembles during the warning.
class Tremble extends StatefulWidget {
  const Tremble({super.key, required this.child});

  final Widget child;

  @override
  State<Tremble> createState() => _TrembleState();
}

class _TrembleState extends State<Tremble> with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  )..repeat();

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _clock,
      builder: (context, child) => Transform.translate(
        offset: Offset(math.sin(_clock.value * math.pi * 6) * 5, 0),
        child: Transform.rotate(
          angle: math.sin(_clock.value * math.pi * 4) * 0.04,
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}
