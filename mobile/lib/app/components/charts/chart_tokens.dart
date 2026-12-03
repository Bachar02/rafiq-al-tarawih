/// The reading charts' tokens: one source for the app's charts (today's
/// ring, the week's bars, the weeks grid, the khatm bar) and for the
/// home-screen widget, which draws the same shapes natively (PLAN.md §45).
///
/// The widget's colours live in Android's `res/values/colors.xml` and
/// `res/values-night/colors.xml` as `glance_*`; a test compares them with
/// [ChartTokens.light] and [ChartTokens.dark], so the two never drift.
///
/// Ink on the page, as everywhere in Rubric: a day's level is ink at rising
/// strength, never cinnabar (the imam's position only), never red; a day
/// without reading is an empty cell, not a mark.
library;

import 'package:flutter/widgets.dart';

import '../../../data/reading_stats.dart' show readingLevel;
import '../../theme.dart';

export '../../../data/reading_stats.dart' show readingLevel;

/// Colours and sizes shared by every chart.
@immutable
class ChartTokens {
  const ChartTokens._({
    required this.surface,
    required this.ink,
    required this.inkSecondary,
    required this.hairline,
    required this.levels,
  });

  /// The charts of [c]'s theme.
  factory ChartTokens.of(RafiqColors c) => ChartTokens._(
        surface: c.surface,
        ink: c.ink,
        inkSecondary: c.inkSecondary,
        hairline: c.hairline,
        levels: [
          c.hairline,
          c.ink.withValues(alpha: 0.42),
          c.ink.withValues(alpha: 0.62),
          c.ink.withValues(alpha: 0.82),
          c.ink,
        ],
      );

  static final light = ChartTokens.of(RafiqColors.light);
  static final dark = ChartTokens.of(RafiqColors.dark);

  /// Behind a chart card and the widget.
  final Color surface;

  /// Numbers, the ring's fill, the next prayer.
  final Color ink;

  /// Captions, labels, the other prayers.
  final Color inkSecondary;

  /// The ring's track, the goal line, a bar for a day without reading.
  final Color hairline;

  /// A day's shade by [readingLevel] (0 none, then 1–4, 5–9, 10–19, 20+):
  /// the hairline, then ink at rising strength, so it reads the same in
  /// both themes. The first ink step is strong enough to tell from the
  /// hairline in the dark theme too.
  final List<Color> levels;

  /// The shade of a day with [pages] read.
  Color level(int pages) => levels[readingLevel(pages)];

  /// The colours by name, as Android's `colors.xml` holds them
  /// (`glance_<name>`): what the drift test compares.
  Map<String, Color> get named => {
        'surface': surface,
        'ink': ink,
        'ink_secondary': inkSecondary,
        'hairline': hairline,
        for (final (i, c) in levels.indexed) 'level_$i': c,
      };

  // -- today's ring ----------------------------------------------------------

  /// The ring's stroke, as a share of its diameter: thick and rounded.
  static const ringStroke = 0.11;

  /// The ring's diameter on the TodayCard; the widget's follows its size.
  static const ringSize = 112.0;

  /// The ring fills in this long (a crossfade under reduced motion).
  static const ringFill = Duration(milliseconds: 300);

  /// Where the ring starts: twelve o'clock, going clockwise (the reading
  /// direction's start in both scripts; a ring has no inline end).
  static const ringStart = -90.0;

  // -- the week's bars -------------------------------------------------------

  static const barWidth = 20.0;
  static const barRadius = 3.0;

  /// A day with reading is never thinner than this.
  static const barMin = 4.0;

  /// A day without reading: a hairline stub, not a gap.
  static const barNone = 2.0;

  // -- the weeks grid --------------------------------------------------------

  static const cell = 12.0;
  static const cellGap = 3.0;
  static const cellRadius = cell / 4;

  /// Today's (or the chosen day's) outline.
  static const cellRing = 1.5;

  /// Weeks shown: the large widget, the Reading screen.
  static const widgetWeeks = 16;
  static const screenWeeks = 53;

  // -- the khatm bar ---------------------------------------------------------

  static const khatmBar = 6.0;
}

/// The chart's five shades, palest to darkest ([ChartTokens.levels]).
List<Color> readingShades(RafiqColors c) => ChartTokens.of(c).levels;
