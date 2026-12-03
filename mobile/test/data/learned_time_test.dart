import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/data/learned_time.dart';
import 'package:rafiq/data/reading_times.dart';

/// The learned reading time (PLAN.md §44, P4): from when sessions began,
/// Ramadan apart, the steadier of the clock and the prayer, or none.
void main() {
  final now = DateTime(2026, 11, 30, 23);

  /// One session a day for [days] days to 29 November, at [minute] of the
  /// day plus [jitter] (by day), after [prayer] by [after] where given.
  ReadingTimes daily(int days, int Function(int day) minute, {String? prayer, int Function(int day)? after}) =>
      ReadingTimes([
        for (var d = days; d >= 1; d--)
          ReadingStart(
            at: DateTime(2026, 11, 30 - d).add(Duration(minutes: minute(d))),
            prayer: prayer,
            afterPrayer: after?.call(d),
          ),
      ]);

  group('enough to say anything', () {
    test('two weeks and seven days of reading at least', () {
      expect(LearnedTime.of(daily(6, (_) => 21 * 60), now), isNull, reason: 'six days');
      final close = ReadingTimes([
        for (var d = 10; d >= 1; d--) ReadingStart(at: DateTime(2026, 11, 30 - d, 21)),
      ]);
      expect(LearnedTime.enough(close, now), isFalse, reason: 'ten days of span');
      expect(LearnedTime.of(daily(15, (_) => 21 * 60), now), isA<ClockHabit>());
    });
  });

  group('on the clock', () {
    test('around 21:30: reminded at 21:15', () {
      final habit = LearnedTime.of(daily(20, (d) => 21 * 60 + 30 + (d % 3 - 1) * 10), now) as ClockHabit;
      expect(habit.minutes, 21 * 60 + 30);
      expect(habit.days, 20);
      expect(habit.spread, 10);
      expect(habit.reminder, const ClockReminder(21 * 60 + 15));
    });

    test('rounded down to five minutes', () {
      final habit = LearnedTime.of(daily(15, (_) => 21 * 60 + 33), now)!;
      expect(habit.reminder, const ClockReminder(21 * 60 + 15));
    });

    test('the first session of a day is the one learned from', () {
      final times = ReadingTimes([
        ...daily(15, (_) => 7 * 60).starts,
        for (var d = 15; d >= 1; d--) ReadingStart(at: DateTime(2026, 11, 30 - d, 22)),
      ]..sort((a, b) => a.at.compareTo(b.at)));
      expect((LearnedTime.of(times, now) as ClockHabit).minutes, 7 * 60);
    });

    test('times that vary: no habit, and that is fine', () {
      expect(LearnedTime.of(daily(20, (d) => (d.isEven ? 8 : 21) * 60), now), isNull);
    });
  });

  group('after a prayer', () {
    test('steady after Isha while Isha moves: after Isha wins', () {
      // The clock wanders by up to two hours; 40 ± 5 min after Isha.
      final times = daily(
        20,
        (d) => 18 * 60 + 40 + (d * 7) % 120,
        prayer: 'isha',
        after: (d) => 40 + (d % 3 - 1) * 5,
      );
      final habit = LearnedTime.of(times, now) as PrayerHabit;
      expect((habit.prayer, habit.minutes), ('isha', 40));
      expect(habit.reminder, const PrayerReminder('isha', 25));
    });

    test('steady on the clock too: the steadier wins', () {
      final times = daily(20, (_) => 21 * 60, prayer: 'isha', after: (d) => 30 + (d * 13) % 90);
      expect(LearnedTime.of(times, now), isA<ClockHabit>());
    });

    test('a prayer on too few of the days: the clock only', () {
      final times = ReadingTimes([
        for (var d = 20; d >= 1; d--)
          ReadingStart(
            at: DateTime(2026, 11, 30 - d, 21),
            prayer: d.isEven ? 'isha' : 'maghrib',
            afterPrayer: 30,
          ),
      ]);
      expect(LearnedTime.of(times, now), isA<ClockHabit>());
    });

    test('up to 90 min after it: still said after the prayer', () {
      final times = daily(20, (d) => 18 * 60 + 40 + (d * 7) % 120, prayer: 'isha', after: (_) => 90);
      final habit = LearnedTime.of(times, now) as PrayerHabit;
      expect((habit.prayer, habit.minutes), ('isha', 90));
      expect(habit.reminder, const PrayerReminder('isha', 75));
    });

    test('more than 90 min after it: on the clock, even if the prayer is steadier (§44.9)', () {
      // 140 min after Isha every day; the clock moves by up to 40 min.
      final times = daily(20, (d) => 21 * 60 + 20 + (d * 7) % 40, prayer: 'isha', after: (_) => 140);
      final habit = LearnedTime.of(times, now);
      expect(habit, isA<ClockHabit>());
      expect(habit!.reminder, isA<ClockReminder>());
    });

    test('more than 90 min after it and the clock unsteady: no usual time', () {
      final times = daily(20, (d) => 18 * 60 + (d * 53) % 300, prayer: 'isha', after: (_) => 140);
      expect(LearnedTime.of(times, now), isNull);
    });

    test('more than three hours after it is not said that way', () {
      final times = daily(20, (d) => 18 * 60 + (d * 7) % 120, prayer: 'dhuhr', after: (_) => 200);
      expect(LearnedTime.of(times, now), isNot(isA<PrayerHabit>()));
    });
  });

  test('Ramadan is kept apart: its sessions teach nothing', () {
    final ramadan = ReadingTimes([
      for (var d = 20; d >= 1; d--) ReadingStart(at: DateTime(2026, 11, 30 - d, 3), ramadan: true),
    ]);
    expect(LearnedTime.of(ramadan, now), isNull);
    expect(LearnedTime.enough(ramadan, now), isFalse);
  });

  group('the accepted time, as stored', () {
    test('read back', () {
      for (final r in [
        const ClockReminder(1275),
        const PrayerReminder('isha', 25),
        const PrayerReminder('fajr', -10)
      ]) {
        expect(LearnedReminder.parse(r.stored), r);
      }
    });

    test('after a prayer, too long to say that way: 75 min is the last kept', () {
      expect(const PrayerReminder('isha', 75).tooLong, isFalse);
      expect(const PrayerReminder('isha', 80).tooLong, isTrue);
      expect(const PrayerReminder('isha', 125).tooLong, isTrue);
      expect(const PrayerReminder('fajr', -10).tooLong, isFalse);
    });

    test('moved to the clock: the prayer time plus the offset, rounded down to five minutes', () {
      expect(
          const PrayerReminder('isha', 125).onClock(DateTime(2026, 11, 4, 18, 37)), const ClockReminder(20 * 60 + 40));
      expect(const PrayerReminder('isha', 125).onClock(DateTime(2026, 11, 4, 22, 50)), const ClockReminder(55),
          reason: 'past midnight: the clock time it falls at');
    });

    test('anything else: none', () {
      for (final raw in [
        '',
        'clock',
        'clock:1440',
        'clock:-1',
        'clock:x',
        'prayer:sunrise:10',
        'prayer:isha:181',
        'x:1'
      ]) {
        expect(LearnedReminder.parse(raw), isNull, reason: raw);
      }
    });
  });
}
