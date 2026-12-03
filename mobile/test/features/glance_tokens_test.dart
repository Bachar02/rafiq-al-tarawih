import 'dart:io';
import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/components/charts/chart_tokens.dart';

/// The widget draws with Android's colours (`glance_*` in res/values and
/// res/values-night); the app with chart_tokens.dart. They must never drift
/// (PLAN.md §45.1).
Map<String, Color> androidColours(String folder) {
  final xml = File('android/app/src/main/res/$folder/colors.xml').readAsStringSync();
  return {
    for (final m in RegExp(r'<color name="glance_(\w+)">#([0-9A-Fa-f]{6,8})</color>').allMatches(xml))
      m[1]!: Color(int.parse(m[2]!.length == 6 ? 'FF${m[2]}' : m[2]!, radix: 16)),
  };
}

String hex(Color c) => '#${c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';

void main() {
  for (final (folder, tokens) in [('values', ChartTokens.light), ('values-night', ChartTokens.dark)]) {
    test('res/$folder/colors.xml holds chart_tokens.dart\'s colours', () {
      final android = androidColours(folder);
      expect(android.keys.toSet(), tokens.named.keys.toSet(), reason: 'the same names on both sides');
      for (final e in tokens.named.entries) {
        expect(hex(android[e.key]!), hex(e.value), reason: 'glance_${e.key} in $folder');
      }
    });
  }

  test('levels rise from the hairline to full ink, never another hue', () {
    for (final t in [ChartTokens.light, ChartTokens.dark]) {
      expect(t.levels.first, t.hairline);
      expect(t.levels.last.toARGB32(), t.ink.toARGB32());
      final alphas = [for (final c in t.levels.skip(1)) c.toARGB32() >>> 24];
      expect(alphas, orderedEquals([...alphas]..sort()));
      for (final c in t.levels.skip(1)) {
        expect(c.toARGB32() & 0xFFFFFF, t.ink.toARGB32() & 0xFFFFFF);
      }
    }
  });
}
