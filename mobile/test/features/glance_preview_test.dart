/// The widget mocks (PLAN.md §45.2) read only the snapshot, and fit: every
/// named situation lays out at the widget's sizes, in the test font (wider
/// than the app's), both themes; the goldens show how they look.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart' show initializeDateFormatting;
import 'package:rafiq/app/components/charts/khatm_bar.dart';
import 'package:rafiq/app/components/charts/progress_ring.dart';
import 'package:rafiq/app/components/charts/reading_grid.dart';
import 'package:rafiq/app/theme.dart';
import 'package:rafiq/features/glance/glance_preview.dart';
import 'package:rafiq/features/glance/glance_snapshot.dart';

import '../support/fakes.dart';
import '../support/glance_scenarios.dart';

void main() {
  setUpAll(initializeDateFormatting);
  final scenarios = {for (final s in glanceScenarios(wallClock: tunisClock)) s.name: s};

  (GlanceSnapshot, DateTime) situation(String name) {
    final s = scenarios[name]!;
    return (s.build(), tunisClock(s.inputs.now));
  }

  Future<void> pump(WidgetTester tester, Widget mock, {bool dark = false}) async {
    tester.view.physicalSize = const Size(1200, 600) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      home: Align(alignment: Alignment.topLeft, child: mock),
    ));
    await tester.pump(const Duration(milliseconds: 500));
  }

  for (final dark in [false, true]) {
    group(dark ? 'dark' : 'light', () {
      for (final name in scenarios.keys) {
        testWidgets('$name: the three sizes fit', (tester) async {
          final (snapshot, now) = situation(name);
          for (final mock in [
            GlanceSmallPreview(snapshot: snapshot, now: now),
            GlanceMediumPreview(snapshot: snapshot, now: now),
            GlanceLargePreview(snapshot: snapshot, now: now),
          ]) {
            await pump(tester, mock, dark: dark);
            expect(tester.takeException(), isNull, reason: '${mock.runtimeType}');
          }
        });
      }
    });
  }

  testWidgets('the large widget: the grid, the khatm, the prayers with the next marked, the place', (tester) async {
    final (snapshot, now) = situation('en_khatm_done');
    final day = snapshot.dayOf(now)!;
    await pump(tester, GlanceLargePreview(snapshot: snapshot, now: now));
    expect(tester.getSize(find.byType(GlanceLargePreview)), GlanceSizes.large);
    expect(find.text(snapshot.text.title), findsOneWidget);
    expect(find.text(snapshot.place!), findsOneWidget);
    expect(find.byType(ReadingGrid), findsOneWidget);
    expect(find.byType(MeterBar), findsOneWidget, reason: 'the khatm; no Taraweeh outside Ramadan');
    expect(find.text(day.khatm!.text), findsOneWidget);
    expect(find.text(day.resume), findsOneWidget);
    final next = day.nextPrayer(now)!;
    final name = tester.widget<Text>(find.text(next.name));
    expect(name.style!.color, RafiqColors.light.ink, reason: 'the next prayer in ink');
    final other = day.prayers!.firstWhere((p) => p.at != next.at);
    expect(tester.widget<Text>(find.text(other.name)).style!.color, RafiqColors.light.inkSecondary);
    expect(tester.widget<ProgressRing>(find.byType(ProgressRing)).done, isTrue);
  });

  testWidgets('without a place: "Set your place", no place, no prayers', (tester) async {
    final (snapshot, now) = situation('fr_zero_no_place');
    await pump(tester, GlanceLargePreview(snapshot: snapshot, now: now));
    expect(find.text(snapshot.text.setPlace), findsOneWidget);
    await pump(tester, GlanceMediumPreview(snapshot: snapshot, now: now));
    expect(find.text(snapshot.text.setPlace), findsOneWidget);
  });

  testWidgets('Ramadan: the Taraweeh bar, right to left', (tester) async {
    final (snapshot, now) = situation('ar_ramadan');
    final day = snapshot.dayOf(now)!;
    await pump(tester, GlanceLargePreview(snapshot: snapshot, now: now));
    expect(find.text(day.taraweeh!.text), findsOneWidget);
    final ring = tester.getRect(find.byType(ProgressRing));
    final large = tester.getRect(find.byType(GlanceLargePreview));
    expect(ring.right, greaterThan(large.center.dx), reason: 'the ring on the start: the right in Arabic');
  });

  testWidgets('past the last day: the idle face', (tester) async {
    final (snapshot, now) = situation('en_goal');
    await pump(tester, GlanceMediumPreview(snapshot: snapshot, now: now.add(const Duration(days: 9))));
    expect(find.text(snapshot.idleTitle), findsOneWidget);
    expect(find.text(snapshot.idleDetail), findsOneWidget);
    expect(find.byType(ProgressRing), findsNothing);
  });
}
