import 'dart:convert';
import 'dart:io';

import 'package:flutter/painting.dart' show TextDirection;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart' show initializeDateFormatting;
import 'package:rafiq/data/khatm.dart';
import 'package:rafiq/features/glance/glance_snapshot.dart';

import '../support/glance_scenarios.dart';

/// The fixtures the Kotlin test reads (PLAN.md §45.1): rewritten with
/// UPDATE_GLANCE_FIXTURES=1, compared otherwise.
const fixtures = 'test/golden/glance';

void main() {
  // The app's localizations load the date names; a plain test does it here.
  setUpAll(initializeDateFormatting);
  late final scenarios = {for (final s in glanceScenarios()) s.name: s};
  GlanceSnapshot build(String name) => scenarios[name]!.build();

  group('GlanceSnapshot', () {
    test('today and the next 7 days, consecutive local dates', () {
      final s = build('en_goal');
      expect(s.days, hasLength(GlanceSnapshot.ahead + 1));
      for (final (i, d) in s.days.indexed) {
        expect(d.date, DateTime(2026, 12, 3 + i));
      }
      expect(s.dayOf(DateTime(2026, 12, 2)), isNull, reason: 'before the first day');
      expect(s.dayOf(DateTime(2026, 12, 11)), isNull, reason: 'past the last day: the idle face');
      expect(s.dayOf(DateTime(2026, 12, 10, 23, 59))?.date, DateTime(2026, 12, 10));
      expect(s.idleTitle, 'Open Rafiq');
      expect(s.idleDetail, 'Continue · Al-Baqarah, p. 22');
    });

    test('a goal: today against it, pages waiting for review counted, as the reader bar', () {
      final today = build('en_goal').days.first;
      expect(today.ring.read, 3, reason: '2 counted + 1 waiting');
      expect(today.ring.target, 5);
      expect(today.ring.center, '3 / 5');
      expect(today.ring.caption, 'pages today');
      expect(today.ring.done, isFalse);
      expect(today.ring.fill, closeTo(0.6, 1e-9));
      expect(today.say, startsWith('Your reading. 3 of 5 pages read today. '));
    });

    test('a rest day keeps the run, said as such', () {
      final s = build('en_goal');
      expect(s.days.first.run, '8 days in a row · with 1 day of rest');
      // Nothing more read: tomorrow keeps the run (today read); the day
      // after, tomorrow is a rest day too close to Monday's, so the run is
      // the three days since; then a second day without reading ends it.
      expect(s.days[1].run, '8 days in a row · with 1 day of rest');
      expect(s.days[2].run, '3 days in a row · with 1 day of rest');
      expect(s.days[3].run, 'Read a page today to start.');
    });

    test('the days ahead: nothing more read, an empty ring with the target', () {
      final tomorrow = build('en_goal').days[1];
      expect(tomorrow.ring.read, 0);
      expect(tomorrow.ring.center, 'Today');
      expect(tomorrow.ring.caption, '5 pages');
      expect(tomorrow.bars.pages.last, 0);
      expect(tomorrow.bars.pages[5], 3, reason: 'today becomes yesterday');
    });

    test('the bars: the last 7 days oldest first, levels and narrow labels', () {
      final bars = build('en_goal').days.first.bars;
      expect(bars.pages, [22, 3, 12, 0, 4, 6, 3]);
      expect(bars.levels, [4, 1, 3, 0, 1, 2, 1]);
      expect(bars.labels, ['F', 'S', 'S', 'M', 'T', 'W', 'T']);
      expect(bars.goal, 5);
      expect(bars.top, 22);
    });

    test('the grid: 16 weeks from the week start, days after today not drawn', () {
      final grid = build('en_goal').days.first.grid;
      expect(grid.weeks, 16);
      expect(grid.levels, hasLength(16 * 7));
      // Thursday in a week starting on Sunday: the last column's 5th cell.
      expect(grid.today, 15 * 7 + 4);
      expect(grid.levels[grid.today], 1);
      expect(grid.levels.sublist(grid.today + 1), everyElement(-1));
      expect(grid.levels.sublist(0, grid.today + 1), everyElement(inInclusiveRange(0, 4)));
    });

    test('a khatm sets the target and its bar; done closes the ring', () {
      final s = build('en_khatm_done');
      final today = s.days.first;
      expect(today.khatm!.read, 300);
      expect(today.khatm!.total, 604);
      expect(today.khatm!.text, '300 / 604');
      expect(today.khatm!.detail, '17 days left · ends Dec 19, 2026');
      expect(today.ring.read, 24);
      expect(today.ring.target, 20);
      expect(today.ring.done, isTrue);
      expect(today.say, contains('Khatm: 300 of 604 pages read'));
      // The time line moves with the days ahead.
      expect(s.days[1].khatm!.detail, startsWith('16 days left'));
      expect(s.days[1].ring.target, greaterThan(0));
    });

    test('no goal: the count alone, no ring', () {
      final today = build('en_no_goal').days.first;
      expect(today.ring.target, 0);
      expect(today.ring.center, '7');
      expect(today.ring.caption, 'pages today');
      expect(today.ring.fill, 0);
      expect(today.ring.done, isFalse);
      expect(today.bars.goal, 0);
      expect(today.say, startsWith('Your reading. 7 pages today. '));
      final tomorrow = build('en_no_goal').days[1];
      expect(tomorrow.ring.center, 'Today');
      expect(tomorrow.ring.caption, '');
    });

    test('the prayers: five, no sunrise, in order, with the next-prayer line', () {
      final today = build('en_goal').days.first;
      final prayers = today.prayers!;
      expect([for (final p in prayers) p.name], ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']);
      for (var i = 1; i < prayers.length; i++) {
        expect(prayers[i].at.isAfter(prayers[i - 1].at), isTrue);
      }
      expect(prayers.first.next, 'Next: Fajr, ${prayers.first.time}');
      final s = build('en_goal');
      expect(s.place, 'Tunis');
      // 10:30 UTC on the 3rd: Dhuhr is next; after Isha, the next day's Fajr.
      expect(today.nextPrayer(DateTime.utc(2026, 12, 3, 10, 30))!.name, 'Dhuhr');
      expect(
        today.nextPrayer(DateTime.utc(2026, 12, 3, 23), tomorrow: s.days[1]),
        s.days[1].prayers!.first,
      );
      expect(s.days.last.nextPrayer(DateTime.utc(2026, 12, 10, 23)), isNull);
      // The next and the one after it (PLAN.md §47.4): after Isha, tomorrow's
      // Fajr then Dhuhr; between Asr and Maghrib, Maghrib then Isha.
      expect(today.upcomingPrayers(DateTime.utc(2026, 12, 3, 23), tomorrow: s.days[1]).take(2).map((p) => p.at),
          [s.days[1].prayers![0].at, s.days[1].prayers![1].at]);
      expect(today.upcomingPrayers(today.prayers![2].at.add(const Duration(minutes: 1))).map((p) => p.at),
          [today.prayers![3].at, today.prayers![4].at]);
    });

    test('no place: no prayers, no place; zero today in French', () {
      final s = build('fr_zero_no_place');
      expect(s.place, isNull);
      expect(s.days.first.prayers, isNull);
      expect(s.text.setPlace, 'Choisissez votre lieu dans Rafiq');
      expect(s.days.first.ring.center, 'Aujourd’hui');
      expect(s.days.first.ring.caption, '10 pages');
      expect(s.days.first.run, isNot(contains('0')));
      expect(s.locale, 'fr');
    });

    test('Ramadan: Taraweeh juz on Ramadan days only, Arabic right to left', () {
      final s = build('ar_ramadan');
      expect(s.dir, TextDirection.rtl);
      expect(s.toJson()['dir'], 'rtl');
      final today = s.days.first;
      expect(today.taraweeh!.read, 12);
      expect(today.taraweeh!.total, 30);
      expect(today.taraweeh!.text, 'التراويح · الجزء 12 من 30');
      expect(today.ring.center, '6/5');
      expect(today.ring.done, isTrue);
      expect(s.days.every((d) => d.taraweeh != null), isTrue, reason: 'Ramadan runs to 10 March');
    });

    test('Taraweeh outside Ramadan, or from a past Ramadan: nothing', () {
      final ramadan = scenarios['ar_ramadan']!;
      final after = GlanceSnapshot.build(
        GlanceInputs(
          now: DateTime(2027, 3, 20),
          log: ramadan.inputs.log,
          pending: ramadan.inputs.pending,
          dailyGoal: 5,
          quran: ramadan.inputs.quran,
          names: ramadan.inputs.names,
          resumeVerse: 1,
          prayer: ramadan.inputs.prayer,
          wallClock: ramadan.inputs.wallClock,
          taraweeh: ramadan.inputs.taraweeh,
        ),
        ramadan.format(),
      );
      expect(after.days.every((d) => d.taraweeh == null), isTrue);
      final nextYear = GlanceSnapshot.build(
        GlanceInputs(
          now: DateTime(2028, 1, 30),
          log: ramadan.inputs.log,
          pending: ramadan.inputs.pending,
          dailyGoal: 5,
          quran: ramadan.inputs.quran,
          names: ramadan.inputs.names,
          resumeVerse: 1,
          prayer: ramadan.inputs.prayer,
          wallClock: ramadan.inputs.wallClock,
          taraweeh: ramadan.inputs.taraweeh,
        ),
        ramadan.format(),
      );
      expect(DateTime(2028, 1, 30).isAfter(DateTime(2028, 1, 27)), isTrue);
      expect(nextYear.days.every((d) => d.taraweeh == null), isTrue, reason: 'juz 12 was last year');
    });

    test('the same inputs make the same content; only made differs', () {
      final a = build('en_goal');
      final later = scenarios['en_goal']!;
      final b = GlanceSnapshot.build(
        GlanceInputs(
          now: later.inputs.now.add(const Duration(minutes: 5)),
          log: later.inputs.log,
          pending: later.inputs.pending,
          dailyGoal: later.inputs.dailyGoal,
          quran: later.inputs.quran,
          names: later.inputs.names,
          resumeVerse: later.inputs.resumeVerse,
          prayer: later.inputs.prayer,
          wallClock: later.inputs.wallClock,
        ),
        later.format(),
      );
      expect(a.encode(), isNot(b.encode()));
      expect(a.content, b.content);
    });

    test('JSON round trip, and anything but v1 is refused', () {
      for (final s in scenarios.values) {
        final snapshot = s.build();
        final back = GlanceSnapshot.decode(snapshot.encode())!;
        expect(back.encode(), snapshot.encode(), reason: s.name);
        expect(back.dayOf(DateTime(2026, 12, 3)), snapshot.dayOf(DateTime(2026, 12, 3)));
      }
      final v2 = (jsonDecode(build('en_goal').encode()) as Map)..['v'] = 2;
      expect(GlanceSnapshot.decode(jsonEncode(v2)), isNull);
      expect(GlanceSnapshot.decode('not json'), isNull);
    });

    test('the fixtures for Android are the builder\'s', () {
      final update = Platform.environment['UPDATE_GLANCE_FIXTURES'] == '1';
      final encoder = const JsonEncoder.withIndent('  ');
      for (final s in scenarios.values) {
        final file = File('$fixtures/${s.name}.json');
        final json = '${encoder.convert(s.build().toJson())}\n';
        if (update) {
          file.writeAsStringSync(json);
        } else {
          expect(file.existsSync(), isTrue, reason: '${file.path}: run with UPDATE_GLANCE_FIXTURES=1');
          expect(file.readAsStringSync().replaceAll('\r\n', '\n'), json, reason: '${file.path} is stale');
        }
      }
    });
  });

  test('dateOnly keeps the local day of a UTC instant\'s fields', () {
    expect(dateOnly(DateTime.utc(2026, 12, 3, 23)), DateTime(2026, 12, 3));
  });
}
