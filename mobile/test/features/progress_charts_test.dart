import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/app/components/charts/reading_grid.dart';
import 'package:rafiq/core/prayer/prayer_times.dart';
import 'package:rafiq/data/light.dart';
import 'package:rafiq/data/salah_log.dart';
import 'package:rafiq/features/progress/progress_charts.dart';
import 'package:rafiq/features/progress/progress_screen.dart';
import 'package:rafiq/features/progress/today_card.dart';

import '../support/app_nav.dart';
import '../support/fakes.dart';

void main() {
  group('the levels', () {
    test('Prayers: by the prayers noted, all five the darkest', () {
      expect([for (var n = 0; n <= 5; n++) prayersLevel(n)], [0, 1, 1, 2, 3, 4]);
    });

    test('Consistency: nothing noted is empty, any deed shows, a full day is the darkest', () {
      expect(consistencyLevel(const DayDeeds()), 0);
      expect(consistencyLevel(const DayDeeds(dhikr: 0.1)), 1, reason: 'a little adhkar alone still shows');
      expect(consistencyLevel(const DayDeeds(salah: 0.6)), 2); // 0.33 of a full day
      expect(consistencyLevel(const DayDeeds(salah: 1, quran: 1)), 4); // 0.85
      expect(consistencyLevel(const DayDeeds(salah: 1, quran: 1, dhikr: 1)), 4);
    });

    test('which charts: Consistency only with the heart; Prayers with the heart or prayers once noted', () {
      final noted = SalahLog(days: {
        '2026-11-03': {Prayer.fajr}
      });
      expect(progressCharts(heartShown: true, salah: SalahLog.empty),
          [ProgressChart.consistency, ProgressChart.reading, ProgressChart.prayers]);
      expect(progressCharts(heartShown: false, salah: SalahLog.empty), [ProgressChart.reading]);
      expect(progressCharts(heartShown: false, salah: noted), [ProgressChart.reading, ProgressChart.prayers]);
    });
  });

  group('the progress screen', () {
    late Harness h;

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    /// Today is Wednesday 4 November 2026. Read 3 pages on the 2nd, 6 on
    /// the 3rd; three prayers noted on the 3rd; excused 28–30 October.
    const records = {
      'reading_log.v1': '{"v":1,"days":{"2026-11-02":[1,2,3],"2026-11-03":[4,5,6,7,8,9]}}',
      'salah_log.v1': '{"v":1,"days":{"2026-11-03":["fajr","dhuhr","asr"]},'
          '"excused":[{"from":"2026-10-28","to":"2026-10-30"}],"since":"2026-10-20"}',
    };

    Future<void> open(WidgetTester tester, [Map<String, Object> prefs = const {}]) async {
      h = await Harness.create(prefs: {'taraweeh_intro_seen': true, 'heart_intro_seen': true, ...prefs});
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const RafiqApp()));
      await settle(tester);
      await tapNav(tester, 'More');
      await tester.ensureVisible(find.byType(TodayCard));
      await settle(tester);
      await tester.tap(find.byType(TodayCard));
      await settle(tester);
      expect(find.byType(ProgressScreen), findsOneWidget);
    }

    Finder tabs() => find.descendant(of: find.byType(TabBar), matching: find.byType(Tab));
    List<String?> tabLabels(WidgetTester tester) => [for (final t in tester.widgetList<Tab>(tabs())) t.text];

    Future<void> chartTab(WidgetTester tester, String label) async {
      final tab = find.descendant(of: find.byType(TabBar), matching: find.text(label));
      await tester.ensureVisible(tab); // the tabs scroll when their labels are long
      await tester.pumpAndSettle();
      await tester.tap(tab);
      await settle(tester);
    }

    /// A drag across the chart on screen (its grid is wider than the screen).
    Future<void> dragChart(WidgetTester tester, double dx) async {
      final view = find.ancestor(of: find.byType(ReadingGrid).last, matching: find.byType(SingleChildScrollView)).first;
      await tester.dragFrom(tester.getCenter(view), Offset(dx, 0));
      await settle(tester);
    }

    /// The grid on screen, its day [day] tapped.
    Future<void> tapDay(WidgetTester tester, DateTime day) async {
      tester.widget<ReadingGrid>(find.byType(ReadingGrid).last).onDay!(day);
      await settle(tester);
    }

    testWidgets('Consistency first, then Reading and Prayers, each saying a day in its own words', (tester) async {
      await open(tester, records);
      expect(find.text('Your progress'), findsOneWidget);
      expect(tabLabels(tester), ['Consistency', 'Reading', 'Prayers']);
      expect(find.textContaining('counted as the heart counts them'), findsOneWidget);

      await tapDay(tester, DateTime(2026, 11, 3));
      expect(find.text('Tuesday, November 3 · 3 prayers · 6 pages'), findsOneWidget);
      final consistency = tester.widget<ReadingGrid>(find.byType(ReadingGrid).last);
      expect(consistency.levelOf!(DateTime(2026, 11, 3)), greaterThan(consistency.levelOf!(DateTime(2026, 11, 2))));
      expect(consistency.levelOf!(DateTime(2026, 11, 1)), 0, reason: 'nothing noted: an empty square');
      expect(consistency.hollowOn!(DateTime(2026, 10, 29)), isTrue, reason: 'excused: the light held');

      // The chosen day stays chosen from chart to chart.
      await chartTab(tester, 'Reading');
      expect(find.text('Tue, Nov 3: 6 pages'), findsOneWidget);
      await chartTab(tester, 'Prayers');
      expect(find.text('The prayers you noted each day'), findsOneWidget);
      expect(find.text('Tue, Nov 3 · 3 prayers'), findsOneWidget);
      expect(find.text('Excused from prayer'), findsOneWidget, reason: 'the legend: the hollow square');
      final prayers = tester.widget<ReadingGrid>(find.byType(ReadingGrid).last);
      expect(prayers.levelOf!(DateTime(2026, 11, 3)), 2);
      expect(prayers.hollowOn!(DateTime(2026, 10, 29)), isTrue);
      expect(prayers.hollowOn!(DateTime(2026, 10, 31)), isFalse);
      await tapDay(tester, DateTime(2026, 10, 29));
      expect(find.text('Thu, Oct 29 · Excused from prayer'), findsOneWidget);
      await tapDay(tester, DateTime(2026, 11, 1));
      expect(find.text('Sun, Nov 1 · nothing noted'), findsOneWidget);
    });

    testWidgets('each chart is labelled for a screen reader', (tester) async {
      await open(tester, records);
      expect(find.bySemanticsLabel(RegExp(r'^Consistency chart, the last 53 weeks: 2 days with something noted\.$')),
          findsOneWidget);
      await chartTab(tester, 'Prayers');
      expect(find.text('The prayers you noted each day'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Prayers chart, the last 53 weeks: 3 prayers\.$')), findsOneWidget);
    });

    testWidgets('a drag past the grid’s newest end moves to the next chart; one back on the oldest end',
        (tester) async {
      await open(tester, records);
      await dragChart(tester, -300);
      expect(find.text('Wed, Nov 4: 0 pages'), findsOneWidget, reason: 'on Reading');
      await dragChart(tester, -300);
      expect(find.text('The prayers you noted each day'), findsOneWidget, reason: 'on Prayers');
      // The other way, the grid first shows its older weeks.
      await dragChart(tester, 300);
      expect(find.text('The prayers you noted each day'), findsOneWidget, reason: 'older weeks, the same chart');
    });

    testWidgets('the heart hidden: no Consistency, Reading first; Prayers while prayers were noted', (tester) async {
      await open(tester, {...records, 'heart_shown': false});
      expect(tabLabels(tester), ['Reading', 'Prayers']);
      expect(find.text('Wed, Nov 4: 0 pages'), findsOneWidget);
    });

    testWidgets('the heart hidden and no prayer ever noted: the reading chart alone, as before', (tester) async {
      await open(tester, {'reading_log.v1': records['reading_log.v1']!, 'heart_shown': false});
      expect(find.byType(TabBar), findsNothing);
      expect(find.text('Your reading'), findsOneWidget, reason: 'the title it always had');
      expect(find.text('Wed, Nov 4: 0 pages'), findsOneWidget);
    });
  });
}
