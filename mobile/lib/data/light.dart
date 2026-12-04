/// The heart's light (PLAN.md §46): a gentle reflection of what the user
/// noted, worked out from the records each time it is asked for. Nothing
/// here is stored, so it cannot drift from the records and a restored
/// backup is right at once.
///
/// A day's deeds give a score from 0 to 1 (salah 55%, Quran 30%, dhikr
/// 15%). At the end of a day the light moves toward that day's score: up by
/// half the gap, down by a fifth, never below [LightModel.floor].
///
/// During the day ([LightModel.today]) every deed adds to it, by its share
/// of a full day: the first prayer noted already shows, and a full day ends
/// where the day's step puts it. It only brightens; a quieter day shows the
/// next morning. Excused days and the user's pauses hold it where it was.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'adhkar.dart' show AdhkarHistory;
import 'khatm.dart' show dateOnly, daysBetween, parseDayKey;
import 'reading_stats.dart' show PauseSpan, nextDay, previousDay;
import 'reading_store.dart' show ReadingLog;
import 'salah_log.dart';

/// The light in words, for the card, the sentence and screen readers.
enum LightState {
  resting,
  gentle,
  growing,
  bright,
  radiant;

  static LightState of(double level) => level < 0.3
      ? resting
      : level < 0.5
          ? gentle
          : level < 0.7
              ? growing
              : level < 0.9
                  ? bright
                  : radiant;
}

/// What one day held.
@immutable
class DayDeeds {
  const DayDeeds({this.salah, this.quran = 0, this.dhikr = 0, this.held = false});

  /// Prayers noted of five; null before the user ever noted one (then the
  /// other two share its weight).
  final double? salah;

  /// Pages against the day's target, or a Taraweeh night (1).
  final double quran;

  /// [DhikrDay.score].
  final double dhikr;

  /// Excused, or a pause the user asked for: the light holds.
  final bool held;

  static const wSalah = 0.55, wQuran = 0.30, wDhikr = 0.15;

  double get score => salah == null
      ? (wQuran * quran + wDhikr * dhikr) / (wQuran + wDhikr)
      : wSalah * salah! + wQuran * quran + wDhikr * dhikr;

  bool get any => (salah ?? 0) > 0 || quran > 0 || dhikr > 0;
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
    this.taraweehNights = const {},
    this.paused = const [],
  });

  final SalahLog salah;
  final AdhkarHistory adhkar;

  /// Pages counted, and those still waiting for review (counted once).
  final ReadingLog log;
  final ReadingLog pending;

  /// Pages that make a full day of Quran: the khatm's target for today,
  /// else the daily goal, else [LightModel.defaultTarget].
  final int quranTarget;

  /// Taraweeh nights with something heard or set (their date keys).
  final Set<String> taraweehNights;

  /// The user's pauses of reminders.
  final List<PauseSpan> paused;

  DayDeeds deedsOn(DateTime day) => _deedsOn(day, salah.firstNoted);

  /// [deedsOn], with the first prayer noted worked out once by the caller.
  DayDeeds _deedsOn(DateTime day, DateTime? first) {
    final key = ReadingLog.dayKey(day);
    final pages = {...log.on(day), ...pending.on(day)}.length;
    final paused = this.paused.any((p) => p.from.isBefore(nextDay(day)) && p.to.isAfter(day));
    return DayDeeds(
      salah: first == null || day.isBefore(first) ? null : salah.on(day).length / 5,
      quran: taraweehNights.contains(key) ? 1 : math.min(1, pages / math.max(1, quranTarget)),
      dhikr: adhkar.on(day).score,
      held: salah.excusedOn(day) || paused,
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
    required this.today,
    required this.days,
    required this.firstDay,
    required this.welcomeBack,
    required this.radiantRun,
  });

  /// Now, from [LightModel.floor] to 1.
  final double level;

  /// Where today started (yesterday's end): today only brightens from it.
  final double from;

  final DayDeeds today;

  /// The last [LightModel.stripDays] days, oldest first, today last: each
  /// day's light at its end (today's as of now), null before the records.
  final List<double?> days;

  /// Nothing recorded before today.
  final bool firstDay;

  /// Back after at least three quiet days, nothing noted yet today.
  final bool welcomeBack;

  /// Days in a row, to today, ending radiant. Not shown yet: room for a
  /// later tier of the light (PLAN.md §46.2).
  final int radiantRun;

  LightState get state => LightState.of(level);
}

abstract final class LightModel {
  /// The light never goes out.
  static const floor = 0.15;

  /// Share of the gap closed in a day: quickly up, slowly down.
  static const up = 0.5, down = 0.2;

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

  static LightReading compute(LightInputs inputs, DateTime now) {
    final today = dateOnly(now);
    final firstData = inputs.firstData;
    final windowStart = today.subtract(const Duration(days: window));
    final start = firstData == null || firstData.isAfter(today)
        ? today
        : (firstData.isBefore(windowStart) ? dateOnly(windowStart) : firstData);

    final first = inputs.salah.firstNoted;
    final ends = <DateTime, double>{};
    final quiet = <DateTime, bool>{};
    var level = floor;
    for (var day = start; day.isBefore(today); day = nextDay(day)) {
      final deeds = inputs._deedsOn(day, first);
      level = step(level, deeds);
      ends[day] = level;
      quiet[day] = !deeds.any && !deeds.held;
    }
    final from = level;
    final deeds = inputs._deedsOn(today, first);
    final current = LightModel.today(from, deeds);
    ends[today] = current;

    final days = [
      for (var i = stripDays - 1; i >= 0; i--) ends[dateOnly(today.subtract(Duration(days: i)))],
    ];
    var welcome = !deeds.any && daysBetween(start, today) >= quietDays;
    for (var i = 1; welcome && i <= quietDays; i++) {
      welcome = quiet[dateOnly(today.subtract(Duration(days: i)))] ?? false;
    }
    var run = 0;
    for (var day = today; (ends[day] ?? 0) >= 0.9; day = previousDay(day)) {
      run++;
    }
    return LightReading(
      level: current,
      from: from,
      today: deeds,
      days: List.unmodifiable(days),
      firstDay: !start.isBefore(today),
      welcomeBack: welcome,
      radiantRun: run,
    );
  }
}
