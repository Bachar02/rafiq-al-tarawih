import 'package:flutter/material.dart';

import '../../theme.dart';
import 'chart_tokens.dart';

/// Seven days as bars, oldest first, today on the inline end (the left in
/// right-to-left layouts), with the day's goal as a quiet line across them.
///
/// Plain data, so the Reading screen, the TodayCard and the widget's mocks
/// draw the same bars from their own words: the Reading screen with each
/// day's count above its bar, short weekday names and the goal said under
/// it; the glance smaller, with narrow names and nothing more.
///
/// A bar's height is its pages against the larger of the goal and the
/// week's most; a day without reading is a hairline stub, never a gap or a
/// mark. With [semanticLabels], each day is one item for a screen reader,
/// read one by one; without, the bars are a picture the caller describes.
class WeekBars extends StatelessWidget {
  const WeekBars({
    super.key,
    required this.pages,
    required this.labels,
    this.levels,
    this.goal = 0,
    this.today = 6,
    this.height = 88,
    this.counts = true,
    this.caption,
    this.semanticLabels,
    this.labelSize,
  });

  /// Pages read each day, oldest first.
  final List<int> pages;

  /// Each day's shade ([readingLevel]); by default from [pages].
  final List<int>? levels;

  /// The days' names, under the bars.
  final List<String> labels;

  /// The day's target; 0 draws no line.
  final int goal;

  /// The index of today, whose name is in ink.
  final int today;

  /// The bars' area, without the counts above them.
  final double height;

  /// Each day's count above its bar.
  final bool counts;

  /// Under the names (the goal in words).
  final String? caption;

  /// One per day; null: the bars say nothing themselves.
  final List<String>? semanticLabels;

  /// The names' size; by default the caption's.
  final double? labelSize;

  @override
  Widget build(BuildContext context) {
    final t = ChartTokens.of(context.colors);
    final top = [goal, ...pages].reduce((a, b) => a > b ? a : b).clamp(1, 1 << 20);
    var style = RubricText.caption.copyWith(color: t.inkSecondary);
    if (labelSize != null) style = style.copyWith(fontSize: labelSize);
    // Room for a count above the tallest bar, as large as the text is.
    final above = counts ? MediaQuery.textScalerOf(context).scale(style.fontSize!) + 5 : 0.0;

    Widget bar(int i) {
      final p = pages[i];
      final level = levels?[i] ?? readingLevel(p);
      return Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (counts) ...[
            Text(p > 0 ? '$p' : '', style: style.copyWith(height: 1)),
            const SizedBox(height: 2),
          ],
          Container(
            width: ChartTokens.barWidth,
            height: p == 0 ? ChartTokens.barNone : (height * p / top).clamp(ChartTokens.barMin, height),
            decoration: BoxDecoration(
              color: p == 0 ? t.hairline : t.levels[level],
              borderRadius: BorderRadius.circular(ChartTokens.barRadius),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: height + above,
          child: Stack(
            children: [
              if (goal > 0)
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  bottom: height * goal / top,
                  // Quiet, so a count printed across it stays readable.
                  child: Divider(height: 1, thickness: 1, color: t.hairline),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < pages.length; i++)
                    Expanded(
                      // One node per day: read one by one, never run together.
                      child: semanticLabels == null
                          ? bar(i)
                          : Semantics(
                              container: true,
                              label: semanticLabels![i],
                              excludeSemantics: true,
                              child: bar(i),
                            ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: RubricSpace.s1),
        ExcludeSemantics(
          child: Row(
            children: [
              for (final (i, label) in labels.indexed)
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: i == today ? style.copyWith(color: t.ink) : style,
                  ),
                ),
            ],
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: RubricSpace.s2),
          Text(caption!, style: style),
        ],
      ],
    );
  }
}
