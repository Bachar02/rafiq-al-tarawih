import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/calendar/hijri.dart';
import '../../core/prayer/prayer_times.dart';
import '../../core/text/quran_display.dart' show arabicDigits;
import '../../data/khatm.dart' show dateOnly;
import '../../l10n/l10n.dart';
import '../../services/reminders.dart';
import 'notification_planner.dart';

/// "An ayah for you today" (PLAN.md §42, Phase D; the owner's choices of
/// 2026-11-29): once a day at a time drawn for the day between [fromHour]
/// and [toHour], a passage from the owner's list (assets/nudges/ayahs.json)
/// in Arabic, from the app's Quran text; "An ayah for you today" and "A
/// moment for reflection" take turns as its title. A tap opens it with its
/// meaning: the bundled translation, unchanged, with its footnotes and
/// credit. Not within [NudgePolicy.aroundAdhan] of a prayer of the coming
/// [avoidDays], never during Taraweeh; the Ramadan passages only in Ramadan.
///
/// The phone follows the rule by itself, like the dhikr (android/.../Ayah.kt):
/// it keeps coming whether or not the app is opened, drawn from a shuffled
/// bag. Off by default (its own setting); not counted in the two notes a
/// day.
class AyahSource implements NotificationSource {
  AyahSource(this._ref);

  final Ref _ref;

  static const fromHour = 9;
  static const toHour = 21;

  /// The prayers kept clear, this many days ahead (the rule goes on after
  /// them, without the prayer times, until the app is opened again).
  static const avoidDays = 30;

  @override
  NotificationSourceId get id => NotificationSourceId.ayah;

  @override
  bool get isOn => _ref.read(settingsProvider).ayahRemindersOn && _ref.read(ayahCatalogProvider).passages.isNotEmpty;

  @override
  SourceOutput plan(PlanContext context) {
    final l = lookupAppLocalizations(_ref.read(appLocaleProvider));
    return AyahRuleOutput(rule(context), channelName: l.ayahChannel);
  }

  /// What the phone should follow now ([AyahPlan.off] when turned off).
  AyahPlan rule(PlanContext context) {
    if (!isOn) return AyahPlan.off;
    final l = lookupAppLocalizations(_ref.read(appLocaleProvider));
    final quran = _ref.read(quranProvider);
    final names = _ref.read(surahNamesProvider);
    final today = dateOnly(context.now);
    return AyahPlan(
      titles: [l.ayahForYouToday, l.momentForReflection],
      fromHour: fromHour,
      toHour: toHour,
      quietUntil: context.quietUntil,
      avoid: _prayers(today),
      ramadan: ramadanSpans(today, _ref.read(settingsProvider).hijriAdjustment),
      items: [
        for (final p in _ref.read(ayahCatalogProvider).passages)
          AyahText(
            id: p.id,
            arabic: [for (final a in p.ayahs) '${quran.verse(quran.verseId(p.surah, a)!).uthmani} ﴿${arabicDigits(a)}﴾']
                .join(' '),
            reference: '${names.of(p.surah)} ${p.reference}',
            verseId: quran.verseId(p.surah, p.from)!,
            ramadanOnly: p.ramadanOnly,
          ),
      ],
    );
  }

  /// Around each prayer of the coming [avoidDays], where a place is set
  /// (adhan on or not): the policy's distance either side.
  List<TimeSpan> _prayers(DateTime today) {
    final dayOf = _ref.read(dayContextProvider);
    const around = NudgePolicy();
    return [
      for (var d = 0; d < avoidDays; d++)
        if (dayOf(DateTime(today.year, today.month, today.day + d)).prayer case final times?)
          for (final prayer in Prayer.called)
            (
              start: times.at(prayer).subtract(around.aroundAdhan),
              end: times.at(prayer).add(around.aroundAdhan),
            ),
    ];
  }
}

/// The Ramadan in progress or next after [today], and the one after it:
/// from the first day (local midnight) to the first of Shawwal, by the
/// Hijri date moved by [adjustment].
List<TimeSpan> ramadanSpans(DateTime today, int adjustment) {
  final h = HijriDate.of(today, adjustment: adjustment);
  final year = h.month <= HijriDate.ramadan ? h.year : h.year + 1;
  return [
    for (final y in [year, year + 1])
      (
        start: HijriDate(y, HijriDate.ramadan, 1).toGregorian(adjustment: adjustment),
        end: HijriDate(y, HijriDate.shawwal, 1).toGregorian(adjustment: adjustment),
      ),
  ];
}
