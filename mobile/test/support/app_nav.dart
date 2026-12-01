/// Moving around the app the way a user does, for widget tests.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Tap a destination of the bottom bar by its label (Read, Surahs, ...).
Future<void> tapNav(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
  await tester.pumpAndSettle();
}

/// More → Settings.
Future<void> openSettings(WidgetTester tester, {String more = 'More', String settings = 'Settings'}) async {
  await tapNav(tester, more);
  await tester.ensureVisible(find.text(settings)); // below the fold at 200% text
  await tester.pumpAndSettle();
  await tester.tap(find.text(settings));
  await tester.pumpAndSettle();
}

/// More → Settings → Notifications (PLAN.md §44): every reminder's setting.
Future<void> openNotifications(WidgetTester tester, {String more = 'More', String settings = 'Settings'}) async {
  await openSettings(tester, more: more, settings: settings);
  final row = find.byKey(const ValueKey('settings-notifications'));
  // Below the fold at 200% text: scrolled to, then fully into view.
  await tester.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

/// The bottom bar's Taraweeh button (in any language).
Finder get taraweehButton => find.descendant(of: find.byType(NavigationBar), matching: find.byIcon(Icons.mic_none));
