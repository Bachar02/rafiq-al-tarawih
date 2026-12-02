/// The words of each wording id (PLAN.md §44, P5), from the app's strings.
/// An id with no case of its own gets the first wording of its kind.
library;

import '../../l10n/l10n.dart';

typedef WordingText = ({String title, String body});

/// The daily reading reminder; [pages] is the day's target ("3 pages"),
/// used only by the wordings offered when there is one.
WordingText readingWords(AppLocalizations l, String id,
        {required String surah, required int page, String pages = ''}) =>
    switch (id) {
      'reading.target' => (title: l.reminderTitle, body: l.reminderBodyTarget(pages, surah, page)),
      'reading.khatm' => (title: l.wReadingKhatmTitle, body: l.wReadingKhatmBody(surah, pages, page)),
      'reading.kept' => (title: l.wReadingKeptTitle, body: l.wReadingKeptBody(surah, page)),
      'reading.few' => (title: l.wReadingFewTitle, body: l.wReadingFewBody(surah, page)),
      'reading.evening' => (title: l.wReadingEveningTitle, body: l.wReadingEveningBody(surah, page)),
      'reading.morning' => (title: l.wReadingMorningTitle, body: l.wReadingMorningBody(surah, page)),
      _ => (title: l.reminderTitle, body: l.reminderBody(surah, page)),
    };

WordingText kahfWords(AppLocalizations l, String id) => switch (id) {
      'kahf.friday' => (title: l.wKahfFridayTitle, body: l.wKahfFridayBody),
      _ => (title: l.noteKahfTitle, body: l.noteKahfBody),
    };

/// "Ramadan is near", [days] ahead. With a khatm [planned], only the plain
/// wording is offered, and it does not ask to plan one.
WordingText ramadanWords(AppLocalizations l, String id, {required int days, required bool planned}) => switch (id) {
      'ramadan.plan' => (title: l.wRamadanPlanTitle(days), body: l.wRamadanPlanBody),
      'ramadan.pace' => (title: l.wRamadanPaceTitle, body: l.wRamadanPaceBody),
      _ => (
          title: l.noteRamadanTitle,
          body: planned ? l.noteRamadanBody(days) : '${l.noteRamadanBody(days)} ${l.noteRamadanPlan}',
        ),
    };

WordingText lastTenWords(AppLocalizations l, String id) => switch (id) {
      'lastTen.tonight' => (title: l.wLastTenTonightTitle, body: l.wLastTenTonightBody),
      'lastTen.here' => (title: l.wLastTenHereTitle, body: l.wLastTenHereBody),
      _ => (title: l.noteLastTenTitle, body: l.noteLastTenBody),
    };

/// A run of [count] days not read yet today.
WordingText runWords(AppLocalizations l, String id, {required int count, required String surah, required int page}) =>
    switch (id) {
      'run.place' => (title: l.wRunPlaceTitle(count), body: l.wRunPlaceBody(surah, page)),
      'run.with' => (title: l.wRunWithTitle(count), body: l.wRunWithBody),
      _ => (title: l.noteRunTitle(count), body: l.noteRunBody),
    };

/// The way back after a break.
WordingText backWords(AppLocalizations l, String id, {required String surah, required int page}) => switch (id) {
      'back.kept' => (title: l.wBackKeptTitle, body: l.wBackKeptBody(surah, page)),
      'back.pick' => (title: l.wBackPickTitle, body: l.wBackPickBody(surah, page)),
      _ => (title: l.noteBackTitle, body: l.noteBackBody(surah, page)),
    };
