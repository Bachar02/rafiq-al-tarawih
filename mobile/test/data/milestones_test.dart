import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/data/khatm.dart';
import 'package:rafiq/data/milestones.dart';
import 'package:rafiq/data/reading_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Counted reading, one page on each day from [first] to [last].
ReadingLog daysRead(DateTime first, DateTime last) {
  var log = const ReadingLog();
  for (var d = first; !d.isAfter(last); d = DateTime(d.year, d.month, d.day + 1)) {
    log = log.adding(d, [d.day]);
  }
  return log;
}

KhatmRecord khatm(DateTime start, DateTime done) => KhatmRecord(startedOn: start, completedOn: done);

void main() {
  final evening = DateTime(2026, 11, 4, 20);
  final noKhatm = KhatmBook();

  group('the run threshold', () {
    test('nothing below 3 days, then the largest reached', () {
      expect([
        for (final d in [0, 1, 2, 3, 6, 7, 13, 14, 29, 30, 59, 60, 99, 100, 364]) runThreshold(d)
      ], [
        null,
        null,
        null,
        3,
        3,
        7,
        7,
        14,
        14,
        30,
        30,
        60,
        60,
        100,
        100
      ]);
    });

    test('after a year, each further year', () {
      expect([
        for (final d in [365, 400, 729, 730, 1095]) runThreshold(d)
      ], [
        365,
        365,
        365,
        730,
        1095
      ]);
    });
  });

  group('a run of days', () {
    test('two days: nothing yet', () {
      final log = daysRead(DateTime(2026, 11, 3), DateTime(2026, 11, 4));
      expect(milestonesOn(evening, counted: log, khatm: noKhatm), isEmpty);
    });

    test('reaching 3 days today, named by its first day', () {
      final log = daysRead(DateTime(2026, 11, 2), DateTime(2026, 11, 4));
      final m = milestonesOn(evening, counted: log, khatm: noKhatm).single as RunMilestone;
      expect(m, RunMilestone(days: 3, threshold: 3, startedOn: DateTime(2026, 11, 2)));
      expect(m.id, 'run:3:2026-11-02');
    });

    test('today not read yet: the run up to yesterday still counts', () {
      final log = daysRead(DateTime(2026, 10, 29), DateTime(2026, 11, 3));
      final m = milestonesOn(evening, counted: log, khatm: noKhatm).single as RunMilestone;
      expect((m.days, m.threshold, m.startedOn), (6, 3, DateTime(2026, 10, 29)));
    });

    test('several days counted at once can pass a threshold: the run says its length', () {
      final log = daysRead(DateTime(2026, 10, 27), DateTime(2026, 11, 4)); // 9 days
      final m = milestonesOn(evening, counted: log, khatm: noKhatm).single as RunMilestone;
      expect((m.days, m.threshold), (9, 7));
    });

    test('the same length after a break is another run, another id', () {
      final first = daysRead(DateTime(2026, 10, 20), DateTime(2026, 10, 22));
      final second = first.merging(daysRead(DateTime(2026, 11, 2), DateTime(2026, 11, 4)));
      final a = milestonesOn(DateTime(2026, 10, 22, 20), counted: first, khatm: noKhatm).single;
      final b = milestonesOn(evening, counted: second, khatm: noKhatm).single;
      expect(a.id, isNot(b.id));
    });

    test('a run with two days since its last day read is over: nothing', () {
      final log = daysRead(DateTime(2026, 10, 20), DateTime(2026, 11, 1));
      expect(milestonesOn(evening, counted: log, khatm: noKhatm), isEmpty);
    });

    test('one day of rest keeps it (PLAN.md §44, D4): the run still began on its first day', () {
      final log = daysRead(DateTime(2026, 10, 20), DateTime(2026, 11, 2));
      final m = milestonesOn(evening, counted: log, khatm: noKhatm).single as RunMilestone;
      expect((m.days, m.threshold, m.startedOn), (14, 14, DateTime(2026, 10, 20)));
    });

    test('runs cross the month end and daylight saving', () {
      // Europe and North Africa change their clocks on the last Sunday of October.
      final log = daysRead(DateTime(2026, 10, 20), DateTime(2026, 11, 4));
      final m = milestonesOn(evening, counted: log, khatm: noKhatm).single as RunMilestone;
      expect((m.days, m.threshold, m.startedOn), (16, 14, DateTime(2026, 10, 20)));
    });
  });

  group('a khatm', () {
    test('completed today: the number it is among those kept', () {
      final book = KhatmBook(finished: [
        khatm(DateTime(2026, 10, 1), DateTime(2026, 11, 4)),
        khatm(DateTime(2026, 6, 1), DateTime(2026, 7, 1)),
      ]);
      final m = milestonesOn(evening, counted: const ReadingLog(), khatm: book).single as KhatmMilestone;
      expect(m.number, 2);
      expect(m.record.completedOn, DateTime(2026, 11, 4));
      expect(m.id, 'khatm:2026-10-01:2026-11-04');
    });

    test('still celebrated a week later (the app was not opened), never after', () {
      final book = KhatmBook(finished: [khatm(DateTime(2026, 10, 1), DateTime(2026, 10, 28))]);
      expect(milestonesOn(evening, counted: const ReadingLog(), khatm: book), hasLength(1));
      expect(milestonesOn(DateTime(2026, 11, 5, 9), counted: const ReadingLog(), khatm: book), isEmpty);
    });

    test('an old history is not celebrated when the feature arrives', () {
      final book = KhatmBook(finished: [
        khatm(DateTime(2026, 3, 1), DateTime(2026, 4, 1)),
        khatm(DateTime(2025, 3, 1), DateTime(2025, 4, 1)),
      ]);
      expect(milestonesOn(evening, counted: const ReadingLog(), khatm: book), isEmpty);
    });

    test('a khatm comes before the run', () {
      final book = KhatmBook(finished: [khatm(DateTime(2026, 10, 1), DateTime(2026, 11, 4))]);
      final log = daysRead(DateTime(2026, 10, 28), DateTime(2026, 11, 4));
      expect(
          milestonesOn(evening, counted: log, khatm: book).map((m) => m.runtimeType), [KhatmMilestone, RunMilestone]);
    });
  });

  group('the celebrated ids', () {
    Future<CelebrationStore> store([Map<String, Object> values = const {}]) async {
      SharedPreferences.setMockInitialValues(values);
      return CelebrationStore(await SharedPreferences.getInstance());
    }

    test('none at first; added ones are kept', () async {
      final s = await store();
      expect(s.celebrated(), isEmpty);
      expect(await s.add(['run:3:2026-11-02', 'khatm:2026-10-01:2026-11-04']), isTrue);
      expect(s.celebrated(), {'run:3:2026-11-02', 'khatm:2026-10-01:2026-11-04'});
    });

    test('no record, or an unreadable one: not started, nothing celebrated', () async {
      expect((await store()).started, isFalse);
      for (final raw in ['not json', '{"v":2,"ids":[]}', '{"v":1,"ids":"x"}']) {
        final s = await store({CelebrationStore.key: raw});
        expect(s.started, isFalse, reason: raw);
        expect(s.celebrated(), isEmpty, reason: raw);
        await s.add(['a']);
        expect(s.started, isTrue, reason: raw);
        expect(s.celebrated(), {'a'}, reason: raw);
      }
    });

    test('an empty record is a start', () async {
      final s = await store();
      await s.add(const []);
      expect(s.started, isTrue);
      expect(s.celebrated(), isEmpty);
    });

    test('only the latest are kept', () async {
      final s = await store();
      await s.add([for (var i = 0; i < CelebrationStore.keep + 5; i++) 'id$i']);
      final kept = s.celebrated();
      expect(kept, hasLength(CelebrationStore.keep));
      expect(kept, isNot(contains('id0')));
      expect(kept, contains('id${CelebrationStore.keep + 4}'));
    });
  });
}
