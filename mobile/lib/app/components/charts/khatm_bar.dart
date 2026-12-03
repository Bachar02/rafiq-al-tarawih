import 'package:flutter/material.dart';

import '../../theme.dart';
import 'chart_tokens.dart';

/// How far along something long is: the khatm (`312 / 604`, its time line
/// under it) or, in Ramadan, Taraweeh's juz. Ink on the hairline, filled
/// from the inline start, rounded; a label and its figures above, a detail
/// under. Never a colour for being behind.
class MeterBar extends StatelessWidget {
  const MeterBar({
    super.key,
    required this.fill,
    this.label,
    this.text,
    this.detail,
    this.fontSize,
    this.semanticLabel,
  });

  /// 0–1.
  final double fill;

  /// What it measures (`Khatm`), at the start of the line above.
  final String? label;

  /// The figures (`312 / 604`), at the end of that line.
  final String? text;

  /// Under the bar (`12 days left · ends Mon 15 Dec`).
  final String? detail;

  /// The words' size; by default the caption's.
  final double? fontSize;

  /// What a screen reader says; by default the words, in order.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = ChartTokens.of(context.colors);
    var style = RubricText.caption.copyWith(color: t.inkSecondary);
    if (fontSize != null) style = style.copyWith(fontSize: fontSize, height: 1.3);
    final words = [label, text, detail].nonNulls;
    return Semantics(
      label: semanticLabel ?? words.join(', '),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label != null || text != null) ...[
            Row(
              children: [
                if (label != null)
                  Expanded(
                    child: Text(
                      label!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style.weighted(500).copyWith(color: t.ink),
                    ),
                  )
                else
                  const Spacer(),
                if (text != null) ...[
                  const SizedBox(width: RubricSpace.s2),
                  Text(text!, maxLines: 1, style: style.copyWith(color: t.ink)),
                ],
              ],
            ),
            const SizedBox(height: RubricSpace.s1),
          ],
          ClipRRect(
            borderRadius: BorderRadius.circular(ChartTokens.khatmBar / 2),
            child: SizedBox(
              height: ChartTokens.khatmBar,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: t.hairline),
                  FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: fill.clamp(0.0, 1.0),
                    child: ColoredBox(color: t.ink),
                  ),
                ],
              ),
            ),
          ),
          if (detail != null) ...[
            const SizedBox(height: RubricSpace.s1),
            Text(detail!, maxLines: 2, overflow: TextOverflow.ellipsis, style: style),
          ],
        ],
      ),
    );
  }
}
