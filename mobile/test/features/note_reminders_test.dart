import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/core/prayer/prayer_times.dart';
import 'package:rafiq/data/khatm.dart';
import 'package:rafiq/data/prayer_settings.dart';
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/features/khatm/khatm_screen.dart';
import 'package:rafiq/services/reminders.dart';

import '../support/app_nav.dart';
import '../support/fakes.dart';

/// Notes (PLAN.md §42, Phase C): Al-Kahf on Fridays and encouragement,
/// through the real planner and sources. The harness's day: Wednesday
/// 4 November 2026; Friday is the 6th.
void main() {
  final quran = loadQuran();
  late Harness h;

  /// Counted reading: page [page] on each of [days].
  String log(List<String> days, {int page = 5}) => jsonEncode({
        'v': 1,
        'days': {
          for (final d in days) d: [page]
        },
      });

  Future<List<Reminder>> notesWith(Map<String, Object> prefs, {DateTime? now, bool taraweeh = false}) async {
    h = await Harness.create(prefs: prefs);
    if (now != null) h.now = now;
    final c = h.container();
    addTearDown(c.dispose);
    final planner = c.read(notificationPlannerProvider);
    if (taraweeh) await planner.taraweeh(on: true);
    await planner.sync();
    return h.reminders.notes;
  }

  group('Al-Kahf on Fridays', () {
    test('on by default: each Friday at 9:00 for a fortnight, opening Al-Kahf, on its own channel', () async {
      final notes = await notesWith({'note_encouragement': false});
      expect([for (final n in notes) n.at], [DateTime(2026, 11, 6, 9), DateTime(2026, 11, 13, 9)]);
      expect(notes.first.title, 'Friday: Surat Al-Kahf');
      expect(notes.first.payload, kahfPayload);
      expect(h.reminders.notesChannel, 'Al-Kahf, Ramadan and encouragement');
    });

    test('opened already that Friday morning: the note comes all the same (constant, PLAN.md §44)', () async {
      final kahfPage = quran.pageOf(quran.verseId(18, 10)!);
      final notes = await notesWith(
        {
          'note_encouragement': false,
          PrefsReadingStore.logKey: log(['2026-11-06'], page: kahfPage)
        },
        now: DateTime(2026, 11, 6, 7, 30),
      );
      expect([for (final n in notes) n.at], [DateTime(2026, 11, 6, 9), DateTime(2026, 11, 13, 9)]);
    });

    test('Friday after 9:00: from the next Friday', () async {
      final notes = await notesWith({'note_encouragement': false}, now: DateTime(2026, 11, 6, 9, 1));
      expect([for (final n in notes) n.at], [DateTime(2026, 11, 13, 9)]);
    });

    test('outside the level: "Only what I set" still has Al-Kahf, and nothing else', () async {
      final notes = await notesWith({'notify_level': 'mine'});
      expect([for (final n in notes) n.payload], [kahfPayload, kahfPayload]);
    });

    test('turned off: none, at any level', () async {
      expect(await notesWith({'note_kahf': false, 'note_encouragement': false}), isEmpty);
      expect(await notesWith({'note_kahf': false, 'note_encouragement': false, 'notify_level': 'more'}), isEmpty);
      expect(await notesWith({'note_kahf': false, 'notify_level': 'mine'}), isEmpty);
    });
  });

  group('encouragement', () {
    const runOf3 = ['2026-11-01', '2026-11-02', '2026-11-03'];

    test('a run of 3 not read yet today, the daily reminder off: a word at 20:30', () async {
      final notes = await notesWith(
        {'note_kahf': false, PrefsReadingStore.logKey: log(runOf3)},
        now: DateTime(2026, 11, 4, 18),
      );
      final tonight = notes.where((n) => n.at.day == 4).single;
      expect(tonight.at, DateTime(2026, 11, 4, 20, 30));
      expect(tonight.title, '3 days of reading');
      expect(tonight.payload, readingPayload);
      // And, should today stay unread, the way back on the third day.
      expect(notes.last.at, DateTime(2026, 11, 6, 19));
    });

    test('the daily reminder on already says it: nothing more', () async {
      final notes = await notesWith(
        {'note_kahf': false, 'reminder_on': true, PrefsReadingStore.logKey: log(runOf3)},
        now: DateTime(2026, 11, 4, 18),
      );
      expect(notes.where((n) => n.at.day == 4), isEmpty);
    });

    test('read today: nothing at stake', () async {
      final notes = await notesWith(
        {
          'note_kahf': false,
          PrefsReadingStore.logKey: log([...runOf3, '2026-11-04'])
        },
        now: DateTime(2026, 11, 4, 18),
      );
      expect(notes.where((n) => n.at.day == 4), isEmpty);
    });

    test('the way back: once, after 3 days without reading, at 19:00, with where to continue', () async {
      final notes = await notesWith(
        {
          'note_kahf': false,
          PrefsReadingStore.logKey: log(['2026-11-03'])
        },
        now: DateTime(2026, 11, 4, 9),
      );
      expect(notes.single.at, DateTime(2026, 11, 6, 19));
      expect(notes.single.title, 'Your reading is waiting');
      expect(notes.single.body, startsWith('One page is enough to come back: '));
    });

    test('a longer break: the way back was offered, not again', () async {
      final notes = await notesWith(
        {
          'note_kahf': false,
          PrefsReadingStore.logKey: log(['2026-10-20'])
        },
        now: DateTime(2026, 11, 4, 9),
      );
      expect(notes, isEmpty);
    });

    test('nothing ever read: nothing to come back to', () async {
      expect(await notesWith({'note_kahf': false}), isEmpty);
    });
  });

  test('Taraweeh mode: no note during the quiet', () async {
    final notes = await notesWith(
      {
        'note_kahf': false,
        PrefsReadingStore.logKey: log(['2026-11-01', '2026-11-02', '2026-11-03'])
      },
      now: DateTime(2026, 11, 4, 19, 45),
      taraweeh: true,
    );
    expect(notes.where((n) => n.at.day == 4), isEmpty, reason: '20:30 is within the 3 hours');
  });

  group('by the Hijri date (calculated: 1 Ramadan 1448 = Monday 8 February 2027)', () {
    const onlyRamadan = {'note_kahf': false, 'note_encouragement': false, 'note_last_ten_nights': false};
    const onlyLastTen = {'note_kahf': false, 'note_encouragement': false, 'note_ramadan': false};
    final tunis = {
      PrayerSettingsStore.key:
          jsonEncode(const PrayerSettings().withPlace(loadCities().located(36.8065, 10.1815)).toJson()),
    };

    test('Ramadan is near: three days before, at 10:00, opening the khatm screen', () async {
      final notes = await notesWith(onlyRamadan, now: DateTime(2027, 2, 1, 8));
      expect(notes.single.at, DateTime(2027, 2, 5, 10));
      // The wordings take turns by the Hijri year (P5): 1448's.
      expect(notes.single.wording, 'ramadan.pace');
      expect(notes.single.title, 'Ramadan is coming');
      expect(notes.single.body, 'Plan a khatm for the month, at your own pace.');
      expect(notes.single.payload, khatmPayload);
    });

    test('a khatm already planned: no question about planning one', () async {
      final plan = KhatmPlan(startedOn: DateTime(2027, 1, 20), endsOn: DateTime(2027, 3, 1), startPage: 1);
      final notes = await notesWith(
        {...onlyRamadan, PrefsReadingStore.khatmKey: jsonEncode(KhatmBook(active: plan).toJson())},
        now: DateTime(2027, 2, 1, 8),
      );
      expect(notes.single.body, 'Expected in 3 days, by the calculated Hijri date.');
    });

    test('the user’s adjustment moves it: +1 a day sooner, −1 a day later', () async {
      expect((await notesWith({...onlyRamadan, 'hijri_adjustment': 1}, now: DateTime(2027, 2, 1, 8))).single.at,
          DateTime(2027, 2, 4, 10));
      expect((await notesWith({...onlyRamadan, 'hijri_adjustment': -1}, now: DateTime(2027, 2, 1, 8))).single.at,
          DateTime(2027, 2, 6, 10));
      expect((await notesWith({...onlyRamadan, 'hijri_adjustment': 7}, now: DateTime(2027, 2, 1, 8))).single.at,
          DateTime(2027, 2, 5, 10),
          reason: 'a stored value out of range is ignored');
    });

    test('in Jumada, Ramadan is not within the fortnight: nothing', () async {
      expect(await notesWith(onlyRamadan), isEmpty);
    });

    test('the last ten nights: the afternoon before the 21st night, at 16:00 without a place', () async {
      final notes = await notesWith(onlyLastTen, now: DateTime(2027, 2, 25, 8));
      expect(notes.single.at, DateTime(2027, 2, 27, 16));
      expect(notes.single.wording, 'lastTen.here');
      expect(notes.single.title, 'Tonight: the last ten nights');
      expect(notes.single.body, 'Rafiq is here whenever you want to read.');
      expect(notes.single.payload, readingPayload);
    });

    test('the last ten nights with a place: half an hour after Asr', () async {
      final notes = await notesWith({...onlyLastTen, ...tunis}, now: DateTime(2027, 2, 25, 8));
      final asr =
          const PrayerSettings().withPlace(loadCities().located(36.8065, 10.1815)).timesOn(DateTime(2027, 2, 27))!;
      expect(notes.single.at, tunisClock(asr.at(Prayer.asr)).add(const Duration(minutes: 30)));
      expect(notes.single.at.day, 27);
    });

    /// Friday 5 February 2027: Al-Kahf at 9:00, Ramadan is near at 10:00, a
    /// run at stake at 20:30.
    Future<List<String?>> friday(String level) async {
      final notes = await notesWith(
        {
          'note_last_ten_nights': false,
          'notify_level': level,
          PrefsReadingStore.logKey: log(['2027-02-02', '2027-02-03', '2027-02-04'])
        },
        now: DateTime(2027, 2, 5, 8),
      );
      return [
        for (final n in notes)
          if (n.at.day == 5 && n.at.month == 2) n.payload
      ];
    }

    test('one a day by default (PLAN.md §44, D1): on a busy Friday, Ramadan is near wins; Al-Kahf outside it',
        () async {
      expect(await friday('balanced'), [kahfPayload, khatmPayload]);
    });

    test('"More": two a day, two hours apart: Ramadan, then the run; Al-Kahf an hour before, all the same', () async {
      expect(await friday('more'), [kahfPayload, khatmPayload, readingPayload]);
    });

    test('"Only what I set": no notes but Al-Kahf', () async {
      expect(await friday('mine'), [kahfPayload]);
    });

    test('each kind its own switch', () async {
      expect(await notesWith({...onlyRamadan, 'note_ramadan': false}, now: DateTime(2027, 2, 1, 8)), isEmpty);
      expect(await notesWith({...onlyLastTen, 'note_last_ten_nights': false}, now: DateTime(2027, 2, 25, 8)), isEmpty);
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

    Future<void> openMoreReminders(WidgetTester tester) async {
      await openNotifications(tester);
      await tester.scrollUntilVisible(find.text('Al-Kahf on Fridays'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
    }

    testWidgets('scheduled when the app opens', (tester) async {
      await launch(tester, {});
      expect(h.reminders.notes.first.at, DateTime(2026, 11, 6, 9));
    });

    testWidgets('the Friday note opens the reader at the start of Al-Kahf', (tester) async {
      await launch(tester, {});
      h.reminders.tap(kahfPayload);
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(tester.element(find.byType(RafiqApp)));
      expect(container.read(readingPositionProvider), quran.verseId(18, 1));
    });

    testWidgets('the Ramadan note opens the khatm screen', (tester) async {
      await launch(tester, {});
      h.reminders.tap(khatmPayload);
      await tester.pumpAndSettle();
      expect(find.byType(KhatmScreen), findsOneWidget);
      h.reminders.tap(khatmPayload);
      await tester.pumpAndSettle();
      expect(find.byType(KhatmScreen), findsOneWidget, reason: 'a second tap finds it open');
    });

    testWidgets('Settings: the Hijri date, chosen as announced, plans the notes again', (tester) async {
      await launch(tester, {});
      h.now = DateTime(2027, 2, 1, 8);
      await openMoreReminders(tester);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('hijri-date')), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      // 1 February 2027 = 23 Sha'ban 1448, calculated (Sha'ban has 29 days).
      expect(find.text('23 Sha’ban 1448 AH · as calculated'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('hijri-date')));
      await tester.pumpAndSettle();
      expect(find.text('Hijri date'), findsWidgets);
      for (final label in [
        '21 Sha’ban 1448 AH',
        '22 Sha’ban 1448 AH',
        '23 Sha’ban 1448 AH · as calculated',
        '24 Sha’ban 1448 AH',
        '25 Sha’ban 1448 AH',
      ]) {
        expect(find.text(label), findsWidgets, reason: label);
      }
      await tester.tap(find.byKey(const ValueKey('hijri-adjustment-1')));
      await tester.pumpAndSettle();
      expect(h.prefs.getInt('hijri_adjustment'), 1);
      expect(find.text('24 Sha’ban 1448 AH'), findsOneWidget);
      expect(h.reminders.notes.where((n) => n.payload == khatmPayload).single.at, DateTime(2027, 2, 4, 10));
    });

    testWidgets('Settings: each kind its own switch; off cancels, on asks to notify first', (tester) async {
      await launch(tester, {});
      await openMoreReminders(tester);
      expect(find.text('MORE REMINDERS'), findsOneWidget);
      expect(
          find.text(
              'Al-Kahf comes every Friday; the others within the amount chosen above, never at night or near a prayer.'),
          findsOneWidget);
      await tester.tap(find.text('Al-Kahf on Fridays'));
      await tester.pumpAndSettle();
      expect(h.reminders.notes, isEmpty, reason: 'encouragement has nothing to say yet, Al-Kahf is off');
      expect(h.prefs.getBool('note_kahf'), isFalse);

      h.reminders.allow = false;
      await tester.tap(find.text('Al-Kahf on Fridays'));
      await tester.pumpAndSettle();
      expect(h.prefs.getBool('note_kahf'), isFalse, reason: 'notifications refused: it stays off');
      expect(find.text(lookupMessage), findsOneWidget);

      h.reminders.allow = true;
      await tester.tap(find.text('Al-Kahf on Fridays'));
      await tester.pumpAndSettle();
      expect(h.prefs.getBool('note_kahf'), isTrue);
      expect(h.reminders.notes.first.payload, kahfPayload);
    });
  });
}

/// What the app says when notifications are refused (the reminders' own
/// message).
const lookupMessage = 'Notifications are off for Rafiq. You can turn them on in the phone’s settings.';
