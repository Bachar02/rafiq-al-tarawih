import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'chart_tokens.dart';
import '../../theme.dart';
import '../../../data/reading_stats.dart';

/// The first day of the week holding [day], for weeks that start on
/// [firstDayOfWeek] (0 = Sunday, as [MaterialLocalizations.firstDayOfWeekIndex]).
DateTime weekStart(DateTime day, int firstDayOfWeek) {
  final offset = (day.weekday % 7 - firstDayOfWeek) % 7;
  return DateTime(day.year, day.month, day.day - offset);
}

/// The first day shown by a grid of [weeks] columns ending with today's week.
DateTime gridStart(DateTime today, int weeks, int firstDayOfWeek) {
  final last = weekStart(today, firstDayOfWeek);
  return DateTime(last.year, last.month, last.day - 7 * (weeks - 1));
}

/// Days as squares, one column per week, today's week last (on the inline
/// end: the right, or the left in right-to-left layouts), each shaded by the
/// pages read that day ([readingLevel]), or by any level of the day
/// ([ReadingGrid.days]: the progress screen's other charts, PLAN.md §53.8).
/// Today has a ring.
///
/// A picture to the screen reader: [semanticLabel] says what it shows, and
/// the screens put the same facts in words beside it.
class ReadingGrid extends StatelessWidget {
  const ReadingGrid({
    super.key,
    required ReadingStats this.stats,
    required this.weeks,
    required this.semanticLabel,
    this.cell = 12,
    this.gap = 3,
    this.months = false,
    this.selected,
    this.onDay,
  })  : levels = null,
        today = null,
        lastDay = null,
        levelOf = null,
        hollowOn = null,
        data = null;

  /// Each day's level (0–4) by [levelOf], up to [lastDay]; a day for which
  /// [hollowOn] is true is drawn as an outline (excused: neither empty nor
  /// full). [data] is what the levels come from: a new one repaints.
  const ReadingGrid.days({
    super.key,
    required DateTime this.lastDay,
    required int Function(DateTime day) this.levelOf,
    required Object this.data,
    required this.weeks,
    required this.semanticLabel,
    this.hollowOn,
    this.cell = 12,
    this.gap = 3,
    this.months = false,
    this.selected,
    this.onDay,
  })  : stats = null,
        levels = null,
        today = null;

  /// The grid from levels already decided (the glance snapshot's
  /// `weeks × 7` cells, column by column, -1 after today): the widget's
  /// mocks draw what the widget will, without a reading log.
  const ReadingGrid.levels({
    super.key,
    required List<int> this.levels,
    required this.weeks,
    required int this.today,
    required this.semanticLabel,
    this.cell = ChartTokens.cell,
    this.gap = ChartTokens.cellGap,
  })  : stats = null,
        months = false,
        selected = null,
        onDay = null,
        lastDay = null,
        levelOf = null,
        hollowOn = null,
        data = null;

  final ReadingStats? stats;

  /// [ReadingGrid.days]: the last day drawn, each day's level, the days
  /// drawn hollow, and what they come from.
  final DateTime? lastDay;
  final int Function(DateTime day)? levelOf;
  final bool Function(DateTime day)? hollowOn;
  final Object? data;

  /// Each cell's level (0–4), -1 for a day not drawn.
  final List<int>? levels;

  /// The outlined cell of [levels].
  final int? today;
  final int weeks;
  final String semanticLabel;
  final double cell;
  final double gap;

  /// Month names above the columns where a month begins.
  final bool months;

  /// A day drawn with a ring (the one whose count is shown).
  final DateTime? selected;
  final ValueChanged<DateTime>? onDay;

  /// How many week columns fit in [width].
  static int weeksIn(double width, {double cell = 12, double gap = 3}) =>
      ((width + gap) / (cell + gap)).floor().clamp(1, 53);

  static const _monthRow = 18.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (levels != null) {
      final rtl = Directionality.of(context) == TextDirection.rtl;
      return Semantics(
        label: semanticLabel,
        image: true,
        excludeSemantics: true,
        child: CustomPaint(
          size: Size(weeks * (cell + gap) - gap, 7 * (cell + gap) - gap),
          painter: _LevelsPainter(
            levels: levels!,
            weeks: weeks,
            today: today!,
            cell: cell,
            gap: gap,
            rtl: rtl,
            shades: readingShades(c),
            ring: c.ink,
          ),
        ),
      );
    }
    final stats = this.stats;
    final last = stats?.today ?? lastDay!;
    final levelOf = stats == null ? this.levelOf! : (DateTime d) => readingLevel(stats.pagesOn(d));
    final firstDay = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    final first = gridStart(last, weeks, firstDay);
    final size = Size(weeks * (cell + gap) - gap, 7 * (cell + gap) - gap + (months ? _monthRow : 0));
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final painter = _GridPainter(
      last: last,
      levelOf: levelOf,
      hollowOn: hollowOn,
      data: stats ?? data!,
      first: first,
      weeks: weeks,
      cell: cell,
      gap: gap,
      rtl: rtl,
      shades: readingShades(c),
      ring: c.ink,
      top: months ? _monthRow : 0,
      monthStyle: RubricText.caption.copyWith(color: c.inkSecondary, fontSize: 11, height: 1),
      locale: Localizations.localeOf(context).toLanguageTag(),
      selected: selected,
    );

    DateTime? dayAt(Offset p) {
      final x = rtl ? size.width - p.dx : p.dx;
      final y = p.dy - painter.top;
      if (x < 0 || y < 0) return null;
      final col = x ~/ (cell + gap), row = y ~/ (cell + gap);
      if (col >= weeks || row >= 7) return null;
      final day = DateTime(first.year, first.month, first.day + col * 7 + row);
      return day.isAfter(last) ? null : day;
    }

    return Semantics(
      label: semanticLabel,
      image: true,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: onDay == null
              ? null
              : (d) {
                  final day = dayAt(d.localPosition);
                  if (day != null) onDay!(day);
                },
          child: CustomPaint(size: size, painter: painter),
        ),
      ),
    );
  }
}

/// [ReadingGrid.levels]: the same cells, from levels already decided.
class _LevelsPainter extends CustomPainter {
  _LevelsPainter({
    required this.levels,
    required this.weeks,
    required this.today,
    required this.cell,
    required this.gap,
    required this.rtl,
    required this.shades,
    required this.ring,
  });

  final List<int> levels;
  final int weeks;
  final int today;
  final double cell;
  final double gap;
  final bool rtl;
  final List<Color> shades;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint();
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = ChartTokens.cellRing
      ..color = ring;
    final radius = Radius.circular(cell / 4);
    for (var i = 0; i < levels.length && i < weeks * 7; i++) {
      final level = levels[i];
      if (level < 0) continue;
      final col = i ~/ 7, row = i % 7;
      final x = col * (cell + gap);
      final rect = Rect.fromLTWH(rtl ? size.width - x - cell : x, row * (cell + gap), cell, cell);
      fill.color = shades[level.clamp(0, shades.length - 1)];
      canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), fill);
      if (i == today) {
        canvas.drawRRect(RRect.fromRectAndRadius(rect.inflate(ChartTokens.cellRing), radius), outline);
      }
    }
  }

  @override
  bool shouldRepaint(_LevelsPainter old) =>
      !listEquals(old.levels, levels) ||
      old.weeks != weeks ||
      old.today != today ||
      old.cell != cell ||
      old.gap != gap ||
      old.rtl != rtl ||
      !listEquals(old.shades, shades) ||
      old.ring != ring;
}

class _GridPainter extends CustomPainter {
  _GridPainter({
    required this.last,
    required this.levelOf,
    required this.hollowOn,
    required this.data,
    required this.first,
    required this.weeks,
    required this.cell,
    required this.gap,
    required this.rtl,
    required this.shades,
    required this.ring,
    required this.top,
    required this.monthStyle,
    required this.locale,
    required this.selected,
  });

  final DateTime last;
  final int Function(DateTime day) levelOf;
  final bool Function(DateTime day)? hollowOn;
  final Object data;
  final DateTime first;
  final int weeks;
  final double cell;
  final double gap;
  final bool rtl;
  final List<Color> shades;
  final Color ring;
  final double top;
  final TextStyle monthStyle;
  final String locale;
  final DateTime? selected;

  double _x(Size size, int col) {
    final x = col * (cell + gap);
    return rtl ? size.width - x - cell : x;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint();
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = ring;
    final hollow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = shades[2];
    final radius = Radius.circular(cell / 4);
    for (var col = 0; col < weeks; col++) {
      for (var row = 0; row < 7; row++) {
        final day = DateTime(first.year, first.month, first.day + col * 7 + row);
        if (day.isAfter(last)) break;
        final rect = Rect.fromLTWH(_x(size, col), top + row * (cell + gap), cell, cell);
        if (hollowOn?.call(day) ?? false) {
          canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(0.75), radius), hollow);
        } else {
          fill.color = shades[levelOf(day).clamp(0, shades.length - 1)];
          canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), fill);
        }
        if (day == last || day == selected) {
          canvas.drawRRect(RRect.fromRectAndRadius(rect.inflate(1.5), radius), outline);
        }
        if (top > 0 && day.day == 1) _month(canvas, size, col, day);
      }
    }
  }

  void _month(Canvas canvas, Size size, int col, DateTime day) {
    if (weeks - col < 2) return; // no room for the name at the end
    final text = TextPainter(
      text: TextSpan(text: DateFormat.MMM(locale).format(day), style: monthStyle),
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
    )..layout();
    final x = rtl ? _x(size, col) + cell - text.width : _x(size, col);
    text.paint(canvas, Offset(x, 0));
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.data != data ||
      old.last != last ||
      old.first != first ||
      old.weeks != weeks ||
      old.rtl != rtl ||
      old.shades != shades ||
      old.selected != selected ||
      old.locale != locale;
}
