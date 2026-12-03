import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/core/prayer/prayer_times.dart';
import 'package:rafiq/features/notifications/notification_planner.dart';
import 'package:rafiq/features/prayer/adhan_sync.dart' show adhanDays;
import 'package:rafiq/features/progress/reminder.dart' show reminderDays;
import 'package:rafiq/services/reminders.dart';

import '../support/fakes.dart';

/// A source the test controls.
class TestSource implements NotificationSource {
  TestSource(this.id, {this.on = true, this.reminders = const []});

  @override
  final NotificationSourceId id;
  bool on;
  List<Reminder> reminders;
  Error? failWith;
  final contexts = <PlanContext>[];

  @override
  bool get isOn => on;

  @override
  SourceOutput plan(PlanContext context) {
    contexts.add(context);
    if (failWith != null) throw failWith!;
    if (id == NotificationSourceId.dhikr) {
      return RuleOutput(
        on ? const DhikrPlan(title: 'Dhikr', everyHours: 2, fromHour: 8, toHour: 22, items: [_subhan]) : DhikrPlan.off,
        channelName: 'Adhkar',
        closeLabel: 'Close',
      );
    }
    return ScheduledOutput(
      id == NotificationSourceId.adhan ? ReminderKind.adhan : ReminderKind.reading,
      on ? reminders : const [],
      channelName: id.name,
    );
  }
}

const _subhan = DhikrText(id: 's', arabic: 'سبحان الله');

/// [FakeReminders] whose adhan scheduling waits for [adhanGate].
class GatedReminders extends FakeReminders {
  Completer<void>? adhanGate;
  final order = <String>[];

  @override
  Future<void> replace(List<Reminder> reminders,
      {required String channelName,
      ReminderKind kind = ReminderKind.reading,
      List<NotifyButton> buttons = const []}) async {
    if (kind == ReminderKind.adhan && adhanGate != null) await adhanGate!.future;
    order.add('${kind.name}:${reminders.length}');
    return super.replace(reminders, channelName: channelName, kind: kind, buttons: buttons);
  }
}

Reminder at(DateTime t, [String title = 'x']) => Reminder(at: t, title: title, body: '');

void main() {
  group('the id table', () {
    test('every range is its own: none overlaps another', () {
      for (final a in notificationIdRanges) {
        for (final b in notificationIdRanges) {
          if (!identical(a, b)) expect(a.overlaps(b), isFalse, reason: '$a and $b');
        }
      }
    });

    test('each kind fits its range', () {
      expect(reminderDays, lessThanOrEqualTo(readingIdCount), reason: 'a reading reminder a day');
      expect(adhanSlotDays * adhanSlotsPerDay, lessThanOrEqualTo(adhanIdCycle - 1), reason: 'the last id is the test');
      expect(adhanDays, lessThan(adhanSlotDays), reason: 'a slot is not reused while pending');
      expect(dhikrIdBase + dhikrIdCycle, dhikrCardId, reason: 'the card right after the plugin\'s range, outside it');
    });

    test('the native dhikr notification uses the id the table gives it', () {
      final kotlin = File('android/app/src/main/kotlin/app/rafiq/rafiq/Dhikr.kt').readAsStringSync();
      expect(RegExp(r'private const val ID = (\d+)').firstMatch(kotlin)![1], '$dhikrCardId');
    });

    test('the native ayah notification uses the id the table gives it', () {
      final kotlin = File('android/app/src/main/kotlin/app/rafiq/rafiq/Ayah.kt').readAsStringSync();
      expect(RegExp(r'private const val ID = (\d+)').firstMatch(kotlin)![1], '$ayahNoteId');
    });
  });

  group('the alarm budget', () {
    test('well under Samsung\'s ~500, shares within it, room left for what comes', () {
      expect(AlarmBudget.total, lessThan(500));
      // My Day's reminders (Phase E): a week of 9 a day fits; room left after them.
      expect(AlarmBudget.shares[NotificationSourceId.tasks], greaterThanOrEqualTo(7 * 9));
      expect(AlarmBudget.shares[NotificationSourceId.tasks], lessThanOrEqualTo(taskIdCount));
      expect(AlarmBudget.unassigned, greaterThanOrEqualTo(100));
    });

    test('today\'s most fits its share: nothing is cut', () {
      expect(reminderDays, lessThanOrEqualTo(AlarmBudget.shares[NotificationSourceId.reading]!));
      // Every day of the month, all five prayers, and the renewal notice.
      expect(adhanDays * 5 + 1, lessThanOrEqualTo(AlarmBudget.shares[NotificationSourceId.adhan]!));
      expect(AlarmBudget.shares[NotificationSourceId.dhikr], 1);
      expect(AlarmBudget.shares[NotificationSourceId.ayah], 1, reason: 'one alarm at a time, like the dhikr');
      // The home-screen widget's redraw (PLAN.md §45): one alarm, never more.
      expect(AlarmBudget.shares[NotificationSourceId.glance], 1);
      expect(AlarmBudget.total - AlarmBudget.unassigned, 277);
      expect(14 * 2, lessThanOrEqualTo(AlarmBudget.shares[NotificationSourceId.notes]!), reason: 'two notes a day');
      expect(AlarmBudget.shares[NotificationSourceId.notes], lessThanOrEqualTo(noteIdCount));
    });

    test('a list over its share keeps its soonest', () {
      final base = DateTime(2026, 11, 4);
      final many = [for (var i = 30; i >= 0; i--) at(base.add(Duration(hours: i)))];
      final fitted =
          AlarmBudget.fit(NotificationSourceId.reading, ScheduledOutput(ReminderKind.reading, many, channelName: 'r'))
              as ScheduledOutput;
      expect(fitted.reminders, hasLength(AlarmBudget.shares[NotificationSourceId.reading]));
      expect(fitted.reminders.first.at, base);
      expect(
          fitted.reminders.last.at, base.add(Duration(hours: AlarmBudget.shares[NotificationSourceId.reading]! - 1)));
    });
  });

  group('the nudge policy', () {
    const policy = NudgePolicy(perDay: 2);
    final now = DateTime(2026, 11, 4, 6);
    Nudge n(int day, int hour, {int minute = 0, int priority = 0}) =>
        Nudge(at(DateTime(2026, 11, day, hour, minute), '$day $hour:$minute p$priority'), priority: priority);

    test('none in the night, none in the past', () {
      final kept = policy.apply([n(4, 5), n(4, 7), n(4, 22), n(4, 23), n(5, 6), n(5, 21)], now: now);
      expect([for (final r in kept) r.title], ['4 7:0 p0', '5 21:0 p0']);
    });

    test('none in a prayer window: 10 minutes before the adhan to 30 after (PLAN.md §44, D2)', () {
      final dhuhr = DateTime(2026, 11, 4, 12, 0);
      final kept = policy.apply(
        [n(4, 11, minute: 49), n(4, 11, minute: 50), n(4, 12, minute: 29), n(4, 12, minute: 30)],
        now: now,
        windows: [(start: dhuhr.subtract(PrayerWindows.before), end: dhuhr.add(PrayerWindows.after))],
      );
      expect([for (final r in kept) r.title], ['4 11:49 p0']);
      final later = policy.apply([n(4, 12, minute: 30)],
          now: now,
          windows: [
            (start: dhuhr.subtract(PrayerWindows.before), end: dhuhr.add(PrayerWindows.after)),
          ]);
      expect([for (final r in later) r.title], ['4 12:30 p0'], reason: 'the window ends at +30');
    });

    test('the windows of a day: Friday Dhuhr from 15 minutes before to 75 after', () {
      final times = prayerDay(
          year: 2026, month: 11, day: 6, latitude: 36.8065, longitude: 10.1815, method: PrayerMethod.tunisia)!;
      final friday = PrayerWindows.of(times, friday: true);
      final weekday = PrayerWindows.of(times, friday: false);
      final dhuhr = times.at(Prayer.dhuhr);
      expect(friday, hasLength(5));
      expect(
          friday[1], (start: dhuhr.subtract(const Duration(minutes: 15)), end: dhuhr.add(const Duration(minutes: 75))));
      expect(weekday[1],
          (start: dhuhr.subtract(const Duration(minutes: 10)), end: dhuhr.add(const Duration(minutes: 30))));
      expect(friday[0], weekday[0], reason: 'only Dhuhr changes on Friday');
    });

    test('two of a day at least two hours apart: the higher priority keeps its place', () {
      final kept = policy.apply([n(4, 9, priority: 1), n(4, 10, priority: 2), n(4, 13)], now: now);
      expect([for (final r in kept) r.title], ['4 10:0 p2', '4 13:0 p0']);
    });

    test('none a day at level "only what I set"', () {
      expect(const NudgePolicy(perDay: 0).apply([n(4, 9)], now: now), isEmpty);
    });

    test('none during the Taraweeh quiet', () {
      final kept = policy.apply([n(4, 20), n(4, 21, minute: 30)], now: now, quietUntil: DateTime(2026, 11, 4, 21));
      expect([for (final r in kept) r.title], ['4 21:30 p0']);
    });

    test('at most N a day, the highest priority first, then the earliest; in time order', () {
      final kept = policy.apply(
        [n(4, 9), n(4, 10, priority: 2), n(4, 11), n(4, 12, priority: 1), n(5, 9), n(5, 11)],
        now: now,
      );
      expect([for (final r in kept) r.title], ['4 10:0 p2', '4 12:0 p1', '5 9:0 p0', '5 11:0 p0']);
    });
  });

  group('the planner', () {
    late Harness h;
    late GatedReminders reminders;
    late ProviderContainer c;
    late TestSource reading, dhikr, adhan;
    final errors = <FlutterErrorDetails>[];

    NotificationPlanner planner() => c.read(notificationPlannerProvider);

    setUp(() async {
      h = await Harness.create();
      reminders = GatedReminders();
      h.reminders = reminders;
      reading = TestSource(NotificationSourceId.reading, reminders: [at(DateTime(2026, 11, 5, 20))]);
      dhikr = TestSource(NotificationSourceId.dhikr);
      adhan = TestSource(NotificationSourceId.adhan, reminders: [at(DateTime(2026, 11, 5, 5))]);
      c = ProviderContainer(overrides: [
        ...h.overrides,
        notificationPlannerProvider.overrideWith((ref) => NotificationPlanner(ref, sources: [reading, dhikr, adhan])),
      ]);
      addTearDown(c.dispose);
      errors.clear();
      final previous = FlutterError.onError;
      FlutterError.onError = errors.add;
      addTearDown(() => FlutterError.onError = previous);
    });

    test('sends each source once; nothing changed, nothing sent again; force sends', () async {
      await planner().sync();
      expect((reminders.replaced, reminders.dhikrReplaced, reminders.adhanReplaced), (1, 1, 1));
      await planner().sync();
      expect((reminders.replaced, reminders.dhikrReplaced, reminders.adhanReplaced), (1, 1, 1));
      await planner().sync(force: true);
      expect((reminders.replaced, reminders.dhikrReplaced, reminders.adhanReplaced), (2, 2, 2));
    });

    test('only the sources asked', () async {
      await planner().sync(only: const {NotificationSourceId.reading});
      expect((reminders.replaced, reminders.dhikrReplaced, reminders.adhanReplaced), (1, 0, 0));
    });

    test('off since the app started: the phone is left alone; turned off after: cancelled', () async {
      reading.on = false;
      await planner().sync();
      expect(reminders.replaced, 0);
      reading.on = true;
      await planner().sync();
      reading.on = false;
      await planner().sync();
      expect(reminders.replaced, 2);
      expect(reminders.scheduled, isEmpty);
    });

    test('a rule is sent again once a day, not each time', () async {
      await planner().sync();
      h.now = DateTime(2026, 11, 4, 23);
      await planner().sync();
      expect(reminders.dhikrReplaced, 1);
      h.now = DateTime(2026, 11, 5, 9);
      await planner().sync();
      expect(reminders.dhikrReplaced, 2);
    });

    test('a source that fails stops no other, and is reported, not thrown', () async {
      dhikr.failWith = StateError('broken');
      await planner().sync();
      expect((reminders.replaced, reminders.adhanReplaced), (1, 1));
      expect(errors.single.library, 'notifications (dhikr)');
    });

    test('a slow adhan scheduling never holds up the reading reminder', () async {
      reminders.adhanGate = Completer<void>();
      final all = planner().sync();
      await planner().sync(force: true, only: const {NotificationSourceId.reading});
      expect(reminders.order, ['reading:1', 'reading:1'], reason: 'done while the adhan waits');
      reminders.adhanGate!.complete();
      await all;
      expect(reminders.order.last, 'adhan:1');
    });

    test('a source\'s schedulings never interleave: the last state lands last, stale work is not sent', () async {
      reminders.adhanGate = Completer<void>();
      final first = planner().sync();
      adhan.reminders = [at(DateTime(2026, 11, 5, 5)), at(DateTime(2026, 11, 5, 12))];
      final second = planner().sync();
      reminders.adhanGate!.complete();
      await Future.wait([first, second]);
      // Each scheduling plans when its turn comes: the first already sees
      // the second state, and the second finds nothing left to send.
      expect(reminders.order.where((o) => o.startsWith('adhan')).last, 'adhan:2');
      expect(reminders.adhan, hasLength(2));
      expect(reminders.adhanReplaced, 1, reason: 'the same state is not sent twice');
    });

    test('Taraweeh: one quiet for every source, 3 hours, then none', () async {
      await planner().taraweeh(on: true);
      expect(adhan.contexts.last.quietUntil, h.now.add(const Duration(hours: 3)));
      expect(dhikr.contexts.last.quietUntil, h.now.add(const Duration(hours: 3)));
      h.now = h.now.add(const Duration(hours: 4));
      expect(planner().context(exact: true).quietUntil, isNull, reason: 'over');
      await planner().taraweeh(on: false);
      expect(adhan.contexts.last.quietUntil, isNull);
    });

    test('over its share, a source sends its soonest', () async {
      adhan.reminders = [for (var i = 0; i < 300; i++) at(DateTime(2026, 11, 5).add(Duration(minutes: i)))];
      await planner().sync();
      expect(reminders.adhan, hasLength(AlarmBudget.shares[NotificationSourceId.adhan]));
    });
  });
}
