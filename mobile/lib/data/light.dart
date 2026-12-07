/// The heart's light (PLAN.md §46): a gentle reflection of what the user
/// noted, worked out from the records each time it is asked for. Nothing
/// here is stored, so it cannot drift from the records and a restored
/// backup is right at once.
///
/// A day's deeds give a score from 0 to 1 (salah 55%, Quran 30%, dhikr
/// 15%); a day's Quran counts against the target it had that day
/// (PLAN.md §52.1), so a goal raised later dims no earlier day. At the end
/// of a day the light moves toward that day's score: up by a quarter of the
/// gap, down by 15% of it, never below [LightModel.floor]: slow to rise,
/// gentle to fall (PLAN.md §52.2).
///
/// During the day ([LightModel.today]) every deed adds to it, by its share
/// of a full day: the first prayer noted already shows, and a full day ends
/// where the day's step puts it. It only brightens; a quieter day shows the
/// next morning. Excused days and the user's pauses hold it where it was.
///
/// The light's day is the prayer day, Fajr to Fajr (PLAN.md §47.1), so a
/// prayer noted after midnight moves the light as it would in the evening.
/// Noting a deed never dims it, taking it back returns it exactly where it
/// was, and the order of notes does not matter (the invariant tests in
/// `test/data/light_test.dart`).
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'adhkar.dart' show AdhkarHistory, DhikrDay;
import 'khatm.dart' show dateOnly, daysBetween, parseDayKey;
import 'reading_stats.dart' show PauseSpan, nextDay, previousDay;
import 'reading_store.dart' show ReadingLog;
import 'salah_log.dart';

/// The light in words, for the card, the sentence and screen readers: the
/// owner's set (PLAN.md §47.3), veiled, then clearing, clear, shining,
/// luminous. They describe the light, never the person.
enum LightState {
  veiled,
  clearing,
  clear,
  shining,
  luminous;

  static LightState of(double level) => level < 0.3
      ? veiled
      : level < 0.5
          ? clearing
          : level < 0.7
              ? clear
              : level < LightModel.luminous
                  ? shining
                  : luminous;
}

/// What one day held.
@immutable
class DayDeeds {
  const DayDeeds({
    this.salah = 0,
    this.salahOptional = false,
    this.quran = 0,
    this.dhikr = 0,
    this.held = false,
    this.pages = 0,
    this.taraweeh = false,
    this.remembrance = DhikrDay.none,
  });

  /// Prayers noted of five.
  final double salah;

  /// On and before the day the user first noted a prayer ([SalahLog.since]):
  /// the day counts the better of with and without the salah, so not noting
  /// is never read as not praying, and the first prayer noted (or taken
  /// back) can never dim the light (PLAN.md §47.1).
  final bool salahOptional;

  /// Pages against the day's target, or a Taraweeh night (1).
  final double quran;

  /// [DhikrDay.score].
  final double dhikr;

  /// Excused, or a pause the user asked for: the light holds.
  final bool held;

  /// What the screens say of the day: the pages read, a Taraweeh night, the
  /// adhkar ([quran] and [dhikr] are worked out from them).
  final int pages;
  final bool taraweeh;
  final DhikrDay remembrance;

  static const wSalah = 0.55, wQuran = 0.30, wDhikr = 0.15;

  double get score {
    final full = wSalah * salah + wQuran * quran + wDhikr * dhikr;
    if (!salahOptional) return full;
    return math.max(full, (wQuran * quran + wDhikr * dhikr) / (wQuran + wDhikr));
  }

  bool get any => salah > 0 || quran > 0 || dhikr > 0;
}

/// Everything the light is made from, as the app holds it.
@immutable
class LightInputs {
  const LightInputs({
    this.salah = SalahLog.empty,
    this.adhkar = AdhkarHistory.empty,
    this.log = const ReadingLog(),
    this.pending = const ReadingLog(),
    this.quranTarget = LightModel.defaultTarget,
    this.targetDay,
    this.quranTargets = const {},
    this.earlierTarget,
    this.taraweehNights = const {},
    this.paused = const [],
  });

  final SalahLog salah;
  final AdhkarHistory adhkar;

  /// Pages counted, and those still waiting for review (counted once).
  final ReadingLog log;
  final ReadingLog pending;

  /// Pages that make a full day of Quran on [targetDay] and after: the
  /// khatm's target for that day, else the daily goal, else
  /// [LightModel.defaultTarget].
  final int quranTarget;

  /// The day [quranTarget] is for: each day before it keeps its own target
  /// (PLAN.md §52), so raising the goal or starting a khatm never dims the
  /// days before. Null: [quranTarget] is every day's.
  final DateTime? targetDay;

  /// The targets earlier days had ([QuranTargets.days]), by day key.
  final Map<String, int> quranTargets;

  /// An earlier day with no target kept: the best the app knows of it
  /// ([QuranTargets.before]); null: [quranTarget].
  final int? earlierTarget;

  /// The pages that made a full day of Quran on [day].
  int targetOn(DateTime day) {
    final current = targetDay;
    if (current != null && !dateOnly(day).isBefore(current)) return quranTarget;
    return quranTargets[ReadingLog.dayKey(day)] ?? earlierTarget ?? quranTarget;
  }

  /// Taraweeh nights with something heard or set (their date keys).
  final Set<String> taraweehNights;

  /// The user's pauses of reminders.
  final List<PauseSpan> paused;

  /// The deeds of the light's [day]: its prayers (a prayer day), and the
  /// Quran and adhkar of that date. With [night] (the date after midnight,
  /// before Fajr), what was read and said since midnight shows in it too:
  /// they keep their own date and count there again once Fajr opens it.
  DayDeeds deedsOn(DateTime day, {DateTime? night}) {
    final dates = [day, if (night != null && night != day) night];
    final pages = {
      for (final d in dates) ...[...log.on(d), ...pending.on(d)],
    }.length;
    final taraweeh = dates.any((d) => taraweehNights.contains(ReadingLog.dayKey(d)));
    var said = adhkar.on(day);
    for (final d in dates.skip(1)) {
      final more = adhkar.on(d);
      said = DhikrDay(
        morning: math.max(said.morning, more.morning),
        evening: math.max(said.evening, more.evening),
        other: said.other || more.other,
      );
    }
    final paused = this.paused.any((p) => p.from.isBefore(nextDay(day)) && p.to.isAfter(day));
    final since = salah.since;
    return DayDeeds(
      salah: salah.on(day).length / 5,
      salahOptional: since == null || !day.isAfter(since),
      quran: taraweeh ? 1 : math.min(1, pages / math.max(1, targetOn(day))),
      dhikr: said.score,
      held: salah.excusedOn(day) || paused,
      pages: pages,
      taraweeh: taraweeh,
      remembrance: said,
    );
  }

  /// The first day anything was recorded, if any.
  DateTime? get firstData {
    DateTime? first;
    void see(String key) {
      final day = parseDayKey(key);
      if (day != null && (first == null || day.isBefore(first!))) first = day;
    }

    for (final m in [log.days, pending.days, salah.days]) {
      for (final e in m.entries) {
        if (e.value.isNotEmpty) see(e.key);
      }
    }
    adhkar.days.keys.forEach(see);
    taraweehNights.forEach(see);
    return first;
  }
}

/// The light as of a moment.
@immutable
class LightReading {
  const LightReading({
    required this.level,
    required this.from,
    required this.day,
    required this.today,
    required this.ends,
    required this.days,
    required this.firstDay,
    required this.welcomeBack,
    required this.luminousRun,
  });

  /// Now, from [LightModel.floor] to 1.
  final double level;

  /// Where today started (yesterday's end): today only brightens from it.
  final double from;

  /// The light's day: the prayer day (Fajr to Fajr) when prayer times are
  /// known, else the date.
  final DateTime day;

  final DayDeeds today;

  /// Each day's light at its end, from the first computed day to [day] (as
  /// of now). A day before the records is absent.
  final Map<DateTime, double> ends;

  /// The last [LightModel.stripDays] days, oldest first, today last: each
  /// day's light at its end (today's as of now), null before the records.
  final List<double?> days;

  /// Nothing recorded before today.
  final bool firstDay;

  /// Back after at least three quiet days, nothing noted yet today.
  final bool welcomeBack;

  /// Days in a row, to today, ending luminous. Not shown yet: room for a
  /// later tier of the light (PLAN.md §46.2).
  final int luminousRun;

  LightState get state => LightState.of(level);
}

abstract final class LightModel {
  /// The light never goes out.
  static const floor = 0.15;

  /// Share of the gap closed in a day: slow to rise, gentler to fall
  /// (PLAN.md §52.2, the owner's pace). From the floor, full days reach clear
  /// on the 2nd, shining on the 4th, luminous on the 8th; prayers and Quran
  /// alone (0.85) never reach luminous. [today] uses [up] too.
  static const up = 0.25, down = 0.15;

  /// Where luminous begins: the heart's fullest look; above it every level
  /// looks the same (PLAN.md §52.3).
  static const luminous = 0.9;

  /// Days computed back: past this, the start no longer shows.
  static const window = 90;

  /// The strip on the heart's screen.
  static const stripDays = 30;

  /// A full day of Quran without a goal or a khatm.
  static const defaultTarget = 2;

  /// Three quiet days before "Welcome back".
  static const quietDays = 3;

  /// The light during a day that began at [from], with [deeds] so far:
  /// each deed adds its share of what a full day adds ([step] at a score
  /// of 1), so nothing noted goes unseen.
  static double today(double from, DayDeeds deeds) =>
      deeds.held ? from : math.max(from, from + up * deeds.score * (1 - from));

  /// [level] after a day of [deeds].
  static double step(double level, DayDeeds deeds) {
    if (deeds.held) return level;
    final gap = deeds.score - level;
    return math.max(floor, level + (gap >= 0 ? up : down) * gap);
  }

  /// The light at [now]. [day] is the light's day, the prayer day the
  /// caller worked out ([prayerDayOf]); by default the date of [now].
  static LightReading compute(LightInputs inputs, DateTime now, {DateTime? day}) {
    final date = dateOnly(now);
    final today = day == null ? date : dateOnly(day);
    final firstData = inputs.firstData;
    // Calendar days, not 24-hour blocks: a day is 23 hours when the clocks go forward.
    final windowStart = _daysBefore(today, window);
    final start = firstData == null || firstData.isAfter(today)
        ? today
        : (firstData.isBefore(windowStart) ? dateOnly(windowStart) : firstData);

    final ends = <DateTime, double>{};
    final quiet = <DateTime, bool>{};
    var level = floor;
    for (var day = start; day.isBefore(today); day = nextDay(day)) {
      final deeds = inputs.deedsOn(day);
      level = step(level, deeds);
      ends[day] = level;
      quiet[day] = !deeds.any && !deeds.held;
    }
    final from = level;
    final deeds = inputs.deedsOn(today, night: today.isBefore(date) ? date : null);
    final current = LightModel.today(from, deeds);
    ends[today] = current;

    final days = [
      for (var i = stripDays - 1; i >= 0; i--) ends[_daysBefore(today, i)],
    ];
    var welcome = !deeds.any && daysBetween(start, today) >= quietDays;
    for (var i = 1; welcome && i <= quietDays; i++) {
      welcome = quiet[_daysBefore(today, i)] ?? false;
    }
    var run = 0;
    for (var day = today; (ends[day] ?? 0) >= luminous; day = previousDay(day)) {
      run++;
    }
    return LightReading(
      level: current,
      from: from,
      day: today,
      today: deeds,
      ends: Map.unmodifiable(ends),
      days: List.unmodifiable(days),
      firstDay: !start.isBefore(today),
      welcomeBack: welcome,
      luminousRun: run,
    );
  }
}

/// The date [n] calendar days before [day].
DateTime _daysBefore(DateTime day, int n) => DateTime(day.year, day.month, day.day - n);
