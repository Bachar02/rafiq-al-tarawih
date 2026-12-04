/// The heart's screen (PLAN.md §46; `heart-spec.md` §4.2): the heart large,
/// the five prayers to note (the light answers where it is seen), the day's
/// Quran and remembrance, the last 30 days, the excused option.
library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/components/choice_sheet.dart';
import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../core/prayer/prayer_times.dart';
import '../../data/light.dart';
import '../../data/reading_store.dart' show ReadingLog;
import '../../l10n/l10n.dart';
import '../prayer/prayer_controller.dart' show prayerName;
import '../prayer/prayer_screen.dart' show clockLabel;
import 'heart_controller.dart';
import 'heart_parts.dart';
import 'heart_view.dart';

class HeartScreen extends ConsumerStatefulWidget {
  const HeartScreen({super.key});

  /// From this text scale the five prayers are a list, one under another.
  static const listScale = 1.3;

  @override
  ConsumerState<HeartScreen> createState() => _HeartScreenState();
}

class _HeartScreenState extends ConsumerState<HeartScreen> {
  /// Showing yesterday's prayers, to correct them.
  bool _yesterday = false;

  LightReading _reading() => LightModel.compute(ref.read(lightInputsProvider), ref.read(clockProvider)());

  Future<void> _note(DateTime day, Prayer prayer, bool noted) async {
    final l = context.l10n;
    final direction = Directionality.of(context);
    final view = View.of(context);
    final before = _reading().state;
    await ref.read(salahProvider.notifier).note(day, prayer, noted);
    final after = _reading().state;
    // Said once, when the word changes; not on every check.
    if (after != before && mounted) {
      await SemanticsService.sendAnnouncement(view, l.semHeartAnnounce(lightStateWord(l, after)), direction);
    }
  }

  Future<void> _excuse(DateTime day) async {
    final l = context.l10n;
    final onlyToday = await showChoiceSheet<bool>(
      context,
      title: l.heartExcused,
      explanation: l.heartExcusedBody,
      options: const [true, false],
      current: true,
      label: (today) => today ? l.heartToday : l.heartExcusedSeveral,
    );
    if (onlyToday != null) await ref.read(salahProvider.notifier).excuse(day, onlyToday: onlyToday);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final now = ref.read(clockProvider)();
    final settings = ref.watch(prayerSettingsProvider);
    final wall = ref.watch(wallClockProvider);
    final reading = heartReadingOf(ref);
    final salah = ref.watch(salahProvider);
    final current = PrayerDayView.of(settings, now, wall);
    // Before Fajr the night before is the current day: no Yesterday.
    final yesterday = _yesterday && !current.beforeFajr;
    final view = yesterday ? PrayerDayView.of(settings, now, wall, yesterday: true) : current;
    final noted = salah.on(view.day);
    final excused = salah.excusedSpanOn(view.day);
    final noPlace = settings.place == null;
    final dhikr = ref.watch(adhkarHistoryProvider).on(now);
    final inputs = ref.watch(lightInputsProvider);
    final word = lightStateWord(l, reading.state);
    final sentence = lightSentence(l, reading);
    final overline = RubricText.overlineFor(context).copyWith(color: c.inkSecondary);
    final caption = RubricText.caption.copyWith(color: c.inkSecondary);
    final asList = MediaQuery.textScalerOf(context).scale(10) / 10 >= HeartScreen.listScale;
    final nextFajr = current.beforeFajr ? current.nextFajr(settings, wall) : null;

    final String heading;
    if (yesterday || current.beforeFajr) {
      heading = l.heartDayPrayers(DateFormat.EEEE(l.localeName).format(view.day));
    } else {
      heading = l.heartTodaysPrayers;
    }

    Widget check(Prayer p) => PrayerCheck(
          prayer: p,
          noted: noted.contains(p),
          enabled: view.canNote(p),
          onChanged: (on) => _note(view.day, p, on),
        );

    final prayers = asList
        ? Column(
            children: [
              for (final p in Prayer.called)
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Row(
                    children: [
                      check(p),
                      const SizedBox(width: RubricSpace.s3),
                      Expanded(child: ExcludeSemantics(child: _name(context, p, noted, view))),
                    ],
                  ),
                ),
            ],
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final p in Prayer.called)
                SizedBox(
                  width: 56,
                  child: Column(
                    children: [
                      check(p),
                      const SizedBox(height: RubricSpace.s1),
                      ExcludeSemantics(child: _name(context, p, noted, view)),
                    ],
                  ),
                ),
            ],
          );

    return Scaffold(
      appBar: AppBar(
        title: Semantics(header: true, label: l.heartTitle, child: const SizedBox.shrink()),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(RubricSpace.gutter, 0, RubricSpace.gutter, RubricSpace.s8),
        children: [
          const SizedBox(height: RubricSpace.s6),
          Center(
            child: Semantics(
              image: true,
              label: l.semHeart(word, sentence),
              child: HeartView(level: reading.level, size: 160),
            ),
          ),
          const SizedBox(height: RubricSpace.s6),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: ExcludeSemantics(
                child: AnimatedSwitcher(
                  duration: HeartView.settle,
                  child: Text(
                    sentence,
                    key: ValueKey(sentence),
                    textAlign: TextAlign.center,
                    style: RubricText.labelLg.copyWith(color: c.ink),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: RubricSpace.s6),
          if (noPlace) ...[
            InkWell(
              onTap: () => AppRoutes.prayer(context),
              borderRadius: BorderRadius.circular(RubricRadius.sm),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Icon(Icons.place_outlined, color: c.signal),
                    const SizedBox(width: RubricSpace.s3),
                    Expanded(child: Text(l.heartNoPlace, style: RubricText.label.copyWith(color: c.signal))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: RubricSpace.s2),
          ],
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(header: true, child: Text(heading.toUpperCaseFor(l), style: overline)),
                ),
                if (!current.beforeFajr)
                  TextButton(
                    onPressed: () => setState(() => _yesterday = !_yesterday),
                    child: Text(yesterday ? l.heartToday : l.heartYesterday),
                  ),
              ],
            ),
          ),
          if (excused != null)
            _ExcusedPanel(
              untilEnded: excused.to == null,
              onResume: () => ref.read(salahProvider.notifier).resume(view.day),
            )
          else
            prayers,
          if (nextFajr != null) ...[
            const SizedBox(height: RubricSpace.s2),
            Text(l.heartFajrBegins(clockLabel(context, nextFajr)), textAlign: TextAlign.center, style: caption),
          ],
          if (noPlace) ...[
            const SizedBox(height: RubricSpace.s2),
            Text(l.heartNoPlaceCaption, textAlign: TextAlign.center, style: caption),
          ],
          const SizedBox(height: RubricSpace.s6),
          _Rows(
            children: [
              _Row(
                icon: HeartMark.book(color: reading.today.quran >= 1 ? c.nur : c.inkSecondary),
                title: l.heartQuran,
                value: Text(
                  inputs.taraweehNights.contains(ReadingLog.dayKey(now))
                      ? l.heartTaraweeh
                      : _pages(inputs, now) >= inputs.quranTarget
                          ? l.pagesCount(_pages(inputs, now))
                          : l.heartPages(_pages(inputs, now), inputs.quranTarget),
                  style: caption,
                ),
                onTap: () => AppRoutes.reading(context),
              ),
              _Row(
                icon: HeartMark.beads(color: dhikr.morning >= 1 && dhikr.evening >= 1 ? c.nur : c.inkSecondary),
                title: l.heartRemembrance,
                value: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: RubricSpace.s1,
                  children: [
                    _Done(text: l.heartMorning, done: dhikr.morning >= 1),
                    Text('·', style: caption),
                    _Done(text: l.heartEvening, done: dhikr.evening >= 1),
                  ],
                ),
                onTap: () => AppRoutes.adhkar(context),
              ),
            ],
          ),
          const SizedBox(height: RubricSpace.s6),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Semantics(header: true, child: Text(l.heartLast30.toUpperCaseFor(l), style: overline)),
            ),
          ),
          Semantics(
            image: true,
            label: l.semHeartStrip(word),
            child: ExcludeSemantics(child: LightStrip(days: reading.days)),
          ),
          const SizedBox(height: RubricSpace.s2),
          ExcludeSemantics(
            child: reading.firstDay
                ? Text(l.heartStripFirst, style: caption)
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Text(l.heart30Ago, style: caption)),
                      const SizedBox(width: RubricSpace.s2),
                      Text(l.heartToday, style: caption),
                    ],
                  ),
          ),
          const SizedBox(height: RubricSpace.s6),
          _Rows(
            children: [
              _Row(
                icon: Icon(Icons.calendar_today_outlined, color: c.inkSecondary),
                title: l.heartExcused,
                onTap: () => _excuse(view.day),
              ),
            ],
          ),
          const SizedBox(height: RubricSpace.s8),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: Text(l.heartClosing, textAlign: TextAlign.center, style: caption),
            ),
          ),
        ],
      ),
    );
  }

  Widget _name(BuildContext context, Prayer p, Set<Prayer> noted, PrayerDayView view) {
    final c = context.colors;
    final color = noted.contains(p)
        ? c.ink
        : view.canNote(p)
            ? c.inkSecondary
            : c.inkRecited;
    return Text(prayerName(context.l10n, p),
        textAlign: TextAlign.center, style: RubricText.caption.copyWith(color: color));
  }

  static int _pages(LightInputs inputs, DateTime now) => {...inputs.log.on(now), ...inputs.pending.on(now)}.length;
}

extension on String {
  /// Overlines are Latin capitals; Arabic has no case.
  String toUpperCaseFor(AppLocalizations l) => l.localeName == 'ar' ? this : toUpperCase();
}

/// The last 30 days, each a cell in ink at its light's strength (spec §2.3):
/// today on the trailing end, nothing before the records.
class LightStrip extends StatelessWidget {
  const LightStrip({super.key, required this.days});

  final List<double?> days;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Color cell(double? level) => level == null
        ? Colors.transparent
        : switch (LightState.of(level)) {
            LightState.resting => c.hairline,
            LightState.gentle => c.ink.withValues(alpha: 0.42),
            LightState.growing => c.ink.withValues(alpha: 0.62),
            LightState.bright => c.ink.withValues(alpha: 0.82),
            LightState.radiant => c.ink,
          };
    return SizedBox(
      height: 24,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, level) in days.indexed) ...[
            if (i > 0) const SizedBox(width: 2),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(color: cell(level), borderRadius: BorderRadius.circular(2)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// While excused: in place of the five prayers.
class _ExcusedPanel extends StatelessWidget {
  const _ExcusedPanel({required this.untilEnded, required this.onResume});

  final bool untilEnded;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(RubricSpace.s4),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(RubricRadius.md)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(untilEnded ? l.heartExcusedDays : l.heartExcusedToday, style: RubricText.labelLg.copyWith(color: c.ink)),
          const SizedBox(height: RubricSpace.s1),
          Text(l.heartHeld, style: RubricText.label.copyWith(color: c.inkSecondary)),
          const SizedBox(height: RubricSpace.s3),
          OutlinedButton(onPressed: onResume, child: Text(l.heartResume)),
        ],
      ),
    );
  }
}

/// "Morning" with a check once done (in ink), else in the caption's colour.
class _Done extends StatelessWidget {
  const _Done({required this.text, required this.done});

  final String text;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text, style: RubricText.caption.copyWith(color: done ? c.ink : c.inkSecondary)),
        if (done) ...[const SizedBox(width: 2), HeartMark.check(color: c.ink)],
      ],
    );
  }
}

/// Rows on one surface, divided by hairlines.
class _Rows extends StatelessWidget {
  const _Rows({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(RubricRadius.md),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, row) in children.indexed) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: c.hairline, indent: RubricSpace.s4),
            row,
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, this.value, required this.onTap});

  final Widget icon;
  final String title;
  final Widget? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: InkWell(
        onTap: onTap,
        highlightColor: c.surfaceRaised,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: RubricSpace.s4, vertical: RubricSpace.s2),
            child: Row(
              children: [
                SizedBox.square(dimension: 24, child: Center(child: icon)),
                const SizedBox(width: RubricSpace.s4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title, style: RubricText.label.copyWith(color: c.ink)),
                      if (value != null) value!,
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: c.inkSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
