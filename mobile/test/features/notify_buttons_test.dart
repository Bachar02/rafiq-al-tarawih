import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/data/day_tasks.dart';
import 'package:rafiq/data/notify_inbox.dart';
import 'package:rafiq/data/notify_log.dart' show notifyKey;
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/features/myday/my_day_screen.dart';
import 'package:rafiq/features/notifications/notify_journal.dart';
import 'package:rafiq/l10n/l10n.dart';
import 'package:rafiq/services/notify_actions.dart' show buttonsFor;
import 'package:rafiq/services/reminders.dart';

import '../support/app_nav.dart';
import '../support/fakes.dart';

/// The buttons, in the app (PLAN.md §44, P2): what the planner schedules
/// them on, and what the app makes of a press when it takes the inbox.
/// Wednesday 4 November 2026, 20:00.
void main() {
  final l = lookupAppLocalizations(const Locale('en'));
  late Harness h;
  late ProviderContainer c;

  final walk = DayTask(id: 'w', title: 'Walk', timing: const ClockTiming(21, 0), remind: true);
  String book(List<DayTask> tasks, {Map<String, Set<String>> done = const {}}) =>
      jsonEncode(DayTasks(tasks: tasks, done: done).toJson());
  final walkKey = notifyKey('task:w', DateTime(2026, 11, 4, 19, 30));
  final walkPayload = taggedPayload(myDayPayload, walkKey);

  Future<void> start(Map<String, Object> prefs, {DateTime? now}) async {
    h = await Harness.create(prefs: prefs);
    if (now != null) h.now = now;
    c = h.container();
    addTearDown(c.dispose);
  }

  Future<void> sync() async {
    await c.read(notificationPlannerProvider).sync();
    await pumpEventQueue();
  }

  void press(String action, String key, {DateTime? at, DateTime? laterAt}) =>
      h.reminders.pressed.add(InboxEntry(action: action, key: key, at: at ?? h.now, laterAt: laterAt));

  test('scheduled with their buttons: tasks Done and Later, reading Later and Not today, notes none', () async {
    await start({
      'reminder_on': true,
      PrefsReadingStore.dayTasksKey: book([walk])
    });
    await sync();
    expect(h.reminders.buttons[ReminderKind.task], buttonsFor(ReminderKind.task, l));
    expect(h.reminders.buttons[ReminderKind.reading], buttonsFor(ReminderKind.reading, l));
    expect(h.reminders.buttons[ReminderKind.note], isEmpty);
    expect(h.reminders.buttons[ReminderKind.adhan] ?? const [], isEmpty);
  });

  group('Done', () {
    test("ticks the task on its notification's day; logged and followed; today's reminder of it goes", () async {
      await start({
        PrefsReadingStore.dayTasksKey: book([walk])
      });
      await sync();
      expect(h.reminders.tasks.first.at, DateTime(2026, 11, 4, 21));
      press('done', walkKey);
      await sync();
      expect(PrefsReadingStore(h.prefs).dayTasks().isDone('w', DateTime(2026, 11, 4)), isTrue);
      expect(c.read(notifyLogProvider).entry(walkKey)!.action, 'done');
      expect(h.reminders.tasks.first.at, DateTime(2026, 11, 5, 21), reason: 'done today: none today');
      expect(h.reminders.pressed, isEmpty, reason: 'the inbox was taken');
    });

    test("pressed late on yesterday's notification: yesterday is ticked, not today", () async {
      await start({
        PrefsReadingStore.dayTasksKey: book([walk])
      });
      press('done', notifyKey('task:w', DateTime(2026, 11, 3, 21)));
      await sync();
      final tasks = PrefsReadingStore(h.prefs).dayTasks();
      expect(tasks.isDone('w', DateTime(2026, 11, 3)), isTrue);
      expect(tasks.isDone('w', DateTime(2026, 11, 4)), isFalse);
    });

    test('the same press twice, or for a task since deleted: harmless', () async {
      await start({
        PrefsReadingStore.dayTasksKey: book([walk])
      });
      press('done', walkKey);
      press('done', walkKey, at: h.now.add(const Duration(seconds: 3)));
      press('done', notifyKey('task:gone', DateTime(2026, 11, 4, 19)));
      await sync();
      final tasks = PrefsReadingStore(h.prefs).dayTasks();
      expect(tasks.done['2026-11-04'], {'w'});
      expect(tasks.tasks, [walk]);
    });
  });

  group('Not today', () {
    final readingKey = notifyKey('reading', DateTime(2026, 11, 4, 19, 45));

    test("no more reading reminder today: tomorrow's comes as usual", () async {
      await start({'reminder_on': true, 'reminder_minutes': 20 * 60 + 30});
      await sync();
      expect(h.reminders.scheduled.first.at, DateTime(2026, 11, 4, 20, 30));
      press('notToday', readingKey);
      await sync();
      expect(h.reminders.scheduled.first.at, DateTime(2026, 11, 5, 20, 30));
      expect(c.read(notifyLogProvider).saidNotToday(DateTime(2026, 11, 4)), isTrue);
    });

    test('no word about reading today either; another day keeps its own', () async {
      final run = jsonEncode({
        'v': 1,
        'days': {
          for (final d in ['2026-11-01', '2026-11-02', '2026-11-03']) d: [5]
        },
      });
      await start({'note_kahf': false, PrefsReadingStore.logKey: run}, now: DateTime(2026, 11, 4, 18));
      await sync();
      expect(h.reminders.notes.map((n) => n.topic), ['run', 'back']);
      press('notToday', notifyKey('reading', DateTime(2026, 11, 4, 17, 30)));
      await sync();
      expect(h.reminders.notes.map((n) => n.topic), ['back'], reason: 'the way back is on Friday');
    });

    test('tomorrow is a new day', () async {
      await start({'reminder_on': true, 'reminder_minutes': 20 * 60 + 30}, now: DateTime(2026, 11, 5, 8));
      press('notToday', readingKey, at: DateTime(2026, 11, 4, 19, 46));
      await sync();
      expect(h.reminders.scheduled.first.at, DateTime(2026, 11, 5, 20, 30));
    });
  });

  group('a Later notification that has become pointless is withdrawn', () {
    final readingLater = taggedPayload(readingPayload, notifyKey('reading', DateTime(2026, 11, 4, 20)));

    test("a task's: kept while it is to do, withdrawn once it is ticked in the app", () async {
      await start({
        PrefsReadingStore.dayTasksKey: book([walk])
      });
      h.reminders.later[laterIdBase] = walkPayload;
      await sync();
      expect(h.reminders.later.keys, [laterIdBase]);
      await c.read(dayTasksProvider.notifier).setDone('w', true);
      await pumpEventQueue();
      expect(h.reminders.laterCancelled, [laterIdBase]);
    });

    test("the reading's: withdrawn once something is read today", () async {
      await start({
        PrefsReadingStore.logKey: jsonEncode({
          'v': 1,
          'days': {
            '2026-11-04': [5]
          },
        }),
      });
      h.reminders.later[laterIdBase + 1] = readingLater;
      await sync();
      expect(h.reminders.laterCancelled, [laterIdBase + 1]);
    });

    test('everything of it in a pause, and in Taraweeh', () async {
      await start({'notify_paused_until': DateTime(2026, 11, 5).millisecondsSinceEpoch});
      h.reminders.later.addAll({laterIdBase: walkPayload, laterIdBase + 1: readingLater});
      await sync();
      expect(h.reminders.later, isEmpty);

      await start({
        PrefsReadingStore.dayTasksKey: book([walk])
      });
      h.reminders.later[laterIdBase] = walkPayload;
      await sync();
      expect(h.reminders.later, isNotEmpty);
      await c.read(notificationPlannerProvider).taraweeh(on: true);
      await pumpEventQueue();
      expect(h.reminders.later, isEmpty, reason: 'nothing during Taraweeh');
    });

    test('one whose payload is not ours, or of a task gone', () async {
      await start({});
      h.reminders.later.addAll({laterIdBase: 'reading', laterIdBase + 1: walkPayload});
      await sync();
      expect(h.reminders.later, isEmpty);
    });
  });

  testWidgets('pressed over the open app (the shade pulled down): applied when the app comes back', (tester) async {
    h = await Harness.create(prefs: {
      'taraweeh_intro_seen': true,
      PrefsReadingStore.dayTasksKey: book([walk])
    });
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const RafiqApp()));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tapNav(tester, 'More');
    await tester.tap(find.text('My Day'));
    await tester.pumpAndSettle();
    expect(find.byType(MyDayScreen), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    h.reminders.pressed.add(InboxEntry(action: 'done', key: walkKey, at: h.now));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
  });
}
