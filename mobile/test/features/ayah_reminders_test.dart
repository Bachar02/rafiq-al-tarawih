import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/core/prayer/prayer_times.dart';
import 'package:rafiq/data/ayah_catalog.dart';
import 'package:rafiq/data/prayer_settings.dart';
import 'package:rafiq/data/study_text.dart' show StudyKind;
import 'package:rafiq/features/notifications/ayah_source.dart';
import 'package:rafiq/features/notifications/notification_planner.dart';
import 'package:rafiq/features/study/study_screen.dart';
import 'package:rafiq/services/reminders.dart';

import '../support/app_nav.dart';
import '../support/fakes.dart';

/// "An ayah for you today" (PLAN.md §42, Phase D): the owner's list, the
/// rule the phone is given, the tap. The harness's day: Wednesday
/// 4 November 2026 (23 Jumada al-Ula 1448).
void main() {
  final quran = loadQuran();
  late Harness h;

  group('the list (assets/nudges/ayahs.json)', () {
    final catalog = loadAyahCatalog();

    test('read and checked: every passage in the Quran, none twice, none overlapping', () {
      expect(catalog.passages, hasLength(34));
      expect({for (final p in catalog.passages) p.id}, hasLength(34));
    });

    test('the owner’s four themes only, about thirty passages, each short', () {
      final general = catalog.passages.where((p) => !p.ramadanOnly).toList();
      expect({for (final p in general) p.theme}, {'mercy', 'nearness', 'hope', 'remembrance'});
      expect(general.length, inInclusiveRange(25, 35));
      for (final p in general) {
        expect(p.to - p.from, lessThan(4), reason: '${p.id}: at most four ayahs');
      }
      expect(catalog.passages.where((p) => p.surah == 18), isEmpty, reason: 'Al-Kahf has its own Friday note');
    });

    test('no sajda ayah: a notification is not the place to prostrate', () {
      final raw = jsonDecode(File('assets/quran/quran.json').readAsStringSync()) as Map<String, dynamic>;
      final sajdas = {
        for (final s in (raw['sajdas'] as List).cast<Map<String, dynamic>>()) '${s['surah']}:${s['ayah']}',
      };
      for (final p in catalog.passages) {
        for (final a in p.ayahs) {
          expect(sajdas, isNot(contains('${p.surah}:$a')), reason: p.id);
        }
      }
    });

    test('themes: the Ramadan passages are the three meant for the month', () {
      expect([
        for (final p in catalog.passages)
          if (p.ramadanOnly) p.id
      ], [
        '2:183',
        '2:185',
        '97:1-5'
      ]);
      expect(catalog.passages.every((p) => p.theme.isNotEmpty), isTrue);
    });

    test('a broken file fails: version, a passage outside its surah, an overlap', () {
      expect(() => AyahCatalog.fromJson('{"v":2,"passages":[]}', quran), throwsFormatException);
      expect(
        () => AyahCatalog.fromJson('{"v":1,"passages":[{"theme":"x","surah":1,"from":7,"to":8}]}', quran),
        throwsFormatException,
      );
      expect(
        () => AyahCatalog.fromJson('{"v":1,"passages":[{"theme":"x","surah":2,"from":5,"to":4}]}', quran),
        throwsFormatException,
      );
      expect(
        () => AyahCatalog.fromJson(
          '{"v":1,"passages":[{"theme":"x","surah":94,"from":5,"to":6},{"theme":"y","surah":94,"from":6,"to":8}]}',
          quran,
        ),
        throwsFormatException,
      );
    });
  });

  group('the rule the phone is given', () {
    final tunis = {
      PrayerSettingsStore.key:
          jsonEncode(const PrayerSettings().withPlace(loadCities().located(36.8065, 10.1815)).toJson()),
    };

    Future<ProviderContainer> planned(Map<String, Object> prefs, {bool taraweeh = false}) async {
      h = await Harness.create(prefs: prefs);
      final c = h.container();
      addTearDown(c.dispose);
      final planner = c.read(notificationPlannerProvider);
      if (taraweeh) await planner.taraweeh(on: true);
      await planner.sync();
      return c;
    }

    test('off by default: nothing is sent to the phone', () async {
      await planned({});
      expect(h.reminders.ayahReplaced, 0);
      expect(h.reminders.ayah.isOff, isTrue);
    });

    test('on: once a day from 9:00 to 21:00, both titles, every passage in Arabic from the app’s text', () async {
      await planned({'ayah_reminders_on': true});
      final plan = h.reminders.ayah;
      expect(h.reminders.ayahReplaced, 1);
      expect(h.reminders.ayahChannel, 'An ayah for you today');
      expect(plan.titles, ['An ayah for you today', 'A moment for reflection']);
      expect((plan.fromHour, plan.toHour), (9, 21));
      expect(plan.items, hasLength(34));
      final sharh = plan.items.firstWhere((i) => i.id == '94:5-8');
      expect(sharh.reference, 'Ash-Sharh 94:5–8');
      expect(sharh.verseId, quran.verseId(94, 5));
      expect(sharh.arabic, startsWith('${quran.verse(quran.verseId(94, 5)!).uthmani} ﴿٥﴾ '));
      expect(sharh.arabic, endsWith('${quran.verse(quran.verseId(94, 8)!).uthmani} ﴿٨﴾'));
      expect(plan.items.firstWhere((i) => i.id == '2:186').ramadanOnly, isFalse);
      expect(plan.items.firstWhere((i) => i.id == '2:183').ramadanOnly, isTrue);
      expect(plan.avoid, isEmpty, reason: 'no place: no prayer times to keep clear');
      expect(plan.quietUntil, isNull);
    });

    test('never "a sign": the titles in three languages', () async {
      for (final (lang, titles) in [
        ('fr', ['Un verset pour vous aujourd’hui', 'Un moment de réflexion']),
        ('ar', ['آية لك اليوم', 'لحظة تدبّر']),
      ]) {
        await planned({'ayah_reminders_on': true, 'language': lang});
        expect(h.reminders.ayah.titles, titles);
      }
      expect(h.reminders.ayah.items.firstWhere((i) => i.id == '2:186').reference, 'البقرة 2:186');
    });

    test('with a place: each prayer window of the next 30 days kept clear (10 min before, 30 after)', () async {
      await planned({'ayah_reminders_on': true, ...tunis});
      final avoid = h.reminders.ayah.avoid;
      expect(avoid, hasLength(30 * 5));
      final fajr = const PrayerSettings()
          .withPlace(loadCities().located(36.8065, 10.1815))
          .timesOn(DateTime(2026, 11, 4))!
          .at(Prayer.fajr);
      expect(
          avoid.first, (start: fajr.subtract(const Duration(minutes: 10)), end: fajr.add(const Duration(minutes: 30))));
    });

    test('Ramadan: the next two, by the Hijri date and its adjustment', () async {
      await planned({'ayah_reminders_on': true});
      expect(h.reminders.ayah.ramadan, [
        (start: DateTime(2027, 2, 8), end: DateTime(2027, 3, 10)),
        (start: DateTime(2028, 1, 28), end: DateTime(2028, 2, 27)),
      ]);
      await planned({'ayah_reminders_on': true, 'hijri_adjustment': -1});
      expect(h.reminders.ayah.ramadan.first, (start: DateTime(2027, 2, 9), end: DateTime(2027, 3, 11)));
    });

    test('during Ramadan, the Ramadan in progress is the first', () {
      expect(ramadanSpans(DateTime(2027, 2, 20), 0).first, (start: DateTime(2027, 2, 8), end: DateTime(2027, 3, 10)));
      expect(ramadanSpans(DateTime(2027, 3, 10), 0).first, (start: DateTime(2028, 1, 28), end: DateTime(2028, 2, 27)));
    });

    test('Taraweeh mode: none until the quiet is over', () async {
      await planned({'ayah_reminders_on': true}, taraweeh: true);
      expect(h.reminders.ayah.quietUntil, h.now.add(NotificationPlanner.taraweehQuiet));
    });

    test('a rule: sent again once a day, not on every sync', () async {
      final c = await planned({'ayah_reminders_on': true});
      await c.read(notificationPlannerProvider).sync();
      expect(h.reminders.ayahReplaced, 1);
      h.now = h.now.add(const Duration(days: 1));
      await c.read(notificationPlannerProvider).sync();
      expect(h.reminders.ayahReplaced, 2);
    });
  });

  test('what the native side sends on a tap', () {
    expect(payloadOfNativeOpen('ayah:6095'), 'ayah|6095');
    expect(payloadOfNativeOpen('adhkar'), dhikrPayload);
    expect(payloadOfNativeOpen(null), isNull);
    expect(ayahPayloadVerse('ayah|6095'), 6095);
    expect(ayahPayloadVerse(readingPayload), isNull);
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

    testWidgets('a tap opens the passage with its meaning', (tester) async {
      await launch(tester, {'ayah_reminders_on': true});
      h.reminders.tap('$ayahPayloadPrefix${quran.verseId(94, 5)}');
      await tester.pumpAndSettle();
      final study = tester.widget<StudyScreen>(find.byType(StudyScreen));
      expect(study.verseId, quran.verseId(94, 5));
      expect(study.kind, StudyKind.translation);
    });

    testWidgets('a tap with a verse that does not exist opens nothing', (tester) async {
      await launch(tester, {});
      h.reminders.tap('${ayahPayloadPrefix}9999');
      await tester.pumpAndSettle();
      expect(find.byType(StudyScreen), findsNothing);
    });

    testWidgets('Settings → Notifications: its own switch, off by default; on asks to notify first; off stops it',
        (tester) async {
      await launch(tester, {});
      await openNotifications(tester);
      await tester.scrollUntilVisible(find.text('An ayah for you today'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      expect(
          tester
              .widget<Switch>(find.descendant(of: _row('An ayah for you today'), matching: find.byType(Switch)))
              .value,
          isFalse);

      h.reminders.allow = false;
      await tester.tap(find.text('An ayah for you today'));
      await tester.pumpAndSettle();
      expect(h.prefs.getBool('ayah_reminders_on'), isNot(true), reason: 'notifications refused: it stays off');

      h.reminders.allow = true;
      await tester.tap(find.text('An ayah for you today'));
      await tester.pumpAndSettle();
      expect(h.prefs.getBool('ayah_reminders_on'), isTrue);
      expect(h.reminders.ayah.items, hasLength(34));

      await tester.tap(find.text('An ayah for you today'));
      await tester.pumpAndSettle();
      expect(h.prefs.getBool('ayah_reminders_on'), isFalse);
      expect(h.reminders.ayah.isOff, isTrue);
    });
  });
}

Finder _row(String label) => find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first;
