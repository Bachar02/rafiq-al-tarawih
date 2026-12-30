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

/// The heart's life on its own screen (PLAN.md §47.5, §53.9): never still.
/// At every light the inner light breathes, the halo swells and settles, an
/// ember flickers at the centre and the veil drifts; specks of light rise
/// from Clearing on; from Shining the heart beats, its edge lights with each
/// beat, faint rays turn behind it and a shine sweeps across it now and
/// then. Each grows in with the light ([HeartLife]). The one exception to
/// Rubric's "nothing pulses or loops" (DESIGN.md), on the heart's screen only.
@immutable
class HeartMotion {
  const HeartMotion({
    this.scale = 1,
    this.live = false,
    this.breath = 0,
    this.halo = 1,
    this.ember = 0.8,
    this.drift = Offset.zero,
    this.drift2 = Offset.zero,
    this.glint,
    this.rim = 0.75,
    this.rayTurn = 0,
    this.seconds,
  });

  /// The heart as everywhere but its screen: today's look, nothing more.
  static const none = HeartMotion();

  /// Its screen with reduced motion: every layer, still and full; no specks.
  static const still = HeartMotion(live: true, breath: 1, ember: 0.85, rim: 0.8);

  /// A beat every [period]: 1.00 → 1.025 → 1.00 → 1.015 → 1.00 over [beat].
  static const period = Duration(seconds: 4);
  static const beat = Duration(milliseconds: 1200);

  /// One slow turn of the rays.
  static const turn = Duration(seconds: 90);

  /// A shine crosses the heart once every [glintEvery], in its first 35%.
  static const glintEvery = Duration(seconds: 7);

  /// How strongly it beats at [level]: none below shining (0.7), softly
  /// from there, fully when luminous (0.9).
  static double strengthAt(double level) => ((level - 0.7) / (LightModel.luminous - 0.7)).clamp(0.0, 1.0);

  /// The motion at [elapsed] since it began, at [level].
  factory HeartMotion.at(Duration elapsed, double level) {
    final k = strengthAt(level);
    final ms = elapsed.inMilliseconds;
    final sec = ms / 1000;
    final b = (ms % period.inMilliseconds) / beat.inMilliseconds; // 0–1 during the beat
    double bump(double from, double to, double peak) {
      if (b < from || b > to) return 0;
      return peak * math.sin(math.pi * (b - from) / (to - from));
    }

    double wave(double seconds, [double phase = 0]) => math.sin(2 * math.pi * sec / seconds + phase);
    final pulse = bump(0, 0.45, 1) + bump(0.5, 1, 0.6); // 0–1, the beat's shape
    final g = (ms % glintEvery.inMilliseconds) / glintEvery.inMilliseconds / 0.35;
    return HeartMotion(
      scale: 1 + k * (bump(0, 0.45, 0.025) + bump(0.5, 1, 0.015)),
      live: true,
      breath: wave(12),
      // A slow breath below shining, the beat's swell from it.
      halo: 1 + (1 - k) * 0.04 * wave(14) + k * 0.08 * pulse,
      ember: 0.775 + 0.225 * (0.6 * wave(3.4) + 0.4 * wave(1.3, 1)),
      drift: Offset(3.5 * wave(28), -1.5 * wave(28)),
      drift2: Offset(-3.5 * wave(34, 1), 1.5 * wave(34, 1)),
      glint: g < 1 ? RubricMotion.standard.transform(g) : null,
      rim: 0.55 + 0.45 * pulse,
      rayTurn: (ms % turn.inMilliseconds) / turn.inMilliseconds,
      seconds: sec,
    );
  }

  /// The heart's size, around the light's centre.
  final double scale;

  /// Its screen's layers drawn: rays, ember, specks, rim, shine.
  final bool live;

  /// The inner light's breath, −1 to 1.
  final double breath;

  /// The halo's size and strength, around 1.
  final double halo;

  /// The ember's strength, 0.55–1.
  final double ember;

  /// The veil's clouds, moved in box units.
  final Offset drift, drift2;

  /// Where the shine is on its way across, 0–1; null between shines.
  final double? glint;

  /// The lit edge's strength, 0.55–1, with the beat.
  final double rim;

  /// Where the rays are on their turn, 0–1.
  final double rayTurn;

  /// Time for the rising specks; null: none (still).
  final double? seconds;

  @override
  bool operator ==(Object other) =>
      other is HeartMotion &&
      other.scale == scale &&
      other.live == live &&
      other.breath == breath &&
      other.halo == halo &&
      other.ember == ember &&
      other.drift == drift &&
      other.drift2 == drift2 &&
      other.glint == glint &&
      other.rim == rim &&
      other.rayTurn == rayTurn &&
      other.seconds == seconds;

  @override
  int get hashCode => Object.hash(scale, live, breath, halo, ember, drift, drift2, glint, rim, rayTurn, seconds);
}

/// How strong each of the screen's layers is at a light (PLAN.md §53.9):
/// each grows in with it, the same from luminous up.
@immutable
class HeartLife {
  const HeartLife._({
    required this.rays,
    required this.specks,
    required this.speckOpacity,
    required this.glint,
    required this.rim,
    required this.ember,
  });

  factory HeartLife.at(double level) {
    final l = math.min(level, LightModel.luminous);
    final t = ((l - LightModel.floor) / (LightModel.luminous - LightModel.floor)).clamp(0.0, 1.0);
    return HeartLife._(
      rays: 0.55 * ((l - 0.6) / 0.3).clamp(0.0, 1.0),
      specks: (Speck.all.length * ((l - 0.35) / 0.55).clamp(0.0, 1.0)).round(),
      speckOpacity: 0.35 + 0.6 * t,
      glint: 0.6 * ((l - 0.66) / 0.24).clamp(0.0, 1.0),
      rim: 0.6 * HeartMotion.strengthAt(l),
      ember: 0.75 - 0.35 * t,
    );
  }

  /// The rays' strength: from Clear's top, full when luminous.
  final double rays;

  /// How many specks rise: none while veiled, all when luminous.
  final int specks;
  final double speckOpacity;

  /// The shine's strength: from Clear's top.
  final double glint;

  /// The lit edge's strength: from Shining.
  final double rim;

  /// The ember: clearest while veiled, where it is the light that never
  /// goes out; the core covers it as the light grows.
  final double ember;
}

/// A speck of light rising from the heart: where it starts (box units), its
/// size, how long it rises and how far into its rise it begins.
@immutable
class Speck {
  const Speck(this.x, this.y, this.radius, this.seconds, this.offset);

  final double x, y, radius, seconds, offset;

  /// How far a speck rises, in box units.
  static const rise = 44.0;

  static const all = [
    Speck(38, 62, 1.4, 5.5, 0),
    Speck(55, 64, 1.6, 6, 4),
    Speck(46, 58, 1.0, 7, 2.1),
    Speck(62, 60, 1.1, 8, 1.3),
    Speck(50, 66, 1.2, 5, 0.7),
    Speck(42, 52, 0.9, 6.5, 3.3),
    Speck(58, 54, 1.3, 7.5, 5),
    Speck(34, 56, 0.8, 9, 6),
    Speck(66, 58, 1.0, 6.8, 2.8),
    Speck(52, 50, 1.5, 7.2, 4.4),
  ];

  /// Where it is at [seconds], and how bright (0–1): it fades in over the
  /// first 15% of its rise and out over the rest.
  (Offset, double) at(double seconds) {
    final p = ((seconds + offset) % this.seconds) / this.seconds;
    final up = 1 - math.pow(1 - p, 2).toDouble(); // easing out
    final alpha = p < 0.15 ? p / 0.15 : 1 - (p - 0.15) / 0.85;
    return (Offset(x, y - rise * up), alpha);
  }
}

class HeartPainter extends CustomPainter {
  HeartPainter({required this.level, required this.colors, this.boost = 0, this.motion = HeartMotion.none});

  final double level;
  final double boost;
  final RafiqColors colors;
  final HeartMotion motion;

  /// The screen's glow: the lamp, kept bright enough to glow on paper.
  static Color glowOf(Color lamp) {
    final hsl = HSLColor.fromColor(lamp);
    return hsl.withLightness(math.max(hsl.lightness, 0.58)).toColor();
  }

  /// The ray count and half-width.
  static const rays = 12;
  static const rayHalfWidth = 4 * math.pi / 180;
  static const rayLength = 76.0;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 100;
    final v = HeartLayers.at(level, boost: boost);
    final live = motion.live;
    final life = live ? HeartLife.at(level) : null;
    if (motion.scale != 1) {
      final c = HeartLayers.center * s;
      canvas
        ..translate(c.dx, c.dy)
        ..scale(motion.scale)
        ..translate(-c.dx, -c.dy);
    }
    final lamp = colors.nur;
    final glow = live ? glowOf(lamp) : lamp;
    final spark = Color.lerp(glow, const Color(0xFFFFFFFF), 0.75)!;
    final scale = Matrix4.diagonal3Values(s, s, 1).storage;
    final heart = heartPath().transform(scale);
    final center = HeartLayers.center * s;

    Shader radial(Color color, double radius, double opacity, double mid, double midShare) => RadialGradient(
          colors: [
            color.withValues(alpha: opacity),
            color.withValues(alpha: opacity * midShare),
            color.withValues(alpha: 0),
          ],
          stops: [0, mid, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius * s));

    // 0. The rays, turning slowly behind it (its screen, from Clear's top).
    if (life != null && life.rays > 0) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [glow.withValues(alpha: 0.5 * life.rays), glow.withValues(alpha: 0)],
          stops: const [0.2, 1],
        ).createShader(Rect.fromCircle(center: center, radius: rayLength * s));
      final rays = Path();
      for (var i = 0; i < HeartPainter.rays; i++) {
        final a = 2 * math.pi * (motion.rayTurn + i / HeartPainter.rays);
        Offset at(double angle) => center + Offset(math.cos(angle), math.sin(angle)) * rayLength * s;
        rays
          ..moveTo(center.dx, center.dy)
          ..lineTo(at(a - rayHalfWidth).dx, at(a - rayHalfWidth).dy)
          ..lineTo(at(a + rayHalfWidth).dx, at(a + rayHalfWidth).dy)
          ..close();
      }
      canvas.drawPath(rays, paint);
    }
    // 1. The halo, beyond the box: on its screen it breathes, then swells
    // with the beat.
    final haloOpacity = (v.haloOpacity * (live ? 0.9 + 0.1 * (motion.halo - 1) / 0.08 : 1)).clamp(0.0, 1.0);
    final haloRadius = v.haloRadius * motion.halo;
    if (haloOpacity > 0) {
      canvas.drawCircle(center, haloRadius * s, Paint()..shader = radial(glow, haloRadius, haloOpacity, 0.55, 0.4));
    }
    // 2. The body.
    canvas.drawPath(heart, Paint()..color = colors.surfaceRaised);
    // 3. The inner light, breathing on its screen.
    final coreRadius = v.coreRadius * (live ? 0.99 + 0.07 * motion.breath : 1);
    final coreOpacity = v.coreOpacity * (live ? 0.91 + 0.09 * motion.breath : 1);
    canvas.drawPath(heart, Paint()..shader = radial(lamp, coreRadius, coreOpacity, 0.45, 0.55));
    canvas.save();
    canvas.clipPath(heart);
    // 3b. The ember at the centre: the light that never goes out.
    if (life != null) {
      final ember = Offset(50, 58) * s;
      canvas.drawCircle(
        ember,
        8 * s,
        Paint()
          ..shader = RadialGradient(
            colors: [
              spark.withValues(alpha: life.ember * motion.ember),
              lamp.withValues(alpha: 0.7 * life.ember * motion.ember),
              lamp.withValues(alpha: 0),
            ],
            stops: const [0, 0.4, 1],
          ).createShader(Rect.fromCircle(center: ember, radius: 8 * s)),
      );
    }
    // 4. The veil: a cloud inside the heart that thins and parts, drifting
    // on its screen.
    if (v.veilOpacity > 0.001) {
      canvas.saveLayer(Offset.zero & size, Paint()..color = Color.fromRGBO(0, 0, 0, v.veilOpacity));
      final cloud = Paint()
        ..color = colors.inkRecited
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, v.veilBlur * s);
      final d = v.veilDrift;
      for (final (x, y, rx, ry, move) in [
        (36 - d, 46 - d, 22.0, 14.0, motion.drift),
        (64 + d, 58 - d / 2, 20.0, 13.0, motion.drift2),
        (50.0, 72 + d, 16.0, 10.0, motion.drift)
      ]) {
        canvas.drawOval(
            Rect.fromCenter(center: (Offset(x, y) + move) * s, width: 2 * rx * s, height: 2 * ry * s), cloud);
      }
      canvas.restore();
    }
    // 4b. The shine, now and then, across the heart (from Clear's top).
    if (life != null && life.glint > 0 && motion.glint != null) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(22 * math.pi / 180);
      canvas.translate(-center.dx, -center.dy);
      final band = Rect.fromLTWH((-16 + 124 * motion.glint!) * s, -10 * s, 16 * s, 140 * s);
      canvas.drawRect(
        band,
        Paint()
          ..shader = LinearGradient(colors: [
            spark.withValues(alpha: 0),
            spark.withValues(alpha: 0.85 * life.glint),
            spark.withValues(alpha: 0),
          ]).createShader(band),
      );
      canvas.restore();
    }
    canvas.restore();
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
    // 5b. The lit edge, with each beat (its screen, from Shining).
    if (life != null && life.rim > 0) {
      canvas.drawPath(
        heart,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * s
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 1.8 * s)
          ..color = glow.withValues(alpha: (life.rim * motion.rim).clamp(0.0, 1.0)),
      );
    }
    // 6. The outline: the form readable at every light.
    canvas.drawPath(
      heart,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round
        ..color = colors.ink.withValues(alpha: v.outlineOpacity),
    );
    // 7. The specks of light rising from it (its screen, from Clearing).
    final seconds = motion.seconds;
    if (life != null && seconds != null && life.specks > 0) {
      for (final speck in Speck.all.take(life.specks)) {
        final (at, alpha) = speck.at(seconds);
        if (alpha <= 0) continue;
        canvas.drawCircle(
          at * s,
          speck.radius * s,
          Paint()
            ..color = glow.withValues(alpha: (alpha * life.speckOpacity).clamp(0.0, 1.0))
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 0.5 * s),
        );
      }
    }
  }

  @override
  bool shouldRepaint(HeartPainter old) =>
      old.level != level || old.boost != boost || old.colors != colors || old.motion != motion;
}

/// The kill switch of the heart's motion: `--dart-define=HEART_MOTION=false`.
const heartMotionBuilt = bool.fromEnvironment('HEART_MOTION', defaultValue: true);

/// The heart at [level], [size] square. A rise brightens once (600 ms, the
/// halo swelling and settling); a fall settles back (320 ms). With [alive]
/// (the heart's screen only) it lives at every light ([HeartMotion]); it
/// stops off screen (the route's TickerMode), in the background (no frames)
/// and with reduced motion (then every layer still, with a fuller halo).
/// With reduced motion, the new heart fades in over the old.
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

  /// The motion's clock: runs only while the heart is alive.
  Ticker? _life;
  Duration _elapsed = Duration.zero;

  bool _moves(BuildContext context) => heartMotionBuilt && widget.alive && !RubricMotion.reduced(context);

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

  /// Still, on its screen with reduced motion: every layer, nothing moving.
  bool get _still => heartMotionBuilt && widget.alive;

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
            boost: _still ? HeartView.stillGlow * HeartMotion.strengthAt(widget.level) : 0,
            motion: _still ? HeartMotion.still : HeartMotion.none,
          ),
        ),
      );
    }
    return RepaintBoundary(
      child: AnimatedBuilder(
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
      ),
    );
  }
}
