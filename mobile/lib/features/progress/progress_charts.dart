/// The progress screen's charts (PLAN.md §53.8): one year grid, swiped or
/// tapped between Consistency (each day's prayers, Quran and adhkar, as the
/// heart weighs them), Reading (pages) and Prayers (prayers noted). The same
/// squares and shades for all three: a day is ink at rising strength, an
/// empty cell is only a day without, never a mark.
library;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../app/components/charts/chart_tokens.dart';
import '../../app/components/charts/reading_grid.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/light.dart';
import '../../data/salah_log.dart';
import '../../l10n/l10n.dart';
import '../heart/heart_calendar.dart' show dayLine;
import '../heart/heart_controller.dart';

enum ProgressChart { consistency, reading, prayers }

/// The charts shown, in order. Consistency and Prayers come from the heart:
/// with the heart hidden, Consistency goes and Reading is first; Prayers
/// stays while prayers were ever noted (they are the user's own record).
List<ProgressChart> progressCharts({required bool heartShown, required SalahLog salah}) => [
      if (heartShown) ProgressChart.consistency,
      ProgressChart.reading,
      if (heartShown || salah.since != null || salah.firstNoted != null) ProgressChart.prayers,
    ];

/// A day's Consistency shade: nothing noted 0, then by the day's score
/// ([DayDeeds.score], the light's own weights) in four steps. A day with any
/// deed is never empty.
int consistencyLevel(DayDeeds d) {
  if (!d.any) return 0;
  final s = d.score;
  return s < 0.25
      ? 1
      : s < 0.5
          ? 2
          : s < 0.8
              ? 3
              : 4;
}

/// A day's Prayers shade by the prayers noted: 1–2, 3, 4, all five.
int prayersLevel(int noted) => noted <= 0
    ? 0
    : noted < 3
        ? 1
        : noted == 3
            ? 2
            : noted == 4
                ? 3
                : 4;

/// The charts in their panel, the chosen day's line under them, and the
/// legend. [selected] is the day whose line is shown, shared by the charts.
class ProgressCharts extends ConsumerStatefulWidget {
  const ProgressCharts({super.key, required this.selected, required this.onDay});

  final DateTime selected;
  final ValueChanged<DateTime> onDay;

  static const weeks = ChartTokens.screenWeeks;

  /// The grid's height with its month row ([ReadingGrid]).
  static const gridHeight = 7 * (ChartTokens.cell + ChartTokens.cellGap) - ChartTokens.cellGap + 18;

  @override
  ConsumerState<ProgressCharts> createState() => _ProgressChartsState();
}

class _ProgressChartsState extends ConsumerState<ProgressCharts> with TickerProviderStateMixin {
  TabController? _tabs;
  List<ProgressChart> _charts = const [];

  /// A drag past a grid's edge switches chart once it goes this far.
  static const _swipe = 32.0;
  double _overscroll = 0;

  /// Each day's deeds for the Consistency grid, worked out once per inputs.
  LightInputs? _inputs;
  final Map<DateTime, DayDeeds> _deeds = {};

  @override
  void dispose() {
    _tabs?.dispose();
    super.dispose();
  }

  /// A new set of charts (the heart shown or hidden): a new controller, on
  /// the chart shown before if it is still there.
  void _sync(List<ProgressChart> charts) {
    if (_tabs != null && listEquals(charts, _charts)) return;
    final old = _tabs;
    final was = old == null ? null : _charts[old.index];
    // Let go once the tab bar has moved to the new one.
    if (old != null) WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    _charts = charts;
    final index = was == null ? 0 : charts.indexOf(was);
    _tabs = TabController(length: charts.length, vsync: this, initialIndex: index < 0 ? 0 : index)
      ..addListener(() => setState(() {}));
  }

  DayDeeds _deedsOn(LightInputs inputs, DateTime day) {
    if (!identical(inputs, _inputs)) {
      _inputs = inputs;
      _deeds.clear();
    }
    return _deeds.putIfAbsent(day, () => inputs.deedsOn(day));
  }

  /// A grid dragged past its edge: on to the next chart (or back to the one
  /// before), as a swipe anywhere else would.
  bool _onOverscroll(OverscrollNotification n) {
    final drag = n.dragDetails;
    final tabs = _tabs;
    if (drag == null || tabs == null || tabs.indexIsChanging) return false;
    _overscroll += drag.delta.dx;
    if (_overscroll.abs() < _swipe) return false;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // The finger moving towards the start reveals what comes next.
    final next = rtl ? _overscroll > 0 : _overscroll < 0;
    _overscroll = 0;
    final target = tabs.index + (next ? 1 : -1);
    if (target >= 0 && target < tabs.length) tabs.animateTo(target);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final stats = ref.watch(readingStatsProvider);
    final salah = ref.watch(salahProvider);
    final heartShown = ref.watch(heartShownProvider);
    final inputs = heartShown ? ref.watch(lightInputsProvider) : null;
    _sync(progressCharts(heartShown: heartShown, salah: salah));
    final tabs = _tabs!;
    final chart = _charts[tabs.index];
    final caption = RubricText.caption.copyWith(color: c.inkSecondary);
    final firstDay = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    final start = gridStart(stats.today, ProgressCharts.weeks, firstDay);
    final days = [
      for (var d = start; !d.isAfter(stats.today); d = DateTime(d.year, d.month, d.day + 1)) d,
    ];

    Widget grid(ProgressChart chart) {
      final Widget child = switch (chart) {
        ProgressChart.reading => ReadingGrid(
            stats: stats,
            weeks: ProgressCharts.weeks,
            months: true,
            selected: widget.selected,
            semanticLabel: l.semReadingGrid(ProgressCharts.weeks, l.daysWithReading(stats.daysSince(start))),
            onDay: widget.onDay,
          ),
        ProgressChart.consistency => ReadingGrid.days(
            lastDay: stats.today,
            levelOf: (d) => consistencyLevel(_deedsOn(inputs, d)),
            hollowOn: (d) => _deedsOn(inputs, d).held,
            data: inputs!,
            weeks: ProgressCharts.weeks,
            months: true,
            selected: widget.selected,
            semanticLabel: l.semConsistencyGrid(
              ProgressCharts.weeks,
              l.daysWithDeeds(days.where((d) => _deedsOn(inputs, d).any).length),
            ),
            onDay: widget.onDay,
          ),
        ProgressChart.prayers => ReadingGrid.days(
            lastDay: stats.today,
            levelOf: (d) => prayersLevel(salah.on(d).length),
            hollowOn: salah.excusedOn,
            data: salah,
            weeks: ProgressCharts.weeks,
            months: true,
            selected: widget.selected,
            semanticLabel: l.semPrayersGrid(
              ProgressCharts.weeks,
              l.heartDayPrayerCount(days.fold(0, (n, d) => n + salah.on(d).length)),
            ),
            onDay: widget.onDay,
          ),
      };
      // Opens on today's end; older weeks scroll into view. Past either end,
      // the drag moves to the next chart.
      return NotificationListener<OverscrollNotification>(
        onNotification: _onOverscroll,
        child: NotificationListener<ScrollEndNotification>(
          onNotification: (_) {
            _overscroll = 0;
            return false;
          },
          child: SingleChildScrollView(
            key: PageStorageKey('progress-grid-${chart.name}'),
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: child,
          ),
        ),
      );
    }

    final day = widget.selected;
    final line = switch (chart) {
      ProgressChart.reading => l.dayPages(_dayName(l, day), l.pagesCount(stats.pagesOn(day))),
      ProgressChart.consistency => dayLine(l, day, (prayers: salah.on(day).length, deeds: _deedsOn(inputs!, day))),
      ProgressChart.prayers => [
          _dayName(l, day),
          if (salah.excusedOn(day))
            l.heartExcused
          else if (salah.on(day).isEmpty)
            l.heartDayNothing
          else
            l.heartDayPrayerCount(salah.on(day).length),
        ].join(' · '),
    };

    return DecoratedBox(
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(RubricRadius.md)),
      child: Padding(
        padding: const EdgeInsets.all(RubricSpace.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_charts.length > 1) ...[
              // Each tab as wide as its label, from the start: "Consistency"
              // whole on a 360 dp phone; with large text the tabs scroll.
              TabBar(
                controller: tabs,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelPadding: const EdgeInsetsDirectional.only(end: RubricSpace.s6),
                tabs: [for (final c in _charts) Tab(text: _title(l, c))],
              ),
              const SizedBox(height: RubricSpace.s3),
              if (_explanation(l, chart) case final text?) ...[
                Text(text, style: caption),
                const SizedBox(height: RubricSpace.s3),
              ],
            ],
            SizedBox(
              height: ProgressCharts.gridHeight,
              child: _charts.length == 1
                  ? grid(_charts.single)
                  : TabBarView(controller: tabs, children: [for (final c in _charts) grid(c)]),
            ),
            const SizedBox(height: RubricSpace.s3),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: RubricSpace.s4,
              runSpacing: RubricSpace.s2,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(line, style: RubricText.label.copyWith(color: c.ink)),
                ),
                ChartLegend(excused: chart == ProgressChart.prayers),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _title(AppLocalizations l, ProgressChart chart) => switch (chart) {
      ProgressChart.consistency => l.chartConsistency,
      ProgressChart.reading => l.chartReading,
      ProgressChart.prayers => l.chartPrayers,
    };

String? _explanation(AppLocalizations l, ProgressChart chart) => switch (chart) {
      ProgressChart.consistency => l.chartConsistencyCaption,
      ProgressChart.reading => null,
      ProgressChart.prayers => l.chartPrayersCaption,
    };

/// The day as the reading chart has always said it.
String _dayName(AppLocalizations l, DateTime day) => DateFormat.MMMEd(l.localeName).format(day);

/// Less ▢▢▢▢▢ More: the five shades; with [excused], the hollow square too.
class ChartLegend extends StatelessWidget {
  const ChartLegend({super.key, this.excused = false});

  final bool excused;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final caption = RubricText.caption.copyWith(color: c.inkSecondary);
    final shades = readingShades(c);
    Widget square(Color? fill, {Color? outline}) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1.5),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fill,
              border: outline == null ? null : Border.all(color: outline, width: 1.5),
              borderRadius: BorderRadius.circular(3),
            ),
            child: const SizedBox(width: 12, height: 12),
          ),
        );
    // Wraps rather than overflowing with large system text.
    return ExcludeSemantics(
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: RubricSpace.s1,
        children: [
          Text(l.chartLess, style: caption),
          const SizedBox(width: RubricSpace.s1),
          for (final shade in shades) square(shade),
          const SizedBox(width: RubricSpace.s1),
          Text(l.chartMore, style: caption),
          // The hollow square and its words wrap together.
          if (excused)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: RubricSpace.s3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  square(null, outline: shades[2]),
                  const SizedBox(width: RubricSpace.s1),
                  Flexible(child: Text(l.heartExcused, style: caption)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
