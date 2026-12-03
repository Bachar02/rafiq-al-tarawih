import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/components/charts/chart_tokens.dart';
import '../../app/components/charts/khatm_bar.dart';
import '../../app/components/charts/progress_ring.dart';
import '../../app/components/charts/week_bars.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../l10n/l10n.dart';
import '../glance/glance_inputs.dart';
import '../glance/glance_snapshot.dart';

/// Today's reading at the top of More (PLAN.md §45): the ring against the
/// day's target, the run, the last seven days and the khatm in progress.
/// Tap for the Reading screen.
///
/// Its numbers are the home-screen widget's day ([GlanceSnapshot.dayFor]),
/// so the card, the widget and the reader bar's "Today 2/5" never disagree;
/// and it is laid out as the medium widget, one look in and out of the app.
class TodayCard extends ConsumerWidget {
  const TodayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final day = GlanceSnapshot.dayFor(ref.watch(glanceInputsProvider), glanceFormatOf(context));
    final khatm = day.khatm;
    return Semantics(
      button: true,
      label: day.say,
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(RubricRadius.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => AppRoutes.reading(context),
          highlightColor: c.surfaceRaised,
          child: Padding(
            padding: const EdgeInsets.all(RubricSpace.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(l.yourReading, style: RubricText.label.weighted(500).copyWith(color: c.ink)),
                    ),
                    Icon(Icons.chevron_right, color: c.inkSecondary),
                  ],
                ),
                const SizedBox(height: RubricSpace.s2),
                Row(
                  children: [
                    glanceRing(day.ring),
                    const SizedBox(width: RubricSpace.s4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(day.run, style: RubricText.caption.weighted(500).copyWith(color: c.ink)),
                          const SizedBox(height: RubricSpace.s3),
                          WeekBars(
                            pages: day.bars.pages,
                            levels: day.bars.levels,
                            labels: day.bars.labels,
                            goal: day.bars.goal,
                            height: 56,
                            counts: false,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (khatm != null) ...[
                  const SizedBox(height: RubricSpace.s4),
                  MeterBar(fill: khatm.fill, label: l.khatmSection, text: khatm.text, detail: khatm.detail),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The ring of a glance day, as the TodayCard and the widget's mocks draw it.
ProgressRing glanceRing(GlanceRing ring, {double size = ChartTokens.ringSize}) => ProgressRing(
      read: ring.read,
      target: ring.target,
      center: ring.center,
      caption: ring.caption,
      done: ring.done,
      size: size,
    );
