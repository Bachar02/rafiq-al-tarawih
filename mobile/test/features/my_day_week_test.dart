import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/data/day_tasks.dart';
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/features/myday/my_day_week.dart';

import '../support/app_nav.dart';
import '../support/fakes.dart';

/// My Day's week (PLAN.md §44, D12): the last seven days, a filled dot for
/// done, an empty one for planned and not done, nothing on other days.
/// Wednesday 4 November 2026; the week is Thursday 29 October to today.
void main() {
  final today = DateTime(2026, 11, 4, 20);
  const done = WeekMark.done, planned = WeekMark.planned, none = WeekMark.none;
  String idAddedOn(DateTime t) => 't${t.microsecondsSinceEpoch.toRadixString(36)}';

  final walk = DayTask(id: 'w', title: 'Walk', timing: const ClockTiming(21, 0));
  final friday =
      DayTask(id: 'f', title: 'Sadaqa', timing: const ClockTiming(10, 0), repeat: OnWeekdays({DateTime.friday}));

  group('the marks', () {
    test('seven days to today; every day planned, ticks done', () {
      final week = weekOf(
        DayTasks(tasks: [
          walk
        ], done: {
          '2026-10-30': {'w'},
          '2026-11-04': {'w'},
        }),
        today,
      );
      expect(week.days.first, DateTime(2026, 10, 29));
      expect(week.days.last, DateTime(2026, 11, 4));
      expect(week.rows.single.marks, [planned, done, planned, planned, planned, planned, done]);
    });

    test('on its days only: nothing on the others', () {
      final week = weekOf(DayTasks(tasks: [friday]), today);
      expect(week.rows.single.marks, [none, planned, none, none, none, none, none]);
    });

    test('nothing planned before the day it was added', () {
      final added = DateTime(2026, 11, 2, 9, 15);
      final task = DayTask(id: idAddedOn(added), title: 'New', timing: const ClockTiming(8, 0));
      expect(task.addedOn, DateTime(2026, 11, 2));
      expect(weekOf(DayTasks(tasks: [task]), today).rows.single.marks,
          [none, none, none, none, planned, planned, planned]);
    });

    test('a tick shows even on a day its rule no longer names', () {
      final week = weekOf(
          DayTasks(tasks: [
            friday
          ], done: {
            '2026-11-02': {'f'}
          }),
          today);
      expect(week.rows.single.marks, [none, planned, none, none, done, none, none]);
    });

    test('a task with nothing in the week has no row (one day ahead)', () {
      final once =
          DayTask(id: 'o', title: 'Visit', timing: const ClockTiming(10, 0), repeat: Once(DateTime(2026, 11, 9)));
      expect(weekOf(DayTasks(tasks: [once]), today).rows, isEmpty);
    });

    test('an id not made by My Day: no added day', () {
      for (final id in ['w', 't', 'tzzzzzzzzzzzzzzzzzz', 'x123456789', 't00000001']) {
        expect(DayTask(id: id, title: 'x', timing: const ClockTiming(1, 0)).addedOn, isNull, reason: id);
      }
    });
  });

  group('on the screen', () {
    late Harness h;

    Future<void> open(WidgetTester tester, DayTasks book,
        {Map<String, Object> prefs = const {}, String more = 'More', String myDay = 'My Day'}) async {
      h = await Harness.create(prefs: {
        'taraweeh_intro_seen': true,
        PrefsReadingStore.dayTasksKey: jsonEncode(book.toJson()),
        ...prefs,
      });
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const RafiqApp()));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tapNav(tester, more);
      await tester.tap(find.text(myDay));
      await tester.pumpAndSettle();
    }

    testWidgets('at the top: the days, a row per task, the dots and what they mean; no counts', (tester) async {
      await open(
          tester,
          DayTasks(tasks: [
            walk,
            friday
          ], done: {
            '2026-11-03': {'w'}
          }));
      expect(find.text('THIS WEEK'), findsOneWidget);
      expect(tester.getTopLeft(find.text('THIS WEEK')).dy,
          lessThan(tester.getTopLeft(find.text('Wednesday, November 4'.toUpperCase())).dy));
      final week = find.byType(MyDayWeek);
      expect(find.descendant(of: week, matching: find.byKey(const ValueKey('week-done'))), findsOneWidget);
      expect(find.descendant(of: week, matching: find.byKey(const ValueKey('week-planned'))), findsNWidgets(6 + 1));
      expect(find.text('A filled dot: done. An empty one: planned.'), findsOneWidget);
      expect(find.descendant(of: week, matching: find.textContaining(RegExp(r'\d'))), findsNothing,
          reason: 'no counts, no percentages');
      expect(
          find.descendant(of: week, matching: find.textContaining(RegExp('miss', caseSensitive: false))), findsNothing);
    });

    testWidgets('a screen reader hears each day that has a dot, by name', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(
          tester,
          DayTasks(tasks: [
            friday
          ], done: {
            '2026-10-30': {'f'}
          }));
      expect(find.bySemanticsLabel('Sadaqa. Friday: done'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a ticked task shows at once in today’s column', (tester) async {
      await open(tester, DayTasks(tasks: [walk]));
      final week = find.byType(MyDayWeek);
      expect(find.descendant(of: week, matching: find.byKey(const ValueKey('week-done'))), findsNothing);
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(find.descendant(of: week, matching: find.byKey(const ValueKey('week-done'))), findsOneWidget);
    });

    testWidgets('no tasks: no week', (tester) async {
      await open(tester, DayTasks());
      expect(find.byType(MyDayWeek), findsNothing);
    });

    testWidgets('in Arabic: right to left, Arabic day names', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(
          tester,
          DayTasks(tasks: [
            friday
          ], done: {
            '2026-10-30': {'f'}
          }),
          prefs: {'language': 'ar'},
          more: 'المزيد',
          myDay: 'يومي');
      expect(find.text('هذا الأسبوع'), findsOneWidget);
      expect(find.bySemanticsLabel('Sadaqa. الجمعة: تمّ'), findsOneWidget);
      semantics.dispose();
    });
  });
}
