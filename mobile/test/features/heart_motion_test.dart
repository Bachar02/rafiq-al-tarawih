/// The heart's life on its screen (PLAN.md §47.5, §53.9): its beat, breath,
/// rays, shine and specks, how they grow with the light, when it runs and
/// when it stops.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/theme.dart';
import 'package:rafiq/data/light.dart';
import 'package:rafiq/features/heart/heart_view.dart';

import '../flutter_test_config.dart' show heartFrozenAt;

void main() {
  group('HeartMotion', () {
    test('alive at every light; it beats only from shining, softly from 0.7, fully when luminous', () {
      final low = HeartMotion.at(const Duration(milliseconds: 270), 0.4);
      expect(low.live, isTrue);
      expect(low.scale, 1, reason: 'no beat below shining');
      expect(low.seconds, closeTo(0.27, 1e-9), reason: 'the specks have their clock');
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

    test('the edge lights and the halo swells with the beat; below shining the halo only breathes', () {
      final peak = HeartMotion.at(const Duration(milliseconds: 270), 1);
      final rest = HeartMotion.at(const Duration(milliseconds: 3000), 1);
      expect(peak.rim, closeTo(1, 1e-9));
      expect(rest.rim, closeTo(0.55, 1e-9));
      expect(peak.halo, closeTo(1.08, 1e-9));
      for (var ms = 0; ms < 30000; ms += 250) {
        final m = HeartMotion.at(Duration(milliseconds: ms), 0.5);
        expect(m.halo, inInclusiveRange(0.96, 1.04));
        expect(m.breath, inInclusiveRange(-1.0, 1.0));
        expect(m.ember, inInclusiveRange(0.55, 1.0));
      }
    });

    test('the rays turn once in ninety seconds; a shine crosses in the first 35% of every seven', () {
      expect(HeartMotion.at(const Duration(seconds: 45), 1).rayTurn, closeTo(0.5, 1e-9));
      expect(HeartMotion.at(const Duration(seconds: 90), 1).rayTurn, 0);
      expect(HeartMotion.at(const Duration(seconds: 1), 1).glint, isNotNull);
      expect(HeartMotion.at(const Duration(seconds: 3), 1).glint, isNull, reason: 'between shines');
      expect(HeartMotion.at(const Duration(seconds: 8), 1).glint, isNotNull, reason: 'the next one');
    });

    test('a speck rises and fades: in over its first 15%, out by its top', () {
      const speck = Speck(50, 60, 1, 10, 0);
      expect(speck.at(0).$2, 0);
      expect(speck.at(1.5).$2, closeTo(1, 1e-9));
      final (top, faded) = speck.at(9.999);
      expect(faded, closeTo(0, 1e-3));
      expect(top.dy, closeTo(60 - Speck.rise, 0.01));
    });
  });

  group('HeartLife', () {
    test('veiled: the ember alone; each layer grows in with the light', () {
      final veiled = HeartLife.at(0.2);
      expect(veiled.specks, 0);
      expect(veiled.rays, 0);
      expect(veiled.rim, 0);
      expect(veiled.glint, 0);
      expect(veiled.ember, greaterThan(0.6));
      final clearing = HeartLife.at(0.45);
      expect(clearing.specks, inInclusiveRange(1, 4), reason: 'a few specks from clearing');
      expect(clearing.rays, 0);
      final shining = HeartLife.at(0.8);
      expect(shining.rays, greaterThan(0));
      expect(shining.rim, greaterThan(0));
      expect(shining.glint, greaterThan(0));
      final luminous = HeartLife.at(LightModel.luminous);
      expect(luminous.specks, Speck.all.length);
      expect(luminous.rim, closeTo(0.6, 1e-9));
      expect(luminous.ember, lessThan(veiled.ember));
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
      expect(painter(tester).motion.live, isTrue);
      await tester.pump(const Duration(seconds: 2));
      expect(painter(tester).motion.scale, 1, reason: 'between beats');
      expect(tester.hasRunningAnimations, isTrue);
    });

    testWidgets('below shining on the screen: no beat, but alive', (tester) async {
      await pump(tester, 0.4);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.hasRunningAnimations, isTrue);
      final first = painter(tester).motion;
      expect(first.live, isTrue);
      expect(first.scale, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(painter(tester).motion, isNot(first), reason: 'it breathes');
    });

    testWidgets('still: on the More card, off screen, or with reduced motion', (tester) async {
      await pump(tester, 0.6, alive: false);
      expect(tester.hasRunningAnimations, isFalse, reason: 'the card');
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
      expect(painter(tester).motion, HeartMotion.still, reason: 'every layer, nothing moving');
      expect(painter(tester).boost, closeTo(HeartView.stillGlow, 1e-9), reason: 'a still, fuller halo');
    });
  });
}
