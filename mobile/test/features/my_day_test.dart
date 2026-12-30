import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/core/prayer/prayer_times.dart';
import 'package:rafiq/data/day_tasks.dart';
import 'package:rafiq/data/prayer_settings.dart';
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/features/myday/my_day_screen.dart';
import 'package:rafiq/features/myday/my_day_week.dart';
import 'package:rafiq/features/myday/task_edit_screen.dart';
import 'package:rafiq/features/prayer/prayer_screen.dart';
import 'package:rafiq/services/reminders.dart';

import '../support/app_nav.dart';
import '../support/fakes.dart';

/// My Day in the app (PLAN.md §42, Phase E): More → My Day, adding,
/// ticking, editing, deleting, the reminder switch, no place, the summary
/// on Prayer Times, a reminder tapped. Wednesday 4 November 2026, 20:00.
void main() {
  late Harness h;

  final place = {
    PrayerSettingsStore.key:
        jsonEncode(const PrayerSettings().withPlace(loadCities().located(36.8065, 10.1815)).toJson()),
  };

  String tasks(List<DayTask> list, {Map<String, Set<String>> done = const {}}) =>
      jsonEncode(DayTasks(tasks: list, done: done).toJson());

  final mulk = DayTask(id: 'm', title: 'Read Al-Mulk', timing: const PrayerTiming(Prayer.isha, minutes: 15));
  final walk = DayTask(id: 'w', title: 'Evening walk', timing: const ClockTiming(21, 30));
  final friday = DayTask(
    id: 'f',
    title: 'Friday sadaqa',
    timing: const ClockTiming(10, 0),
    repeat: OnWeekdays({DateTime.friday}),
  );

  DayTasks stored() => PrefsReadingStore(h.prefs).dayTasks();

  /// A task's title in today's list or the other days' (the week, above
  /// them, has it too).
  Finder listed(String title) => find.descendant(of: find.byType(ListView), matching: find.text(title)).last;

  Future<void> launch(WidgetTester tester, Map<String, Object> prefs) async {
    h = await Harness.create(prefs: {'taraweeh_intro_seen': true, ...prefs});
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const RafiqApp()));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> openMyDay(WidgetTester tester) async {
    await tapNav(tester, 'More');
    await tester.tap(find.text('My Day'));
    await tester.pumpAndSettle();
    expect(find.byType(MyDayScreen), findsOneWidget);
  }

  Future<void> save(WidgetTester tester) async {
    await tester.pump(); // the title typed enables Save
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pumpAndSettle();
  }

  testWidgets('More → My Day: added around a prayer, listed with its time, no reminder unless asked', (tester) async {
    await launch(tester, place);
    await tapNav(tester, 'More');
    expect(find.text('Your tasks around the prayers'), findsOneWidget);
    await tester.tap(find.text('My Day'));
    await tester.pumpAndSettle();
    expect(find.text('Plan your day around the prayers'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Add a task'));
    await tester.pumpAndSettle();
    expect(find.byType(TaskEditScreen), findsOneWidget);
    expect(find.text('New task'), findsOneWidget);
    final saveButton = find.widgetWithText(TextButton, 'Save');
    expect(tester.widget<TextButton>(saveButton).onPressed, isNull, reason: 'no title yet');

    await tester.enterText(find.byKey(const ValueKey('task-title')), '  Read   Al-Mulk ');
    await tester.pump();
    // With a place, a new task starts around a prayer: Fajr, at its time.
    await tester.tap(find.text('Fajr'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Isha').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('At the prayer time'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('15 min after'), 100, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('15 min after'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Today at '), findsOneWidget);
    await save(tester);

    expect(find.byType(MyDayScreen), findsOneWidget);
    final task = stored().tasks.single;
    expect(task.title, 'Read Al-Mulk');
    expect(task.timing, const PrayerTiming(Prayer.isha, minutes: 15));
    expect(task.repeat, const EveryDay());
    expect(task.remind, isFalse, reason: 'reminders are off by default');
    expect(find.textContaining('15 min after Isha · '), findsOneWidget);
    expect(find.text('0 of 1 done today'), findsOneWidget);
    expect(h.reminders.tasksReplaced, 0);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.textContaining('Still to do: Read Al-Mulk · 15 min after Isha'), findsOneWidget,
        reason: 'the More row');
  });

  testWidgets('ticked off: saved for today, said, and undone', (tester) async {
    await launch(tester, {
      ...place,
      PrefsReadingStore.dayTasksKey: tasks([mulk, walk, friday])
    });
    await openMyDay(tester);
    // Today: Isha + 15 and 21:30, by time; Friday's apart.
    expect(find.text('OTHER DAYS'), findsOneWidget);
    expect(find.descendant(of: find.byType(MyDayWeek), matching: find.text('Friday sadaqa')), findsOneWidget,
        reason: 'planned last Friday: in the week too');
    expect(listed('Friday sadaqa'), findsOneWidget);
    expect(tester.getTopLeft(listed('Read Al-Mulk')).dy, lessThan(tester.getTopLeft(listed('Evening walk')).dy));

    await tester.tap(find.bySemanticsLabel('Read Al-Mulk').first);
    await tester.pumpAndSettle();
    expect(stored().isDone('m', h.now), isTrue);
    expect(find.text('1 of 2 done today'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Evening walk').first);
    await tester.pumpAndSettle();
    expect(find.text('All done for today'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Read Al-Mulk').first);
    await tester.pumpAndSettle();
    expect(stored().isDone('m', h.now), isFalse);
  });

  testWidgets('a reminder turned on asks to notify first, then reminds at the task\'s time', (tester) async {
    await launch(tester, {
      ...place,
      PrefsReadingStore.dayTasksKey: tasks([walk])
    });
    await openMyDay(tester);
    await tester.tap(listed('Evening walk'));
    await tester.pumpAndSettle();
    expect(find.text('Edit task'), findsOneWidget);

    h.reminders.allow = false;
    await tester.tap(find.text('Remind me'));
    await tester.pumpAndSettle();
    expect(find.text('Notifications are off for Rafiq. You can turn them on in the phone’s settings.'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

    h.reminders.allow = true;
    await tester.tap(find.text('Remind me'));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    await save(tester);

    expect(stored().byId('w')!.remind, isTrue);
    await tester.pumpAndSettle();
    expect(h.reminders.tasks.first.at, DateTime(2026, 11, 4, 21, 30));
    expect(h.reminders.tasks.first.title, 'Evening walk');
    expect(find.byIcon(Icons.notifications_active_outlined), findsOneWidget, reason: 'the bell on the row');
  });

  testWidgets('on some days: the days chosen; none chosen cannot be saved', (tester) async {
    await launch(tester, {
      ...place,
      PrefsReadingStore.dayTasksKey: tasks([walk])
    });
    await openMyDay(tester);
    await tester.tap(listed('Evening walk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Every day'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('On some days'));
    await tester.pumpAndSettle();
    // Today (Wednesday) is chosen to begin with.
    final wed = find.byKey(const ValueKey('task-day-${DateTime.wednesday}'));
    expect(tester.widget<FilterChip>(wed).selected, isTrue);
    await tester.tap(wed);
    await tester.pumpAndSettle();
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton, 'Save')).onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('task-day-${DateTime.friday}')));
    await tester.pumpAndSettle();
    await save(tester);
    expect(stored().byId('w')!.repeat, OnWeekdays({DateTime.friday}));
    expect(find.text('OTHER DAYS'), findsOneWidget);
    expect(find.text('Nothing planned for today'), findsOneWidget);
    expect(find.textContaining('Fri'), findsOneWidget);
  });

  testWidgets('deleted, then undone', (tester) async {
    await launch(tester, {
      ...place,
      PrefsReadingStore.dayTasksKey: tasks([walk, mulk])
    });
    await openMyDay(tester);
    await tester.tap(listed('Evening walk'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Delete task'), 100, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Delete task'));
    await tester.pumpAndSettle();
    expect(stored().byId('w'), isNull);
    expect(find.text('Task deleted'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(stored().byId('w'), walk);
    expect(listed('Evening walk'), findsOneWidget);
  });

  testWidgets('a failed save is said, and the editor stays open with what was typed', (tester) async {
    h = await Harness.create(prefs: {'taraweeh_intro_seen': true, ...place});
    final failing = FailingStore(PrefsReadingStore(h.prefs));
    h.readingStore = failing;
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const RafiqApp()));
    await tester.pumpAndSettle();
    await openMyDay(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Add a task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('task-title')), 'Dhikr');
    await save(tester);
    expect(find.text('Could not save. Try again.'), findsOneWidget);
    expect(find.byType(TaskEditScreen), findsOneWidget);
    expect(find.text('Dhikr'), findsOneWidget);
  });

  group('without a place', () {
    testWidgets('a task around a prayer waits, said so; one on the clock keeps working', (tester) async {
      await launch(tester, {
        PrefsReadingStore.dayTasksKey: tasks([mulk, walk])
      });
      await openMyDay(tester);
      expect(find.text('Prayer times needed'), findsOneWidget);
      expect(find.text('15 min after Isha · Needs the prayer times'), findsOneWidget);
      final checks = tester.widgetList<Checkbox>(find.byType(Checkbox)).toList();
      // Walk (21:30) first, then the task with no time.
      expect(checks.map((c) => c.onChanged != null), [true, false]);
      await tester.tap(find.bySemanticsLabel('Evening walk').first);
      await tester.pumpAndSettle();
      expect(stored().isDone('w', h.now), isTrue);

      await tester.tap(find.text('Set my place'));
      await tester.pumpAndSettle();
      expect(find.byType(PrayerScreen), findsOneWidget);
    });

    testWidgets('a new task starts on the clock; around a prayer cannot be chosen', (tester) async {
      await launch(tester, {});
      await openMyDay(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Add a task'));
      await tester.pumpAndSettle();
      expect(find.text('Tasks around a prayer need the prayer times: set your place first.'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('task-around-prayer')));
      await tester.pumpAndSettle();
      expect(find.text('Time'), findsOneWidget, reason: 'still at a set time');
      expect(find.text('Prayer'), findsNothing);
      await tester.enterText(find.byKey(const ValueKey('task-title')), 'Morning page');
      await save(tester);
      expect(stored().tasks.single.timing, const ClockTiming(8, 0));
    });
  });

  group('its row in More', () {
    Finder row() => find.byKey(const ValueKey('my-day-row'));

    testWidgets('the next task not done, with its time; a tap opens My Day', (tester) async {
      await launch(tester, {
        ...place,
        PrefsReadingStore.dayTasksKey: tasks([walk, mulk])
      });
      await tapNav(tester, 'More');
      await tester.scrollUntilVisible(row(), 200, scrollable: find.byType(Scrollable).first);
      // 20:00: Isha + 15 is past, the walk at 21:30 is next.
      expect(find.descendant(of: row(), matching: find.text('Next: Evening walk · 9:30 PM')), findsOneWidget);
      await tester.tap(row());
      await tester.pumpAndSettle();
      expect(find.byType(MyDayScreen), findsOneWidget);
    });

    testWidgets('a task whose time has passed, not done: still to do, not "next"', (tester) async {
      await launch(tester, {
        ...place,
        PrefsReadingStore.dayTasksKey: tasks([mulk])
      });
      await tapNav(tester, 'More');
      await tester.scrollUntilVisible(row(), 200, scrollable: find.byType(Scrollable).first);
      // 20:00: Isha + 15 has passed.
      expect(find.descendant(of: row(), matching: find.textContaining('Still to do: Read Al-Mulk · ')), findsOneWidget);
    });

    testWidgets('all done today, said; no task yet, what My Day is for', (tester) async {
      await launch(tester, {
        PrefsReadingStore.dayTasksKey: tasks([
          walk
        ], done: {
          '2026-11-04': {'w'}
        })
      });
      await tapNav(tester, 'More');
      await tester.scrollUntilVisible(row(), 200, scrollable: find.byType(Scrollable).first);
      expect(find.descendant(of: row(), matching: find.text('All done for today')), findsOneWidget);
    });

    testWidgets('not on Prayer times any more: My Day has one place', (tester) async {
      await launch(tester, {
        ...place,
        PrefsReadingStore.dayTasksKey: tasks([walk])
      });
      await tapNav(tester, 'More');
      await tester.tap(find.text('Prayer times'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Adhan'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.textContaining('Evening walk'), findsNothing);
    });
  });

  testWidgets('a task reminder tapped: My Day, once', (tester) async {
    await launch(tester, {
      ...place,
      PrefsReadingStore.dayTasksKey: tasks([walk.copyWith(remind: true)])
    });
    h.reminders.tap(myDayPayload);
    await tester.pumpAndSettle();
    expect(find.byType(MyDayScreen), findsOneWidget);
    h.reminders.tap(myDayPayload);
    await tester.pumpAndSettle();
    expect(find.byType(MyDayScreen), findsOneWidget);
  });

  testWidgets('in Arabic, right to left', (tester) async {
    await launch(tester, {
      ...place,
      'language': 'ar',
      PrefsReadingStore.dayTasksKey: tasks([mulk])
    });
    await tapNav(tester, 'المزيد');
    await tester.tap(find.text('يومي'));
    await tester.pumpAndSettle();
    expect(find.byType(MyDayScreen), findsOneWidget);
    expect(Directionality.of(tester.element(find.byType(MyDayScreen))), TextDirection.rtl);
    expect(find.textContaining('بعد العشاء بـ15 د · '), findsOneWidget);
  });
}
