/// The light's five steps under the heart (PLAN.md §53.9).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/theme.dart';
import 'package:rafiq/data/light.dart';
import 'package:rafiq/features/heart/heart_steps.dart';
import 'package:rafiq/l10n/generated/app_localizations.dart';

void main() {
  test('each step an equal fifth, the light placed within its own step', () {
    expect(lightStepPosition(LightModel.floor), 0);
    expect(lightStepPosition(0.3), closeTo(0.2, 1e-9));
    expect(lightStepPosition(0.4), closeTo(0.3, 1e-9), reason: 'halfway through Clearing');
    expect(lightStepPosition(0.5), closeTo(0.4, 1e-9));
    expect(lightStepPosition(0.7), closeTo(0.6, 1e-9));
    expect(lightStepPosition(LightModel.luminous), closeTo(0.8, 1e-9));
    expect(lightStepPosition(1), closeTo(1, 1e-9));
    var previous = -1.0;
    for (var level = LightModel.floor; level <= 1; level += 0.01) {
      final p = lightStepPosition(level);
      expect(p, greaterThanOrEqualTo(previous), reason: 'never back at $level');
      previous = p;
    }
  });

  Future<void> pump(WidgetTester tester, {Locale locale = const Locale('en'), double scale = 1}) => tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: MediaQueryData(size: const Size(320, 640), textScaler: TextScaler.linear(scale)),
            child: const Scaffold(
              body: Padding(padding: EdgeInsets.all(24), child: LightSteps(level: 0.62, from: 0.58)),
            ),
          ),
        ),
      );

  testWidgets('the five words, the light\'s own one in bold; read by the heart, not twice', (tester) async {
    await pump(tester);
    for (final word in ['Veiled', 'Clearing', 'Clear', 'Shining', 'Luminous']) {
      expect(find.text(word), findsOneWidget);
    }
    expect(tester.widget<Text>(find.text('Clear')).style?.fontWeight, FontWeight.w600);
    expect(tester.widget<Text>(find.text('Shining')).style?.fontWeight, FontWeight.w400);
    expect(find.bySemanticsLabel('Clear'), findsNothing);
  });

  testWidgets('right to left in Arabic, and the words fit at twice the text size', (tester) async {
    await pump(tester, locale: const Locale('ar'), scale: 2);
    expect(Directionality.of(tester.element(find.byType(LightSteps))), TextDirection.rtl);
    expect(tester.takeException(), isNull);
  });
}
