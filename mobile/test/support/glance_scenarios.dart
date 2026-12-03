/// Fixed situations for the glance (PLAN.md §45): the snapshot's tests, its
/// JSON fixtures (test/golden/glance/, read by the Kotlin test too) and the
/// widget mocks' goldens all start from these.
library;

import 'dart:ui' show Locale, TextDirection;
import 'package:rafiq/data/khatm.dart';
import 'package:rafiq/data/prayer_settings.dart';
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/data/surah_names.dart';
import 'package:rafiq/data/taraweeh_ledger.dart';
import 'package:rafiq/features/glance/glance_snapshot.dart';
import 'package:rafiq/l10n/l10n.dart';

import 'fakes.dart';

/// Tunis, as the phone's location finds it.
final glanceTunis = loadCities().located(36.8065, 10.1815);

/// A day's pages: [count] pages from [from].
Set<int> pagesFrom(int from, int count) => {for (var p = from; p < from + count; p++) p};

/// The reading log of [pages] by days before [today] (0 = today).
ReadingLog logOf(DateTime today, Map<int, int> pages, {int firstPage = 1}) {
  var next = firstPage;
  final days = <String, Set<int>>{};
  for (final e in (pages.entries.toList()..sort((a, b) => b.key.compareTo(a.key)))) {
    if (e.value <= 0) continue;
    days[ReadingLog.dayKey(DateTime(today.year, today.month, today.day - e.key))] = pagesFrom(next, e.value);
    next += e.value;
  }
  return ReadingLog(days);
}

/// Times as a 24-hour phone writes them, from the instant's own fields.
String hhmm(DateTime at) => '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';

GlanceFormat glanceFormat(String language, {String Function(DateTime at) time = hhmm}) => GlanceFormat(
      l: lookupAppLocalizations(Locale(language)),
      time: time,
      // Monday in fr and ar (Tunisia), Sunday in en (as Material says).
      firstDayOfWeek: language == 'en' ? 0 : 1,
      dir: language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
    );

SurahNames glanceNames(String language) => loadSurahNames().inLanguage(switch (language) {
      'fr' => NameLanguage.fr,
      'ar' => NameLanguage.ar,
      _ => NameLanguage.en,
    });

/// A named situation.
class GlanceScenario {
  GlanceScenario(this.name, this.language, this.inputs);

  /// Also the fixture's file name.
  final String name;
  final String language;
  final GlanceInputs inputs;

  GlanceFormat format({String Function(DateTime at) time = hhmm}) => glanceFormat(language, time: time);

  GlanceSnapshot build({String Function(DateTime at) time = hhmm}) => GlanceSnapshot.build(inputs, format(time: time));
}

/// UTC throughout, so the fixtures are the same on every machine: the
/// prayers' instants, the times written from them, `made`.
DateTime _utcClock(DateTime utc) => utc;

/// [wallClock]: how instants become the phone's clock; the goldens pass
/// Tunis' (they render in a UTC container).
List<GlanceScenario> glanceScenarios({DateTime Function(DateTime utc) wallClock = _utcClock}) {
  final quran = loadQuran();
  final thursday = DateTime.utc(2026, 12, 3, 10, 30); // 11:30 in Tunis
  final today = DateTime(2026, 12, 3);
  GlanceInputs inputs(
    String language, {
    DateTime? now,
    ReadingLog log = const ReadingLog(),
    ReadingLog pending = const ReadingLog(),
    int dailyGoal = 0,
    KhatmPlan? plan,
    int resumeVerse = 1,
    bool place = true,
    TaraweehProgress? taraweeh,
  }) =>
      GlanceInputs(
        now: now ?? thursday,
        log: log,
        pending: pending,
        dailyGoal: dailyGoal,
        plan: plan,
        quran: quran,
        names: glanceNames(language),
        resumeVerse: resumeVerse,
        prayer: place ? const PrayerSettings().withPlace(glanceTunis) : const PrayerSettings(),
        wallClock: wallClock,
        taraweeh: taraweeh,
      );

  // Eight days read, one rest day three days ago; 3 of 5 today (one of
  // them still waiting for review).
  final run = logOf(today, {0: 2, 1: 6, 2: 4, 4: 12, 5: 3, 6: 22, 7: 5, 8: 9});
  final waiting = ReadingLog({
    ReadingLog.dayKey(today): {300},
  });

  // A khatm from 20 November to 19 December: 300 pages read, today's 20 done.
  final khatmDays = <int, String>{};
  var page = 1;
  for (var d = 12; d >= 0; d--) {
    final day = ReadingLog.dayKey(DateTime(2026, 12, 3 - d));
    for (var i = 0; i < (d == 0 ? 24 : 23); i++) {
      if (page <= 300) khatmDays[page++] = day;
    }
  }
  final khatmLog = ReadingLog({
    for (final day in khatmDays.values.toSet())
      day: {
        for (final e in khatmDays.entries)
          if (e.value == day) e.key,
      },
  });
  final plan = KhatmPlan(
    startedOn: DateTime(2026, 11, 20),
    endsOn: DateTime(2026, 12, 19),
    startPage: 1,
    pages: khatmDays,
  );

  // Ramadan 1448: the 13th day (20 February 2027); Taraweeh reached juz 12
  // last night.
  final ramadanDay = DateTime.utc(2027, 2, 20, 18);
  final ramadanToday = DateTime(2027, 2, 20);
  return [
    GlanceScenario(
      'en_goal',
      'en',
      inputs('en', log: run, pending: waiting, dailyGoal: 5, resumeVerse: quran.verseId(2, 142)!),
    ),
    GlanceScenario(
      'en_khatm_done',
      'en',
      inputs('en', log: khatmLog, plan: plan, resumeVerse: quran.verseId(18, 1)!),
    ),
    GlanceScenario(
      'en_no_goal',
      'en',
      inputs('en', log: logOf(today, {0: 7, 1: 2, 3: 4}), resumeVerse: quran.verseId(36, 1)!),
    ),
    GlanceScenario(
      'fr_zero_no_place',
      'fr',
      inputs('fr', log: logOf(today, {1: 10, 2: 10, 3: 6}), dailyGoal: 10, place: false),
    ),
    GlanceScenario(
      'ar_ramadan',
      'ar',
      inputs(
        'ar',
        now: ramadanDay,
        log: logOf(ramadanToday, {0: 6, 1: 20, 2: 20, 3: 10, 5: 8, 6: 20}),
        dailyGoal: 5,
        resumeVerse: quran.verseId(12, 1)!,
        taraweeh: TaraweehProgress(
          verseId: quran.verseId(12, 52)!,
          night: '2027-02-19',
          at: DateTime(2027, 2, 19, 21, 40),
          ayahs: 180,
        ),
      ),
    ),
  ];
}
