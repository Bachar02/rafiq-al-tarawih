/// Flutter's accessibility guidelines on every main screen, in both themes:
/// tap targets (48 dp Android, 44 dp iOS), a label on every tap target, and
/// text contrast. Large system text is covered by the small-phone tests.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/app/components/quran_text.dart';
import 'package:rafiq/core/prayer/prayer_times.dart';
import 'package:rafiq/core/recognition/models.dart';
import 'package:rafiq/data/day_tasks.dart';
import 'package:rafiq/data/khatm.dart';
import 'package:rafiq/data/prayer_settings.dart';
import 'package:rafiq/data/notify_log.dart';
import 'package:rafiq/data/adhkar.dart' show AdhkarStore;
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/data/reading_times.dart';
import 'package:rafiq/features/notifications/learned_screen.dart';
import 'package:rafiq/data/taraweeh_ledger.dart';
import 'package:rafiq/features/adhkar/adhkar_screen.dart';
import 'package:rafiq/features/heart/heart_card.dart';
import 'package:rafiq/features/heart/heart_screen.dart';
import 'package:rafiq/features/more/more_screen.dart';
import 'package:rafiq/features/progress/progress_screen.dart';
import 'package:rafiq/features/progress/today_card.dart';
import 'package:rafiq/services/location.dart';

import 'support/fakes.dart';
import 'support/app_nav.dart';

void main() {
  late Harness h;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> launch(WidgetTester tester, Map<String, Object> prefs) async {
    h = await Harness.create(prefs: {'taraweeh_intro_seen': true, ...prefs});
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const RafiqApp()));
    await settle(tester);
  }

  /// Prayer times for Tunis, the adhan on: Fajr on vibration, Asr off, and
  /// Fajr moved two minutes for the mosque.
  final prayerPrefs = {
    PrayerSettingsStore.key: jsonEncode(const PrayerSettings()
        .withPlace(loadCities().located(36.8065, 10.1815))
        .withAdhan(on: true)
        .withAlert(Prayer.fajr, AdhanAlert.vibrate)
        .withAlert(Prayer.asr, AdhanAlert.off)
        .withOffset(Prayer.fajr, 2)
        .toJson()),
  };

  /// My Day: one task done, one reminded, one tied to a prayer, one on
  /// Fridays (PLAN.md §42, Phase E).
  final myDayPrefs = {
    PrefsReadingStore.dayTasksKey: jsonEncode(DayTasks(
      tasks: [
        const DayTask(id: 'a', title: 'Morning adhkar', timing: PrayerTiming(Prayer.fajr, minutes: 15)),
        const DayTask(id: 'b', title: 'Read two pages', timing: ClockTiming(21, 30), remind: true),
        DayTask(id: 'c', title: 'Friday sadaqa', timing: const ClockTiming(10, 0), repeat: OnWeekdays({5})),
      ],
      done: {
        '2026-11-04': {'a'},
      },
    ).toJson()),
  };

  /// Taraweeh last night (3 November) ended at the end of An-Nas: asked.
  final lastNightToAnNas = () {
    var ledger = TaraweehLedger.empty;
    for (var id = 6222; id <= 6236; id++) {
      ledger = ledger.observe(id, DateTime(2026, 11, 3, 21, id - 6222));
    }
    return {PrefsReadingStore.taraweehLedgerKey: jsonEncode(ledger.toJson())};
  }();

  /// A plan with two pages left (started Nov 1), and those two waiting to
  /// be counted: counting them completes the khatm.
  final lastPagesOfKhatm = {
    PrefsReadingStore.khatmKey: jsonEncode(KhatmBook(
      active: KhatmPlan(startedOn: DateTime(2026, 11, 1), endsOn: DateTime(2026, 11, 30), startPage: 1)
          .reading(DateTime(2026, 11, 1), [for (var p = 1; p <= 602; p++) p]),
    ).toJson()),
    PrefsReadingStore.pendingKey: '{"v":1,"days":{"2026-11-04":[603,604]}}',
  };

  /// A khatm under way since Nov 1: 300 pages then, 4 more today, with a
  /// week of reading behind it (the TodayCard's ring, bars and khatm bar).
  final khatmUnderWay = {
    PrefsReadingStore.khatmKey: jsonEncode(KhatmBook(
      active: KhatmPlan(startedOn: DateTime(2026, 11, 1), endsOn: DateTime(2026, 11, 30), startPage: 1)
          .reading(DateTime(2026, 11, 1), [for (var p = 1; p <= 300; p++) p]).reading(
              DateTime(2026, 11, 4), [for (var p = 301; p <= 304; p++) p]),
    ).toJson()),
    'reading_log.v1': '{"v":1,"days":{"2026-10-31":[1,2],"2026-11-02":[1,2,3],"2026-11-03":[4,5,6,7,8,9],'
        '"2026-11-04":[301,302,303,304]}}',
  };

  /// The heart with a week behind it: Fajr and Dhuhr noted today, the
  /// morning adhkar said, two pages read (PLAN.md §46).
  final heartPrefs = {
    PrefsReadingStore.salahKey: '{"v":1,"days":{"2026-11-01":["fajr","dhuhr","asr","maghrib","isha"],'
        '"2026-11-03":["fajr","dhuhr","asr"],"2026-11-04":["fajr","dhuhr"]}}',
    AdhkarStore.historyKey: '{"v":1,"days":{"2026-11-04":{"m":1.0,"e":0.0,"o":false}}}',
    'reading_log.v1': '{"v":1,"days":{"2026-11-02":[1,2],"2026-11-04":[3,4]}}',
  };

  /// The Reading screen's own (vertical) list: the year grid scrolls too.
  final readingList = find.descendant(of: find.byType(ProgressScreen), matching: find.byType(Scrollable)).first;

  /// More's list scrolled to [row] (below the TodayCard at large text).
  Future<void> scrollMoreTo(WidgetTester tester, String row) async {
    final list = find.descendant(of: find.byType(MoreScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text(row), 200, scrollable: list);
    await tester.ensureVisible(find.text(row));
    await settle(tester);
  }

  Future<void> meetsGuidelines(WidgetTester tester) async {
    final handle = tester.ensureSemantics();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  }

  for (final theme in ['light', 'dark']) {
    group('$theme theme', () {
      testWidgets('reader, scroll', (tester) async {
        await launch(tester, {'theme_mode': theme, 'daily_goal_pages': 20});
        await meetsGuidelines(tester);
      });

      testWidgets('reader, pages', (tester) async {
        await launch(tester, {'theme_mode': theme, 'reading_layout': 'pages'});
        await meetsGuidelines(tester);
      });

      testWidgets('Go to and search', (tester) async {
        await launch(tester, {'theme_mode': theme});
        await tapNav(tester, 'Surahs');
        await meetsGuidelines(tester);
        await tapNav(tester, 'Bookmarks');
        await meetsGuidelines(tester);
        await tapNav(tester, 'More');
        await meetsGuidelines(tester);
        await tapNav(tester, 'Read');
        await tester.tap(find.byTooltip('Search the Quran'));
        await settle(tester);
        await tester.enterText(find.byType(TextField), 'الحي القيوم');
        await settle(tester);
        await meetsGuidelines(tester);
      });

      testWidgets('khatm planner, before and during a plan', (tester) async {
        await launch(tester, {'theme_mode': theme});
        await tapNav(tester, 'More');
        await tester.ensureVisible(find.text('Khatm planner')); // under the TodayCard
        await settle(tester);
        await tester.tap(find.text('Khatm planner'));
        await settle(tester);
        await meetsGuidelines(tester);
        await tester.ensureVisible(find.text('Start khatm'));
        await settle(tester);
        await tester.tap(find.text('Start khatm'));
        await settle(tester);
        expect(find.text('0 of 604 pages read'), findsOneWidget);
        await meetsGuidelines(tester);
        await tester.ensureVisible(find.bySemanticsLabel('Juz 30, 0 of 23 pages read'));
        await settle(tester);
        await tester.tap(find.bySemanticsLabel('Juz 30, 0 of 23 pages read'));
        await settle(tester);
        expect(find.text('Mark all read'), findsOneWidget);
        await meetsGuidelines(tester); // the juz's pages
        await tester.tapAt(const Offset(20, 20)); // close the sheet
        await settle(tester);
        await tester.pageBack();
        await settle(tester);
        await tapNav(tester, 'Bookmarks');
        await meetsGuidelines(tester);
      });

      testWidgets('notes: the sheet and the Notes view', (tester) async {
        await launch(tester, {'theme_mode': theme});
        tester.widget<AyahBlock>(find.byWidgetPredicate((w) => w is AyahBlock && w.verse.id == 2)).onTap!();
        await settle(tester);
        await tester.tap(find.text('Add a note'));
        await settle(tester);
        await tester.enterText(find.byType(TextField), 'A note on the second ayah');
        await settle(tester);
        await meetsGuidelines(tester);
        await tester.tap(find.text('Save'));
        await settle(tester);
        await tapNav(tester, 'Bookmarks');
        await tester.tap(find.text('Notes'));
        await settle(tester);
        expect(find.text('A note on the second ayah'), findsOneWidget);
        await meetsGuidelines(tester);
      });

      testWidgets('translation and tafsir', (tester) async {
        await launch(tester, {'theme_mode': theme});
        tester.widget<AyahBlock>(find.byWidgetPredicate((w) => w is AyahBlock && w.verse.id == 2)).onTap!();
        await settle(tester);
        await meetsGuidelines(tester); // the ayah sheet, the translation's start and Tafsir live
        await tester.tap(find.byKey(const ValueKey('ayah-translation-preview')));
        await settle(tester);
        expect(find.textContaining('QuranEnc.com'), findsNWidgets(2), reason: 'the translation, then the tafsir');
        await meetsGuidelines(tester);
        await tester.tap(find.byTooltip('Choose the text'));
        await settle(tester);
        await meetsGuidelines(tester); // which text
        await tester.tap(find.text('Tafsir'));
        await settle(tester);
        await meetsGuidelines(tester); // which tafsir
      });

      testWidgets('the reading chart and the daily reminder', (tester) async {
        await launch(tester, {
          'theme_mode': theme,
          'daily_goal_pages': 5,
          'reminder_on': true,
          'reading_log.v1': '{"v":1,"days":{"2026-11-02":[1,2,3],"2026-11-03":[4,5,6,7,8,9]}}',
        });
        await tapNav(tester, 'More');
        await meetsGuidelines(tester); // the TodayCard (PLAN.md §45)
        await tester.tap(find.text('Your reading'));
        await settle(tester);
        await meetsGuidelines(tester);
        await tester.scrollUntilVisible(find.text('Reminder time'), 200, scrollable: readingList);
        await settle(tester);
        await meetsGuidelines(tester);
      });

      testWidgets('the TodayCard with a khatm, and the khatm planner row (PLAN.md §45)', (tester) async {
        await launch(tester, {'theme_mode': theme, ...khatmUnderWay});
        await tapNav(tester, 'More');
        expect(find.byType(TodayCard), findsOneWidget);
        await meetsGuidelines(tester);
        await tester.ensureVisible(find.text('Khatm planner'));
        await settle(tester);
        await meetsGuidelines(tester);
      });

      testWidgets('the heart: its card, its screen with prayers noted, the excused sheet (PLAN.md §46)',
          (tester) async {
        await launch(tester, {'theme_mode': theme, ...prayerPrefs, ...heartPrefs});
        await tapNav(tester, 'More');
        expect(find.byType(HeartCard), findsOneWidget);
        await meetsGuidelines(tester);
        await tester.tap(find.byType(HeartCard));
        await settle(tester);
        await meetsGuidelines(tester);
        final list = find.descendant(of: find.byType(HeartScreen), matching: find.byType(Scrollable)).first;
        await tester.scrollUntilVisible(find.text('Excused from prayer'), 200, scrollable: list);
        await settle(tester);
        await meetsGuidelines(tester);
        await tester.tap(find.text('Excused from prayer'));
        await settle(tester);
        await meetsGuidelines(tester);
      });

      testWidgets('the reminder, offered after the first counted reading', (tester) async {
        await launch(tester, {
          'theme_mode': theme,
          'reading_pending.v1': '{"v":1,"days":{"2026-11-03":[40,41]}}',
        });
        await tester.tap(find.text('Count 2 pages'));
        await settle(tester);
        expect(find.text('A daily reminder?'), findsOneWidget);
        await meetsGuidelines(tester);
      });

      testWidgets('Taraweeh reached the last juz: did the imam complete the Quran?', (tester) async {
        await launch(tester, {'theme_mode': theme, ...lastNightToAnNas});
        expect(find.text('Did the imam complete the Quran?'), findsOneWidget);
        await meetsGuidelines(tester);
      });

      testWidgets('a khatm completed: the celebration', (tester) async {
        await launch(tester, {'theme_mode': theme, ...lastPagesOfKhatm});
        await tester.tap(find.text('Count 2 pages'));
        await settle(tester);
        expect(find.text('Khatm complete'), findsOneWidget);
        await meetsGuidelines(tester);
      });

      testWidgets('reviewing the last session', (tester) async {
        await launch(tester, {
          'theme_mode': theme,
          'reading_pending.v1': '{"v":1,"days":{"2026-11-03":[40,41],"2026-11-04":[42,43,44]}}',
        });
        expect(find.text('Count this reading?'), findsOneWidget);
        await meetsGuidelines(tester);
      });

      testWidgets('settings', (tester) async {
        await launch(tester, {'theme_mode': theme});
        await openSettings(tester);
        await meetsGuidelines(tester);
      });

      testWidgets('notifications: the levels, the pause and its sheet, paused (PLAN.md §44)', (tester) async {
        await launch(tester, {'theme_mode': theme, 'reminder_on': true});
        await openNotifications(tester);
        await meetsGuidelines(tester);
        await tester.tap(find.text('Pause all reminders'));
        await settle(tester);
        await meetsGuidelines(tester); // the sheet
        await tester.tap(find.text('For 3 days'));
        await settle(tester);
        await meetsGuidelines(tester); // paused, with Resume
      });

      testWidgets('the learned reading time: the offer, and What Rafiq has learned (PLAN.md §44, P4)', (tester) async {
        await launch(tester, {
          'theme_mode': theme,
          'reminder_on': true,
          PrefsReadingStore.readingTimesKey: jsonEncode(ReadingTimes([
            for (var d = 20; d >= 1; d--) ReadingStart(at: DateTime(2026, 11, 4 - d, 21, 30)),
          ]).toJson()),
        });
        await settle(tester);
        expect(find.text('Remind you at your usual time?'), findsOneWidget);
        await meetsGuidelines(tester); // the offer
        await tester.ensureVisible(find.text('Use this time'));
        await settle(tester);
        await tester.tap(find.text('Use this time'));
        await settle(tester);
        unawaited(LearnedScreen.open(tester.element(find.byType(NavigationBar))));
        await settle(tester);
        expect(find.text('Usually around 9:30 PM'), findsOneWidget);
        await meetsGuidelines(tester); // the screen
      });

      testWidgets('the daily ayah unopened two weeks: the question (PLAN.md §44, P3)', (tester) async {
        var log = NotifyLog.empty;
        for (var d = 20; d >= 1; d--) {
          log = log.delivered(NotifyTopic.ayah, DateTime(2026, 11, 4 - d, 14));
        }
        await launch(tester, {
          'theme_mode': theme,
          'ayah_reminders_on': true,
          PrefsReadingStore.notifyLogKey: jsonEncode(log.toJson()),
        });
        await settle(tester);
        expect(find.text('Keep the daily ayah?'), findsOneWidget);
        await meetsGuidelines(tester);
      });

      testWidgets('adhkar: the collections, and counting', (tester) async {
        await launch(tester, {
          'theme_mode': theme,
          'adhkar_day.v1': '{"v":1,"day":"2026-11-04","counts":{"prayer/pr01":1,"prayer/pr04":5}}',
        });
        await tapNav(tester, 'More');
        await tester.tap(find.text('Adhkar'));
        await settle(tester);
        await meetsGuidelines(tester);
        await tester.tap(find.text('After prayer'));
        await settle(tester);
        await meetsGuidelines(tester); // a card done, one under way
      });

      testWidgets('dhikr reminders: the setting and how often', (tester) async {
        await launch(tester, {'theme_mode': theme, 'dhikr_reminders_on': true});
        await tapNav(tester, 'More');
        await tester.tap(find.text('Adhkar'));
        await settle(tester);
        await tester.ensureVisible(find.text('How often'));
        await settle(tester);
        await meetsGuidelines(tester);
        await tester.tap(find.text('How often'));
        await settle(tester);
        expect(find.text('Every 4 hours'), findsOneWidget);
        await meetsGuidelines(tester);
      });

      testWidgets('prayer times: before a place, and choosing one', (tester) async {
        await launch(tester, {'theme_mode': theme});
        await tapNav(tester, 'More');
        await tester.tap(find.text('Prayer times'));
        await settle(tester);
        expect(find.text('Prayer times where you are'), findsOneWidget);
        await meetsGuidelines(tester);
        h.location.result = const LocationResult.failed(LocationFailure.deniedForever);
        await tester.tap(find.text('Use my location'));
        await settle(tester);
        expect(find.text('Open settings'), findsOneWidget);
        await meetsGuidelines(tester); // the notice and its action
        await tester.tap(find.text('Choose a city'));
        await settle(tester);
        await meetsGuidelines(tester);
        await tester.enterText(find.byType(TextField), 'tun');
        await settle(tester);
        expect(find.text('Tunis'), findsOneWidget);
        await meetsGuidelines(tester); // the towns found
      });

      testWidgets('prayer times and the adhan: the day, an alert, the method, adjusting', (tester) async {
        await launch(tester, {'theme_mode': theme, ...prayerPrefs});
        h.reminders.exact = false; // the notice about late adhans shows
        await tapNav(tester, 'More');
        await meetsGuidelines(tester); // "Next: ..." on the row
        await tester.tap(find.text('Prayer times'));
        await settle(tester);
        expect(find.text('NEXT PRAYER'), findsOneWidget);
        await meetsGuidelines(tester);
        await tester.tap(find.text('Isha'));
        await settle(tester);
        expect(find.text('Adhan for Isha'), findsOneWidget);
        await meetsGuidelines(tester);
        await tester.tapAt(const Offset(20, 20)); // close the sheet
        await settle(tester);
        await tester.scrollUntilVisible(find.text('The adhan may come late'), 200,
            scrollable: find.byType(Scrollable).first);
        await settle(tester);
        await meetsGuidelines(tester); // the notice, the recording
        await tester.scrollUntilVisible(find.text('Adjust the times'), 200, scrollable: find.byType(Scrollable).first);
        await settle(tester);
        await meetsGuidelines(tester); // the notification bar, the calculation
        await tester.tap(find.text('Method'));
        await settle(tester);
        expect(find.text('Automatic: Tunisia'), findsOneWidget);
        await meetsGuidelines(tester);
        await tester.tapAt(const Offset(20, 20));
        await settle(tester);
        await tester.tap(find.text('Adjust the times'));
        await settle(tester);
        expect(find.text('+2 min'), findsOneWidget);
        await meetsGuidelines(tester);
      });

      testWidgets('My Day: the day, the editor, the summary on Prayer times', (tester) async {
        await launch(tester, {'theme_mode': theme, ...prayerPrefs, ...myDayPrefs});
        h.reminders.exact = false; // the notice about late reminders shows
        await tapNav(tester, 'More');
        await tester.tap(find.text('My Day'));
        await settle(tester);
        expect(find.text('Reminders may come late'), findsOneWidget);
        expect(find.text('THIS WEEK'), findsOneWidget);
        await meetsGuidelines(tester); // the week, a task done, one reminded, another day's
        // Today's row (the week above has the title too).
        final row = find.descendant(of: find.byKey(const ValueKey('task-b')), matching: find.text('Read two pages'));
        await tester.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
        await settle(tester);
        await tester.tap(row);
        await settle(tester);
        await meetsGuidelines(tester); // the editor, at a set time
        await tester.tap(find.byKey(const ValueKey('task-around-prayer')));
        await tester.tap(find.text('Every day'));
        await settle(tester);
        await tester.tap(find.text('On some days'));
        await settle(tester);
        await meetsGuidelines(tester); // around a prayer, the days
        await tester.pageBack();
        await settle(tester);
        await tester.pageBack();
        await settle(tester);
        await tester.tap(find.text('Prayer times'));
        await settle(tester);
        await tester.scrollUntilVisible(find.byKey(const ValueKey('my-day-summary')), 200,
            scrollable: find.byType(Scrollable).first);
        await settle(tester);
        await meetsGuidelines(tester);
      });

      testWidgets('My Day without a place: the waiting task and the notice', (tester) async {
        await launch(tester, {'theme_mode': theme, ...myDayPrefs});
        await tapNav(tester, 'More');
        await tester.tap(find.text('My Day'));
        await settle(tester);
        expect(find.text('Prayer times needed'), findsOneWidget);
        await meetsGuidelines(tester);
      });

      testWidgets('Taraweeh mode, following', (tester) async {
        await launch(tester, {'theme_mode': theme, 'dark_during_taraweeh': theme == 'dark'});
        await tester.tap(find.byIcon(Icons.mic_none));
        await settle(tester);
        h.engine.emit(const EngineReady());
        h.engine.emit(heard(at(93, 3)));
        await settle(tester);
        await meetsGuidelines(tester);
      });

      testWidgets('Taraweeh mode, repeated words: the choices', (tester) async {
        await launch(tester, {'theme_mode': theme, 'dark_during_taraweeh': theme == 'dark'});
        await tester.tap(find.byIcon(Icons.mic_none));
        await settle(tester);
        h.engine.emit(const EngineReady());
        h.engine.emit(heard(tie([(3, 50), (26, 108), (26, 110), (43, 63)])));
        await settle(tester);
        await meetsGuidelines(tester);
        h.engine.emit(heard(at(93, 3)));
        h.engine.emit(heard(tie([(18, 89), (18, 92)], position: pos(93, 3))));
        await settle(tester);
        await meetsGuidelines(tester);
      });
    });
  }

  testWidgets('200% system text: the Taraweeh khatm question, nothing overflows', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester, lastNightToAnNas);
    expect(find.text('Did the imam complete the Quran?'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'question sheet');
    await tester.ensureVisible(find.text('Not yet'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'its last button');
  });

  testWidgets('200% system text: Notifications and the pause sheet, nothing overflows', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester, {'reminder_on': true, 'notify_paused_until': 1796479200000});
    await openNotifications(tester);
    expect(tester.takeException(), isNull, reason: 'Notifications');
    await tester.scrollUntilVisible(find.text('Resume'), 200, scrollable: find.byType(Scrollable).first);
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'the paused row and Resume');
    await tester.tap(find.text('Resume'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Pause all reminders'), -200, scrollable: find.byType(Scrollable).first);
    await settle(tester);
    await tester.tap(find.text('Pause all reminders'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'the pause sheet');
    await tester.ensureVisible(find.text('Keep the adhan'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'its last row');
  });

  testWidgets('200% system text: What Rafiq has learned, nothing overflows', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester, {
      PrefsReadingStore.readingTimesKey: jsonEncode(ReadingTimes([
        for (var d = 20; d >= 1; d--) ReadingStart(at: DateTime(2026, 11, 4 - d, 21, 30)),
      ]).toJson()),
    });
    await openNotifications(tester);
    await tester.scrollUntilVisible(find.text('What Rafiq has learned'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('What Rafiq has learned'));
    await settle(tester);
    await tester.tap(find.text('What Rafiq has learned'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Usually around 9:30 PM'), findsOneWidget);
  });

  testWidgets('200% system text: My Day and its editor, nothing overflows', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester, {...prayerPrefs, ...myDayPrefs});
    await openMoreRow(tester, 'My Day');
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'My Day');
    // Today's row (the week above has the title too).
    final row = find.descendant(of: find.byKey(const ValueKey('task-b')), matching: find.text('Read two pages'));
    await tester.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
    await settle(tester);
    await tester.tap(row);
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'the editor');
    await tester.ensureVisible(find.text('Every day'));
    await settle(tester);
    await tester.tap(find.text('Every day'));
    await settle(tester);
    await tester.tap(find.text('On some days'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Delete task'), 200, scrollable: find.byType(Scrollable).first);
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'the days and the last button');
  });

  testWidgets('200% system text: the khatm celebration scrolls, nothing overflows', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester, lastPagesOfKhatm);
    await tester.ensureVisible(find.text('Count 2 pages'));
    await settle(tester);
    await tester.tap(find.text('Count 2 pages'));
    await settle(tester);
    expect(find.text('Khatm complete'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'celebration sheet');
    await tester.ensureVisible(find.text('Start another khatm'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'its last button');
  });

  testWidgets('200% system text: the review and the juz sheets', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester, {'reading_pending.v1': '{"v":1,"days":{"2026-11-03":[40,41],"2026-11-04":[42,43,44]}}'});
    expect(find.text('Count this reading?'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'review sheet');
    await tester.ensureVisible(find.text('Not now'));
    await settle(tester);
    await tester.tap(find.text('Not now'));
    await settle(tester);
    await tapNav(tester, 'More');
    await tester.ensureVisible(find.text('Khatm planner'));
    await settle(tester);
    await tester.tap(find.text('Khatm planner'));
    await settle(tester);
    await tester.ensureVisible(find.text('Start khatm'));
    await settle(tester);
    await tester.tap(find.text('Start khatm'));
    await settle(tester);
    await tester.ensureVisible(find.bySemanticsLabel('Juz 1, 0 of 21 pages read'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'page map');
    await tester.tap(find.bySemanticsLabel('Juz 1, 0 of 21 pages read'));
    await settle(tester);
    expect(find.text('Mark all read'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'juz sheet');
  });

  testWidgets('200% system text: the adhkar and a long dhikr', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester, {});
    await tapNav(tester, 'More');
    await scrollMoreTo(tester, 'Adhkar'); // under the TodayCard at 200%
    await tester.tap(find.text('Adhkar'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'adhkar screen');
    await tester.ensureVisible(find.text('Before sleep'));
    await settle(tester);
    await tester.tap(find.text('Before sleep'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'the three Quls');
    await tester.scrollUntilVisible(find.byWidgetPredicate((w) => w is DhikrCard && w.dhikr.id == 'sl11'), 400,
        scrollable: find.byType(Scrollable).first);
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'a long dhikr, its meaning and a three-digit counter');
  });

  testWidgets('200% system text: dhikr reminders and how often', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester, {'dhikr_reminders_on': true});
    await tapNav(tester, 'More');
    await scrollMoreTo(tester, 'Adhkar'); // under the TodayCard at 200%
    await tester.tap(find.text('Adhkar'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('How often'), 200, scrollable: find.byType(Scrollable).first);
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'the setting');
    await tester.tap(find.text('How often'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'the sheet');
  });

  testWidgets('200% system text: prayer times, from no place to the adhan and its sheets', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester, {});
    await openMoreRow(tester, 'Prayer times');
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'the intro');
    h.location.result = const LocationResult.failed(LocationFailure.serviceOff);
    await tester.scrollUntilVisible(find.text('Use my location'), 200, scrollable: find.byType(Scrollable).first);
    await settle(tester);
    await tester.tap(find.text('Use my location'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'the intro, location off');
    await tester.scrollUntilVisible(find.text('Open settings'), 200, scrollable: find.byType(Scrollable).first);
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'the notice');
    // Back up: My Day's summary is under the notice, the buttons above it.
    await tester.scrollUntilVisible(find.text('Choose a city'), -200, scrollable: find.byType(Scrollable).first);
    await settle(tester);
    await tester.tap(find.text('Choose a city'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'the place screen');
    await tester.enterText(find.byType(TextField), 'saint');
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'towns with long names');
    await tester.enterText(find.byType(TextField), 'tunis');
    await settle(tester);
    await tester.tap(find.text('Tunis'));
    await settle(tester);
    expect(find.text('NEXT PRAYER'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'the day');
    h.reminders.exact = false;
    h.reminders.grantExact = false;
    await tester.scrollUntilVisible(find.text('Adhan'), 200, scrollable: find.byType(Scrollable).first);
    await settle(tester);
    await tester.tap(find.text('Adhan'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'why alarms are asked for');
    await tester.ensureVisible(find.text('Continue'));
    await settle(tester);
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'the adhan on, with its icons');
    await tester.scrollUntilVisible(find.text('Adjust the times'), 200, scrollable: find.byType(Scrollable).first);
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'the late notice and the calculation');
    await tester.tap(find.text('Adjust the times'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'adjusting');
    await tester.tapAt(const Offset(20, 20));
    await settle(tester);
    await tester.ensureVisible(find.text('Method'));
    await settle(tester);
    await tester.tap(find.text('Method'));
    await settle(tester);
    expect(find.text('Automatic: Tunisia'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'the methods');
  });

  testWidgets('200% system text: the study view and its source sheet', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester, {});
    tester.widget<AyahBlock>(find.byWidgetPredicate((w) => w is AyahBlock && w.verse.id == 2)).onTap!();
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'ayah sheet');
    await tester.ensureVisible(find.text('Tafsir'));
    await settle(tester);
    await tester.tap(find.text('Tafsir'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'study view, scrolled to the tafsir');
    await tester.tap(find.byTooltip('Choose the text'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'which text');
    await tester.tap(find.text('Translation'));
    await settle(tester);
    expect(find.text('Choose a translation'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'source sheet');
  });

  testWidgets('200% system text: the TodayCard and the Reading screen, and the reminder offer', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester, {
      'daily_goal_pages': 20,
      'reminder_on': true,
      'reading_log.v1': '{"v":1,"days":{"2026-11-02":[1,2,3],"2026-11-03":[4,5,6,7,8,9]}}',
      'reading_pending.v1': '{"v":1,"days":{"2026-11-04":[40,41]}}',
    });
    await tester.ensureVisible(find.text('Not now'));
    await settle(tester);
    await tester.tap(find.text('Not now'));
    await settle(tester);
    await tapNav(tester, 'More');
    expect(tester.takeException(), isNull, reason: 'the TodayCard');
    await tester.tap(find.text('Your reading'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'reading screen');
    await tester.scrollUntilVisible(find.text('Reminder time'), 200, scrollable: readingList);
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'reading screen, reminder');
  });

  testWidgets('200% system text: the TodayCard with a khatm, nothing overflows (PLAN.md §45)', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester, khatmUnderWay);
    expect(tester.takeException(), isNull, reason: 'the reader bar, today apart');
    await tapNav(tester, 'More');
    expect(find.byType(TodayCard), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'the TodayCard');
    await scrollMoreTo(tester, 'Khatm planner');
    expect(tester.takeException(), isNull, reason: "the khatm planner row: today's part and the time line");
  });

  testWidgets('200% system text: the heart, its card and its screen, nothing overflows (PLAN.md §46)', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester, {...prayerPrefs, ...heartPrefs});
    await tapNav(tester, 'More');
    expect(find.byType(HeartCard), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'the card');
    await tester.tap(find.byType(HeartCard));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'the screen');
    final list = find.descendant(of: find.byType(HeartScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('Excused from prayer'), 200, scrollable: list);
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'the rows, the strip, the caption');
  });

  testWidgets('200% system text: every main screen lays out without overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await launch(tester, {'daily_goal_pages': 20});
    expect(tester.takeException(), isNull, reason: 'reader');
    for (final tab in ['Surahs', 'Bookmarks', 'More', 'Read']) {
      await tapNav(tester, tab);
      expect(tester.takeException(), isNull, reason: tab);
    }
    tester.widget<AyahBlock>(find.byWidgetPredicate((w) => w is AyahBlock && w.verse.id == 2)).onTap!();
    await settle(tester);
    await tester.ensureVisible(find.text('Add a note'));
    await settle(tester);
    await tester.tap(find.text('Add a note'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'note sheet');
    await tester.enterText(find.byType(TextField), 'A note at 200%');
    await settle(tester);
    await tester.ensureVisible(find.text('Save'));
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    await tapNav(tester, 'Bookmarks');
    await tester.tap(find.text('Notes'));
    await settle(tester);
    expect(find.text('A note at 200%'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'Notes view');
    await tapNav(tester, 'Read');
    await tester.tap(find.byTooltip('Search the Quran'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'search');
    await tester.pageBack();
    await settle(tester);
    await openSettings(tester);
    expect(tester.takeException(), isNull, reason: 'settings');
    await tester.pageBack();
    await settle(tester);
    await tapNav(tester, 'More');
    await tester.ensureVisible(find.text('Khatm planner'));
    await settle(tester);
    await tester.tap(find.text('Khatm planner'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'khatm planner, no plan');
    await tester.ensureVisible(find.text('Start khatm'));
    await settle(tester);
    await tester.tap(find.text('Start khatm'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'khatm planner, a plan');
    expect(find.text('0 of 604 pages read'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);
    await tapNav(tester, 'Read');
    await tester.tap(find.byIcon(Icons.mic_none));
    await settle(tester);
    h.engine.emit(const EngineReady());
    h.engine.emit(heard(at(2, 282)));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'Taraweeh mode');
  });
}
