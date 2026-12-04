/// The home-screen widget's three sizes, drawn in Flutter from a snapshot
/// (PLAN.md §45.2): the look the owner approves, and the spec the Android
/// renderer reproduces. Built only from what the snapshot says and the
/// rules of test/golden/glance/README.md (today's entry, the next prayer by
/// the clock), from the app's own chart pieces.
///
/// Plain widgets, without providers, so the goldens can pump them with any
/// snapshot. The colours are the theme's [ChartTokens]; the direction is the
/// snapshot's.
library;

import 'package:flutter/material.dart';

import '../../app/components/charts/chart_tokens.dart';
import '../../app/components/charts/khatm_bar.dart';
import '../../app/components/charts/reading_grid.dart';
import '../../app/components/charts/week_bars.dart';
import '../../app/theme.dart';
import '../progress/today_card.dart' show glanceRing;
import 'glance_snapshot.dart';

/// Sizes of the mocks, in dp: a common launcher's 2×2, 4×2 and 4×4 cells.
abstract final class GlanceSizes {
  static const small = Size(170, 170);
  static const medium = Size(360, 170);
  static const large = Size(360, 420);

  /// Android 12's widget corners.
  static const radius = 20.0;
  static const padding = 14.0;
}

/// The widget's text styles (sp), shared by the three sizes.
TextStyle _text(ChartTokens t, double size, {bool ink = false, int weight = 400}) =>
    RubricText.caption.weighted(weight).copyWith(fontSize: size, height: 1.3, color: ink ? t.ink : t.inkSecondary);

/// The frame every size shares: the surface, the corners, the padding, the
/// snapshot's direction, and the idle face when there is no entry for now.
class _GlanceFrame extends StatelessWidget {
  const _GlanceFrame({required this.snapshot, required this.now, required this.size, required this.builder});

  final GlanceSnapshot snapshot;
  final DateTime now;
  final Size size;
  final Widget Function(BuildContext context, ChartTokens t, GlanceDay day) builder;

  @override
  Widget build(BuildContext context) {
    final t = ChartTokens.of(context.colors);
    final day = snapshot.dayOf(now);
    return Directionality(
      textDirection: snapshot.dir,
      child: Semantics(
        container: true,
        label: day?.say ?? '${snapshot.idleTitle}. ${snapshot.idleDetail}',
        excludeSemantics: true,
        child: Container(
          width: size.width,
          height: size.height,
          padding: const EdgeInsets.all(GlanceSizes.padding),
          decoration: BoxDecoration(color: t.surface, borderRadius: BorderRadius.circular(GlanceSizes.radius)),
          // A home screen is not a Material page: no inherited text decoration.
          child: DefaultTextStyle(
            style: _text(t, 12).copyWith(decoration: TextDecoration.none),
            child:
                day == null ? _Idle(snapshot: snapshot, t: t) : Builder(builder: (context) => builder(context, t, day)),
          ),
        ),
      ),
    );
  }
}

/// Past the snapshot's last day: where to continue, nothing counted.
class _Idle extends StatelessWidget {
  const _Idle({required this.snapshot, required this.t});

  final GlanceSnapshot snapshot;
  final ChartTokens t;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(snapshot.idleTitle,
                textAlign: TextAlign.center, maxLines: 1, style: _text(t, 15, ink: true, weight: 500)),
            const SizedBox(height: 4),
            Text(
              snapshot.idleDetail,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _text(t, 12),
            ),
          ],
        ),
      );
}

/// The 7 bars at the widget's size: narrow names, no counts.
Widget _bars(GlanceBars bars, double height) => WeekBars(
      pages: bars.pages,
      levels: bars.levels,
      labels: bars.labels,
      goal: bars.goal,
      height: height,
      counts: false,
      labelSize: 11,
    );

/// One line of 12 sp, ink-secondary.
Widget _line(ChartTokens t, String text, {TextAlign align = TextAlign.start}) =>
    Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: align, style: _text(t, 12));

/// The next prayer at [now]: the entry's first still to come, else the next
/// entry's first (README: what Android decides).
GlancePrayer? _next(GlanceSnapshot snapshot, GlanceDay day, DateTime now) {
  final i = snapshot.days.indexOf(day);
  return day.nextPrayer(now, tomorrow: i >= 0 && i + 1 < snapshot.days.length ? snapshot.days[i + 1] : null);
}

/// The prayer after the next one (PLAN.md §47.4): the same rule a minute
/// after it began.
GlancePrayer? _after(GlanceSnapshot snapshot, GlanceDay day, GlancePrayer next) =>
    _next(snapshot, day, next.at.add(const Duration(seconds: 1)));

/// "Dhuhr 12:09": the next prayer, in ink and weight; the rest in
/// secondary ink.
TextSpan _prayerSpan(ChartTokens t, GlancePrayer p, {required bool next, double size = 13}) => TextSpan(
      text: '${p.name} ${p.time}',
      style: _text(t, size, ink: next, weight: next ? 600 : 400)
          .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
    );

/// The medium widget's prayer row: the next prayer, then the one after it;
/// with [countdown], Android's own countdown between them (what a
/// `Chronometer` counting down draws: hours, minutes, seconds).
class _PrayerRow extends StatelessWidget {
  const _PrayerRow(
      {required this.next, required this.after, required this.t, required this.now, this.countdown = false});

  final GlancePrayer next;
  final GlancePrayer? after;
  final ChartTokens t;
  final DateTime now;
  final bool countdown;

  @override
  Widget build(BuildContext context) {
    String clock(Duration d) =>
        '${d.inHours}:${(d.inMinutes % 60).toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
    return Text.rich(
      TextSpan(children: [
        _prayerSpan(t, next, next: true),
        if (countdown) TextSpan(text: '  ${clock(next.at.difference(now))}', style: _text(t, 12)),
        if (after != null) ...[
          TextSpan(text: '   ·   ', style: _text(t, 12)),
          _prayerSpan(t, after!, next: false, size: 12),
        ],
      ]),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// 2×2: the ring; under it the next prayer and its time when a place is
/// known (PLAN.md §47.4), else the run.
class GlanceSmallPreview extends StatelessWidget {
  const GlanceSmallPreview({super.key, required this.snapshot, required this.now});

  final GlanceSnapshot snapshot;
  final DateTime now;

  @override
  Widget build(BuildContext context) => _GlanceFrame(
        snapshot: snapshot,
        now: now,
        size: GlanceSizes.small,
        builder: (context, t, day) {
          final next = _next(snapshot, day, now);
          return Column(
            children: [
              glanceRing(day.ring, size: 96),
              const SizedBox(height: 6),
              Expanded(
                child: next == null
                    ? Text(
                        day.run,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _text(t, 12),
                      )
                    : Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text.rich(
                          _prayerSpan(t, next, next: true, size: 14),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
              ),
            ],
          );
        },
      );
}

/// 4×2: the ring; the run, the week and the prayers beside it (the next in
/// ink and weight, the one after it quieter: PLAN.md §47.4); where to
/// continue under both.
class GlanceMediumPreview extends StatelessWidget {
  const GlanceMediumPreview({super.key, required this.snapshot, required this.now, this.countdown = false});

  final GlanceSnapshot snapshot;
  final DateTime now;

  /// The countdown variant, for the owner to compare (not built natively
  /// unless chosen).
  final bool countdown;

  @override
  Widget build(BuildContext context) => _GlanceFrame(
        snapshot: snapshot,
        now: now,
        size: GlanceSizes.medium,
        builder: (context, t, day) {
          final next = _next(snapshot, day, now);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Row(
                  children: [
                    glanceRing(day.ring, size: 104),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(day.run,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _text(t, 13, ink: true, weight: 500)),
                          const SizedBox(height: 4),
                          _bars(day.bars, 56),
                          const SizedBox(height: 4),
                          if (next == null)
                            _line(t, snapshot.text.setPlace)
                          else
                            _PrayerRow(
                              next: next,
                              after: _after(snapshot, day, next),
                              t: t,
                              now: now,
                              countdown: countdown,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              _line(t, day.resume),
            ],
          );
        },
      );
}

/// 4×4: the title and the place; the ring, the run and the week; the weeks
/// grid; the khatm and, in Ramadan, Taraweeh; the day's five prayers, the
/// next in ink; where to continue.
class GlanceLargePreview extends StatelessWidget {
  const GlanceLargePreview({super.key, required this.snapshot, required this.now});

  final GlanceSnapshot snapshot;
  final DateTime now;

  @override
  Widget build(BuildContext context) => _GlanceFrame(
        snapshot: snapshot,
        now: now,
        size: GlanceSizes.large,
        builder: (context, t, day) {
          final next = _next(snapshot, day, now);
          final prayers = day.prayers;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(snapshot.text.title,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: _text(t, 15, ink: true, weight: 500)),
                  ),
                  // The place goes with the prayers: hidden without them.
                  if (prayers != null && snapshot.place != null) ...[
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      // At the end, beside the title; a long name is cut, not the title.
                      constraints: const BoxConstraints(maxWidth: 160),
                      child: _line(t, snapshot.place!, align: TextAlign.end),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  glanceRing(day.ring, size: 104),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(day.run,
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: _text(t, 13, ink: true, weight: 500)),
                        const SizedBox(height: 6),
                        _bars(day.bars, 48),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // The weeks take the room left, scaled to fit it.
              Expanded(
                child: FittedBox(
                  child: ReadingGrid.levels(
                    levels: day.grid.levels,
                    weeks: day.grid.weeks,
                    today: day.grid.today,
                    semanticLabel: '',
                  ),
                ),
              ),
              if (day.khatm case final khatm?) ...[
                const SizedBox(height: 10),
                MeterBar(
                  fill: khatm.fill,
                  label: snapshot.text.khatm,
                  text: khatm.text,
                  detail: khatm.detail,
                  fontSize: 12,
                ),
              ],
              if (day.taraweeh case final taraweeh?) ...[
                const SizedBox(height: 8),
                MeterBar(fill: taraweeh.fill, label: taraweeh.text, fontSize: 12),
              ],
              const SizedBox(height: 10),
              if (prayers == null)
                _line(t, snapshot.text.setPlace)
              else
                Row(
                  children: [
                    for (final p in prayers)
                      Expanded(child: _PrayerCell(prayer: p, next: next != null && p.at == next.at, t: t)),
                  ],
                ),
              const SizedBox(height: 8),
              _line(t, day.resume),
            ],
          );
        },
      );
}

/// A prayer's name over its time; the next one in ink.
class _PrayerCell extends StatelessWidget {
  const _PrayerCell({required this.prayer, required this.next, required this.t});

  final GlancePrayer prayer;
  final bool next;
  final ChartTokens t;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(prayer.name,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: _text(t, 11, ink: next, weight: next ? 500 : 400)),
          // "12:09 PM" in a 12-hour phone: smaller, never cut (as the widget's cells).
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(prayer.time, maxLines: 1, style: _text(t, 13, ink: next, weight: next ? 500 : 400)),
          ),
        ],
      );
}
