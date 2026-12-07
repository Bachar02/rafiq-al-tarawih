import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/core/prayer/prayer_times.dart';
import 'package:rafiq/data/day_tasks.dart';
import 'package:rafiq/data/notify_inbox.dart';
import 'package:rafiq/data/notify_log.dart';
import 'package:rafiq/data/prayer_settings.dart';
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/features/notifications/notify_journal.dart';
import 'package:rafiq/services/reminders.dart';

import '../support/app_nav.dart';
import '../support/fakes.dart';

/// The notification log through the real planner and sources (PLAN.md §44,
/// P0): what was delivered, tapped, followed; the ayah's and the dhikr's
/// own events; when reading began. Nothing the user sees changes.
void main() {
  late Harness h;
  late ProviderContainer c;

  Future<void> start([Map<String, Object> prefs = const {}]) async {
    h = await Harness.create(prefs: {'note_kahf': false, 'note_encouragement': false, ...prefs});
    c = h.container();
    addTearDown(c.dispose);
  }

  NotifyLog log() => c.read(notifyLogProvider);
  NotificationPlannerLike planner() => NotificationPlannerLike(c);

  /// The reading reminder on, at 20:30 (the harness's day: Wednesday
  /// 4 November 2026, 20:00).
  const reminderOn = {'reminder_on': true, 'reminder_minutes': 20 * 60 + 30};

  group('delivered', () {
    test('the planner sends tagged reminders; the week ahead waits in the outbox', () async {
      await start(reminderOn);
      await planner().sync();
      final sent = h.reminders.scheduled;
      expect(sent, hasLength(7));
      expect(sent.first.topic, NotifyTopic.reading);
      expect(sent.first.tag, 'reading@2026-11-04T20:30');
      await pumpEventQueue();
      expect(log().outbox[NotifyKind.reading]!.map((p) => p.key), [for (final r in sent) r.tag]);
      expect(log().entries, isEmpty);
      // Saved with the reading store's rules (so in the backup).
      expect(PrefsReadingStore(h.prefs).notifyLog(), log());
    });

    test('once its time has passed, the next planning logs it as delivered', () async {
      await start(reminderOn);
      await planner().sync();
      h.now = DateTime(2026, 11, 4, 21);
      await planner().sync();
      await pumpEventQueue();
      expect(log().entries.single.key, 'reading@2026-11-04T20:30');
      expect(log().outbox[NotifyKind.reading]!.first.at, DateTime(2026, 11, 5, 20, 30));
    });

    test('read before its time: withdrawn, never logged', () async {
      await start(reminderOn);
      await planner().sync();
      c.read(readingTimesProvider.notifier).pageRead(DateTime(2026, 11, 4, 20, 10));
      await c.read(readingSessionProvider.notifier).flush();
      // Pages read today: the planner moves the reminders to tomorrow.
      c.read(readingSessionProvider.notifier)
        ..setVisible(true)
        ..showPage(50);
      h.now = DateTime(2026, 11, 4, 20, 11);
      c.read(readingSessionProvider.notifier).setVisible(false);
      await planner().sync();
      h.now = DateTime(2026, 11, 4, 22);
      await planner().sync();
      await pumpEventQueue();
      expect(log().entries, isEmpty);
    });

    test('the adhan is never logged, and its reminders carry no tag', () async {
      await start({
        PrayerSettingsStore.key: jsonEncode(
            const PrayerSettings().withPlace(loadCities().located(36.8065, 10.1815)).withAdhan(on: true).toJson()),
      });
      await planner().sync();
      expect(h.reminders.adhan, isNotEmpty);
      expect(h.reminders.adhan.every((r) => r.topic == null && r.tag == null), isTrue);
      await pumpEventQueue();
      expect(log().outbox.keys, isNot(contains(anything)));
    });

    test('notes and tasks have their topics', () async {
      await start({
        'note_kahf': true,
        PrefsReadingStore.dayTasksKey: jsonEncode(DayTasks(tasks: [
          DayTask(id: 't1', title: 'Walk', timing: const ClockTiming(21, 0), repeat: const EveryDay(), remind: true),
        ]).toJson()),
      });
      await planner().sync();
      expect(h.reminders.notes.first.tag, 'kahf@2026-11-06T09:00');
      expect(h.reminders.tasks.first.tag, 'task:t1@2026-11-04T21:00');
      await pumpEventQueue();
      expect(log().outbox.keys, containsAll([NotifyKind.note, NotifyKind.task]));
    });
  });

  group('what came of it', () {
    test('a tap with its tag marks it opened; the payload still opens its place', () async {
      await start(reminderOn);
      await planner().sync();
      final first = h.reminders.scheduled.first;
      expect(payloadRoute(taggedPayload(readingPayload, first.tag)), readingPayload);
      h.now = DateTime(2026, 11, 4, 20, 35);
      await c.read(notifyLogProvider.notifier).tapped(taggedPayload(readingPayload, first.tag));
      expect(log().entries.single.openedAt, DateTime(2026, 11, 4, 20, 35));
    });

    test('followed: reading began within 2 hours; settled once the window has passed', () async {
      await start(reminderOn);
      await planner().sync();
      h.now = DateTime(2026, 11, 4, 21);
      c.read(readingTimesProvider.notifier).pageRead(h.now);
      await planner().sync();
      await pumpEventQueue();
      expect(log().entries.single.resolved, isFalse, reason: 'its window is still open');
      h.now = DateTime(2026, 11, 4, 22, 31);
      h.reminders.inShade = {};
      await planner().sync();
      await pumpEventQueue();
      expect(log().entries.first.followed, isTrue);
      expect(log().entries.first.stillShown, isFalse);
    });

    test('not followed: nothing read; still in the shade is recorded', () async {
      await start(reminderOn);
      await planner().sync();
      h.now = DateTime(2026, 11, 4, 23);
      // The first reading reminder sent has the reading kind's first id.
      h.reminders.inShade = {readingIdBase, adhanIdBase};
      await planner().sync();
      await pumpEventQueue();
      expect(log().entries.single.followed, isFalse);
      expect(log().entries.single.stillShown, isTrue);
    });

    test('the shade is read before the planner withdraws what is in it', () async {
      h = await Harness.create(prefs: reminderOn);
      h.reminders = _WithdrawingReminders();
      c = h.container();
      addTearDown(c.dispose);
      await planner().sync();
      h.now = DateTime(2026, 11, 4, 23);
      h.reminders.inShade = {readingIdBase};
      // The app is opened: the reading reminders are planned again (today's
      // is past), which clears the shade's reading reminder on the phone.
      await planner().sync();
      expect(h.reminders.inShade, isEmpty, reason: 'withdrawn by the new scheduling');
      expect(log().entries.single.stillShown, isTrue, reason: 'seen in the shade before that');
    });

    test('a task is followed by its tick that day', () async {
      await start({
        PrefsReadingStore.dayTasksKey: jsonEncode(DayTasks(tasks: [
          DayTask(id: 't1', title: 'Walk', timing: const ClockTiming(20, 15), repeat: const EveryDay(), remind: true),
        ]).toJson()),
      });
      await planner().sync();
      h.now = DateTime(2026, 11, 4, 20, 20);
      await c.read(dayTasksProvider.notifier).setDone('t1', true);
      h.now = DateTime(2026, 11, 4, 23);
      await planner().sync();
      await pumpEventQueue();
      expect(log().entries.single.topic, 'task:t1');
      expect(log().entries.single.followed, isTrue);
    });

    test('the ayah and the dhikr: their own events, and their taps', () async {
      await start();
      h.reminders.nativeEvents.addAll([
        NativeNotifyEvent(NativeNotifyEvent.ayahPosted, DateTime(2026, 11, 4, 11, 26, 30)),
        NativeNotifyEvent(NativeNotifyEvent.dhikrShown, DateTime(2026, 11, 4, 16)),
        NativeNotifyEvent(NativeNotifyEvent.dhikrClosed, DateTime(2026, 11, 4, 16, 2)),
      ]);
      h.now = DateTime(2026, 11, 4, 12);
      await c.read(notifyLogProvider.notifier).tapped('${ayahPayloadPrefix}6000');
      await c.read(notifyLogProvider.notifier).tapped(dhikrPayload);
      expect(log().entries.single.key, 'ayah@2026-11-04T11:26');
      expect(log().entries.single.openedAt, DateTime(2026, 11, 4, 12));
      expect(log().dhikr['2026-11-04'], const DhikrDay(shown: 1, closed: 1, opened: 1));
      h.reminders.nativeEvents.add(NativeNotifyEvent(NativeNotifyEvent.ayahPosted, DateTime(2026, 11, 5, 15)));
      h.reminders.nativeEvents.add(NativeNotifyEvent(NativeNotifyEvent.ayahDismissed, DateTime(2026, 11, 5, 15, 5)));
      h.now = DateTime(2026, 11, 5, 18);
      await c.read(notifyLogProvider.notifier).refresh();
      expect(log().entries.last.dismissed, isTrue);
      expect(log().entries.last.followed, isFalse, reason: 'swiped away: not opened');
      expect(log().entries.first.followed, isTrue, reason: 'the ayah is followed by opening it');
    });

    test('a store that fails: the reminders are still scheduled, and the log tries again later', () async {
      h = await Harness.create(prefs: reminderOn);
      final failing = FailingStore(PrefsReadingStore(h.prefs));
      h.readingStore = failing;
      c = h.container();
      addTearDown(c.dispose);
      await planner().sync();
      await pumpEventQueue();
      expect(h.reminders.scheduled, hasLength(7));
      expect(PrefsReadingStore(h.prefs).notifyLog(), NotifyLog.empty);
      failing.failing = false;
      h.now = DateTime(2026, 11, 4, 21);
      await planner().sync();
      await pumpEventQueue();
      expect(PrefsReadingStore(h.prefs).notifyLog().entries.single.key, 'reading@2026-11-04T20:30');
    });
  });

  group('when reading began', () {
    final tunis = {
      PrayerSettingsStore.key:
          jsonEncode(const PrayerSettings().withPlace(loadCities().located(36.8065, 10.1815)).toJson()),
    };

    test('a page after 30 minutes without one begins a session; pages in between do not', () async {
      await start();
      final times = c.read(readingTimesProvider.notifier);
      times.pageRead(DateTime(2026, 11, 4, 20, 0, 40));
      times.pageRead(DateTime(2026, 11, 4, 20, 10));
      times.pageRead(DateTime(2026, 11, 4, 20, 39));
      times.pageRead(DateTime(2026, 11, 4, 21, 30));
      expect(c.read(readingTimesProvider).starts.map((s) => s.at), [
        DateTime(2026, 11, 4, 20),
        DateTime(2026, 11, 4, 21, 30),
      ]);
      expect(c.read(readingTimesProvider).starts.first.prayer, isNull, reason: 'no place set');
      await pumpEventQueue();
      expect(PrefsReadingStore(h.prefs).readingTimes(), c.read(readingTimesProvider));
    });

    test('a new run of the app compares with the last session kept', () async {
      await start();
      c.read(readingTimesProvider.notifier).pageRead(DateTime(2026, 11, 4, 20));
      await pumpEventQueue();
      final again = h.container();
      addTearDown(again.dispose);
      again.read(readingTimesProvider.notifier).pageRead(DateTime(2026, 11, 4, 20, 20));
      expect(again.read(readingTimesProvider).starts, hasLength(1));
    });

    test('with a place: after which prayer, and how long after; before Fajr, after last night’s Isha', () async {
      await start(tunis);
      final times = c.read(readingTimesProvider.notifier);
      final today = prayerDay(
          year: 2026, month: 11, day: 4, latitude: 36.8065, longitude: 10.1815, method: PrayerMethod.tunisia)!;
      final isha = tunisClock(today.at(Prayer.isha));
      final after = times.startAt(isha.add(const Duration(minutes: 25)));
      expect(after.prayer, 'isha');
      expect(after.afterPrayer, 25);
      final early = times.startAt(DateTime(2026, 11, 5, 3));
      expect(early.prayer, 'isha');
      expect(early.afterPrayer, DateTime(2026, 11, 5, 3).difference(isha).inMinutes);
    });

    test('Ramadan is marked', () async {
      await start();
      expect(c.read(readingTimesProvider.notifier).startAt(DateTime(2027, 2, 20, 21)).ramadan, isTrue);
      expect(c.read(readingTimesProvider.notifier).startAt(DateTime(2026, 11, 4, 21)).ramadan, isFalse);
    });

    test('reading in the reader records the start', () async {
      await start();
      final session = c.read(readingSessionProvider.notifier)
        ..setVisible(true)
        ..showPage(50);
      h.now = h.now.add(const Duration(seconds: 40));
      session.setVisible(false);
      expect(c.read(readingTimesProvider).starts.single.at, DateTime(2026, 11, 4, 20));
    });
  });

  group('in the app', () {
    testWidgets('a tapped reminder opens the reader and is logged; Developer → Notification log shows it',
        (tester) async {
      h = await Harness.create(
          prefs: {'note_kahf': false, 'note_encouragement': false, 'developer_shown': true, ...reminderOn});
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const RafiqApp()));
      await tester.pumpAndSettle();
      final reminder = h.reminders.scheduled.first;
      h.now = DateTime(2026, 11, 4, 20, 40);
      h.reminders.tapReminder(reminder, readingPayload);
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      await openSettings(tester);
      await tester.scrollUntilVisible(find.text('Notification log'), 300);
      await tester.ensureVisible(find.text('Notification log'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Notification log'));
      await tester.pumpAndSettle();
      expect(find.text('1 delivered · 1 opened · 0 followed by the act · 0 left in the shade'), findsOneWidget);
      expect(find.text('reading'), findsOneWidget);
      expect(find.text('opened'), findsOneWidget);
    });

    testWidgets('a button pressed is shown with its own word (P2)', (tester) async {
      h = await Harness.create(
          prefs: {'note_kahf': false, 'note_encouragement': false, 'developer_shown': true, ...reminderOn});
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const RafiqApp()));
      await tester.pumpAndSettle();
      final reminder = h.reminders.scheduled.first;
      h.now = reminder.at.add(const Duration(minutes: 5));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      h.reminders.pressed.add(InboxEntry(action: 'later', key: reminder.tag!, at: h.now));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      await openSettings(tester);
      await tester.scrollUntilVisible(find.text('Notification log'), 300);
      await tester.ensureVisible(find.text('Notification log'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Notification log'));
      await tester.pumpAndSettle();
      expect(find.text('opened · Later'), findsOneWidget);
    });
  });
}

/// The planner as the app holds it.
class NotificationPlannerLike {
  NotificationPlannerLike(this._c);
  final ProviderContainer _c;

  Future<void> sync() async {
    await _c.read(notificationPlannerProvider).sync();
    await pumpEventQueue();
  }
}

/// A phone where scheduling a kind again clears its notifications from the
/// shade, as `LocalReminders.replace` does.
class _WithdrawingReminders extends FakeReminders {
  /// A real phone answers later than the next scheduling starts.
  @override
  Future<List<NativeNotifyEvent>> takeEvents() async {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    return super.takeEvents();
  }

  @override
  Future<void> replace(List<Reminder> reminders,
      {required String channelName,
      ReminderKind kind = ReminderKind.reading,
      List<NotifyButton> buttons = const []}) async {
    if (kind == ReminderKind.reading) inShade = inShade.where((id) => id >= readingIdBase + readingIdCount).toSet();
    await super.replace(reminders, channelName: channelName, kind: kind, buttons: buttons);
  }
}
