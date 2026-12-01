import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/data/settings.dart';
import 'package:rafiq/features/myday/my_day_screen.dart' show MyDayScreen;
import 'package:rafiq/features/notifications/notifications_screen.dart';

import '../support/app_nav.dart';
import '../support/fakes.dart';

/// Settings → Notifications (PLAN.md §44, P1): the level, the pause, and
/// every kind in one place. The harness's day: Wednesday 4 November 2026,
/// 20:00.
void main() {
  late Harness h;

  Future<void> launch(WidgetTester tester, [Map<String, Object> prefs = const {}]) async {
    h = await Harness.create(prefs: {'taraweeh_intro_seen': true, ...prefs});
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const RafiqApp()));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> scrollTo(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(target, 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
  }

  testWidgets('Settings has one row for every reminder, saying the level', (tester) async {
    await launch(tester);
    await openSettings(tester);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Balanced'), findsOneWidget);
    expect(find.text('DAILY REMINDER'), findsNothing, reason: 'moved to Notifications');
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(find.text('HOW MUCH SHOULD RAFIQ REMIND YOU?'), findsOneWidget);
    expect(find.text('Also one note a day at most from Rafiq, never at night or near a prayer.'), findsOneWidget);
  });

  testWidgets('the level: "only what I set" stops the notes but Al-Kahf; "more" brings them back', (tester) async {
    // A run of 3 days not read yet today: encouragement has a word at 20:30.
    await launch(tester, {
      PrefsReadingStore.logKey: jsonEncode({
        'v': 1,
        'days': {
          for (final d in ['2026-11-01', '2026-11-02', '2026-11-03']) d: [5]
        },
      }),
    });
    await openNotifications(tester);
    List<String?> topics() => [for (final n in h.reminders.notes) n.topic];
    expect(topics(), ['run', 'kahf', 'back', 'kahf'], reason: 'the run, the way back, and Al-Kahf by default');
    await tester.tap(find.text('Only what I set'));
    await tester.pumpAndSettle();
    expect(h.prefs.getString('notify_level'), 'mine');
    expect(topics(), ['kahf', 'kahf'], reason: 'Al-Kahf is outside the level');
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(h.prefs.getString('notify_level'), 'more');
    expect(topics(), ['run', 'kahf', 'back', 'kahf']);
  });

  testWidgets('pause for 3 days without the adhan, then resume', (tester) async {
    await launch(tester, {'reminder_on': true});
    await openNotifications(tester);
    await tester.tap(find.text('Pause all reminders'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing from Rafiq until then. No reason needed.'), findsOneWidget);
    await tester.tap(find.text('Keep the adhan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('For 3 days'));
    await tester.pumpAndSettle();
    final until = DateTime(2026, 11, 7, 20);
    expect(h.prefs.getInt('notify_paused_until'), until.millisecondsSinceEpoch);
    expect(h.prefs.getBool('notify_pause_keeps_adhan'), isFalse);
    expect(find.text('Reminders paused'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^Paused until Sat, Nov 7 · 8:00\sPM$')), findsOneWidget);
    expect(find.text('The adhan is paused too'), findsOneWidget);
    expect(h.reminders.scheduled.every((r) => r.at.isAfter(until)), isTrue);
    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();
    expect(h.prefs.getInt('notify_paused_until'), 0);
    expect(find.text('Reminders are on again'), findsOneWidget);
    expect(find.text('Pause all reminders'), findsOneWidget);
    expect(h.reminders.scheduled.first.at, DateTime(2026, 11, 5, 20));
  });

  testWidgets('pause until turned back on; Settings says paused', (tester) async {
    await launch(tester);
    await openNotifications(tester);
    await tester.tap(find.text('Pause all reminders'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Until I turn them back on'));
    await tester.pumpAndSettle();
    expect(h.prefs.getInt('notify_paused_until'), AppSettings.pausedForever);
    expect(find.text('Paused until you turn them back on'), findsOneWidget);
    expect(find.text('The adhan keeps its times'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Paused'), findsOneWidget);
  });

  testWidgets('the pause sheet dismissed: nothing changes', (tester) async {
    await launch(tester);
    await openNotifications(tester);
    await tester.tap(find.text('Pause all reminders'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 40));
    await tester.pumpAndSettle();
    expect(h.prefs.getInt('notify_paused_until'), isNull);
  });

  testWidgets('every kind in one place: reading, dhikr, the adhan and My Day where they are set, notes, the phone',
      (tester) async {
    await launch(tester);
    await openNotifications(tester);
    expect(find.text('Daily reminder'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Dhikr reminders'), 200, scrollable: find.byType(Scrollable).first);
    await scrollTo(tester, find.text('Dhikr reminders').last);
    await scrollTo(tester, find.text('No task reminds you'));
    await tester.tap(find.text('No task reminds you'));
    await tester.pumpAndSettle();
    expect(find.byType(MyDayScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Al-Kahf on Fridays'));
    await scrollTo(tester, find.text('Phone notification settings'));
    await tester.tap(find.text('Phone notification settings'));
    await tester.pumpAndSettle();
    expect(h.reminders.settingsOpened, 1);
  });

  testWidgets('in Arabic', (tester) async {
    await launch(tester, {'language': 'ar'});
    await openNotifications(tester, more: 'المزيد', settings: 'الإعدادات');
    expect(find.text('ما اخترته فقط'), findsOneWidget);
    expect(find.text('متوازن'), findsOneWidget);
    expect(find.text('إيقاف كل التذكيرات مؤقتًا'), findsOneWidget);
  });
}
