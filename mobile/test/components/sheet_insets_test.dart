/// A sheet's last row stays above Android's navigation bar (PLAN.md §53.1):
/// from Android 15 the app draws under the bar, as on a tester's Galaxy S25 FE
/// with the three buttons. Where the phone reports no bar, nothing moves.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/components/choice_sheet.dart';
import 'package:rafiq/app/theme.dart';

void main() {
  const height = 780.0; // 2340 / 3

  /// Opens the app's choice sheet with [count] options on a 1080×2340 phone
  /// whose navigation bar is [bar] logical pixels tall, scrolled to its end;
  /// returns the last option's rectangle.
  Future<Rect> lastOption(WidgetTester tester, {required double bar, required int count}) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = FakeViewPadding(top: 120, bottom: bar * 3);
    tester.view.viewPadding = FakeViewPadding(top: 120, bottom: bar * 3);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showChoiceSheet<int>(
              context,
              title: 'Adhan for Dhuhr',
              options: [for (var i = 0; i < count; i++) i],
              current: 0,
              label: (i) => 'option $i',
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final last = find.text('option ${count - 1}');
    await tester.scrollUntilVisible(last, 200, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    return tester.getRect(last);
  }

  for (final count in [4, 20]) {
    testWidgets('three-button bar: the last of $count options is above it', (tester) async {
      final rect = await lastOption(tester, bar: 48, count: count);
      expect(rect.bottom, lessThanOrEqualTo(height - 48));
    });
  }

  testWidgets('no bar reported (Android 14 and older): the sheet is as before', (tester) async {
    final rect = await lastOption(tester, bar: 0, count: 4);
    // The option's text, then its row's padding and the sheet's own bottom
    // padding, then the screen's edge: nothing added below.
    expect(height - rect.bottom, lessThan(80));
  });
}
