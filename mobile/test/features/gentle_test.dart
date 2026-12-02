import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/data/notify_log.dart';
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/features/notifications/gentle_prompts.dart';
import 'package:rafiq/features/notifications/notify_journal.dart';
import 'package:rafiq/features/progress/reminder.dart';
import 'package:rafiq/services/reminders.dart';

import '../support/app_nav.dart';
import '../support/fakes.dart';

/// PLAN.md §44, P3: the back-off's last word, runs kept by rest days and
/// pauses, "Welcome back", and the daily ayah's question. Wednesday
/// 4 November 2026, 20:00.
void main() {
  late Harness h;
  late ProviderContainer c;

  Future<void> start(Map<String, Object> prefs, {DateTime? now}) async {
    h = await Harness.create(prefs: prefs);
    if (now != null) h.now = now;
    c = h.container();
    addTearDown(c.dispose);
  }

  String readOn(List<String> days) => jsonEncode({
        'v': 1,
        'days': {
          for (final d in days) d: [5]
        },
      });

  group('the log keeps pauses, the last time shown, the question asked', () {
    test('read back; a pause resumed early ends then; unreadable parts set aside', () {
      final log = NotifyLog.empty
          .pausedFrom(DateTime(2026, 11, 1, 9, 30, 12), DateTime(2026, 11, 4, 9, 30))
          .shownAt(DateTime(2026, 11, 3, 8, 1, 59))
          .ayahAsked(DateTime(2026, 10, 1, 12));
      expect(NotifyLog.fromJson(jsonDecode(jsonEncode(log.toJson()))), log);
      expect(log.pauses.single.from, DateTime(2026, 11, 1, 9, 30));
      expect(log.lastShown, DateTime(2026, 11, 3, 8, 1));
      final resumed = log.resumedAt(DateTime(2026, 11, 2, 18));
      expect(resumed.pauses.single.to, DateTime(2026, 11, 2, 18));
      expect(resumed.resumedAt(DateTime(2026, 11, 5)), resumed, reason: 'no pause under way');
      var dropped = 0;
      final json = log.toJson()
        ..['pauses'] = [
          ['2026-11-01T09:30', '2026-10-01T00:00'],
          'x',
        ]
        ..['shown'] = 'soon';
      final read = NotifyLog.fromJson(json, dropped: () => dropped++)!;
      expect(read.pauses, isEmpty);
      expect(read.lastShown, isNull);
      expect(dropped, 3);
    });

    test('at most 30 pauses, the newest', () {
      var log = NotifyLog.empty;
      for (var i = 0; i < 35; i++) {
        log = log.pausedFrom(DateTime(2026, 1, 1 + i), DateTime(2026, 1, 1 + i, 12));
      }
      expect(log.pauses, hasLength(NotifyLog.maxPauses));
      expect(log.pauses.first.from, DateTime(2026, 1, 6));
    });
  });

  test("a pause the user asked for keeps the run on the Reading card's numbers", () async {
    await start({
      PrefsReadingStore.logKey: readOn(['2026-10-30', '2026-10-31', '2026-11-03', '2026-11-04'])
    });
    expect(c.read(readingStatsProvider).currentRun, 2, reason: 'two days without reading');
    h.now = DateTime(2026, 11, 1, 8);
    await c.read(notifyLogProvider.notifier).paused(DateTime(2026, 11, 3, 8));
    h.now = DateTime(2026, 11, 4, 20);
    c.invalidate(readingStatsProvider);
    expect(c.read(readingStatsProvider).currentRun, 4);
    expect(c.read(readingStatsProvider).currentRest, 0);
  });

  group('the back-off (D3)', () {
    test("the reading reminder's last word on day 9, then nothing", () async {
      await start({'reminder_on': true, 'reminder_minutes': 21 * 60});
      await c.read(notificationPlannerProvider).sync();
      final list = h.reminders.scheduled;
      expect(list.map((r) => r.at.day), [4, 5, 6, 7, 9, 11, 13]);
      expect(list.last.title, 'Whenever you are ready');
      expect(
          list.last.body, 'Your place is kept: Al-Fatiha, page 1. Rafiq will not remind you again until you open it.');
      expect(list.last.topic, 'reading', reason: 'still the reading reminder: Later and Not today on it');
      expect(reminderDays, list.length);
      // The wordings take turns (P5), the evening's among them at 21:00.
      expect(list.map((r) => r.wording), [
        'reading.today',
        'reading.kept',
        'reading.few',
        'reading.evening',
        'reading.today',
        'reading.kept',
        'reading.last'
      ]);
    });
  });

  group('the daily ayah unopened (D14)', () {
    final now = DateTime(2026, 11, 20, 12);
    NotifyLog ayahs({int days = 20, int? openedDaysAgo, DateTime? asked}) {
      var log = NotifyLog.empty;
      for (var d = days; d >= 1; d--) {
        log = log.delivered(NotifyTopic.ayah, DateTime(2026, 11, 20 - d, 14));
      }
      if (openedDaysAgo != null) log = log.openedLatest(NotifyTopic.ayah, DateTime(2026, 11, 20 - openedDaysAgo, 15));
      return asked == null ? log : log.ayahAsked(asked);
    }

    test('asked after two weeks of it unopened; not when it is off', () {
      expect(shouldAskAboutAyah(ayahs(), now, on: true), isTrue);
      expect(shouldAskAboutAyah(ayahs(), now, on: false), isFalse);
    });

    test('not before two weeks of it, nor when one was opened in them', () {
      expect(shouldAskAboutAyah(ayahs(days: 10), now, on: true), isFalse);
      expect(shouldAskAboutAyah(ayahs(openedDaysAgo: 5), now, on: true), isFalse);
      expect(shouldAskAboutAyah(ayahs(openedDaysAgo: 17), now, on: true), isTrue,
          reason: 'opened before the two weeks');
    });

    test('once in 60 days at most', () {
      expect(shouldAskAboutAyah(ayahs(asked: now.subtract(const Duration(days: 59))), now, on: true), isFalse);
      expect(shouldAskAboutAyah(ayahs(asked: now.subtract(const Duration(days: 60))), now, on: true), isTrue);
    });
  });

  group('in the app', () {
    Future<void> launch(WidgetTester tester, Map<String, Object> prefs) async {
      h = await Harness.create(prefs: {'taraweeh_intro_seen': true, ...prefs});
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const RafiqApp()));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    String logShown(DateTime at, [NotifyLog log = NotifyLog.empty]) => jsonEncode(log.shownAt(at).toJson());

    testWidgets('back after three days or more: Welcome back, and Continue opens the place', (tester) async {
      await launch(tester, {PrefsReadingStore.notifyLogKey: logShown(DateTime(2026, 11, 1, 19))});
      expect(find.text('Welcome back. Your place is kept: Al-Fatiha, page 1.'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(tester.element(find.byType(RafiqApp)));
      expect(container.read(notifyLogProvider).lastShown, DateTime(2026, 11, 4, 20));
    });

    testWidgets('with pages waiting for review: the word comes after that sheet, not behind it', (tester) async {
      await launch(tester, {
        PrefsReadingStore.notifyLogKey: logShown(DateTime(2026, 10, 30, 19)),
        PrefsReadingStore.pendingKey: '{"v":1,"days":{"2026-10-30":[5]}}',
      });
      expect(find.text('Count this reading?'), findsOneWidget);
      expect(find.textContaining('Welcome back'), findsNothing, reason: 'it would go unseen behind the sheet');
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Welcome back'), findsOneWidget);
    });

    testWidgets('back after two days, or the first time: no word', (tester) async {
      await launch(tester, {PrefsReadingStore.notifyLogKey: logShown(DateTime(2026, 11, 2, 21))});
      expect(find.textContaining('Welcome back'), findsNothing);
      await launch(tester, {});
      expect(find.textContaining('Welcome back'), findsNothing);
    });

    testWidgets('the daily ayah unopened two weeks: asked once; Turn it off turns it off', (tester) async {
      var log = NotifyLog.empty;
      for (var d = 20; d >= 1; d--) {
        log = log.delivered(NotifyTopic.ayah, DateTime(2026, 11, 4 - d, 14));
      }
      await launch(tester, {'ayah_reminders_on': true, PrefsReadingStore.notifyLogKey: jsonEncode(log.toJson())});
      await tester.pumpAndSettle();
      expect(find.text('Keep the daily ayah?'), findsOneWidget);
      await tester.tap(find.text('Turn it off'));
      await tester.pumpAndSettle();
      expect(h.prefs.getBool('ayah_reminders_on'), isFalse);
      expect(h.reminders.ayah.isOff, isTrue);
      expect(find.text('The daily ayah is off.'), findsOneWidget);
      final container = ProviderScope.containerOf(tester.element(find.byType(RafiqApp)));
      expect(container.read(notifyLogProvider).ayahAskedAt, DateTime(2026, 11, 4, 20));
    });

    testWidgets('Keep it: kept, and not asked again soon', (tester) async {
      var log = NotifyLog.empty;
      for (var d = 20; d >= 1; d--) {
        log = log.delivered(NotifyTopic.ayah, DateTime(2026, 11, 4 - d, 14));
      }
      await launch(tester, {'ayah_reminders_on': true, PrefsReadingStore.notifyLogKey: jsonEncode(log.toJson())});
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep it'));
      await tester.pumpAndSettle();
      expect(h.prefs.getBool('ayah_reminders_on'), isTrue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Keep the daily ayah?'), findsNothing);
    });

    testWidgets('the Reading card says a rest day as such', (tester) async {
      await launch(tester, {
        PrefsReadingStore.logKey: readOn(['2026-11-01', '2026-11-02', '2026-11-04'])
      });
      await tapNav(tester, 'Bookmarks');
      expect(find.text('3 days in a row · with 1 day of rest'), findsOneWidget);
      expect(h.reminders.scheduled, isEmpty, reason: 'unchanged: the reminder is off');
      expect(readingPayload, 'reading');
    });
  });
}
