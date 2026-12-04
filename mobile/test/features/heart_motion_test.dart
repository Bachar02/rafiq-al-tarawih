/// The heart's motion when it shines (PLAN.md §47.5): its beat and motes,
/// when it runs and when it stops.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/theme.dart';
import 'package:rafiq/features/heart/heart_view.dart';

import '../flutter_test_config.dart' show heartFrozenAt;

void main() {
  group('HeartMotion', () {
    test('nothing below shining; softly from 0.7; full when luminous', () {
      expect(HeartMotion.at(const Duration(milliseconds: 270), 0.69), HeartMotion.none);
      expect(HeartMotion.strengthAt(0.7), 0);
      expect(HeartMotion.strengthAt(0.8), closeTo(0.5, 1e-9));
      expect(HeartMotion.strengthAt(0.95), 1);
    });

    test('a slow double beat every four seconds: 1.025, then 1.015, then still', () {
      double scaleAt(int ms) => HeartMotion.at(Duration(milliseconds: ms), 1).scale;
      // The first beat peaks at a quarter of the 1.2 s (0.45 / 2 of it).
      expect(scaleAt(270), closeTo(1.025, 1e-9));
      expect(scaleAt(900), closeTo(1.015, 1e-9));
      expect(scaleAt(1200), closeTo(1, 1e-9));
      expect(scaleAt(3000), 1, reason: 'still between beats');
      expect(scaleAt(4270), closeTo(1.025, 1e-9), reason: 'every four seconds');
      for (var ms = 0; ms < 8000; ms += 10) {
        expect(scaleAt(ms), inInclusiveRange(1.0, 1.025));
      }
    });

    test('the motes turn once in nine seconds, as strong as the light', () {
      expect(HeartMotion.at(const Duration(milliseconds: 4500), 1).moteTurn, closeTo(0.5, 1e-9));
      expect(HeartMotion.at(const Duration(seconds: 9), 1).moteTurn, 0);
      expect(HeartMotion.at(Duration.zero, 0.8).motes, closeTo(0.5, 1e-9));
    });
  });

  group('HeartView', () {
    setUp(() => HeartView.frozenAt = null);
    tearDown(() => HeartView.frozenAt = heartFrozenAt);

    Future<void> pump(WidgetTester tester, double level,
            {bool alive = true, bool reduced = false, bool ticking = true}) =>
        tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child:
                  TickerMode(enabled: ticking, child: Center(child: HeartView(level: level, size: 160, alive: alive))),
            ),
          ),
        );

    HeartPainter painter(WidgetTester tester) => tester
        .widgetList<CustomPaint>(find.descendant(of: find.byType(HeartView), matching: find.byType(CustomPaint)))
        .map((p) => p.painter)
        .whereType<HeartPainter>()
        .single;

    testWidgets('shining on the screen: it beats, frame after frame', (tester) async {
      await pump(tester, 0.95);
      await tester.pump(const Duration(milliseconds: 270));
      expect(painter(tester).motion.scale, greaterThan(1));
      expect(painter(tester).motion.motes, 1);
      await tester.pump(const Duration(seconds: 2));
      expect(painter(tester).motion.scale, 1, reason: 'between beats');
      expect(tester.hasRunningAnimations, isTrue);
    });

    testWidgets('still: below shining, on the More card, off screen, or with reduced motion', (tester) async {
      await pump(tester, 0.6);
      expect(tester.hasRunningAnimations, isFalse);
      expect(painter(tester).motion, HeartMotion.none);

      await pump(tester, 0.95, alive: false);
      await tester.pump(const Duration(seconds: 1)); // the rise from 0.6 brightens once, then is still
      expect(tester.hasRunningAnimations, isFalse, reason: 'the card');

      await pump(tester, 0.95, ticking: false);
      await tester.pump(const Duration(milliseconds: 270));
      expect(painter(tester).motion.scale, 1, reason: 'the route is covered: its ticker is muted');

      await pump(tester, 0.95, reduced: true);
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.hasRunningAnimations, isFalse);
      expect(painter(tester).motion, HeartMotion.none);
      expect(painter(tester).boost, closeTo(HeartView.stillGlow, 1e-9), reason: 'a still, fuller halo');
    });
  });
}
