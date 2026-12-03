import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme.dart';
import 'chart_tokens.dart';

/// Today against the target: the glance's hero (PLAN.md §45.2).
///
/// A thick rounded ink arc on a hairline track, from twelve o'clock and
/// clockwise in both scripts (a ring has no inline end). The target reached
/// closes the ring and adds a small check under the numbers: nothing louder,
/// no colour change. Without a target ([target] 0) only the words are drawn;
/// nothing read yet is an empty track.
///
/// The words are given, never made here ([center] `3 / 5`, [caption]
/// `pages today`), so the TodayCard and the widget say exactly the same.
/// They shrink to fit inside the ring rather than overflow at large text.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.read,
    required this.target,
    required this.center,
    required this.caption,
    this.done = false,
    this.size = ChartTokens.ringSize,
    this.semanticLabel,
  });

  final int read;

  /// 0: no goal, no ring.
  final int target;

  /// Large, in the middle.
  final String center;

  /// Small, under it; may be empty.
  final String caption;
  final bool done;

  /// The diameter.
  final double size;

  /// What a screen reader says; by default the two lines.
  final String? semanticLabel;

  double get _fill => target <= 0 ? 0 : (read / target).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final t = ChartTokens.of(context.colors);
    final ring = target > 0;
    final stroke = size * ChartTokens.ringStroke;
    final centerStyle = RubricText.sheetTitle.copyWith(
      color: t.ink,
      fontSize: (size * 0.22).clamp(18.0, 28.0),
      height: 1.15,
    );
    final captionStyle = RubricText.caption.copyWith(
      color: t.inkSecondary,
      fontSize: (size * 0.105).clamp(10.0, 13.0),
      height: 1.25,
    );
    // Inside the stroke, with room for the round caps; without a ring the
    // words may use the whole square.
    final inset = ring ? stroke + size * 0.07 : size * 0.04;
    final words = Padding(
      padding: EdgeInsets.all(inset),
      // Each line shrinks to the width on its own (a long "Today" must not
      // shrink the caption under it); the whole block then to the height.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: size - 2 * inset,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(fit: BoxFit.scaleDown, child: Text(center, maxLines: 1, style: centerStyle)),
              if (caption.isNotEmpty)
                FittedBox(fit: BoxFit.scaleDown, child: Text(caption, maxLines: 1, style: captionStyle)),
              if (done)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(Icons.check, size: (size * 0.13).clamp(12.0, 18.0), color: t.ink),
                ),
            ],
          ),
        ),
      ),
    );
    return Semantics(
      label: semanticLabel ?? [center, if (caption.isNotEmpty) caption].join(' '),
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: !ring
            ? words
            : TweenAnimationBuilder<double>(
                // Fills from empty when first shown, then from where it was.
                tween: Tween(begin: 0, end: _fill),
                duration: RubricMotion.reduced(context) ? Duration.zero : ChartTokens.ringFill,
                curve: RubricMotion.standard,
                builder: (context, fill, child) => CustomPaint(
                  painter: _RingPainter(fill: fill, stroke: stroke, ink: t.ink, track: t.hairline),
                  child: child,
                ),
                child: Center(child: words),
              ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.fill, required this.stroke, required this.ink, required this.track});

  final double fill;
  final double stroke;
  final Color ink;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawOval(rect, paint);
    if (fill <= 0) return;
    paint.color = ink;
    if (fill >= 1) {
      canvas.drawOval(rect, paint); // closed: no cap to show
      return;
    }
    paint.strokeCap = StrokeCap.round;
    canvas.drawArc(rect, ChartTokens.ringStart * math.pi / 180, 2 * math.pi * fill, false, paint);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fill != fill || old.stroke != stroke || old.ink != ink || old.track != track;
}
