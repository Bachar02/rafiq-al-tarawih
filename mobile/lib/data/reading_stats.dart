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
/// A run is days with reading in a row, nothing else (the owner, PLAN.md
/// §47.9): a day without reading ends it, whatever the reason. Today not
/// read yet does not, as the day is not over.
class ReadingStats {
  ReadingStats(ReadingLog log, ReadingLog pending, DateTime now) : today = dateOnly(now) {
    for (final source in [log, pending]) {
      for (final e in source.days.entries) {
        final day = ReadingLog.parseDay(e.key);
        if (day != null && e.value.isNotEmpty) (_pages[day] ??= <int>{}).addAll(e.value);
      }
    }
  }

  final DateTime today;
  final _pages = <DateTime, Set<int>>{};

  int pagesOn(DateTime day) => _pages[dateOnly(day)]?.length ?? 0;

  bool get readToday => pagesOn(today) > 0;

  /// The run of days read in a row ending on [end]: its length and first day.
  ({int read, DateTime? start}) _runFrom(DateTime end) {
    var read = 0;
    DateTime? start;
    for (var day = end; pagesOn(day) > 0; day = previousDay(day)) {
      read++;
      start = day;
    }
    return (read: read, start: start);
  }

  ({int read, DateTime? start}) get _current => _runFrom(readToday ? today : previousDay(today));

  /// Days read in a row up to today. Today not read yet does not end the
  /// run: the day is not over.
  int get currentRun => _current.read;

  /// The first day of the current run (null without one).
  DateTime? get currentRunStart => _current.start;

  /// The longest run in the log (which keeps about a year).
  int get bestRun {
    var best = 0;
    for (final day in _pages.keys) {
      // Only from a run's last day: each run counted once.
      if (pagesOn(nextDay(day)) > 0) continue;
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
