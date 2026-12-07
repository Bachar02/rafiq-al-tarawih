/// Each day keeps its own Quran target in the heart's light (PLAN.md §52):
/// raising the goal or starting a khatm never dims the days before.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/data/backup.dart';
import 'package:rafiq/data/khatm.dart';
import 'package:rafiq/data/light.dart';
import 'package:rafiq/data/quran_targets.dart';
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/features/heart/heart_controller.dart';

import '../support/fakes.dart';

DateTime d(int day) => DateTime(2026, 12, day);

/// [pages] pages on each day, numbered on from [first].
ReadingLog read(Map<DateTime, int> days, {int first = 1}) {
  var log = const ReadingLog();
  var page = first;
  for (final e in days.entries) {
    log = log.adding(e.key, [for (var i = 0; i < e.value; i++) page++]);
  }
  return log;
}

void main() {
  late Harness h;

  /// The app on [now] with [log] read, a goal of [goal] pages.
  Future<ProviderContainer> open(DateTime now, {ReadingLog log = const ReadingLog(), int goal = 5}) async {
    h = await Harness.create(prefs: {'daily_goal_pages': goal});
    h.now = now;
    await PrefsReadingStore(h.prefs).saveReadingLog(log);
    final c = h.container();
    addTearDown(c.dispose);
    // As the home shell does: kept from the start.
    c.listen(quranTargetsProvider, (_, __) {});
    await Future<void>.delayed(Duration.zero);
    return c;
  }

  LightReading light(ProviderContainer c) => LightModel.compute(c.read(lightInputsProvider), h.now);

  test('raising the goal dims no earlier day; today follows it', () async {
    final c = await open(d(5).add(const Duration(hours: 20)), log: read({d(3): 5, d(4): 5, d(5): 5}));
    final before = light(c);
    expect(before.today.quran, 1);
    await c.read(settingsProvider.notifier).update((s) => s.copyWith(dailyGoalPages: 10));
    final after = light(c);
    for (final day in [d(3), d(4)]) {
      expect(after.ends[day], before.ends[day], reason: '$day');
    }
    expect(after.today.quran, closeTo(0.5, 1e-9), reason: 'today: 5 of 10');
    // The next day, the goal of 10 is the 5th's own: it stays.
    h.now = d(6).add(const Duration(hours: 9));
    c.invalidate(lightInputsProvider);
    final inputs = c.read(lightInputsProvider);
    expect(inputs.targetOn(d(5)), 10);
    expect(light(c).ends[d(5)], closeTo(LightModel.step(after.from, inputs.deedsOn(d(5))), 1e-12));
  });

  test('starting a khatm dims no earlier day', () async {
    final c = await open(d(5).add(const Duration(hours: 20)), log: read({d(3): 5, d(4): 5}));
    final before = light(c);
    await c.read(khatmProvider.notifier).start(endsOn: d(14), startPage: 1);
    final after = light(c);
    expect(c.read(lightInputsProvider).targetOn(d(5)), 61, reason: "the khatm's today: 604 over 10 days");
    for (final day in [d(3), d(4)]) {
      expect(after.ends[day], before.ends[day], reason: '$day');
    }
  });

  test("the first start keeps what the app knows: the khatm's days, else the goal", () async {
    // A khatm from the 3rd to the 12th (10 days, 61 a day at first), 70
    // pages read on the 3rd; reading on the 1st, before it.
    h = await Harness.create(prefs: {'daily_goal_pages': 10});
    h.now = d(5).add(const Duration(hours: 9));
    final store = PrefsReadingStore(h.prefs);
    final log = read({d(1): 3, d(3): 70, d(4): 40});
    await store.saveReadingLog(log);
    var plan = KhatmPlan(startedOn: d(3), endsOn: d(12), startPage: 1);
    plan = plan.reading(d(3), log.on(d(3))).reading(d(4), log.on(d(4)));
    await store.saveKhatm(KhatmBook(active: plan));
    final c = h.container();
    addTearDown(c.dispose);
    final targets = c.read(quranTargetsProvider);
    expect(targets.before, 10);
    expect(targets.on(d(1)), 10, reason: 'before the khatm: the goal');
    expect(targets.on(d(3)), 61);
    expect(targets.on(d(4)), 60, reason: '534 left over 9 days');
    expect(targets.on(d(5)), isNull, reason: 'nothing read today yet');
    expect(targets.on(d(2)), isNull, reason: 'nothing read: no target needed');
    await Future<void>.delayed(Duration.zero);
    expect(PrefsReadingStore(h.prefs).quranTargets(), targets, reason: 'saved');
    // The khatm stopped later: those days keep the targets they had.
    await c.read(khatmProvider.notifier).stop();
    expect(c.read(quranTargetsProvider).on(d(3)), 61);
    expect(c.read(lightInputsProvider).targetOn(d(5)), 10);
  });

  test('a backup carries the targets; an older one starts them again', () async {
    final c = await open(d(5).add(const Duration(hours: 20)), log: read({d(4): 5}));
    await c.read(settingsProvider.notifier).update((s) => s.copyWith(dailyGoalPages: 10));
    await Future<void>.delayed(Duration.zero);
    final backup = Backup.capture(h.prefs, h.now);
    expect(backup.values, contains(PrefsReadingStore.quranTargetsKey));
    final older = Backup(
      createdAt: h.now,
      values: {...backup.values}..remove(PrefsReadingStore.quranTargetsKey),
    );
    expect(await older.restoreInto(h.prefs), isTrue);
    expect(PrefsReadingStore(h.prefs).quranTargets(), isNull);
    final again = h.container();
    addTearDown(again.dispose);
    expect(again.read(quranTargetsProvider).on(d(4)), 10, reason: 'the best it knows: the goal now');
  });

  group('QuranTargets', () {
    test('keeping: a day replaced, old days dropped, itself when unchanged', () {
      final t = QuranTargets(days: {'2025-10-01': 4, '2026-12-01': 5}, before: 5);
      expect(t.keeping(d(1), 5), same(t));
      final next = t.keeping(d(2), 10);
      expect(next.days, {'2026-12-01': 5, '2026-12-02': 10});
      expect(next.before, 5);
    });

    test('JSON round trip; bad days reported; an unreadable record set aside', () async {
      final t = QuranTargets(days: {'2026-12-01': 5, '2026-12-02': 61}, before: 5);
      expect(QuranTargets.fromJson(t.toJson()), t);
      var dropped = false;
      final read = QuranTargets.fromJson({
        'v': 1,
        'before': 2,
        'days': {'2026-12-01': 3, 'x': 4, '2026-12-02': 'y'},
      }, dropped: () => dropped = true);
      expect(read!.days, {'2026-12-01': 3});
      expect(dropped, isTrue);
      expect(QuranTargets.fromJson({'v': 1, 'days': {}}), isNull, reason: 'no before');
      expect(QuranTargets.fromJson({'v': 2}), isNull);

      h = await Harness.create(prefs: {PrefsReadingStore.quranTargetsKey: '{"v":1,"before":5,"days":{"x":1}}'});
      final store = PrefsReadingStore(h.prefs);
      expect(store.quranTargets(), QuranTargets(before: 5));
      await Future<void>.delayed(Duration.zero);
      expect(
          h.prefs
              .getKeys()
              .where((k) => k.startsWith(PrefsReadingStore.unreadablePrefix(PrefsReadingStore.quranTargetsKey))),
          hasLength(1));
    });
  });

  test("KhatmPlan.targetOn: today's target today, that morning's for a past day", () {
    var plan = KhatmPlan(startedOn: d(1), endsOn: d(10), startPage: 1);
    plan = plan.reading(d(1), [for (var p = 1; p <= 100; p++) p]).reading(d(2), [for (var p = 101; p <= 150; p++) p]);
    expect(plan.targetOn(d(1)), 61, reason: '604 over 10 days');
    expect(plan.targetOn(d(2)), 56, reason: '504 over 9 days');
    expect(plan.targetOn(d(2)), plan.todayTarget(d(2)));
    expect(plan.targetOn(d(3)), plan.todayTarget(d(3)));
  });
}
