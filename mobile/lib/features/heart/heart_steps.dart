/// The light's five steps under the heart (PLAN.md §53.9): Veiled, Clearing,
/// Clear, Shining, Luminous, one equal segment each. The bar is lit to where
/// the light stands: up to where today started, softly, and today's part
/// brighter. A marker stands at the light. It only shows; nothing here
/// changes the light.
library;

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../data/light.dart';
import '../../l10n/l10n.dart';
import 'heart_parts.dart';
import 'heart_view.dart';

/// Where a [level] stands along the five steps, 0–1: each step an equal
/// fifth, the level placed within its own step's range.
double lightStepPosition(double level) {
  const bounds = [LightModel.floor, 0.3, 0.5, 0.7, LightModel.luminous, 1.0];
  final step = LightState.of(level).index;
  final within = ((level - bounds[step]) / (bounds[step + 1] - bounds[step])).clamp(0.0, 1.0);
  return (step + within) / LightState.values.length;
}

class LightSteps extends StatelessWidget {
  const LightSteps({super.key, required this.level, required this.from});

  /// The light now.
  final double level;

  /// Where today started: the light only brightens from it during the day.
  final double from;

  static const barHeight = 6.0;
  static const gap = 3.0;
  static const marker = 16.0;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final current = LightState.of(level);
    final reduced = RubricMotion.reduced(context);
    return ExcludeSemantics(
      // The heart above says the light in words.
      child: Column(
        children: [
          TweenAnimationBuilder<Offset>(
            tween: Tween(end: Offset(lightStepPosition(from), lightStepPosition(level))),
            duration: reduced ? Duration.zero : HeartView.brighten,
            curve: RubricMotion.standard,
            builder: (context, at, _) => CustomPaint(
              size: const Size.fromHeight(marker),
              painter: _StepsPainter(
                from: at.dx,
                now: at.dy,
                colors: c,
                rtl: Directionality.of(context) == TextDirection.rtl,
              ),
            ),
          ),
          const SizedBox(height: RubricSpace.s2),
          Row(
            children: [
              for (final s in LightState.values)
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      lightStateWord(l, s),
                      maxLines: 1,
                      style: RubricText.caption.copyWith(
                        color: s == current ? c.ink : c.inkSecondary,
                        fontWeight: s == current ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepsPainter extends CustomPainter {
  _StepsPainter({required this.from, required this.now, required this.colors, required this.rtl});

  /// Positions along the steps, 0–1.
  final double from, now;
  final RafiqColors colors;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    const steps = 5;
    const gap = LightSteps.gap;
    final segment = (size.width - gap * (steps - 1)) / steps;
    final top = (size.height - LightSteps.barHeight) / 2;
    // The x of a position, the gaps skipped.
    double xOf(double p) {
      final f = (p * steps).clamp(0.0, steps.toDouble());
      final i = f.floor().clamp(0, steps - 1);
      final x = i * (segment + gap) + (f - i) * segment;
      return rtl ? size.width - x : x;
    }

    const radius = Radius.circular(LightSteps.barHeight / 2);
    for (var i = 0; i < steps; i++) {
      // Within this step's own segment: its end is not the next one's start.
      double x(double p) {
        final v = i * (segment + gap) + ((p * steps - i).clamp(0.0, 1.0)) * segment;
        return rtl ? size.width - v : v;
      }

      Rect span(double a, double b) =>
          Rect.fromLTRB(x(a) < x(b) ? x(a) : x(b), top, x(a) < x(b) ? x(b) : x(a), top + LightSteps.barHeight);
      final bar = RRect.fromRectAndRadius(span(0, 1), radius);
      canvas
        ..save()
        ..clipRRect(bar)
        ..drawRect(span(0, 1), Paint()..color = colors.hairline)
        ..drawRect(span(0, from), Paint()..color = colors.nur.withValues(alpha: 0.5))
        ..drawRect(span(from, now), Paint()..color = colors.nur)
        ..restore();
    }
    final at = Offset(xOf(now), size.height / 2);
    canvas
      ..drawCircle(at, LightSteps.marker / 2, Paint()..color = colors.ground)
      ..drawCircle(at, LightSteps.marker / 2 - 3, Paint()..color = colors.nur);
  }

  @override
  bool shouldRepaint(_StepsPainter old) => old.from != from || old.now != now || old.colors != colors || old.rtl != rtl;
}
