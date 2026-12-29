/// Moving around the app the way a user does, for widget tests.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/features/more/more_screen.dart';
import 'package:rafiq/features/reader/widgets/reader_bar.dart';

/// Tap a destination of the bottom bar by its label (Read, Surahs, ...).
Future<void> tapNav(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
  await tester.pumpAndSettle();
}

/// The surah index, from the reader: its title opens it (Surahs left the
/// bar for Adhkar, PLAN.md §53.7).
Future<void> openSurahs(WidgetTester tester) async {
  await tester.tap(find.descendant(of: find.byType(ReaderBar), matching: find.byType(InkWell)).first);
  await tester.pumpAndSettle();
}

/// More's [row] scrolled to (More's list is built lazily: below the heart
/// and the reading cards, a row may not exist until scrolled to), then
/// tapped.
Future<void> openMoreRow(WidgetTester tester, String row, {String more = 'More'}) async {
  await tapNav(tester, more);
  final list = find.descendant(of: find.byType(MoreScreen), matching: find.byType(Scrollable)).first;
  // In More's list, not the bar (Adhkar is in both).
  final target = find.descendant(of: find.byType(MoreScreen), matching: find.text(row));
  await tester.scrollUntilVisible(target, 200, scrollable: list);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// More → Settings.
Future<void> openSettings(WidgetTester tester, {String more = 'More', String settings = 'Settings'}) async {
  await openMoreRow(tester, settings, more: more);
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
