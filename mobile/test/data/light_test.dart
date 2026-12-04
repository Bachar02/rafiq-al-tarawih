import 'dart:convert';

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

    test('salah not tracked: Quran and dhikr share the weight', () {
      expect(const DayDeeds(quran: 1, dhikr: 1).score, closeTo(1, 1e-9));
      expect(const DayDeeds(quran: 1).score, closeTo(2 / 3, 1e-9));
    });
  });

  group('LightModel.step', () {
    test('up by half the gap, down by a fifth, never below the floor', () {
      expect(LightModel.step(0.5, const DayDeeds(salah: 1, quran: 1, dhikr: 1)), closeTo(0.75, 1e-9));
      expect(LightModel.step(0.9, const DayDeeds(salah: 0)), closeTo(0.72, 1e-9));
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
      expect(r.state, LightState.resting);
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

    test('a day ends half the gap closer; a quiet day shows the next morning', () {
      final inputs = LightInputs(salah: prayed({d(1): 5, d(2): 5}), log: read({d(1): 2, d(2): 2}));
      final day2 = LightModel.compute(inputs, d(2).add(const Duration(hours: 22)));
      // Day 1 from the floor: 0.15 + 0.5 × (0.85 − 0.15) = 0.5 (no dhikr).
      expect(day2.from, closeTo(0.5, 1e-9));
      // During day 2, its deeds add their share: 0.5 + 0.5 × 0.85 × 0.5.
      expect(day2.level, closeTo(0.7125, 1e-9));
      // The night settles day 2 by the step: 0.5 + 0.5 × (0.85 − 0.5).
      final day3 = LightModel.compute(inputs, d(3).add(const Duration(hours: 8)));
      expect(day3.level, closeTo(0.675, 1e-9), reason: 'day 3 has not dimmed yet');
      final day4 = LightModel.compute(inputs, d(4).add(const Duration(hours: 8)));
      expect(day4.level, closeTo(0.675 * 0.8, 1e-9), reason: 'day 3 was quiet');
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
      expect(before.level, greaterThan(0.99));
      expect(before.state, LightState.radiant);
      expect(before.radiantRun, greaterThanOrEqualTo(10));

      final away = LightModel.compute(
          LightInputs(salah: prayed(full), log: read(pages), adhkar: dhikr), d(18).add(const Duration(hours: 8)));
      expect(away.level, closeTo(before.level * 0.512, 0.01));
      expect(away.welcomeBack, isTrue);
      expect(away.radiantRun, 0);

      final back = LightModel.compute(
        LightInputs(salah: prayed({...full, d(18): 5}), log: read({...pages, d(18): 2}), adhkar: dhikr),
        d(18).add(const Duration(hours: 22)),
      );
      expect(back.welcomeBack, isFalse, reason: 'something noted today');
      expect(back.level, closeTo(away.level + 0.5 * 0.85 * (1 - away.level), 1e-9));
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
      expect(r.today.salah, isNull);
      final tracked = LightInputs(log: read(pages), salah: prayed({d(11): 1}));
      expect(tracked.deedsOn(d(10)).salah, isNull);
      expect(tracked.deedsOn(d(11)).salah, closeTo(0.2, 1e-9));
    });

    test('Quran: the target, the cap, a Taraweeh night', () {
      final inputs = LightInputs(log: read({d(1): 3}), quranTarget: 5, taraweehNights: {'2026-12-02'});
      expect(inputs.deedsOn(d(1)).quran, closeTo(0.6, 1e-9));
      expect(inputs.deedsOn(d(2)).quran, 1);
      expect(LightInputs(log: read({d(1): 30})).deedsOn(d(1)).quran, 1);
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

  group('LightState', () {
    test('thresholds', () {
      expect(LightState.of(0.15), LightState.resting);
      expect(LightState.of(0.3), LightState.gentle);
      expect(LightState.of(0.5), LightState.growing);
      expect(LightState.of(0.7), LightState.bright);
      expect(LightState.of(0.9), LightState.radiant);
    });
  });

  group('SalahLog', () {
    test('note, undo, first noted', () {
      var log = SalahLog.empty.noting(d(3), Prayer.asr, true, today: d(3));
      log = log.noting(d(2), Prayer.fajr, true, today: d(3));
      expect(log.firstNoted, d(2));
      log = log.noting(d(2), Prayer.fajr, false, today: d(3));
      expect(log.firstNoted, d(3));
      expect(log.on(d(3)), {Prayer.asr});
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
