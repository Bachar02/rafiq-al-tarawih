/// The heart at the top of More (PLAN.md §46; `heart-spec.md` §4.1): the
/// heart, the light in one word, today's five prayers as points and the
/// Quran and dhikr marks. One tap target: it opens the heart's screen.
/// The first time it is seen, the one-time introduction rises over it.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/components/sheet.dart';
import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../core/prayer/prayer_times.dart';
import '../../l10n/l10n.dart';
import '../prayer/prayer_controller.dart' show prayerName;
import 'heart_controller.dart';
import 'heart_parts.dart';
import 'heart_view.dart';

class HeartCard extends ConsumerStatefulWidget {
  const HeartCard({super.key});

  @override
  ConsumerState<HeartCard> createState() => _HeartCardState();
}

class _HeartCardState extends ConsumerState<HeartCard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !ref.read(settingsProvider).heartIntroSeen) showHeartIntro(context, ref);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final now = ref.read(clockProvider)();
    final reading = heartReadingOf(ref);
    final salah = ref.watch(salahProvider);
    final view = PrayerDayView.of(ref.watch(prayerSettingsProvider), now, ref.watch(wallClockProvider));
    final noted = salah.on(view.day);
    final excused = salah.excusedOn(view.day);
    final dhikr = ref.watch(adhkarHistoryProvider).on(now);
    final quran = reading.today.quran >= 1
        ? MarkState.done
        : reading.today.quran > 0
            ? MarkState.partly
            : MarkState.none;
    final remembrance = dhikr.morning >= 1 && dhikr.evening >= 1
        ? MarkState.done
        : dhikr.any
            ? MarkState.partly
            : MarkState.none;
    final word = lightStateWord(l, reading.state);
    final names = [
      for (final p in Prayer.called)
        if (noted.contains(p)) prayerName(l, p)
    ];
    return Semantics(
      button: true,
      label: excused
          ? l.semHeartCardExcused(word)
          : l.semHeartCard(word, names.isEmpty ? l.semHeartNone : names.join(', ')),
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(RubricRadius.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => AppRoutes.heart(context),
          highlightColor: c.surfaceRaised,
          splashFactory: NoSplash.splashFactory,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 88),
            child: Padding(
              padding: const EdgeInsets.all(RubricSpace.s4),
              child: Row(
                children: [
                  HeartView(level: reading.level, size: 56),
                  const SizedBox(width: RubricSpace.s4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(word, style: RubricText.labelLg.copyWith(color: c.ink)),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: RubricSpace.s3,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (final (i, p) in Prayer.called.indexed) ...[
                                  if (i > 0) const SizedBox(width: 6),
                                  _Point(
                                    noted: !excused && noted.contains(p),
                                    open: !excused && view.canNote(p),
                                  ),
                                ],
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                HeartMark.book(color: HeartParts.markColor(c, quran), size: 16),
                                const SizedBox(width: RubricSpace.s2),
                                HeartMark.beads(color: HeartParts.markColor(c, remembrance), size: 16),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: RubricSpace.s4),
                  Icon(Icons.chevron_right, color: c.inkSecondary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A prayer of today as an 8 dp point: noted (nur), its time come (a ring),
/// not yet (a faint dot).
class _Point extends StatelessWidget {
  const _Point({required this.noted, required this.open});

  final bool noted;
  final bool open;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: noted
            ? c.nur
            : open
                ? Colors.transparent
                : c.hairline,
        border: !noted && open ? Border.all(color: c.inkSecondary, width: 1.5) : null,
      ),
    );
  }
}

/// The one-time introduction (spec §4.6). Seen as soon as it is shown:
/// dismissing it is "Begin".
Future<void> showHeartIntro(BuildContext context, WidgetRef ref) async {
  await ref.read(settingsProvider.notifier).update((s) => s.copyWith(heartIntroSeen: true));
  if (!context.mounted) return;
  await showRubricSheet<void>(context, builder: (context) => const HeartIntro());
}

class HeartIntro extends ConsumerWidget {
  const HeartIntro({super.key});

  /// The light the introduction shows: growing, not yet bright.
  static const level = 0.62;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(RubricSpace.s6, RubricSpace.s4, RubricSpace.s6, RubricSpace.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: ExcludeSemantics(
              child: CustomPaint(size: const Size.square(96), painter: HeartPainter(level: level, colors: c)),
            ),
          ),
          const SizedBox(height: RubricSpace.s8),
          Semantics(
            header: true,
            child:
                Text(l.heartIntroTitle, textAlign: TextAlign.center, style: RubricText.titleLg.copyWith(color: c.ink)),
          ),
          const SizedBox(height: RubricSpace.s3),
          Text(l.heartIntroBody, textAlign: TextAlign.center, style: RubricText.label.copyWith(color: c.inkSecondary)),
          const SizedBox(height: RubricSpace.s6),
          FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.heartBegin)),
          const SizedBox(height: RubricSpace.s2),
          TextButton(
            onPressed: () {
              ref.read(settingsProvider.notifier).update((s) => s.copyWith(heartShown: false));
              Navigator.of(context).pop();
            },
            child: Text(l.heartHide),
          ),
          const SizedBox(height: RubricSpace.s2),
          Text(l.heartIntroNote,
              textAlign: TextAlign.center, style: RubricText.caption.copyWith(color: c.inkSecondary)),
        ],
      ),
    );
  }
}
