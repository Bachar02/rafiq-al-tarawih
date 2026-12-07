import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/core/prayer/prayer_times.dart';
import 'package:rafiq/data/adhkar.dart';
import 'package:rafiq/data/light.dart';
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/data/salah_log.dart';
import 'package:shared_preferences/shared_preferences.dart';

DateTime d(int day) => DateTime(2026, 12, day);

/// A log with [pages] pages read on each of [days].
ReadingLog read(Map<DateTime, int> days) {
  var log = const ReadingLog();
  var page = 1;
  for (final e in days.entries) {
    log = log.adding(e.key, [for (var i = 0; i < e.value; i++) page++]);
  }
  return log;
}

SalahLog prayed(Map<DateTime, int> days) {
  var log = SalahLog.empty;
  for (final e in days.entries) {
    for (final p in Prayer.called.take(e.value)) {
      log = log.noting(e.key, p, true, today: d(20));
    }
  }
  return log;
}

void main() {
  group('DayDeeds', () {
    test('weights: salah 55, Quran 30, dhikr 15', () {
      expect(const DayDeeds(salah: 1, quran: 1, dhikr: 1).score, closeTo(1, 1e-9));
      expect(const DayDeeds(salah: 1).score, closeTo(0.55, 1e-9));
      expect(const DayDeeds(salah: 0, quran: 1).score, closeTo(0.30, 1e-9));
      expect(const DayDeeds(salah: 0, dhikr: 1).score, closeTo(0.15, 1e-9));
    });

    test('salah optional: Quran and dhikr share the weight, or the salah counts if better', () {
      expect(const DayDeeds(quran: 1, dhikr: 1, salahOptional: true).score, closeTo(1, 1e-9));
      expect(const DayDeeds(quran: 1, salahOptional: true).score, closeTo(2 / 3, 1e-9));
      // One prayer does not pull the Quran-only day down...
      expect(const DayDeeds(salah: 0.2, quran: 1, salahOptional: true).score, closeTo(2 / 3, 1e-9));
      // ...and five lift it.
      expect(const DayDeeds(salah: 1, quran: 1, salahOptional: true).score, closeTo(0.85, 1e-9));
    });
  });

  group('LightModel.step', () {
    test('up by a quarter of the gap, down by 15%, never below the floor', () {
      expect(LightModel.step(0.5, const DayDeeds(salah: 1, quran: 1, dhikr: 1)), closeTo(0.625, 1e-9));
      expect(LightModel.step(0.9, const DayDeeds(salah: 0)), closeTo(0.765, 1e-9));
      expect(LightModel.step(0.16, const DayDeeds(salah: 0)), LightModel.floor);
    });

    test('a held day keeps the light', () {
      expect(LightModel.step(0.8, const DayDeeds(salah: 0, held: true)), 0.8);
    });
  });

  group('LightModel.compute', () {
    test('nothing recorded: the first day, resting at the floor', () {
      final r = LightModel.compute(const LightInputs(), d(10).add(const Duration(hours: 9)));
      expect(r.level, LightModel.floor);
      expect(r.firstDay, isTrue);
      expect(r.state, LightState.veiled);
      expect(r.days.where((x) => x != null), hasLength(1), reason: 'only today has a cell');
      expect(r.welcomeBack, isFalse);
    });

    test('within a day the light never dims', () {
      // A bright week, then today with only Fajr: the score is below the
      // light, but today does not dim; the Fajr adds a little.
      final full = {for (var i = 1; i <= 7; i++) d(i): 5};
      final inputs = LightInputs(salah: prayed({...full, d(8): 1}), log: read({for (var i = 1; i <= 7; i++) d(i): 2}));
      final r = LightModel.compute(inputs, d(8).add(const Duration(hours: 12)));
      expect(r.level, greaterThan(r.from));
      expect(r.from, greaterThan(0.7));
    });

    test('a day ends a quarter of the gap closer; a quiet day shows the next morning', () {
      final inputs = LightInputs(salah: prayed({d(1): 5, d(2): 5}), log: read({d(1): 2, d(2): 2}));
      final day2 = LightModel.compute(inputs, d(2).add(const Duration(hours: 22)));
      // Day 1 from the floor: 0.15 + 0.25 × (0.85 − 0.15) = 0.325 (no dhikr).
      expect(day2.from, closeTo(0.325, 1e-9));
      // During day 2, its deeds add their share: 0.325 + 0.25 × 0.85 × 0.675.
      expect(day2.level, closeTo(0.4684375, 1e-9));
      // The night settles day 2 by the step: 0.325 + 0.25 × (0.85 − 0.325).
      final day3 = LightModel.compute(inputs, d(3).add(const Duration(hours: 8)));
      expect(day3.level, closeTo(0.45625, 1e-9), reason: 'day 3 has not dimmed yet');
      final day4 = LightModel.compute(inputs, d(4).add(const Duration(hours: 8)));
      expect(day4.level, closeTo(0.45625 * 0.85, 1e-9), reason: 'day 3 was quiet');
    });

    test('every deed shows the day it is noted, even the first prayer', () {
      final one = LightModel.compute(LightInputs(salah: prayed({d(1): 1})), d(1).add(const Duration(hours: 7)));
      expect(one.level, greaterThan(LightModel.floor));
      final two = LightModel.compute(LightInputs(salah: prayed({d(1): 2})), d(1).add(const Duration(hours: 13)));
      expect(two.level, greaterThan(one.level));
      // A full day during the day reaches where the step would take it.
      expect(LightModel.today(0.4, const DayDeeds(salah: 1, quran: 1, dhikr: 1)),
          closeTo(LightModel.step(0.4, const DayDeeds(salah: 1, quran: 1, dhikr: 1)), 1e-9));
    });

    test('three days away dim softly; one full day brings much of it back', () {
      final full = {for (var i = 1; i <= 14; i++) d(i): 5};
      final pages = {for (var i = 1; i <= 14; i++) d(i): 2};
      var dhikr = AdhkarHistory.empty;
      for (var i = 1; i <= 14; i++) {
        dhikr = dhikr.withDay(d(i), const DhikrDay(morning: 1, evening: 1, other: true));
      }
      final before = LightModel.compute(
          LightInputs(salah: prayed(full), log: read(pages), adhkar: dhikr), d(15).add(const Duration(hours: 8)));
      expect(before.level, greaterThan(0.98));
      expect(before.state, LightState.luminous);
      expect(before.luminousRun, 8, reason: 'luminous from the 8th, to today, the 15th');

      final away = LightModel.compute(
          LightInputs(salah: prayed(full), log: read(pages), adhkar: dhikr), d(18).add(const Duration(hours: 8)));
      expect(away.level, closeTo(before.level * 0.85 * 0.85 * 0.85, 1e-9));
      expect(away.welcomeBack, isTrue);
      expect(away.luminousRun, 0);

      final back = LightModel.compute(
        LightInputs(salah: prayed({...full, d(18): 5}), log: read({...pages, d(18): 2}), adhkar: dhikr),
        d(18).add(const Duration(hours: 22)),
      );
      expect(back.welcomeBack, isFalse, reason: 'something noted today');
      expect(back.level, closeTo(away.level + LightModel.up * 0.85 * (1 - away.level), 1e-9));
    });

    test('excused days and pauses hold the light', () {
      final full = {for (var i = 1; i <= 7; i++) d(i): 5};
      final salah = prayed(full).excusing(d(8), until: d(12));
      final base = LightModel.compute(LightInputs(salah: prayed(full)), d(8).add(const Duration(hours: 8)));
      final held = LightModel.compute(LightInputs(salah: salah), d(13).add(const Duration(hours: 8)));
      expect(held.level, closeTo(base.level, 1e-9));
      expect(held.welcomeBack, isFalse, reason: 'held days are not quiet days');

      final paused = LightModel.compute(
        LightInputs(salah: prayed(full), paused: [(from: d(8), to: d(13))]),
        d(13).add(const Duration(hours: 8)),
      );
      expect(paused.level, closeTo(base.level, 1e-9));
    });

    test('salah counts only from the first prayer noted', () {
      // A reader who never notes a prayer is not dimmed for it.
      final pages = {for (var i = 1; i <= 10; i++) d(i): 2};
      final r = LightModel.compute(LightInputs(log: read(pages)), d(11).add(const Duration(hours: 8)));
      expect(r.level, greaterThan(0.6));
      expect(r.today.salahOptional, isTrue);
      final tracked =
          LightInputs(log: read(pages), salah: SalahLog.empty.noting(d(11), Prayer.fajr, true, today: d(11)));
      expect(tracked.deedsOn(d(10)).salahOptional, isTrue);
      expect(tracked.deedsOn(d(11)).salahOptional, isTrue, reason: 'the first day: the better of the two');
      expect(tracked.deedsOn(d(12)).salahOptional, isFalse);
      expect(tracked.deedsOn(d(12)).salah, 0);
    });

    test('the owner\'s case: five noted then taken back leaves the light where it was', () {
      // 2 pages read today; nothing else ever. Then all five prayers noted,
      // then all five taken back (PLAN.md §47.1).
      final now = d(4).add(const Duration(hours: 21));
      final inputs = LightInputs(log: read({d(4): 2}));
      final before = LightModel.compute(inputs, now).level;
      var salah = SalahLog.empty;
      for (final p in Prayer.called) {
        salah = salah.noting(d(4), p, true, today: now);
      }
      final lit = LightModel.compute(inputs.copyWithSalah(salah), now).level;
      expect(lit, greaterThan(before));
      for (final p in Prayer.called) {
        salah = salah.noting(d(4), p, false, today: now);
      }
      expect(salah.since, d(4), reason: 'unchecking never clears it');
      expect(LightModel.compute(inputs.copyWithSalah(salah), now).level, closeTo(before, 1e-12));
      // The next day the salah counts: unchecked prayers are not lifted away.
      final next = d(5).add(const Duration(hours: 21));
      final withPrayers = LightModel.compute(
          LightInputs(log: read({d(4): 2, d(5): 2}), salah: salah.noting(d(5), Prayer.fajr, true, today: next)), next);
      final without = LightModel.compute(LightInputs(log: read({d(4): 2, d(5): 2}), salah: salah), next);
      expect(withPrayers.level, greaterThan(without.level));
    });

    test('the light\'s day is the prayer day: Isha after midnight moves it as in the evening', () {
      // Prayers noted from the 1st; on the 3rd, Isha is noted either at
      // 22:00 or at 01:00 on the 4th (before Fajr at 06:13).
      final salah = prayed({d(1): 5, d(2): 5, d(3): 4});
      final withIsha = salah.noting(d(3), Prayer.isha, true, today: d(4));
      final evening = d(3).add(const Duration(hours: 22));
      final night = d(4).add(const Duration(hours: 1));
      double at(SalahLog s, DateTime now) => LightModel.compute(LightInputs(salah: s), now, day: d(3)).level;
      expect(at(withIsha, night) - at(salah, night), closeTo(at(withIsha, evening) - at(salah, evening), 1e-12));
      // Pages read after midnight already show in that night's light.
      final reading = LightInputs(salah: salah, log: read({d(4): 2}));
      final r = LightModel.compute(reading, night, day: d(3));
      expect(r.today.pages, 2);
      expect(r.level, greaterThan(LightModel.compute(LightInputs(salah: salah), night, day: d(3)).level));
      // After Fajr they belong to the 4th, and the 3rd closed without them.
      final morning = LightModel.compute(reading, d(4).add(const Duration(hours: 7)), day: d(4));
      expect(morning.today.pages, 2);
      expect(morning.ends[d(3)],
          LightModel.compute(LightInputs(salah: salah), d(4).add(const Duration(hours: 7))).ends[d(3)]);
    });

    test('Quran: the target, the cap, a Taraweeh night', () {
      final inputs = LightInputs(log: read({d(1): 3}), quranTarget: 5, taraweehNights: {'2026-12-02'});
      expect(inputs.deedsOn(d(1)).quran, closeTo(0.6, 1e-9));
      expect(inputs.deedsOn(d(2)).quran, 1);
      expect(LightInputs(log: read({d(1): 30})).deedsOn(d(1)).quran, 1);
      // Each earlier day keeps its own target (PLAN.md §52); today's is live.
      final kept = LightInputs(
        log: read({d(1): 3, d(2): 3, d(3): 3}),
        quranTarget: 10,
        targetDay: d(3),
        quranTargets: {'2026-12-01': 3},
        earlierTarget: 6,
      );
      expect(kept.deedsOn(d(1)).quran, 1, reason: 'its own target');
      expect(kept.deedsOn(d(2)).quran, closeTo(0.5, 1e-9), reason: 'none kept: the earlier target');
      expect(kept.deedsOn(d(3)).quran, closeTo(0.3, 1e-9), reason: "today's");
      // Pending pages count once with the counted ones.
      final log = read({d(1): 1});
      expect(LightInputs(log: log, pending: log).deedsOn(d(1)).quran, closeTo(0.5, 1e-9));
    });

    test('the strip: 30 days, today last, nothing before the records', () {
      final r = LightModel.compute(LightInputs(log: read({d(5): 2})), d(10).add(const Duration(hours: 8)));
      expect(r.days, hasLength(LightModel.stripDays));
      expect(r.days.last, r.level);
      expect(r.days.where((x) => x != null), hasLength(6), reason: 'the 5th to the 10th');
      expect(r.firstDay, isFalse);
    });

    test('long history: only the window is computed', () {
      final old = {for (var i = 0; i < 200; i++) DateTime(2026, 1, 1).add(Duration(days: i)): 2};
      final r = LightModel.compute(LightInputs(log: read(old)), d(20));
      expect(r.days.every((x) => x != null), isTrue);
    });
  });

  group("the pace (PLAN.md §52.2, the owner's)", () {
    /// Full days: five prayers, the day's pages, morning, evening and other dhikr.
    LightInputs fullDays(Iterable<int> days, {bool dhikr = true}) {
      var adhkar = AdhkarHistory.empty;
      if (dhikr) {
        for (final i in days) {
          adhkar = adhkar.withDay(d(i), const DhikrDay(morning: 1, evening: 1, other: true));
        }
      }
      return LightInputs(
        salah: prayed({for (final i in days) d(i): 5}),
        log: read({for (final i in days) d(i): 2}),
        adhkar: adhkar,
      );
    }

    test('from the floor, full days: clear on the 2nd, shining on the 4th, luminous on the 8th', () {
      final r = LightModel.compute(fullDays([for (var i = 1; i <= 8; i++) i]), d(9).add(const Duration(hours: 8)));
      final states = [for (var i = 1; i <= 8; i++) LightState.of(r.ends[d(i)]!)];
      expect(states, [
        LightState.clearing,
        LightState.clear,
        LightState.clear,
        LightState.shining,
        LightState.shining,
        LightState.shining,
        LightState.shining,
        LightState.luminous,
      ]);
    });

    test('prayers and Quran alone never reach luminous', () {
      final days = [for (var i = 1; i <= 89; i++) i];
      final inputs = LightInputs(
        salah: prayed({for (final i in days) DateTime(2026, 9, 1 + i): 5}),
        log: read({for (final i in days) DateTime(2026, 9, 1 + i): 2}),
      );
      final r = LightModel.compute(inputs, DateTime(2026, 11, 30, 8));
      expect(r.ends.values.every((v) => v < LightModel.luminous), isTrue);
      expect(r.state, LightState.shining);
    });

    test('from luminous, one empty day is shining; three full days bring it back', () {
      final r = LightModel.compute(
          fullDays([
            for (var i = 1; i <= 12; i++)
              if (i != 9) i
          ]),
          d(13).add(const Duration(hours: 8)));
      expect(LightState.of(r.ends[d(8)]!), LightState.luminous);
      expect(LightState.of(r.ends[d(9)]!), LightState.shining, reason: 'the empty day');
      expect(LightState.of(r.ends[d(11)]!), LightState.shining);
      expect(LightState.of(r.ends[d(12)]!), LightState.luminous, reason: 'the third full day');
      // From any luminous level: one empty day is shining, three full days at most bring it back.
      const full = DayDeeds(salah: 1, quran: 1, dhikr: 1);
      for (var l = LightModel.luminous; l < 1; l += 0.005) {
        var level = LightModel.step(l, const DayDeeds());
        expect(LightState.of(level), LightState.shining, reason: 'from $l');
        for (var i = 0; i < 3; i++) {
          level = LightModel.step(level, full);
        }
        expect(LightState.of(level), LightState.luminous, reason: 'from $l');
      }
    });

    test('within a day, a full day ends where the step puts it', () {
      const full = DayDeeds(salah: 1, quran: 1, dhikr: 1);
      for (final from in [0.15, 0.4, 0.8, 0.95]) {
        expect(LightModel.today(from, full), closeTo(LightModel.step(from, full), 1e-12));
      }
    });
  });

  group('LightState', () {
    test('thresholds', () {
      expect(LightState.of(0.15), LightState.veiled);
      expect(LightState.of(0.3), LightState.clearing);
      expect(LightState.of(0.5), LightState.clear);
      expect(LightState.of(0.7), LightState.shining);
      expect(LightState.of(0.9), LightState.luminous);
    });
  });

  group('SalahLog', () {
    test('note, undo, first noted; since set once and kept', () {
      var log = SalahLog.empty.noting(d(3), Prayer.asr, false, today: d(3));
      expect(log.since, isNull, reason: 'taking back nothing sets nothing');
      log = log.noting(d(3), Prayer.asr, true, today: d(3));
      log = log.noting(d(2), Prayer.fajr, true, today: d(3));
      expect(log.firstNoted, d(2));
      expect(log.since, d(3), reason: 'the day the first note was made');
      log = log.noting(d(2), Prayer.fajr, false, today: d(3));
      expect(log.firstNoted, d(3));
      expect(log.on(d(3)), {Prayer.asr});
      log = log.noting(d(3), Prayer.asr, false, today: d(4)).excusing(d(5)).resuming(d(6));
      expect(log.days, isEmpty);
      expect(log.since, d(3));
    });

    test('since: saved, restored, and taken from the first note in older records', () {
      final log =
          SalahLog.empty.noting(d(1), Prayer.fajr, true, today: d(2)).noting(d(1), Prayer.fajr, false, today: d(2));
      final json = jsonDecode(jsonEncode(log.toJson())) as Map<String, Object?>;
      expect(json['since'], '2026-12-02');
      expect(SalahLog.fromJson(json), log);
      expect(
          SalahLog.fromJson({
            'v': 1,
            'days': {
              '2026-12-03': ['asr'],
              '2026-12-01': ['fajr'],
            },
          })!
              .since,
          d(1));
      var dropped = false;
      expect(SalahLog.fromJson({'v': 1, 'days': {}, 'since': 'x'}, dropped: () => dropped = true)!.since, isNull);
      expect(dropped, isTrue);
    });

    test('excused: today, several days, resumed', () {
      var log = SalahLog.empty.excusing(d(5), until: d(5));
      expect(log.excusedOn(d(5)), isTrue);
      expect(log.excusedOn(d(6)), isFalse);
      log = log.excusing(d(10));
      expect(log.excusedOn(d(30)), isTrue);
      log = log.resuming(d(12));
      expect(log.excusedOn(d(11)), isTrue);
      expect(log.excusedOn(d(12)), isFalse);
      // Resumed the day it began: the span goes.
      expect(SalahLog.empty.excusing(d(4)).resuming(d(4)).excused, isEmpty);
    });

    test('excused again inside a span: its earlier days stay excused', () {
      // Until ended from the 1st; on the 5th, "today" chosen.
      final log = SalahLog.empty.excusing(d(1)).excusing(d(5), until: d(5));
      for (final day in [1, 4, 5]) {
        expect(log.excusedOn(d(day)), isTrue, reason: 'day $day');
      }
      expect(log.excusedOn(d(6)), isFalse);
      // Chosen again the day the span began: it is replaced.
      expect(SalahLog.empty.excusing(d(5)).excusing(d(5), until: d(5)).excused, [ExcusedSpan(d(5), d(5))]);
    });

    test('JSON round trip; bad entries reported', () {
      final log = SalahLog.empty
          .noting(d(1), Prayer.fajr, true, today: d(2))
          .noting(d(1), Prayer.isha, true, today: d(2))
          .excusing(d(2));
      expect(SalahLog.fromJson(jsonDecode(jsonEncode(log.toJson()))), log);
      var dropped = false;
      final read = SalahLog.fromJson({
        'v': 1,
        'days': {
          '2026-12-01': ['fajr', 'sunrise', 'nope'],
          'x': ['fajr'],
        },
        'excused': [
          {'from': '2026-12-05', 'to': '2026-12-01'},
        ],
      }, dropped: () => dropped = true);
      expect(dropped, isTrue);
      expect(read!.on(d(1)), {Prayer.fajr});
      expect(read.excused, isEmpty);
      expect(SalahLog.fromJson({'v': 2}), isNull);
    });

    test('the prayer day: before Fajr it is still yesterday', () {
      final fajr = DateTime(2026, 12, 4, 6, 13);
      expect(prayerDayOf(DateTime(2026, 12, 4, 1, 30), fajr), d(3));
      expect(prayerDayOf(DateTime(2026, 12, 4, 6, 13), fajr), d(4));
      expect(prayerDayOf(DateTime(2026, 12, 4, 1, 30), null), d(4));
    });

    test('kept in the reading store; an unreadable record is set aside', () async {
      SharedPreferences.setMockInitialValues(
          {PrefsReadingStore.salahKey: '{"v":1,"days":{"2026-12-01":["fajr","x"]}}'});
      final prefs = await SharedPreferences.getInstance();
      final store = PrefsReadingStore(prefs);
      expect(store.salahLog().on(d(1)), {Prayer.fajr});
      await Future<void>.delayed(Duration.zero);
      expect(prefs.getKeys().where((k) => k.startsWith(PrefsReadingStore.unreadablePrefix(PrefsReadingStore.salahKey))),
          hasLength(1));
      final next = store.salahLog().noting(d(2), Prayer.dhuhr, true, today: d(2));
      expect(await store.saveSalahLog(next), isTrue);
      expect(PrefsReadingStore(prefs).salahLog(), next);
    });
  });

  group('invariants (PLAN.md §47.1), over random records', () {
    // Each seed builds a random fortnight of records, then checks one rule
    // against a random deed. Seeds are fixed, so a failure is repeatable.
    const seeds = 300;
    final now = d(20).add(const Duration(hours: 21));

    LightInputs randomInputs(math.Random r) {
      var salah = SalahLog.empty;
      // Some users have never noted a prayer.
      if (r.nextInt(4) > 0) {
        final first = d(6 + r.nextInt(14));
        for (var day = first; !day.isAfter(d(20)); day = DateTime(day.year, day.month, day.day + 1)) {
          for (final p in Prayer.called) {
            if (r.nextBool()) salah = salah.noting(day, p, true, today: first);
          }
        }
      }
      if (r.nextInt(5) == 0) {
        final from = d(6 + r.nextInt(14));
        salah =
            salah.excusing(from, until: r.nextBool() ? DateTime(from.year, from.month, from.day + r.nextInt(3)) : null);
      }
      var adhkar = AdhkarHistory.empty;
      final pages = <DateTime, int>{};
      for (var i = 6; i <= 20; i++) {
        if (r.nextBool()) pages[d(i)] = r.nextInt(6);
        if (r.nextBool()) {
          adhkar =
              adhkar.withDay(d(i), DhikrDay(morning: r.nextDouble(), evening: r.nextDouble(), other: r.nextBool()));
        }
      }
      return LightInputs(
        salah: salah,
        adhkar: adhkar,
        log: read(pages),
        quranTarget: 1 + r.nextInt(5),
        // Earlier days keep their own targets (PLAN.md §52), some none.
        targetDay: d(20),
        quranTargets: {
          for (var i = 6; i < 20; i++)
            if (r.nextBool()) ReadingLog.dayKey(d(i)): 1 + r.nextInt(8),
        },
        earlierTarget: 1 + r.nextInt(5),
        paused: [if (r.nextInt(6) == 0) (from: d(10), to: d(12))],
      );
    }

    /// A prayer to note at [now]: today's or a recent day's.
    (DateTime, Prayer) randomPrayer(math.Random r) => (d(15 + r.nextInt(6)), Prayer.called[r.nextInt(5)]);

    double level(LightInputs inputs) => LightModel.compute(inputs, now).level;

    test('noting a prayer never lowers the light, and taking it back returns it exactly', () {
      for (var seed = 0; seed < seeds; seed++) {
        final r = math.Random(seed);
        final inputs = randomInputs(r);
        final (day, p) = randomPrayer(r);
        final off = inputs.copyWithSalah(inputs.salah.noting(day, p, false, today: now));
        final on = off.copyWithSalah(off.salah.noting(day, p, true, today: now));
        final back = on.copyWithSalah(on.salah.noting(day, p, false, today: now));
        expect(level(on), greaterThanOrEqualTo(level(off) - 1e-12), reason: 'seed $seed');
        expect(level(back), closeTo(level(off), 1e-12), reason: 'seed $seed');
      }
    });

    test('more pages or more adhkar never lower the light; fewer never raise it', () {
      for (var seed = 0; seed < seeds; seed++) {
        final r = math.Random(seed);
        final inputs = randomInputs(r);
        final day = d(15 + r.nextInt(6));
        final more = LightInputs(
          salah: inputs.salah,
          adhkar: inputs.adhkar.withDay(
              day,
              DhikrDay(
                  morning: math.min(1, inputs.adhkar.on(day).morning + 0.5),
                  evening: inputs.adhkar.on(day).evening,
                  other: true)),
          log: inputs.log.adding(day, [600, 601]),
          quranTarget: inputs.quranTarget,
          targetDay: inputs.targetDay,
          quranTargets: inputs.quranTargets,
          earlierTarget: inputs.earlierTarget,
          paused: inputs.paused,
        );
        expect(level(more), greaterThanOrEqualTo(level(inputs) - 1e-12), reason: 'seed $seed');
      }
    });

    test('the order of notes does not matter', () {
      for (var seed = 0; seed < seeds; seed++) {
        final r = math.Random(seed);
        final inputs = randomInputs(r);
        final notes = [for (var i = 0; i < 4; i++) (randomPrayer(r), r.nextBool())];
        SalahLog apply(Iterable<((DateTime, Prayer), bool)> list) {
          var s = inputs.salah;
          for (final ((day, p), on) in list) {
            s = s.noting(day, p, on, today: now);
          }
          return s;
        }

        // Distinct prayers only: the same prayer noted then taken back is a
        // different act from taken back then noted.
        final distinct = {for (final n in notes) n.$1: n}.values.toList();
        final forward = level(inputs.copyWithSalah(apply(distinct)));
        final backward = level(inputs.copyWithSalah(apply(distinct.reversed)));
        expect(forward, closeTo(backward, 1e-12), reason: 'seed $seed');
      }
    });

    test('the light stays within the floor and 1', () {
      for (var seed = 0; seed < seeds; seed++) {
        final reading = LightModel.compute(randomInputs(math.Random(seed)), now);
        for (final v in [reading.level, ...reading.ends.values]) {
          expect(v, inInclusiveRange(LightModel.floor, 1.0), reason: 'seed $seed');
        }
      }
    });

    test('a held day changes nothing, whatever was noted on it', () {
      for (var seed = 0; seed < seeds; seed++) {
        final r = math.Random(seed);
        final inputs = randomInputs(r);
        final day = d(15 + r.nextInt(5));
        final excused = inputs.copyWithSalah(inputs.salah.excusing(day, until: day));
        final busier = excused.copyWithSalah(excused.salah.noting(day, Prayer.called[r.nextInt(5)], true, today: now));
        final reading = LightModel.compute(busier, now);
        expect(reading.ends[day],
            closeTo(reading.ends[DateTime(day.year, day.month, day.day - 1)] ?? LightModel.floor, 1e-12),
            reason: 'seed $seed');
      }
    });
  });

  group('AdhkarHistory', () {
    test('a day summed up from its counts', () {
      final adhkar = Adhkar.empty;
      expect(DhikrDay.of(AdhkarDay(d(1)), adhkar), DhikrDay.none);
      expect(const DhikrDay(morning: 1, evening: 0.5, other: true).score, closeTo(0.8, 1e-9));
    });

    test('round trip in the adhkar store; a quiet day is not kept', () async {
      SharedPreferences.setMockInitialValues({});
      final store = AdhkarStore(await SharedPreferences.getInstance());
      final h = AdhkarHistory.empty
          .withDay(d(1), const DhikrDay(morning: 1))
          .withDay(d(2), DhikrDay.none)
          .withDay(d(3), const DhikrDay(other: true));
      expect(h.days.keys, ['2026-12-01', '2026-12-03']);
      await store.saveHistory(h);
      expect(store.history().on(d(1)), const DhikrDay(morning: 1));
      expect(store.history().on(d(3)).other, isTrue);
    });
  });
}

extension on LightInputs {
  LightInputs copyWithSalah(SalahLog salah) => LightInputs(
        salah: salah,
        adhkar: adhkar,
        log: log,
        pending: pending,
        quranTarget: quranTarget,
        targetDay: targetDay,
        quranTargets: quranTargets,
        earlierTarget: earlierTarget,
        taraweehNights: taraweehNights,
        paused: paused,
      );
}
