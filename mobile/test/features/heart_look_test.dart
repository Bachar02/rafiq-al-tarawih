/// Luminous is the heart's fullest look (PLAN.md §52.3): from 0.9 up, the
/// heart, its motion and the calendar's dot look the same at any level.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/data/light.dart';
import 'package:rafiq/features/heart/heart_calendar.dart';
import 'package:rafiq/features/heart/heart_view.dart';

List<double> layers(double level) {
  final v = HeartLayers.at(level);
  return [
    v.veilOpacity,
    v.veilBlur,
    v.veilDrift,
    v.outlineOpacity,
    v.coreOpacity,
    v.coreRadius,
    v.haloOpacity,
    v.haloRadius,
    v.innerOpacity,
  ];
}

void main() {
  test('from luminous up, one look: the heart, its motion, the calendar dot', () {
    for (final level in [0.9, 0.93, 0.97, 0.999, 1.0]) {
      expect(layers(level), layers(LightModel.luminous), reason: '$level');
      expect(HeartMotion.strengthAt(level), 1, reason: '$level');
      final life = HeartLife.at(level), top = HeartLife.at(LightModel.luminous);
      expect([
        life.rays,
        life.specks,
        life.speckOpacity,
        life.glint,
        life.rim,
        life.ember
      ], [
        top.rays,
        top.specks,
        top.speckOpacity,
        top.glint,
        top.rim,
        top.ember
      ], reason: 'its screen\'s layers at $level');
      expect(LightCalendar.alphaOf(level), 1, reason: '$level');
    }
    // The spec's fullest values (heart-spec.md §1.3, L = 1).
    final fullest = [0, 14, 4, 0.9, 1, 42, 0.32, 56, 0.4];
    final look = layers(LightModel.luminous);
    for (var i = 0; i < fullest.length; i++) {
      expect(look[i], closeTo(fullest[i], 1e-9), reason: 'layer $i');
    }
  });

  test('below luminous the heart still grows with the light', () {
    var previous = layers(LightModel.floor);
    expect(previous.first, closeTo(0.6, 1e-9), reason: 'the veil, fullest at the floor');
    for (final level in [0.3, 0.5, 0.7, 0.85, 0.89]) {
      final now = layers(level);
      expect(now[4], greaterThan(previous[4]), reason: 'the core at $level');
      expect(now[0], lessThan(previous[0]), reason: 'the veil at $level');
      previous = now;
    }
  });
}
