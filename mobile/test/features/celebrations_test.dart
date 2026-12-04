import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/data/milestones.dart';
import 'package:rafiq/data/reading_store.dart';

import '../support/fakes.dart';

/// Counted reading, one page a day, from [first] to [last], as stored.
String logOf(DateTime first, DateTime last) {
  var log = const ReadingLog();
  for (var d = first; !d.isAfter(last); d = DateTime(d.year, d.month, d.day + 1)) {
    log = log.adding(d, [d.day]);
  }
  return '{"v":1,"days":{${[for (final e in log.days.entries) '"${e.key}":${e.value.toList()}'].join(',')}}}';
}

void main() {
  // The harness's today: Wednesday 4 November 2026, 20:00.
  Future<(Harness, ProviderContainer)> open(Map<String, Object> prefs) async {
    final h = await Harness.create(prefs: prefs);
    final c = h.container();
    addTearDown(c.dispose);
    return (h, c);
  }

  group('the first launch of this version: history is not news', () {
    test('a 40-day run, a khatm of yesterday: marked, never handed out', () async {
      final (h, c) = await open({
        PrefsReadingStore.logKey: logOf(DateTime(2026, 9, 26), DateTime(2026, 11, 4)),
        PrefsReadingStore.khatmKey: '{"v":1,"finished":[{"start":"2026-10-05","done":"2026-11-03"}]}',
      });
      final celebrations = c.read(celebrationsProvider);
      expect(milestonesOn(h.now, counted: c.read(readingProgressProvider), khatm: c.read(khatmProvider)), hasLength(2),
          reason: 'both are reached');
      await celebrations.start();
      expect(await celebrations.take(), isEmpty);
      expect(CelebrationStore(h.prefs).celebrated(), {'run:30:2026-09-26', 'khatm:2026-10-05:2026-11-03'});
    });

    test('a take asked at once still waits for the start', () async {
      final (_, c) = await open({PrefsReadingStore.logKey: logOf(DateTime(2026, 10, 20), DateTime(2026, 11, 4))});
      final celebrations = c.read(celebrationsProvider);
      final started = celebrations.start();
      expect(await celebrations.take(), isEmpty);
      await started;
    });

    test('nothing read yet: the start is recorded, and the first run is said later', () async {
      final (h, c) = await open({});
      final celebrations = c.read(celebrationsProvider);
      await celebrations.start();
      expect(CelebrationStore(h.prefs).started, isTrue);
      await c.read(readingProgressProvider.notifier).add(
            ReadingLog({
              for (final d in ['2026-11-02', '2026-11-03', '2026-11-04']) d: {1}
            }),
          );
      expect((await celebrations.take()).single.id, 'run:3:2026-11-02');
    });

    test('after the start, the next threshold of the same run is said', () async {
      // 59 days up to yesterday: 30 is history; reading today makes 60.
      final (_, c) = await open({PrefsReadingStore.logKey: logOf(DateTime(2026, 9, 6), DateTime(2026, 11, 3))});
      final celebrations = c.read(celebrationsProvider);
      await celebrations.start();
      await c.read(readingProgressProvider.notifier).add(const ReadingLog().adding(DateTime(2026, 11, 4), [9]));
      final m = (await celebrations.take()).single as RunMilestone;
      expect((m.days, m.threshold), (60, 60));
    });

    test('a record already there: the start changes nothing', () async {
      final (h, c) = await open({
        PrefsReadingStore.logKey: logOf(DateTime(2026, 11, 2), DateTime(2026, 11, 4)),
        CelebrationStore.key: '{"v":1,"ids":[]}',
        CelebrationStore.runsKey: true,
      });
      final celebrations = c.read(celebrationsProvider);
      await celebrations.start();
      expect(CelebrationStore(h.prefs).celebrated(), isEmpty);
      expect((await celebrations.take()).single.id, 'run:3:2026-11-02', reason: 'reached under this version');
    });

    test('runs became days in a row only (PLAN.md §47.9): the runs reached are marked once, silently', () async {
      // Under the rest-day rule this was one run from 29 October, already
      // celebrated; in a row only, it is the run from 1 November.
      final (h, c) = await open({
        PrefsReadingStore.logKey: jsonEncode({
          'v': 1,
          'days': {
            for (final d in ['2026-10-29', '2026-10-30', '2026-11-01', '2026-11-02', '2026-11-03', '2026-11-04']) d: [1]
          },
        }),
        CelebrationStore.key: '{"v":1,"ids":["run:3:2026-10-29"]}',
      });
      final celebrations = c.read(celebrationsProvider);
      await celebrations.start();
      expect(CelebrationStore(h.prefs).celebrated(), {'run:3:2026-10-29', 'run:3:2026-11-01'});
      expect(CelebrationStore(h.prefs).runsMarked, isTrue);
      expect(await celebrations.take(), isEmpty, reason: 'history, not news');
      await celebrations.start();
      expect(CelebrationStore(h.prefs).celebrated(), {'run:3:2026-10-29', 'run:3:2026-11-01'}, reason: 'once');
    });
  });
}
