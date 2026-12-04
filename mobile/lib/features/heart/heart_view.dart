/// The heart, drawn (PLAN.md §46; `heart-spec.md` §1): a geometric heart of
/// two circles and two tangent lines, in six layers that follow one light
/// value L. The view decides nothing: L comes from [LightModel].
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// The heart's outline in its 100 × 100 box: lobes of radius 20 at (32, 40)
/// and (68, 40), the point at (50, 88).
Path heartPath() => Path()
  ..moveTo(50, 88)
  ..lineTo(17.5, 53.77)
  ..arcToPoint(const Offset(50, 31.28), radius: const Radius.circular(20), largeArc: true)
  ..arcToPoint(const Offset(82.5, 53.77), radius: const Radius.circular(20), largeArc: true)
  ..close();

/// Every layer's value for a light [level] (spec §1.3), in box units (0–100).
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
    final t = ((level - 0.15) / 0.85).clamp(0.0, 1.0);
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

class HeartPainter extends CustomPainter {
  HeartPainter({required this.level, required this.colors, this.boost = 0});

  final double level;
  final double boost;
  final RafiqColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 100;
    final v = HeartLayers.at(level, boost: boost);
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
  bool shouldRepaint(HeartPainter old) => old.level != level || old.boost != boost || old.colors != colors;
}

/// The heart at [level], [size] square. A rise brightens once (600 ms, the
/// halo swelling and settling); a fall settles back (320 ms). Nothing idles
/// or loops. With reduced motion, the new heart fades in over the old.
class HeartView extends StatefulWidget {
  const HeartView({super.key, required this.level, required this.size});

  final double level;
  final double size;

  static const brighten = Duration(milliseconds: 600);
  static const settle = Duration(milliseconds: 320);

  /// The halo's swell at the top of a brighten.
  static const boostPeak = 0.12;

  @override
  State<HeartView> createState() => _HeartViewState();
}

class _HeartViewState extends State<HeartView> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  late double _from = widget.level;
  bool _rising = false;

  double get _shown => _from + (widget.level - _from) * RubricMotion.standard.transform(_c.isAnimating ? _c.value : 1);

  @override
  void didUpdateWidget(HeartView old) {
    super.didUpdateWidget(old);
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
          painter: HeartPainter(level: widget.level, colors: colors),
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
        ),
      ),
    );
  }
}
