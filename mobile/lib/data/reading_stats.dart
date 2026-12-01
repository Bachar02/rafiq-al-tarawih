/// What the reading chart shows, computed from the daily reading log.
library;

import 'khatm.dart' show dateOnly;
import 'reading_store.dart';

/// The chart's shade for a day's pages: 0 none, then 1–4, 5–9, 10–19, and
/// 20 or more (a juz).
int readingLevel(int pages) => pages <= 0
    ? 0
    : pages < 5
        ? 1
        : pages < 10
            ? 2
            : pages < 20
                ? 3
                : 4;

/// The day before [day] (calendar arithmetic, safe across daylight saving).
DateTime previousDay(DateTime day) => DateTime(day.year, day.month, day.day - 1);

/// The day after [day].
DateTime nextDay(DateTime day) => DateTime(day.year, day.month, day.day + 1);

/// A span of time the user paused reminders: [from] inclusive, [to]
/// exclusive (PLAN.md §44, D5).
typedef PauseSpan = ({DateTime from, DateTime to});

/// Pages read per day, and the runs and totals the chart shows.
///
/// A day's pages are those counted in the log plus those still waiting for
/// review, once each: the same number as "Today" in the reader bar.
///
/// A run (PLAN.md §44, D4) is days with reading, kept by one rest day in
/// any seven: a day without reading does not end it unless another such
/// day is within the six days around it. A day touched by a pause the user
/// asked for ([paused]) is neither: the run passes over it. The run's
/// length counts the days read; [currentRest] the rest days in it.
class ReadingStats {
  ReadingStats(ReadingLog log, ReadingLog pending, DateTime now, {this.paused = const []}) : today = dateOnly(now) {
    for (final source in [log, pending]) {
      for (final e in source.days.entries) {
        final day = ReadingLog.parseDay(e.key);
        if (day != null && e.value.isNotEmpty) (_pages[day] ??= <int>{}).addAll(e.value);
      }
    }
  }

  final DateTime today;
  final List<PauseSpan> paused;
  final _pages = <DateTime, Set<int>>{};

  /// Two rest days are at least this many days apart ("one in any seven").
  static const restEvery = 7;

  int pagesOn(DateTime day) => _pages[dateOnly(day)]?.length ?? 0;

  bool get readToday => pagesOn(today) > 0;

  bool _pausedOn(DateTime day) => paused.any((p) => p.from.isBefore(nextDay(day)) && p.to.isAfter(day));

  /// The run whose latest day is [end] (read, or a rest day): days read and
  /// rest days in it.
  ({int read, int rest, DateTime? start}) _runFrom(DateTime end) {
    if (_pages.isEmpty) return (read: 0, rest: 0, start: null);
    final first = _pages.keys.reduce((a, b) => a.isBefore(b) ? a : b);
    var read = 0, rest = 0;
    DateTime? lastRest, start;
    final tentative = <DateTime>[];
    for (var day = end; !day.isBefore(first); day = previousDay(day)) {
      if (pagesOn(day) > 0) {
        read++;
        start = day;
        rest += tentative.length;
        if (tentative.isNotEmpty) lastRest = tentative.last;
        tentative.clear();
      } else if (!_pausedOn(day)) {
        final later = tentative.isNotEmpty ? tentative.last : lastRest;
        if (later != null && later.difference(day).inDays.abs() < restEvery) break;
        tentative.add(day);
      }
    }
    return (read: read, rest: rest, start: start);
  }

  ({int read, int rest, DateTime? start}) get _current => _runFrom(readToday ? today : previousDay(today));

  /// Days read in the run up to today. Today not read yet does not end the
  /// run: the day is not over (and yesterday may be its rest day).
  int get currentRun => _current.read;

  /// The first day read of the current run (null without one): with the
  /// rest days, the run is no longer its length back from today.
  DateTime? get currentRunStart => _current.start;

  /// Rest days in the current run.
  int get currentRest => _current.read == 0 ? 0 : _current.rest;

  /// The longest run in the log (which keeps about a year), in days read.
  int get bestRun {
    var best = 0;
    for (final day in _pages.keys) {
      final run = _runFrom(day).read;
      if (run > best) best = run;
    }
    return best;
  }

  int get daysThisYear => _pages.keys.where((d) => d.year == today.year && !d.isAfter(today)).length;

  int get pagesThisMonth => _pages.entries
      .where((e) => e.key.year == today.year && e.key.month == today.month)
      .fold(0, (n, e) => n + e.value.length);

  /// Days read from [first] to today.
  int daysSince(DateTime first) => _pages.keys.where((d) => !d.isBefore(first) && !d.isAfter(today)).length;
}
