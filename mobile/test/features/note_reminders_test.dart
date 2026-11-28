import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/data/reading_store.dart';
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
        'days': {for (final d in days) d: [page]},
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
      expect(h.reminders.notesChannel, 'Al-Kahf and encouragement');
    });

    test('opened already that Friday morning: no note that day, the next Friday still', () async {
      final kahfPage = quran.pageOf(quran.verseId(18, 10)!);
      final notes = await notesWith(
        {'note_encouragement': false, PrefsReadingStore.logKey: log(['2026-11-06'], page: kahfPage)},
        now: DateTime(2026, 11, 6, 7, 30),
      );
      expect([for (final n in notes) n.at], [DateTime(2026, 11, 13, 9)]);
    });

    test('another page read that Friday does not count as Al-Kahf', () async {
      final notes = await notesWith(
        {'note_encouragement': false, PrefsReadingStore.logKey: log(['2026-11-06'], page: 1)},
        now: DateTime(2026, 11, 6, 7, 30),
      );
      expect(notes.first.at, DateTime(2026, 11, 6, 9));
    });

    test('turned off: none', () async {
      expect(await notesWith({'note_kahf': false, 'note_encouragement': false}), isEmpty);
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
      expect(tonight.title, '3 days in a row');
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
        {'note_kahf': false, PrefsReadingStore.logKey: log([...runOf3, '2026-11-04'])},
        now: DateTime(2026, 11, 4, 18),
      );
      expect(notes.where((n) => n.at.day == 4), isEmpty);
    });

    test('the way back: once, after 3 days without reading, at 19:00, with where to continue', () async {
      final notes = await notesWith(
        {'note_kahf': false, PrefsReadingStore.logKey: log(['2026-11-03'])},
        now: DateTime(2026, 11, 4, 9),
      );
      expect(notes.single.at, DateTime(2026, 11, 6, 19));
      expect(notes.single.title, 'Your reading is waiting');
      expect(notes.single.body, startsWith('One page is enough to come back: '));
    });

    test('a longer break: the way back was offered, not again', () async {
      final notes = await notesWith(
        {'note_kahf': false, PrefsReadingStore.logKey: log(['2026-10-20'])},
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
      {'note_kahf': false, PrefsReadingStore.logKey: log(['2026-11-01', '2026-11-02', '2026-11-03'])},
      now: DateTime(2026, 11, 4, 19, 45),
      taraweeh: true,
    );
    expect(notes.where((n) => n.at.day == 4), isEmpty, reason: '20:30 is within the 3 hours');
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
      await openSettings(tester);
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

    testWidgets('Settings: each kind its own switch; off cancels, on asks to notify first', (tester) async {
      await launch(tester, {});
      await openMoreReminders(tester);
      expect(find.text('MORE REMINDERS'), findsOneWidget);
      expect(find.text('Two a day at most, never at night or at prayer time.'), findsOneWidget);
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
