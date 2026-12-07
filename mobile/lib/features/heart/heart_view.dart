/// The heart, drawn (PLAN.md §46; `heart-spec.md` §1): a geometric heart of
/// two circles and two tangent lines, in six layers that follow one light
/// value L. The view decides nothing: L comes from [LightModel].
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;

import '../../app/theme.dart';
import '../../data/light.dart' show LightModel;

/// The heart's outline in its 100 × 100 box: lobes of radius 20 at (32, 40)
/// and (68, 40), the point at (50, 88).
Path heartPath() => Path()
  ..moveTo(50, 88)
  ..lineTo(17.5, 53.77)
  ..arcToPoint(const Offset(50, 31.28), radius: const Radius.circular(20), largeArc: true)
  ..arcToPoint(const Offset(82.5, 53.77), radius: const Radius.circular(20), largeArc: true)
  ..close();

/// Every layer's value for a light [level] (spec §1.3), in box units (0–100).
/// The look runs from the floor to [LightModel.luminous]: luminous is the
/// heart's fullest look, the same at any level above it (PLAN.md §52.3).
@immutable
class HeartLayers {
  const HeartLayers._({
    required this.veilOpacity,
    required this.veilBlur,
    required this.veilDrift,
    required this.outlineOpacity,
    required this.coreOpacity,
    required this.coreRadius,
    required this.haloOpacity,
    required this.haloRadius,
    required this.innerOpacity,
  });

  factory HeartLayers.at(double level, {double boost = 0}) {
    final t = ((level - LightModel.floor) / (LightModel.luminous - LightModel.floor)).clamp(0.0, 1.0);
    return HeartLayers._(
      veilOpacity: 0.60 * math.pow(1 - t, 1.3),
      veilBlur: 6 + 8 * t,
      veilDrift: 4 * t,
      outlineOpacity: 0.42 + 0.48 * t,
      coreOpacity: 0.12 + 0.88 * math.pow(t, 0.85),
      coreRadius: 22 + 20 * t,
      haloOpacity: (0.32 * math.pow(t, 1.6) + boost).clamp(0.0, 1.0),
      haloRadius: 38 + 18 * t,
      innerOpacity: 0.10 + 0.30 * t,
    );
  }

  final double veilOpacity, veilBlur, veilDrift;
  final double outlineOpacity;
  final double coreOpacity, coreRadius;
  final double haloOpacity, haloRadius;
  final double innerOpacity;

  /// The light's centre, for the inner light and the halo.
  static const center = Offset(50, 56);
}

/// The heart's life when it shines (PLAN.md §47.5): a slow double beat
/// and a few motes of light drifting round the halo. The one exception to
/// Rubric's "nothing pulses or loops" (DESIGN.md), on the heart's screen only.
@immutable
class HeartMotion {
  const HeartMotion({this.scale = 1, this.motes = 0, this.moteTurn = 0});

  static const none = HeartMotion();

  /// A beat every [period]: 1.00 → 1.025 → 1.00 → 1.015 → 1.00 over [beat].
  static const period = Duration(seconds: 4);
  static const beat = Duration(milliseconds: 1200);

  /// One slow turn of the motes.
  static const sweep = Duration(seconds: 9);

  /// How alive the heart is at [level]: none below shining (0.7), softly
  /// from there, fully when luminous (0.9).
  static double strengthAt(double level) => ((level - 0.7) / (LightModel.luminous - 0.7)).clamp(0.0, 1.0);

  /// The motion at [elapsed] since it began, at [level].
  factory HeartMotion.at(Duration elapsed, double level) {
    final k = strengthAt(level);
    if (k == 0) return none;
    final ms = elapsed.inMilliseconds;
    final b = (ms % period.inMilliseconds) / beat.inMilliseconds; // 0–1 during the beat
    double bump(double from, double to, double peak) {
      if (b < from || b > to) return 0;
      return peak * math.sin(math.pi * (b - from) / (to - from));
    }

    final lift = bump(0, 0.45, 0.025) + bump(0.5, 1, 0.015);
    return HeartMotion(
      scale: 1 + k * lift,
      motes: k,
      moteTurn: (ms % sweep.inMilliseconds) / sweep.inMilliseconds,
    );
  }

  /// The heart's size, around the light's centre.
  final double scale;

  /// The motes' strength (0: none).
  final double motes;

  /// Where the motes are on their turn, 0–1.
  final double moteTurn;

  @override
  bool operator ==(Object other) =>
      other is HeartMotion && other.scale == scale && other.motes == motes && other.moteTurn == moteTurn;

  @override
  int get hashCode => Object.hash(scale, motes, moteTurn);
}

class HeartPainter extends CustomPainter {
  HeartPainter({required this.level, required this.colors, this.boost = 0, this.motion = HeartMotion.none});

  final double level;
  final double boost;
  final RafiqColors colors;
  final HeartMotion motion;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 100;
    final v = HeartLayers.at(level, boost: boost);
    if (motion.scale != 1) {
      final c = HeartLayers.center * s;
      canvas
        ..translate(c.dx, c.dy)
        ..scale(motion.scale)
        ..translate(-c.dx, -c.dy);
    }
    final lamp = colors.nur;
    final scale = Matrix4.diagonal3Values(s, s, 1).storage;
    final heart = heartPath().transform(scale);
    final center = HeartLayers.center * s;

    Shader glow(double radius, double opacity, double mid, double midShare) => RadialGradient(
          colors: [
            lamp.withValues(alpha: opacity),
            lamp.withValues(alpha: opacity * midShare),
            lamp.withValues(alpha: 0),
          ],
          stops: [0, mid, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius * s));

    // 1. The halo, beyond the box.
    if (v.haloOpacity > 0) {
      canvas.drawCircle(center, v.haloRadius * s, Paint()..shader = glow(v.haloRadius, v.haloOpacity, 0.55, 0.4));
    }
    // 1b. The motes: soft points of light on a slow turn round the halo, as
    // bright as the light is.
    if (motion.motes > 0) {
      for (var i = 0; i < 3; i++) {
        final angle = 2 * math.pi * (motion.moteTurn + i / 3) - math.pi / 2;
        final r = v.haloRadius * (0.78 + 0.06 * math.sin(2 * math.pi * motion.moteTurn + i));
        final at = (HeartLayers.center + Offset(math.cos(angle), math.sin(angle)) * r) * s;
        final alpha = (0.55 * motion.motes * v.coreOpacity).clamp(0.0, 1.0);
        canvas.drawCircle(
          at,
          2.4 * s,
          Paint()
            ..shader = RadialGradient(colors: [lamp.withValues(alpha: alpha), lamp.withValues(alpha: 0)])
                .createShader(Rect.fromCircle(center: at, radius: 2.4 * s)),
        );
      }
    }
    // 2. The body.
    canvas.drawPath(heart, Paint()..color = colors.surfaceRaised);
    // 3. The inner light.
    canvas.drawPath(heart, Paint()..shader = glow(v.coreRadius, v.coreOpacity, 0.45, 0.55));
    // 4. The veil: a cloud inside the heart that thins and parts.
    if (v.veilOpacity > 0.001) {
      canvas.save();
      canvas.clipPath(heart);
      canvas.saveLayer(Offset.zero & size, Paint()..color = Color.fromRGBO(0, 0, 0, v.veilOpacity));
      final cloud = Paint()
        ..color = colors.inkRecited
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, v.veilBlur * s);
      final d = v.veilDrift;
      for (final (x, y, rx, ry) in [
        (36 - d, 46 - d, 22.0, 14.0),
        (64 + d, 58 - d / 2, 20.0, 13.0),
        (50.0, 72 + d, 16.0, 10.0)
      ]) {
        canvas.drawOval(Rect.fromCenter(center: Offset(x, y) * s, width: 2 * rx * s, height: 2 * ry * s), cloud);
      }
      canvas.restore();
      canvas.restore();
    }
    // 5. The inner contour: the heart at half size around (50, 58).
    final inner = heartPath().transform((Matrix4.identity()
          ..scaleByDouble(s, s, 1, 1)
          ..translateByDouble(50, 58, 0, 1)
          ..scaleByDouble(0.5, 0.5, 1, 1)
          ..translateByDouble(-50, -58, 0, 1))
        .storage);
    canvas.drawPath(
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..strokeJoin = StrokeJoin.round
        ..color = lamp.withValues(alpha: v.innerOpacity),
    );
    // 6. The outline: the form readable at every light.
    canvas.drawPath(
      heart,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round
        ..color = colors.ink.withValues(alpha: v.outlineOpacity),
    );
  }

  @override
  bool shouldRepaint(HeartPainter old) =>
      old.level != level || old.boost != boost || old.colors != colors || old.motion != motion;
}

/// The kill switch of the heart's motion: `--dart-define=HEART_MOTION=false`.
const heartMotionBuilt = bool.fromEnvironment('HEART_MOTION', defaultValue: true);

/// The heart at [level], [size] square. A rise brightens once (600 ms, the
/// halo swelling and settling); a fall settles back (320 ms). With [alive]
/// (the heart's screen only) and a light that shines, it beats slowly and
/// motes of light turn round it ([HeartMotion]); it stops off screen (the
/// route's TickerMode), in the background (no frames) and with reduced
/// motion (then a still, fuller halo). With reduced motion, the new heart
/// fades in over the old.
class HeartView extends StatefulWidget {
  const HeartView({super.key, required this.level, required this.size, this.alive = false});

  final double level;
  final double size;
  final bool alive;

  /// Tests and goldens draw the motion still, at this moment of it, and run
  /// no ticker (so the frames settle). Null in the app.
  @visibleForTesting
  static Duration? frozenAt;

  /// The fuller halo of a shining heart under reduced motion.
  static const stillGlow = 0.06;

  static const brighten = Duration(milliseconds: 600);
  static const settle = Duration(milliseconds: 320);

  /// The halo's swell at the top of a brighten.
  static const boostPeak = 0.12;

  @override
  State<HeartView> createState() => _HeartViewState();
}

class _HeartViewState extends State<HeartView> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  late double _from = widget.level;
  bool _rising = false;

  /// The motion's clock: runs only while the heart is alive and shines.
  Ticker? _life;
  Duration _elapsed = Duration.zero;

  bool _moves(BuildContext context) =>
      heartMotionBuilt && widget.alive && HeartMotion.strengthAt(widget.level) > 0 && !RubricMotion.reduced(context);

  void _syncLife() {
    final run = _moves(context) && HeartView.frozenAt == null;
    if (run && _life == null) {
      _life = createTicker((e) => setState(() => _elapsed = e))..start();
    } else if (!run && _life != null) {
      _life!.dispose();
      _life = null;
      _elapsed = Duration.zero;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncLife();
  }

  HeartMotion _motion(double level) {
    if (!_moves(context)) return HeartMotion.none;
    return HeartMotion.at(HeartView.frozenAt ?? _elapsed, level);
  }

  double get _shown => _from + (widget.level - _from) * RubricMotion.standard.transform(_c.isAnimating ? _c.value : 1);

  @override
  void didUpdateWidget(HeartView old) {
    super.didUpdateWidget(old);
    _syncLife();
    if (old.level == widget.level) return;
    if (RubricMotion.reduced(context)) {
      _from = widget.level;
      return;
    }
    _from = _c.isAnimating ? _from + (old.level - _from) * RubricMotion.standard.transform(_c.value) : old.level;
    _rising = widget.level > old.level;
    _c
      ..duration = _rising ? HeartView.brighten : HeartView.settle
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _life?.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (RubricMotion.reduced(context)) {
      return AnimatedSwitcher(
        duration: HeartView.settle,
        child: CustomPaint(
          key: ValueKey(widget.level),
          size: Size.square(widget.size),
          painter: HeartPainter(
            level: widget.level,
            colors: colors,
            // Still, but fuller when it shines (PLAN.md §47.5).
            boost: heartMotionBuilt && widget.alive ? HeartView.stillGlow * HeartMotion.strengthAt(widget.level) : 0,
          ),
        ),
      );
    }
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => CustomPaint(
        size: Size.square(widget.size),
        painter: HeartPainter(
          level: _shown,
          colors: colors,
          boost: _rising && _c.isAnimating ? HeartView.boostPeak * math.sin(math.pi * _c.value) : 0,
          motion: _motion(_shown),
        ),
      ),
    );
  }
}
