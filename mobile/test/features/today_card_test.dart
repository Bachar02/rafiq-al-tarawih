/// The reading charts moved (PLAN.md §45): the TodayCard at the top of More,
/// the khatm in More's "Khatm planner" row, Bookmarks keeping only the saved
/// places, the reader bar's "Today" opening the Reading screen; and today's
/// ring itself.
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/app/components/charts/progress_ring.dart';
import 'package:rafiq/app/navigation.dart';
import 'package:rafiq/app/theme.dart';
import 'package:rafiq/data/khatm.dart';
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/features/progress/progress_screen.dart';
import 'package:rafiq/features/progress/today_card.dart';

import '../support/app_nav.dart';
import '../support/fakes.dart';

void main() {
  late Harness h;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> launch(WidgetTester tester,
      [Map<String, Object> prefs = const {}, Size size = const Size(360, 780)]) async {
    h = await Harness.create(prefs: {'taraweeh_intro_seen': true, ...prefs});
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const RafiqApp()));
    await settle(tester);
  }

  /// Two pages read today (Wednesday 4 November 2026), a goal of 5.
  const twoOfFive = {'daily_goal_pages': 5, 'reading_log.v1': '{"v":1,"days":{"2026-11-04":[10,11]}}'};

  /// A khatm started on Nov 1 with 30 pages read then, to end on Nov 30.
  final khatm = {
    PrefsReadingStore.khatmKey: jsonEncode(KhatmBook(
      active: KhatmPlan(startedOn: DateTime(2026, 11, 1), endsOn: DateTime(2026, 11, 30), startPage: 1)
          .reading(DateTime(2026, 11, 1), [for (var p = 1; p <= 30; p++) p]),
    ).toJson()),
  };

  Finder inCard(Finder f) => find.descendant(of: find.byType(TodayCard), matching: f);

  group('More: the TodayCard', () {
    testWidgets('shows the reader bar\'s numbers, and opens the Reading screen', (tester) async {
      await launch(tester, twoOfFive);
      expect(find.text('Today 2/5'), findsOneWidget, reason: 'the reader bar');
      await tapNav(tester, 'More');
      expect(inCard(find.text('2 / 5')), findsOneWidget, reason: 'the ring: the same two of five');
      expect(inCard(find.text('pages today')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Your reading\. 2 of 5 pages read today\. ')), findsOneWidget,
          reason: 'one button, said whole');
      final more = tester.getRect(find.text('Prayer times'));
      expect(tester.getRect(find.byType(TodayCard)).bottom, lessThan(more.top), reason: 'at the top of More');

      await tester.tap(find.byType(TodayCard));
      await settle(tester);
      expect(find.byType(ProgressScreen), findsOneWidget);
    });

    testWidgets('a khatm: its bar in the card, today\'s part and the time line on the planner row', (tester) async {
      await launch(tester, khatm);
      await tapNav(tester, 'More');
      expect(inCard(find.text('Khatm')), findsOneWidget);
      expect(inCard(find.text('30 / 604')), findsOneWidget);
      expect(inCard(find.text('0 / 22')), findsNothing, reason: 'nothing read today: "Today", not a zero');
      expect(inCard(find.text('Today')), findsOneWidget);
      await tester.ensureVisible(find.text('Khatm planner'));
      await settle(tester);
      // ceil(574 / 27) pages a day; what Bookmarks' khatm tile said.
      expect(find.text('Today 0/22 · 27 days left · ends Nov 30, 2026'), findsOneWidget);
      await tester.tap(find.text('Khatm planner'));
      await settle(tester);
      expect(find.text('30 of 604 pages read'), findsOneWidget);
    });

    testWidgets('no khatm: no bar, the planner row invites', (tester) async {
      await launch(tester);
      await tapNav(tester, 'More');
      expect(inCard(find.text('Khatm')), findsNothing);
      await tester.ensureVisible(find.text('Khatm planner'));
      await settle(tester);
      expect(find.text('Plan a complete reading and follow it day by day'), findsOneWidget);
    });
  });

  testWidgets('Bookmarks: no reading card, no khatm; Continue reading and Where Taraweeh ended stay', (tester) async {
    final quran = loadQuran();
    await launch(tester, {
      ...twoOfFive,
      ...khatm,
      'taraweeh_position.v1': '{"v":1,"verse":${quran.verseId(5, 81)},"at":"2026-11-03T20:00:00Z"}',
    });
    await tapNav(tester, 'Bookmarks');
    expect(find.byType(TodayCard), findsNothing);
    expect(find.text('Your reading'), findsNothing);
    expect(find.text('KHATM'), findsNothing);
    expect(find.text('30 of 604 pages'), findsNothing);
    expect(find.text('CONTINUE READING'), findsOneWidget);
    expect(find.text('Where Taraweeh ended'), findsOneWidget);
  });

  group('the reader bar', () {
    testWidgets('"Today" opens the Reading screen; the name still opens the surahs', (tester) async {
      await launch(tester, twoOfFive);
      expect(find.bySemanticsLabel('2 of 5 pages read today'), findsOneWidget, reason: 'its own button');
      expect(find.bySemanticsLabel(RegExp(r'^Al-Fatiha, ayah 1\. Juz 1, page 1\. Open the index$')), findsOneWidget);
      final today = tester.getSize(find.ancestor(of: find.text('Today 2/5'), matching: find.byType(InkWell)));
      expect(today.height, greaterThanOrEqualTo(48));
      expect(today.width, greaterThanOrEqualTo(48));

      await tester.tap(find.text('Today 2/5'));
      await settle(tester);
      expect(find.byType(ProgressScreen), findsOneWidget);
      await tester.pageBack();
      await settle(tester);

      await tester.tap(find.text('Juz 1 · Page 1'));
      await settle(tester);
      final container = ProviderScope.containerOf(tester.element(find.byType(RafiqApp)));
      expect(container.read(homeTabProvider), HomeTab.surahs);
    });

    testWidgets('on a narrow phone only the count, still its own button', (tester) async {
      await launch(tester, twoOfFive, const Size(320, 568));
      expect(find.text('2/5'), findsOneWidget);
      await tester.tap(find.text('2/5'));
      await settle(tester);
      expect(find.byType(ProgressScreen), findsOneWidget);
    });

    testWidgets('no goal: no "Today", the bar as before', (tester) async {
      await launch(tester);
      expect(find.textContaining('Today'), findsNothing);
      expect(find.text('Juz 1 · Page 1'), findsOneWidget);
    });
  });

  group('ProgressRing', () {
    Future<void> ring(WidgetTester tester, ProgressRing ring, {bool reduced = false}) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Scaffold(body: Center(child: ring)),
        ),
      ));
    }

    /// What the ring's painter draws: its fill, 0–1.
    double? fill(WidgetTester tester) {
      final paints = tester
          .widgetList<CustomPaint>(find.descendant(of: find.byType(ProgressRing), matching: find.byType(CustomPaint)));
      for (final p in paints) {
        final painter = p.painter;
        if (painter != null && painter.runtimeType.toString() == '_RingPainter') {
          return (painter as dynamic).fill as double;
        }
      }
      return null;
    }

    testWidgets('no goal: only the words, no ring', (tester) async {
      await ring(tester, const ProgressRing(read: 3, target: 0, center: '3', caption: 'pages today'));
      expect(find.text('3'), findsOneWidget);
      expect(find.text('pages today'), findsOneWidget);
      expect(fill(tester), isNull, reason: 'no track, no arc');
      expect(find.byIcon(Icons.check), findsNothing);
      expect(find.bySemanticsLabel('3 pages today'), findsOneWidget);
    });

    testWidgets('nothing read: an empty track and "Today"', (tester) async {
      await ring(tester, const ProgressRing(read: 0, target: 5, center: 'Today', caption: '5 pages'));
      await tester.pumpAndSettle();
      expect(fill(tester), 0);
      expect(find.text('Today'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsNothing);
    });

    testWidgets('part read: fills over 300 ms, at once with reduced motion', (tester) async {
      await ring(tester, const ProgressRing(read: 3, target: 5, center: '3 / 5', caption: 'pages today'));
      expect(fill(tester), 0, reason: 'starts empty');
      await tester.pump(const Duration(milliseconds: 150));
      expect(fill(tester), allOf(greaterThan(0), lessThan(0.6)));
      await tester.pump(const Duration(milliseconds: 200));
      expect(fill(tester), closeTo(0.6, 1e-9));

      await tester.pumpWidget(const SizedBox()); // a fresh ring
      await ring(tester, const ProgressRing(read: 3, target: 5, center: '3 / 5', caption: 'pages today'),
          reduced: true);
      await tester.pump();
      expect(fill(tester), closeTo(0.6, 1e-9));
    });

    testWidgets('done: a closed ring and a check, nothing louder', (tester) async {
      await ring(tester, const ProgressRing(read: 7, target: 5, center: '7 / 5', caption: 'pages today', done: true));
      await tester.pumpAndSettle();
      expect(fill(tester), 1, reason: 'more than the target: closed, not past it');
      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('200% text: the words shrink to fit inside', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(
          body: Center(child: ProgressRing(read: 12, target: 20, center: '12 / 20', caption: 'pages aujourd’hui')),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(ProgressRing)), const Size.square(112));
    });
  });
}
