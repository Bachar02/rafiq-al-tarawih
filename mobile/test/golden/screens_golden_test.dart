/// Golden screenshots of the Rubric screens, rendered with the app's real
/// fonts (test/golden/README.md). The widget tests use the Ahem test font, so
/// they cannot see a missing glyph or text that overflows only in the real
/// typefaces; these can.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/app/components/place_tile.dart';
import 'package:rafiq/app/components/quran_text.dart';
import 'package:rafiq/core/prayer/prayer_times.dart';
import 'package:rafiq/core/recognition/models.dart';
import 'package:rafiq/data/day_tasks.dart';
import 'package:rafiq/data/khatm.dart';
import 'package:rafiq/data/my_duas.dart';
import 'package:rafiq/data/note.dart';
import 'package:rafiq/data/prayer_settings.dart';
import 'package:rafiq/data/adhkar.dart' show AdhkarStore;
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/data/taraweeh_ledger.dart';
import 'package:rafiq/features/heart/heart_card.dart';
import 'package:rafiq/features/progress/today_card.dart';

import 'package:rafiq/services/location.dart';

import '../support/app_nav.dart';
import '../support/fakes.dart';
import '../support/golden.dart';

/// A common Android phone (logical pixels), and the smallest screen supported.
const phone = Size(360, 780);
const smallPhone = Size(320, 568);

/// Device pixel ratio of every render: enough to show glyph detail, small files.
const ratio = 2.0;

void main() {
  late Harness h;

  /// Let transitions and scrolling finish (fixed steps: spinners never settle).
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// The app opens on the reader; [taraweeh] then enters Taraweeh mode.
  Future<void> launch(
    WidgetTester tester, {
    Map<String, Object> prefs = const {},
    Size size = phone,
    bool taraweeh = true,
    DateTime? now,
  }) async {
    // The one-time introduction has been seen: entering starts following.
    h = await Harness.create(prefs: {'taraweeh_intro_seen': true, ...prefs});
    if (now != null) h.now = now;
    tester.view.physicalSize = size * ratio;
    tester.view.devicePixelRatio = ratio;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const RafiqApp()));
    await tester.pump();
    if (taraweeh) {
      await tester.tap(find.byIcon(Icons.mic_none)); // in any language
      await settle(tester);
    }
  }

  /// Entering Taraweeh mode started a session: the engine becomes ready.
  Future<void> startListening(WidgetTester tester) async {
    h.engine.emit(const EngineReady());
    await settle(tester);
  }

  Future<void> hear(WidgetTester tester, TrackState state) async {
    h.engine.emit(heard(state));
    await settle(tester);
  }

  /// Image assets (the wordmark) decode on real I/O, outside the test's fake
  /// clock: wait for every one on screen, or a capture may miss it.
  Future<void> loadImages(WidgetTester tester) async {
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        await precacheImage((element.widget as Image).image, element);
      }
    });
    await tester.pump();
  }

  Future<void> expectGolden(WidgetTester tester, String name) async {
    await loadImages(tester);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(RafiqApp), matchesGoldenFile('screens/$name.png'));
  }

  /// Notes, as the reading store writes them.
  Map<String, Object> notesPrefs(List<Note> notes) => {
        PrefsReadingStore.notesKey: jsonEncode({
          'v': 1,
          'items': [for (final n in notes) n.toJson()],
        }),
      };

  /// A saved reading position, as the reading store writes it.
  Map<String, Object> readingAt(int surah, int ayah) => {
        'reading_position.v1': '{"v":1,"verse":${loadQuran().verseId(surah, ayah)},"at":"2026-11-04T18:00:00.000Z"}',
      };

  group('Rubric screens', skip: goldenSkipReason, () {
    testWidgets('Taraweeh introduction, shown once', (tester) async {
      await launch(tester, prefs: {'taraweeh_intro_seen': false});
      await expectGolden(tester, 'taraweeh_intro');
    });

    testWidgets('reader: Al-Baqarah opens with its header, dark', (tester) async {
      await launch(tester, prefs: {...readingAt(2, 1), 'theme_mode': 'dark'}, taraweeh: false);
      await settle(tester);
      await expectGolden(tester, 'reader_dark');
    });

    testWidgets('reader: a juz and page mark, light', (tester) async {
      await launch(tester, prefs: {...readingAt(2, 140), 'theme_mode': 'light'}, taraweeh: false);
      await settle(tester);
      await expectGolden(tester, 'reader_light');
    });

    testWidgets('daily goal on a 320 px phone: the page stays in view', (tester) async {
      await launch(
        tester,
        prefs: {...readingAt(78, 1), 'daily_goal_pages': 20, 'theme_mode': 'light'},
        size: smallPhone,
        taraweeh: false,
      );
      await settle(tester);
      await expectGolden(tester, 'reader_goal_small_phone');
    });

    testWidgets('page view: page 42, light', (tester) async {
      await launch(
        tester,
        prefs: {...readingAt(2, 253), 'reading_layout': 'pages', 'theme_mode': 'light'},
        taraweeh: false,
      );
      await settle(tester);
      await expectGolden(tester, 'reader_pages');
    });

    testWidgets('page view: page 582 opens juz 30, dark', (tester) async {
      await launch(tester,
          prefs: {...readingAt(78, 1), 'reading_layout': 'pages', 'theme_mode': 'dark'}, taraweeh: false);
      await settle(tester);
      await expectGolden(tester, 'reader_pages_dark');
    });

    testWidgets('share an ayah: the image card, dark', (tester) async {
      await launch(tester, prefs: {...readingAt(2, 255), 'theme_mode': 'dark'}, taraweeh: false);
      await settle(tester);
      final quran = loadQuran();
      final ayah = find.byWidgetPredicate((w) => w is AyahBlock && w.verse.id == quran.verseId(2, 255));
      tester.widget<AyahBlock>(ayah.first).onTap!();
      await settle(tester);
      await tester.tap(find.text('Share'));
      await settle(tester);
      await expectGolden(tester, 'share_card');
    });

    testWidgets('Arabic interface: the reader, right to left', (tester) async {
      await launch(tester, prefs: {...readingAt(2, 140), 'language': 'ar', 'theme_mode': 'dark'}, taraweeh: false);
      await settle(tester);
      await expectGolden(tester, 'ar_reader');
    });

    testWidgets('Arabic interface: following 93:3', (tester) async {
      await launch(tester, prefs: {'language': 'ar'});
      await startListening(tester);
      await hear(tester, at(93, 3));
      await expectGolden(tester, 'ar_following');
    });

    testWidgets('French interface: settings', (tester) async {
      await launch(tester, prefs: {'language': 'fr', 'theme_mode': 'light'}, taraweeh: false);
      await openSettings(tester, more: 'Plus', settings: 'Réglages');
      await expectGolden(tester, 'fr_settings');
    });

    testWidgets('search: Arabic words, without tashkeel', (tester) async {
      await launch(tester, prefs: {'theme_mode': 'dark'}, taraweeh: false);
      await tester.tap(find.byTooltip('Search the Quran'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'الحي القيوم');
      await settle(tester);
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(tester);
      await expectGolden(tester, 'search');
    });

    testWidgets('go to: bookmarks and where Taraweeh ended, light', (tester) async {
      const at = '2026-11-04T18:00:00Z';
      final quran = loadQuran();
      await launch(
        tester,
        prefs: {
          ...readingAt(18, 10),
          'theme_mode': 'light',
          'bookmarks.v1': '{"v":1,"items":[{"verse":${quran.verseId(18, 10)},"at":"$at"},'
              '{"verse":${quran.verseId(2, 255)},"at":"$at"}]}',
          'taraweeh_position.v1': '{"v":1,"verse":${quran.verseId(5, 81)},"at":"$at"}',
        },
        taraweeh: false,
      );
      await tapNav(tester, 'Bookmarks');
      await expectGolden(tester, 'bookmarks');
    });

    testWidgets('Surahs tab, dark', (tester) async {
      await launch(tester, prefs: {...readingAt(18, 10), 'theme_mode': 'dark'}, taraweeh: false);
      await openSurahs(tester);
      await expectGolden(tester, 'surahs');
    });

    testWidgets('More: everything that is not the text, light', (tester) async {
      await launch(tester, prefs: {'theme_mode': 'light'}, taraweeh: false);
      await tapNav(tester, 'More');
      await expectGolden(tester, 'more');
    });

    testWidgets('khatm planner: choosing a plan, light', (tester) async {
      await launch(tester, prefs: {...readingAt(18, 1), 'theme_mode': 'light'}, taraweeh: false);
      await tapNav(tester, 'More');
      await tester.ensureVisible(find.text('Khatm planner')); // under the TodayCard
      await settle(tester);
      await tester.tap(find.text('Khatm planner'));
      await settle(tester);
      await expectGolden(tester, 'khatm_new');
    });

    testWidgets('khatm planner: a plan in progress and one finished, dark', (tester) async {
      final plan = KhatmPlan(startedOn: DateTime(2026, 11, 1), endsOn: DateTime(2026, 11, 30), startPage: 1)
          .reading(DateTime(2026, 11, 1), [for (var p = 1; p <= 62; p++) p]).reading(
              DateTime(2026, 11, 4), [for (var p = 63; p <= 72; p++) p]);
      final book = KhatmBook(
        active: plan,
        finished: [KhatmRecord(startedOn: DateTime(2026, 9, 12), completedOn: DateTime(2026, 10, 10))],
      );
      await launch(
        tester,
        prefs: {PrefsReadingStore.khatmKey: jsonEncode(book.toJson()), 'theme_mode': 'dark'},
        taraweeh: false,
      );
      await tapNav(tester, 'More');
      await tester.ensureVisible(find.text('Khatm planner')); // under the TodayCard
      await settle(tester);
      await tester.tap(find.text('Khatm planner'));
      await settle(tester);
      await expectGolden(tester, 'khatm_active');
    });

    testWidgets('khatm complete: the celebration, light', (tester) async {
      final plan = KhatmPlan(startedOn: DateTime(2026, 10, 8), endsOn: DateTime(2026, 11, 6), startPage: 1)
          .reading(DateTime(2026, 10, 8), [for (var p = 1; p <= 600; p++) p]);
      final book = KhatmBook(
        active: plan,
        finished: [KhatmRecord(startedOn: DateTime(2026, 9, 12), completedOn: DateTime(2026, 10, 7))],
      );
      await launch(
        tester,
        prefs: {
          PrefsReadingStore.khatmKey: jsonEncode(book.toJson()),
          'theme_mode': 'light',
          PrefsReadingStore.pendingKey: '{"v":1,"days":{"2026-11-04":[601,602,603,604]}}',
        },
        taraweeh: false,
      );
      await settle(tester);
      await tester.tap(find.text('Count 4 pages'));
      await settle(tester);
      await expectGolden(tester, 'khatm_celebration');
    });

    testWidgets('Taraweeh khatm: did the imam complete the Quran?, dark', (tester) async {
      var ledger = TaraweehLedger.empty;
      for (var id = 6222; id <= 6236; id++) {
        ledger = ledger.observe(id, DateTime(2026, 11, 3, 21, id - 6222));
      }
      await launch(
        tester,
        prefs: {PrefsReadingStore.taraweehLedgerKey: jsonEncode(ledger.toJson()), 'theme_mode': 'dark'},
        taraweeh: false,
      );
      await settle(tester);
      expect(find.text('Did the imam complete the Quran?'), findsOneWidget);
      await expectGolden(tester, 'taraweeh_khatm_question');
    });

    testWidgets('reading review: count this reading?, light', (tester) async {
      await launch(
        tester,
        prefs: {
          ...readingAt(18, 10),
          'theme_mode': 'light',
          PrefsReadingStore.pendingKey: '{"v":1,"days":{"2026-11-03":[290,291],"2026-11-04":[293,294,295,296]}}',
        },
        taraweeh: false,
      );
      await settle(tester);
      await tester.tap(find.text('295'));
      await settle(tester);
      await expectGolden(tester, 'reading_review');
    });

    testWidgets('khatm: a juz to correct, dark', (tester) async {
      final plan = KhatmPlan(startedOn: DateTime(2026, 11, 1), endsOn: DateTime(2026, 11, 30), startPage: 1)
          .reading(DateTime(2026, 11, 1), [for (var p = 1; p <= 48; p++) p]);
      await launch(
        tester,
        prefs: {PrefsReadingStore.khatmKey: jsonEncode(KhatmBook(active: plan).toJson()), 'theme_mode': 'dark'},
        taraweeh: false,
      );
      await tapNav(tester, 'More');
      await tester.ensureVisible(find.text('Khatm planner')); // under the TodayCard
      await settle(tester);
      await tester.tap(find.text('Khatm planner'));
      await settle(tester);
      await tester.ensureVisible(find.bySemanticsLabel(RegExp(r'^Juz 3,')));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel(RegExp(r'^Juz 3,')));
      await settle(tester);
      await expectGolden(tester, 'khatm_juz');
    });

    testWidgets('note sheet: an Arabic note, right to left, light', (tester) async {
      final quran = loadQuran();
      final verse = quran.verseId(2, 255)!;
      final note = Note(
        verseId: verse,
        text: 'آية الكرسي: أعظم آية في كتاب الله، تُقرأ بعد كل صلاة وقبل النوم.',
        createdAt: DateTime(2026, 11, 1),
        updatedAt: DateTime(2026, 11, 3),
      );
      await launch(
        tester,
        prefs: {
          ...readingAt(2, 255),
          'theme_mode': 'light',
          ...notesPrefs([note])
        },
        taraweeh: false,
      );
      await settle(tester);
      tester.widget<AyahBlock>(find.byWidgetPredicate((w) => w is AyahBlock && w.verse.id == verse).first).onTap!();
      await settle(tester);
      await tester.tap(find.text('Edit note'));
      await settle(tester);
      await expectGolden(tester, 'note_sheet');
    });

    testWidgets('Bookmarks, Notes view: Arabic and French notes, dark', (tester) async {
      final quran = loadQuran();
      await launch(
        tester,
        prefs: {
          'theme_mode': 'dark',
          ...notesPrefs([
            Note(
              verseId: quran.verseId(18, 10)!,
              text: 'Le refuge des jeunes gens dans la caverne : relire chaque vendredi, avec la famille.',
              createdAt: DateTime(2026, 11, 4, 8),
              updatedAt: DateTime(2026, 11, 4, 8),
            ),
            Note(
              verseId: quran.verseId(2, 255)!,
              text: 'آية الكرسي: أعظم آية في كتاب الله، تُقرأ بعد كل صلاة وقبل النوم.',
              createdAt: DateTime(2026, 11, 1),
              updatedAt: DateTime(2026, 11, 3),
            ),
            Note(
              verseId: quran.verseId(94, 5)!,
              text: 'With hardship comes ease.',
              createdAt: DateTime(2026, 10, 20),
              updatedAt: DateTime(2026, 10, 28),
            ),
          ]),
        },
        taraweeh: false,
      );
      await tapNav(tester, 'Bookmarks');
      await tester.tap(find.text('Notes'));
      await settle(tester);
      await expectGolden(tester, 'notes');
    });

    testWidgets('reader after a note: "Back to notes", light', (tester) async {
      final quran = loadQuran();
      await launch(
        tester,
        prefs: notesPrefs([
          Note(
            verseId: quran.verseId(2, 255)!,
            text: 'Read after every prayer',
            createdAt: DateTime(2026, 11, 1),
            updatedAt: DateTime(2026, 11, 3),
          ),
        ]),
        taraweeh: false,
      );
      await tapNav(tester, 'Bookmarks');
      await tester.tap(find.text('Notes'));
      await settle(tester);
      await tester.tap(find.text('Read after every prayer'));
      // Past the two-second mark on the ayah.
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      await expectGolden(tester, 'reader_back_to_notes');
    });

    testWidgets('Arabic interface: "Back to search", right to left, dark', (tester) async {
      await launch(tester, prefs: {'language': 'ar', 'theme_mode': 'dark'}, taraweeh: false);
      await tester.tap(find.byTooltip('البحث في القرآن'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), '2:255');
      await settle(tester);
      await tester.tap(find.byType(PlaceTile).first);
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      await expectGolden(tester, 'ar_back_to_search');
    });

    testWidgets('ayah sheet: bookmark, share, copy, translation and tafsir', (tester) async {
      await launch(tester, prefs: {...readingAt(2, 255), 'theme_mode': 'dark'}, taraweeh: false);
      await settle(tester);
      final quran = loadQuran();
      final ayah = find.byWidgetPredicate((w) => w is AyahBlock && w.verse.id == quran.verseId(2, 255));
      tester.widget<AyahBlock>(ayah.first).onTap!();
      await settle(tester);
      await expectGolden(tester, 'ayah_sheet');
    });

    /// Ayat al-Kursi in the study view, from its ayah sheet.
    Future<void> study255(WidgetTester tester, String? action) async {
      await settle(tester);
      final ayah = find.byWidgetPredicate((w) => w is AyahBlock && w.verse.id == loadQuran().verseId(2, 255));
      tester.widget<AyahBlock>(ayah.first).onTap!();
      await settle(tester);
      // The start of the translation opens it; Tafsir opens the tafsir.
      await tester.tap(action == null ? find.byKey(const ValueKey('ayah-translation-preview')) : find.text(action));
      await settle(tester);
    }

    testWidgets('study view: Saheeh International on 2:255, with footnotes, light', (tester) async {
      await launch(tester, prefs: {...readingAt(2, 255), 'theme_mode': 'light'}, taraweeh: false);
      await study255(tester, null);
      await expectGolden(tester, 'study_translation');
    });

    testWidgets('study view, Arabic interface: Al-Muyassar on 2:255, dark', (tester) async {
      await launch(tester, prefs: {...readingAt(2, 255), 'theme_mode': 'dark', 'language': 'ar'}, taraweeh: false);
      await study255(tester, 'تفسير');
      await expectGolden(tester, 'ar_study_tafsir');
    });

    /// Four months of reading before 4 November 2026: most days, a few
    /// missed, some long, and a run of five days up to yesterday; [today]
    /// pages on the day itself.
    Map<String, Object> season({int today = 0}) {
      final days = <String, List<int>>{
        if (today > 0) '2026-11-04': [for (var p = 400; p < 400 + today; p++) p],
      };
      for (var i = 1; i <= 120; i++) {
        final day = DateTime(2026, 11, 4 - i);
        final pages = i <= 5 ? 6 + i : const [0, 3, 8, 12, 0, 20, 5, 2, 15, 0, 4, 9][i % 12];
        if (pages > 0) days[ReadingLog.dayKey(day)] = [for (var p = 1; p <= pages; p++) (i * 7 + p) % 604 + 1];
      }
      return {
        'reading_log.v1': jsonEncode({'v': 1, 'days': days})
      };
    }

    /// More → the TodayCard (PLAN.md §45).
    Future<void> openReading(WidgetTester tester, String more) async {
      await settle(tester);
      await tapNav(tester, more);
      await tester.tap(find.byType(TodayCard));
      await settle(tester);
    }

    testWidgets('reading chart: a season of reading, light', (tester) async {
      await launch(
        tester,
        prefs: {...season(), 'theme_mode': 'light', 'daily_goal_pages': 10, 'reminder_on': true},
        taraweeh: false,
      );
      await openReading(tester, 'More');
      await expectGolden(tester, 'reading_chart');
    });

    testWidgets('reading chart, Arabic interface: right to left, dark', (tester) async {
      await launch(tester, prefs: {...season(), 'theme_mode': 'dark', 'language': 'ar'}, taraweeh: false);
      await openReading(tester, 'المزيد');
      await expectGolden(tester, 'ar_reading_chart');
    });

    testWidgets('progress, the Prayers chart: prayers noted and an excused week, dark', (tester) async {
      // Three weeks of prayers before 4 November 2026: most days all five,
      // some fewer, an excused week in between (PLAN.md §53.8).
      final days = <String, List<String>>{};
      const names = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
      for (var i = 1; i <= 21; i++) {
        final d = DateTime(2026, 11, 4 - i);
        final noted = i % 5 == 0 ? 2 : (i % 3 == 0 ? 4 : 5);
        days['${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}'] =
            names.take(noted).toList();
      }
      for (final k in ['2026-10-22', '2026-10-23', '2026-10-24', '2026-10-25', '2026-10-26']) {
        days.remove(k);
      }
      await launch(
        tester,
        prefs: {
          ...season(),
          'theme_mode': 'dark',
          'salah_log.v1': jsonEncode({
            'v': 1,
            'days': days,
            'excused': [
              {'from': '2026-10-22', 'to': '2026-10-26'}
            ],
            'since': '2026-10-01',
          }),
        },
        taraweeh: false,
      );
      await openReading(tester, 'More');
      await tester.tap(find.descendant(of: find.byType(TabBar), matching: find.text('Prayers')));
      await settle(tester);
      await expectGolden(tester, 'progress_prayers');
    });

    testWidgets('More: the TodayCard at the top, 4 of 10 pages today, light', (tester) async {
      await launch(
        tester,
        prefs: {...season(today: 4), 'theme_mode': 'light', 'daily_goal_pages': 10},
        taraweeh: false,
      );
      await settle(tester);
      await tapNav(tester, 'More');
      await settle(tester);
      await expectGolden(tester, 'more_today');
    });

    testWidgets('More, Arabic interface: the TodayCard with a khatm, right to left, dark', (tester) async {
      final plan = KhatmPlan(startedOn: DateTime(2026, 11, 1), endsOn: DateTime(2026, 11, 30), startPage: 1)
          .reading(DateTime(2026, 11, 1), [for (var p = 1; p <= 62; p++) p]).reading(
              DateTime(2026, 11, 4), [for (var p = 63; p <= 72; p++) p]);
      await launch(
        tester,
        prefs: {
          ...season(today: 10),
          PrefsReadingStore.khatmKey: jsonEncode(KhatmBook(active: plan).toJson()),
          'theme_mode': 'dark',
          'language': 'ar',
        },
        taraweeh: false,
      );
      await settle(tester);
      await tapNav(tester, 'المزيد');
      await settle(tester);
      await expectGolden(tester, 'ar_more_today');
    });

    /// Today's adhkar counts, as the store writes them.
    Map<String, Object> adhkarCounts(Map<String, int> counts) => {
          'adhkar_day.v1': jsonEncode({'v': 1, 'day': '2026-11-04', 'counts': counts}),
        };

    /// The bar's Adhkar tab (PLAN.md §53.7), then [collection].
    Future<void> openAdhkar(WidgetTester tester, String adhkar, [String? collection]) async {
      await settle(tester);
      await tapNav(tester, adhkar);
      await settle(tester);
      if (collection != null) {
        await tester.tap(find.text(collection));
        await settle(tester);
      }
    }

    testWidgets('adhkar: the five collections, the evening now, light', (tester) async {
      await launch(
        tester,
        prefs: {
          'theme_mode': 'light',
          ...adhkarCounts({'morning/me01': 1, 'morning/me02': 3, 'morning/me03': 1, 'prayer/pr01': 1}),
        },
        taraweeh: false,
      );
      await openAdhkar(tester, 'Adhkar');
      await expectGolden(tester, 'adhkar');
    });

    testWidgets('adhkar: the morning opens on Ayat al-Kursi, light', (tester) async {
      await launch(tester, prefs: {'theme_mode': 'light'}, taraweeh: false);
      await openAdhkar(tester, 'Adhkar', 'Morning adhkar');
      await expectGolden(tester, 'adhkar_morning');
    });

    testWidgets('adhkar after prayer: one done, the tasbih under way, dark', (tester) async {
      await launch(
        tester,
        prefs: {
          'theme_mode': 'dark',
          ...adhkarCounts({'prayer/pr01': 1, 'prayer/pr02': 1, 'prayer/pr04': 12})
        },
        taraweeh: false,
      );
      await openAdhkar(tester, 'Adhkar', 'After prayer');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
      await settle(tester);
      await expectGolden(tester, 'adhkar_prayer');
    });

    testWidgets('adhkar, Arabic interface: the evening, right to left, dark', (tester) async {
      await launch(
        tester,
        prefs: {
          'theme_mode': 'dark',
          'language': 'ar',
          ...adhkarCounts({'evening/me01': 1, 'evening/me02': 1})
        },
        taraweeh: false,
      );
      await openAdhkar(tester, 'الأذكار', 'أذكار المساء');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -1500));
      await settle(tester);
      await expectGolden(tester, 'ar_adhkar_evening');
    });

    /// Prayer times for Tunis, as the phone's location finds it.
    final tunis = const PrayerSettings().withPlace(loadCities().located(36.8065, 10.1815));

    /// The adhan on, each prayer its own way: Fajr on vibration, Asr silent,
    /// Isha off, the others sounding; Fajr two minutes later for the mosque.
    final tunisWithAdhan = tunis
        .withAdhan(on: true)
        .withAlert(Prayer.fajr, AdhanAlert.vibrate)
        .withAlert(Prayer.asr, AdhanAlert.silent)
        .withAlert(Prayer.isha, AdhanAlert.off)
        .withOffset(Prayer.fajr, 2);

    Map<String, Object> prayerPrefs(PrayerSettings settings) =>
        {PrayerSettingsStore.key: jsonEncode(settings.toJson())};

    /// The heart's records (PLAN.md §46): [prayers] of five noted on each of
    /// the last [days] days and today, with both adhkar on those days.
    Map<String, Object> heartRecords({int days = 10, int prayers = 5, int today = 3}) {
      const names = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
      final salah = <String, List<String>>{}, dhikr = <String, Object>{};
      for (var i = 0; i <= days; i++) {
        final key = ReadingLog.dayKey(DateTime(2026, 11, 4 - i));
        salah[key] = names.take(i == 0 ? today : prayers).toList();
        if (i > 0) dhikr[key] = {'m': 1.0, 'e': 1.0, 'o': true};
      }
      return {
        PrefsReadingStore.salahKey: jsonEncode({'v': 1, 'days': salah}),
        AdhkarStore.historyKey: jsonEncode({'v': 1, 'days': dhikr}),
      };
    }

    testWidgets('the heart: a bright week, three prayers noted today, light', (tester) async {
      await launch(
        tester,
        prefs: {...season(today: 4), ...heartRecords(), ...prayerPrefs(tunisWithAdhan), 'theme_mode': 'light'},
        taraweeh: false,
      );
      await settle(tester);
      await tapNav(tester, 'More');
      await settle(tester);
      await expectGolden(tester, 'more_heart');
      await tester.tap(find.byType(HeartCard));
      await settle(tester);
      await expectGolden(tester, 'heart');
    });

    testWidgets('the heart: a quieter week, dark', (tester) async {
      await launch(
        tester,
        prefs: {...heartRecords(days: 6, prayers: 2, today: 1), ...prayerPrefs(tunisWithAdhan), 'theme_mode': 'dark'},
        taraweeh: false,
      );
      await settle(tester);
      await tapNav(tester, 'More');
      await tester.tap(find.byType(HeartCard));
      await settle(tester);
      await expectGolden(tester, 'heart_dark');
    });

    testWidgets('the heart, Arabic interface: right to left, dark', (tester) async {
      await launch(
        tester,
        prefs: {
          ...season(today: 2),
          ...heartRecords(days: 8, prayers: 4),
          ...prayerPrefs(tunisWithAdhan),
          'theme_mode': 'dark',
          'language': 'ar',
        },
        taraweeh: false,
      );
      await settle(tester);
      await tapNav(tester, 'المزيد');
      await tester.tap(find.byType(HeartCard));
      await settle(tester);
      await expectGolden(tester, 'ar_heart');
    });

    /// A varied month for the calendar (PLAN.md §47.2): the heart began 24
    /// days ago; full days, quiet days, a few days away, some reading.
    Map<String, Object> heartMonth() {
      const names = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
      const pattern = [3, 5, 5, 4, 0, 2, 5, 5, 1, 0, 0, 0, 3, 5, 5, 5, 4, 2, 5, 5, 3, 0, 5, 4, 5];
      final salah = <String, List<String>>{}, dhikr = <String, Object>{};
      var log = const ReadingLog();
      for (var i = 0; i < pattern.length; i++) {
        final key = ReadingLog.dayKey(DateTime(2026, 11, 4 - i));
        if (pattern[i] > 0) salah[key] = names.take(pattern[i]).toList();
        if (pattern[i] >= 4) dhikr[key] = {'m': 1.0, 'e': i.isEven ? 1.0 : 0.0, 'o': false};
        if (i % 3 == 0) log = log.adding(DateTime(2026, 11, 4 - i), [100 + 2 * i, 101 + 2 * i]);
      }
      return {
        PrefsReadingStore.salahKey: jsonEncode({'v': 1, 'days': salah}),
        AdhkarStore.historyKey: jsonEncode({'v': 1, 'days': dhikr}),
        PrefsReadingStore.logKey: jsonEncode(log.toJson()),
      };
    }

    Future<void> openCalendar(WidgetTester tester, String more) async {
      await settle(tester);
      await tapNav(tester, more);
      await tester.tap(find.byType(HeartCard));
      await settle(tester);
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -900));
      await settle(tester);
    }

    testWidgets('the heart: the last 30 days as a calendar, a day tapped, light', (tester) async {
      await launch(tester,
          prefs: {...heartMonth(), ...prayerPrefs(tunisWithAdhan), 'theme_mode': 'light'}, taraweeh: false);
      await openCalendar(tester, 'More');
      await tester.tap(find.byKey(const ValueKey('light-day-10-31')));
      await settle(tester);
      await expectGolden(tester, 'heart_calendar');
    });

    testWidgets('the heart: the calendar, Arabic interface, right to left, dark', (tester) async {
      await launch(
        tester,
        prefs: {...heartMonth(), ...prayerPrefs(tunisWithAdhan), 'theme_mode': 'dark', 'language': 'ar'},
        taraweeh: false,
      );
      await openCalendar(tester, 'المزيد');
      await expectGolden(tester, 'ar_heart_calendar');
    });

    testWidgets('the heart: the one-time introduction, light', (tester) async {
      await launch(tester, prefs: {'theme_mode': 'light', 'heart_intro_seen': false}, taraweeh: false);
      await settle(tester);
      await tapNav(tester, 'More');
      await settle(tester);
      await expectGolden(tester, 'heart_intro');
    });

    /// Tuesday 10 November 2026, half past nine: Dhuhr is next.
    final morning = DateTime(2026, 11, 10, 9, 30);

    Future<void> openPrayer(WidgetTester tester, String more, String prayerTimes) async {
      await tapNav(tester, more);
      await tester.tap(find.text(prayerTimes));
      await settle(tester);
    }

    testWidgets('duas: my own duas above the purposes (PLAN.md §53.4), light', (tester) async {
      await launch(
        tester,
        prefs: {
          'theme_mode': 'light',
          MyDuasStore.key: jsonEncode({
            'v': 1,
            'duas': [
              {'id': 'a', 'title': 'For my parents', 'text': 'O Allah, have mercy on them.'},
              {'id': 'b', 'title': '', 'text': 'For my exams, and for patience'},
            ],
          }),
        },
        taraweeh: false,
      );
      await openPrayer(tester, 'More', 'Duas');
      await expectGolden(tester, 'duas_mine');
    });

    testWidgets('prayer times: no place yet, location refused, light', (tester) async {
      await launch(tester, prefs: {'theme_mode': 'light'}, taraweeh: false, now: morning);
      h.location.result = const LocationResult.failed(LocationFailure.deniedForever);
      await openPrayer(tester, 'More', 'Prayer times');
      await tester.tap(find.text('Use my location'));
      await settle(tester);
      await expectGolden(tester, 'prayer_intro');
    });

    testWidgets('prayer times: Tunis in the morning, each prayer called its own way, light', (tester) async {
      await launch(
        tester,
        prefs: {'theme_mode': 'light', ...prayerPrefs(tunisWithAdhan)},
        taraweeh: false,
        now: morning,
      );
      await openPrayer(tester, 'More', 'Prayer times');
      await expectGolden(tester, 'prayer_times');
    });

    testWidgets('prayer times: the adhan may come late, and the calculation, dark', (tester) async {
      await launch(
        tester,
        prefs: {'theme_mode': 'dark', ...prayerPrefs(tunisWithAdhan)},
        taraweeh: false,
        now: morning,
      );
      h.reminders.exact = false;
      await openPrayer(tester, 'More', 'Prayer times');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
      await settle(tester);
      await expectGolden(tester, 'prayer_calculation');
    });

    testWidgets('prayer times, Arabic interface: after Isha, right to left, dark', (tester) async {
      await launch(
        tester,
        prefs: {'theme_mode': 'dark', 'language': 'ar', ...prayerPrefs(tunisWithAdhan)},
        taraweeh: false,
        now: DateTime(2026, 11, 10, 21, 15),
      );
      await openPrayer(tester, 'المزيد', 'مواقيت الصلاة');
      await expectGolden(tester, 'ar_prayer_times');
    });

    testWidgets('prayer times: how Maghrib is called, light', (tester) async {
      await launch(
        tester,
        prefs: {'theme_mode': 'light', ...prayerPrefs(tunisWithAdhan)},
        taraweeh: false,
        now: morning,
      );
      await openPrayer(tester, 'More', 'Prayer times');
      await tester.tap(find.text('Maghrib'));
      await settle(tester);
      await expectGolden(tester, 'prayer_alert');
    });

    /// My Day (PLAN.md §42, Phase E): two tasks around prayers (one done),
    /// one on the clock with its reminder, one on Fridays.
    Map<String, Object> myDay() => {
          PrefsReadingStore.dayTasksKey: jsonEncode(DayTasks(
            tasks: [
              const DayTask(id: 'a', title: 'Morning adhkar', timing: PrayerTiming(Prayer.fajr, minutes: 15)),
              const DayTask(id: 'b', title: 'Read two pages', timing: PrayerTiming(Prayer.dhuhr, minutes: 10)),
              const DayTask(id: 'c', title: 'Evening walk', timing: ClockTiming(17, 30), remind: true),
              DayTask(id: 'd', title: 'Surat Al-Kahf', timing: const ClockTiming(9, 0), repeat: OnWeekdays({5})),
            ],
            done: {
              '2026-11-10': {'a'},
            },
          ).toJson()),
        };

    testWidgets('My Day: today by time, one done, another day apart, light', (tester) async {
      await launch(tester,
          prefs: {'theme_mode': 'light', ...prayerPrefs(tunis), ...myDay()}, taraweeh: false, now: morning);
      await openPrayer(tester, 'More', 'My Day');
      await expectGolden(tester, 'my_day');
    });

    testWidgets('My Day: a task around a prayer being edited, dark', (tester) async {
      await launch(tester,
          prefs: {'theme_mode': 'dark', ...prayerPrefs(tunis), ...myDay()}, taraweeh: false, now: morning);
      await openPrayer(tester, 'More', 'My Day');
      // Today's row: the week above has the title too.
      final row = find.descendant(of: find.byKey(ValueKey('task-b')), matching: find.text('Read two pages'));
      await tester.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
      await settle(tester);
      await tester.tap(row);
      await settle(tester);
      await expectGolden(tester, 'my_day_edit');
    });

    testWidgets('My Day, Arabic interface, without a place: the tasks around a prayer wait, light', (tester) async {
      await launch(tester, prefs: {'theme_mode': 'light', 'language': 'ar', ...myDay()}, taraweeh: false, now: morning);
      await openPrayer(tester, 'المزيد', 'يومي');
      await expectGolden(tester, 'ar_my_day_no_place');
    });

    testWidgets('prayer times, French interface: choosing a town, light', (tester) async {
      await launch(
        tester,
        prefs: {'theme_mode': 'light', 'language': 'fr', ...prayerPrefs(tunis)},
        taraweeh: false,
        now: morning,
      );
      await openPrayer(tester, 'Plus', 'Heures de prière');
      await tester.scrollUntilVisible(find.text('Lieu'), 200, scrollable: find.byType(Scrollable).first);
      await settle(tester);
      await tester.tap(find.text('Lieu'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'la m');
      await settle(tester);
      await expectGolden(tester, 'fr_prayer_place');
    });

    testWidgets('reader: 320×568 at the largest Quran text, in juz 30', (tester) async {
      await launch(tester, prefs: {...readingAt(78, 1), 'text_scale': 1.6}, size: smallPhone, taraweeh: false);
      await settle(tester);
      await expectGolden(tester, 'reader_small_phone');
    });

    testWidgets('following 93:3, dark', (tester) async {
      await launch(tester);
      await startListening(tester);
      await hear(tester, at(93, 3));
      await expectGolden(tester, 'following_dark');
    });

    testWidgets('following 93:3, light', (tester) async {
      await launch(tester, prefs: {'theme_mode': 'light', 'dark_during_taraweeh': false});
      await startListening(tester);
      await hear(tester, at(93, 3));
      await expectGolden(tester, 'following_light');
    });

    testWidgets('not sure on 2:255: the last sure ayah is held', (tester) async {
      await launch(tester);
      await startListening(tester);
      await hear(tester, at(2, 255));
      await hear(tester, at(2, 255, status: TrackStatus.uncertain));
      await expectGolden(tester, 'not_sure');
    });

    testWidgets('repeated words in one surah: Al-Kahf named, two ayahs to choose', (tester) async {
      await launch(tester);
      await startListening(tester);
      await hear(tester, tie([(18, 89), (18, 92)]));
      await expectGolden(tester, 'repeated_in_surah');
    });

    testWidgets('repeated words after 93:3: held, Ar-Rahman a possibility, chosen in the text', (tester) async {
      await launch(tester, prefs: {'theme_mode': 'light', 'dark_during_taraweeh': false});
      await startListening(tester);
      await hear(tester, at(93, 3));
      await hear(
          tester,
          tie([
            for (final a in [13, 16, 18, 21, 23]) (55, a)
          ], position: pos(93, 3)));
      await expectGolden(tester, 'repeated_held');
    });

    testWidgets('Arabic interface: repeated words in three surahs', (tester) async {
      await launch(tester, prefs: {'language': 'ar'});
      await startListening(tester);
      await hear(tester, tie([(3, 50), (26, 108), (26, 110), (43, 63)]));
      await expectGolden(tester, 'ar_repeated_across');
    });

    testWidgets('Al-Fatiha excursion: 55:13 stays while 1:3 is recited', (tester) async {
      await launch(tester);
      await startListening(tester);
      await hear(tester, at(55, 13));
      await hear(tester, at(1, 3));
      await expectGolden(tester, 'fatiha_excursion');
    });

    testWidgets('320×568, Quran text 1.3 and system text 1.3, on 2:282', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await launch(tester, prefs: {'text_scale': 1.3}, size: smallPhone);
      await startListening(tester);
      await hear(tester, at(2, 282));
      await expectGolden(tester, 'small_phone_2_282');
    });

    testWidgets('error Notice: the server cannot be reached', (tester) async {
      await launch(tester);
      h.engine.emit(
          const EngineFailure('Cannot reach the recognition server at 10.0.2.2:8765', kind: FailureKind.unreachable));
      await settle(tester);
      await expectGolden(tester, 'error_notice');
    });

    testWidgets('settings', (tester) async {
      await launch(tester);
      await tester.tap(find.byTooltip('Settings'));
      await settle(tester);
      await expectGolden(tester, 'settings');
    });

    /// Settings scrolled until [target] stands at [alignment] of the view
    /// (0: the top, 1: the bottom).
    Future<void> scrollSettingsTo(WidgetTester tester, Finder target, {double alignment = 0.5}) async {
      await tester.scrollUntilVisible(target, 300, scrollable: find.byType(Scrollable).first);
      unawaited(Scrollable.ensureVisible(tester.element(target), alignment: alignment));
      await settle(tester);
    }

    testWidgets('notifications: the level, the pause, the reading reminder (PLAN.md §44)', (tester) async {
      await launch(tester, prefs: {'reminder_on': true}, taraweeh: false);
      await openNotifications(tester);
      await expectGolden(tester, 'notifications');
    });

    testWidgets('notifications paused, French', (tester) async {
      await launch(tester,
          prefs: {'language': 'fr', 'notify_paused_until': DateTime(2026, 11, 7, 20).millisecondsSinceEpoch},
          taraweeh: false);
      await openNotifications(tester, more: 'Plus', settings: 'Réglages');
      await expectGolden(tester, 'fr_notifications_paused');
    });

    testWidgets('settings: more reminders and the Hijri date, light', (tester) async {
      await launch(tester, prefs: {'theme_mode': 'light'}, taraweeh: false);
      await openNotifications(tester);
      await scrollSettingsTo(tester, find.text('MORE REMINDERS'), alignment: 0.05);
      await expectGolden(tester, 'settings_reminders');
    });

    testWidgets('Arabic interface: the Hijri date, a day added, right to left, dark', (tester) async {
      await launch(tester, prefs: {'language': 'ar', 'theme_mode': 'dark', 'hijri_adjustment': 1}, taraweeh: false);
      await openNotifications(tester, more: 'المزيد', settings: 'الإعدادات');
      await scrollSettingsTo(tester, find.byKey(const ValueKey('hijri-date')));
      await tester.tap(find.byKey(const ValueKey('hijri-date')));
      await settle(tester);
      expect(find.byType(BottomSheet), findsOneWidget);
      await expectGolden(tester, 'ar_hijri_date');
    });

    testWidgets('hint sheet', (tester) async {
      await launch(tester);
      await tester.tap(find.byTooltip("Tonight's starting point"));
      await settle(tester);
      await expectGolden(tester, 'hint_sheet');
    });
  });
}
