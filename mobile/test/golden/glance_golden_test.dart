/// The home-screen widget's three sizes, drawn in Flutter from the glance
/// snapshot (PLAN.md §45.2): the look the owner approves before the Android
/// renderer reproduces it. Each board shows the small, medium and large
/// widget side by side on a plain wallpaper, from the named situations of
/// test/support/glance_scenarios.dart (the JSON fixtures' own).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart' show initializeDateFormatting;
import 'package:rafiq/app/theme.dart';
import 'package:rafiq/features/glance/glance_preview.dart';
import 'package:rafiq/features/glance/glance_snapshot.dart';

import '../support/fakes.dart';
import '../support/glance_scenarios.dart';
import '../support/golden.dart';

/// Device pixel ratio of every render, as the screens' goldens.
const ratio = 2.0;

/// Room around and between the widgets.
const gap = 24.0;

/// The board: the three sizes in a row.
final board = Size(
  GlanceSizes.small.width + GlanceSizes.medium.width + GlanceSizes.large.width + 4 * gap,
  GlanceSizes.large.height + 2 * gap,
);

void main() {
  setUpAll(initializeDateFormatting);

  // Tunis' clock: the prayers at the times the phone there shows.
  final scenarios = {for (final s in glanceScenarios(wallClock: tunisClock)) s.name: s};

  /// The snapshot of [name], and the phone's clock at its moment.
  (GlanceSnapshot, DateTime) situation(String name) {
    final s = scenarios[name]!;
    return (s.build(), tunisClock(s.inputs.now));
  }

  Future<void> pumpBoard(WidgetTester tester, GlanceSnapshot snapshot, DateTime now, {required bool dark}) async {
    tester.view.physicalSize = board * ratio;
    tester.view.devicePixelRatio = ratio;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        home: ColoredBox(
          key: const ValueKey('board'),
          // A plain wallpaper, neither theme's page.
          color: dark ? const Color(0xFF2E3236) : const Color(0xFF8E9AA3),
          child: Padding(
            padding: const EdgeInsets.all(gap),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GlanceSmallPreview(snapshot: snapshot, now: now),
                const SizedBox(width: gap),
                GlanceMediumPreview(snapshot: snapshot, now: now),
                const SizedBox(width: gap),
                GlanceLargePreview(snapshot: snapshot, now: now),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500)); // the rings filled
  }

  /// The boards: a scenario, its theme, the file's name.
  final boards = [
    ('en_goal', false, 'en_goal_light'),
    ('en_goal', true, 'en_goal_dark'),
    ('en_khatm_done', false, 'en_khatm_done_light'),
    ('en_no_goal', true, 'en_no_goal_dark'),
    ('fr_zero_no_place', false, 'fr_zero_no_place_light'),
    ('ar_ramadan', true, 'ar_ramadan_dark'),
  ];

  group('the widget mocks', skip: goldenSkipReason, () {
    for (final (name, dark, file) in boards) {
      testWidgets('$name, ${dark ? 'dark' : 'light'}', (tester) async {
        final (snapshot, now) = situation(name);
        await pumpBoard(tester, snapshot, now, dark: dark);
        expect(tester.takeException(), isNull);
        await expectLater(find.byKey(const ValueKey('board')), matchesGoldenFile('screens/glance_$file.png'));
      });
    }

    testWidgets('after Isha: tomorrow\'s Fajr, then tomorrow\'s Dhuhr (PLAN.md §47.4), dark', (tester) async {
      final (snapshot, _) = situation('en_goal');
      final isha = snapshot.days.first.prayers!.last.at;
      await pumpBoard(tester, snapshot, isha.add(const Duration(minutes: 30)), dark: true);
      expect(tester.takeException(), isNull);
      await expectLater(find.byKey(const ValueKey('board')), matchesGoldenFile('screens/glance_after_isha_dark.png'));
    });

    testWidgets('past the last day: the idle face, light', (tester) async {
      final (snapshot, now) = situation('en_goal');
      await pumpBoard(tester, snapshot, now.add(const Duration(days: 9)), dark: false);
      expect(tester.takeException(), isNull);
      await expectLater(find.byKey(const ValueKey('board')), matchesGoldenFile('screens/glance_idle_light.png'));
    });
  });
}
