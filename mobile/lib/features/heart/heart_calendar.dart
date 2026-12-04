/// The last weeks of light as a small calendar (PLAN.md §47.2): five rows of
/// seven days, the weekday initials on top, the first day of the week by
/// locale, right to left in Arabic. Each day is a dot in `nur`, as strong as
/// that day's light at its end; today has a ring; days before the heart
/// began are faint outlines. Tapping a day says what it held, in one line:
/// no score, no red, no cross.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../app/components/charts/reading_grid.dart' show gridStart;
import '../../app/theme.dart';
import '../../data/light.dart';
import '../../l10n/l10n.dart';

/// What a day held, for the line under the calendar.
typedef DayHeld = ({int prayers, DayDeeds deeds});

class LightCalendar extends StatefulWidget {
  const LightCalendar({super.key, required this.reading, required this.heldOn, required this.semanticLabel});

  final LightReading reading;

  /// What [day] held: the prayers noted and the deeds the light counted.
  final DayHeld Function(DateTime day) heldOn;

  /// One label for the whole calendar.
  final String semanticLabel;

  static const weeks = 5;

  /// A day's dot, and the ring around today's.
  static const dot = 14.0;
  static const ring = 22.0;

  /// The dot's strength by the light it ended at: never empty once the
  /// heart began, so a quiet day still shows as a day.
  static double alphaOf(double level) => switch (LightState.of(level)) {
        LightState.veiled => 0.22,
        LightState.clearing => 0.42,
        LightState.clear => 0.62,
        LightState.shining => 0.82,
        LightState.luminous => 1,
      };

  @override
  State<LightCalendar> createState() => _LightCalendarState();
}

class _LightCalendarState extends State<LightCalendar> {
  DateTime? _selected;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final material = MaterialLocalizations.of(context);
    final firstDay = material.firstDayOfWeekIndex;
    final today = widget.reading.day;
    final selected = _selected ?? today;
    final first = gridStart(today, LightCalendar.weeks, firstDay);
    final caption = RubricText.caption.copyWith(color: c.inkSecondary);

    Widget cell(DateTime day) {
      if (day.isAfter(today)) return const Expanded(child: SizedBox(height: 48));
      final level = widget.reading.ends[day];
      final isToday = day == today;
      final isSelected = day == selected;
      return Expanded(
        child: GestureDetector(
          key: ValueKey('light-day-${day.month}-${day.day}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _selected = day),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            margin: const EdgeInsets.all(1),
            decoration: BoxDecoration(
              color: isSelected ? c.surfaceRaised : null,
              borderRadius: BorderRadius.circular(RubricRadius.sm),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox.square(
                  dimension: LightCalendar.ring,
                  child: CustomPaint(
                    painter: _DayPainter(
                      fill: level == null ? null : c.nur.withValues(alpha: LightCalendar.alphaOf(level)),
                      outline: level == null ? c.hairline : null,
                      ring: isToday ? c.ink : null,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${day.day}',
                  style: RubricText.caption.copyWith(
                    fontSize: 11,
                    height: 1.2,
                    color: isToday || isSelected ? c.ink : c.inkSecondary,
                    fontWeight: isToday ? FontWeight.w600 : null,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final held = widget.heldOn(selected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          label: widget.semanticLabel,
          child: ExcludeSemantics(
            child: Column(
              children: [
                Row(
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Text(
                          material.narrowWeekdays[(firstDay + i) % 7],
                          textAlign: TextAlign.center,
                          style: caption.copyWith(fontSize: 11),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: RubricSpace.s1),
                for (var w = 0; w < LightCalendar.weeks; w++)
                  Row(
                    children: [
                      for (var i = 0; i < 7; i++) cell(DateTime(first.year, first.month, first.day + w * 7 + i)),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: RubricSpace.s2),
        Semantics(
          liveRegion: true,
          child: Text(dayLine(l, selected, held), textAlign: TextAlign.center, style: caption.copyWith(color: c.ink)),
        ),
      ],
    );
  }
}

/// "Thursday, December 3 · 4 prayers · 2 pages · morning adhkar"; a quiet
/// day is "nothing noted".
String dayLine(AppLocalizations l, DateTime day, DayHeld held) {
  final d = held.deeds;
  final r = d.remembrance;
  final parts = [
    if (held.prayers > 0) l.heartDayPrayerCount(held.prayers),
    if (d.taraweeh) l.heartTaraweeh else if (d.pages > 0) l.pagesCount(d.pages),
    if (r.morning > 0 && r.evening > 0)
      l.heartDayAdhkarBoth
    else if (r.morning > 0)
      l.heartDayAdhkarMorning
    else if (r.evening > 0)
      l.heartDayAdhkarEvening
    else if (r.other)
      l.heartDayAdhkarOther,
  ];
  return [
    DateFormat.MMMMEEEEd(l.localeName).format(day),
    if (parts.isEmpty) l.heartDayNothing else ...parts,
  ].join(' · ');
}

class _DayPainter extends CustomPainter {
  _DayPainter({this.fill, this.outline, this.ring});

  final Color? fill;
  final Color? outline;
  final Color? ring;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    const r = LightCalendar.dot / 2;
    if (fill != null) canvas.drawCircle(center, r, Paint()..color = fill!);
    if (outline != null) {
      canvas.drawCircle(
        center,
        r - 0.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = outline!,
      );
    }
    if (ring != null) {
      canvas.drawCircle(
        center,
        LightCalendar.ring / 2 - 0.75,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = ring!,
      );
    }
  }

  @override
  bool shouldRepaint(_DayPainter old) => old.fill != fill || old.outline != outline || old.ring != ring;
}
