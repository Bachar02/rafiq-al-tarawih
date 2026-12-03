/// The user's reading time, learned from when reading sessions began
/// (PLAN.md §44, P4, D8). Computed whenever it is needed, never stored:
/// nothing drifts, a restored backup is right at once, and Forget is the
/// deletion of the sessions. Only what the user accepts is kept, as a
/// setting ([LearnedReminder]).
library;

import 'package:flutter/foundation.dart' show immutable;

import 'day_tasks.dart' show PrayerTiming;
import 'reading_times.dart';

/// A usual time to begin reading: on the clock, or after a prayer.
@immutable
sealed class ReadingHabit {
  const ReadingHabit({required this.days, required this.spread});

  /// The days it was learned from.
  final int days;

  /// How far a day's start typically is from it (median absolute
  /// deviation, minutes): the smaller, the steadier.
  final int spread;

  /// The reminder a little before it: [LearnedTime.lead] earlier, rounded
  /// down to five minutes.
  LearnedReminder get reminder;
}

/// Around [minutes] after midnight.
final class ClockHabit extends ReadingHabit {
  const ClockHabit(this.minutes, {required super.days, required super.spread});

  final int minutes;

  @override
  LearnedReminder get reminder => ClockReminder(_before(minutes).clamp(0, 24 * 60 - 1));

  @override
  bool operator ==(Object other) =>
      other is ClockHabit && other.minutes == minutes && other.days == days && other.spread == spread;

  @override
  int get hashCode => Object.hash(minutes, days, spread);
}

/// Around [minutes] after [prayer] (a `Prayer.name`).
final class PrayerHabit extends ReadingHabit {
  const PrayerHabit(this.prayer, this.minutes, {required super.days, required super.spread});

  final String prayer;
  final int minutes;

  @override
  LearnedReminder get reminder => PrayerReminder(prayer, _before(minutes));

  @override
  bool operator ==(Object other) =>
      other is PrayerHabit &&
      other.prayer == prayer &&
      other.minutes == minutes &&
      other.days == days &&
      other.spread == spread;

  @override
  int get hashCode => Object.hash(prayer, minutes, days, spread);
}

int _before(int minutes) {
  final t = minutes - LearnedTime.lead.inMinutes;
  return t - t % 5;
}

/// The reading reminder's time, once the user accepted a learned one: kept
/// as a setting, as `clock:<minutes>` or `prayer:<name>:<minutes>`.
@immutable
sealed class LearnedReminder {
  const LearnedReminder();

  String get stored;

  /// Null when [raw] is empty or not one.
  static LearnedReminder? parse(String raw) {
    final parts = raw.split(':');
    if (parts.length == 2 && parts[0] == 'clock') {
      final m = int.tryParse(parts[1]);
      return m != null && m >= 0 && m < 24 * 60 ? ClockReminder(m) : null;
    }
    if (parts.length == 3 && parts[0] == 'prayer' && LearnedTime.prayers.contains(parts[1])) {
      final m = int.tryParse(parts[2]);
      return m != null && m.abs() <= PrayerTiming.maxMinutes ? PrayerReminder(parts[1], m) : null;
    }
    return null;
  }
}

final class ClockReminder extends LearnedReminder {
  const ClockReminder(this.minutes);

  final int minutes;

  @override
  String get stored => 'clock:$minutes';

  @override
  bool operator ==(Object other) => other is ClockReminder && other.minutes == minutes;

  @override
  int get hashCode => minutes.hashCode;
}

final class PrayerReminder extends LearnedReminder {
  const PrayerReminder(this.prayer, this.minutes);

  final String prayer;
  final int minutes;

  @override
  String get stored => 'prayer:$prayer:$minutes';

  /// Accepted before long offsets were said on the clock: the reading it
  /// stands for begins more than [LearnedTime.maxAfterPrayer] after the
  /// prayer ("140 min after Isha" reads oddly).
  bool get tooLong => minutes + LearnedTime.lead.inMinutes > LearnedTime.maxAfterPrayer;

  /// The same reminder on the clock, on the day [prayerAt] (local) is the
  /// prayer's time: rounded down to five minutes.
  ClockReminder onClock(DateTime prayerAt) {
    final at = prayerAt.add(Duration(minutes: minutes));
    final m = at.hour * 60 + at.minute;
    return ClockReminder(m - m % 5);
  }

  @override
  bool operator ==(Object other) => other is PrayerReminder && other.prayer == prayer && other.minutes == minutes;

  @override
  int get hashCode => Object.hash(prayer, minutes);
}

/// How a habit is learned.
abstract final class LearnedTime {
  /// Sessions over at least this long before anything is said.
  static const span = Duration(days: 14);

  /// ... on at least this many days.
  static const minDays = 7;

  /// A habit steadier than this (minutes of spread); else there is none.
  static const maxSpread = 60;

  /// The reminder comes this long before the usual start.
  static const lead = Duration(minutes: 15);

  /// A prayer habit needs this share of the days after the same prayer.
  static const prayerShare = 0.6;

  /// A usual start later than this after the prayer (minutes) is said on
  /// the clock instead: "9:40 PM", not "140 min after Isha".
  static const maxAfterPrayer = 90;

  /// The prayers a time can follow (`Prayer.name`).
  static const prayers = {'fajr', 'dhuhr', 'asr', 'maghrib', 'isha'};

  /// Days with a session, outside Ramadan (it is kept apart: its evenings
  /// are not the usual ones), up to [now].
  static List<ReadingStart> firstOfDays(ReadingTimes times, DateTime now) {
    final byDay = <DateTime, ReadingStart>{};
    for (final s in times.starts) {
      if (s.ramadan || s.at.isAfter(now)) continue;
      final day = DateTime(s.at.year, s.at.month, s.at.day);
      final known = byDay[day];
      if (known == null || s.at.isBefore(known.at)) byDay[day] = s;
    }
    return byDay.values.toList()..sort((a, b) => a.at.compareTo(b.at));
  }

  /// Enough to say anything at [now]: [span] since the first, [minDays] days.
  static bool enough(ReadingTimes times, DateTime now) {
    final days = firstOfDays(times, now);
    return days.length >= minDays && now.difference(days.first.at) >= span;
  }

  /// The steadier of the two habits, if either is steady; null when there is
  /// not [enough] yet or the times vary.
  static ReadingHabit? of(ReadingTimes times, DateTime now) {
    if (!enough(times, now)) return null;
    final days = firstOfDays(times, now);
    final clock = [for (final s in days) s.at.hour * 60 + s.at.minute];
    final clockHabit = ClockHabit(_median(clock), days: days.length, spread: _spread(clock));
    ReadingHabit? best = clockHabit;
    final counts = <String, int>{};
    for (final s in days) {
      if (s.prayer != null && s.afterPrayer != null) counts[s.prayer!] = (counts[s.prayer!] ?? 0) + 1;
    }
    if (counts.isNotEmpty) {
      final top = counts.entries.reduce((a, b) => b.value > a.value ? b : a);
      if (prayers.contains(top.key) && top.value >= days.length * prayerShare) {
        final after = [
          for (final s in days)
            if (s.prayer == top.key && s.afterPrayer != null) s.afterPrayer!
        ];
        final prayerHabit = PrayerHabit(top.key, _median(after), days: after.length, spread: _spread(after));
        // Said as "N min after <prayer>" only when close to it; later, the
        // clock reads better.
        final sayable = prayerHabit.minutes <= maxAfterPrayer;
        if (sayable && prayerHabit.spread < clockHabit.spread) best = prayerHabit;
      }
    }
    return best.spread <= maxSpread ? best : null;
  }

  static int _median(List<int> values) {
    final sorted = [...values]..sort();
    final n = sorted.length;
    return n.isOdd ? sorted[n ~/ 2] : ((sorted[n ~/ 2 - 1] + sorted[n ~/ 2]) / 2).floor();
  }

  static int _spread(List<int> values) {
    final m = _median(values);
    return _median([for (final v in values) (v - m).abs()]);
  }
}
