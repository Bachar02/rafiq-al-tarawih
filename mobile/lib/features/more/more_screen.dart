import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/components/settings_group.dart';
import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../data/khatm.dart';
import '../../l10n/l10n.dart';
import '../adhkar/adhkar_controller.dart';
import '../khatm/khatm_screen.dart' show khatmTimeLine;
import '../myday/my_day_screen.dart' show todaysTasks;
import '../prayer/prayer_controller.dart';
import '../prayer/prayer_screen.dart' show clockLabel;
import '../heart/heart_card.dart';
import '../heart/heart_controller.dart' show heartShownProvider;
import '../progress/today_card.dart';
import '../reader/reading_session.dart' show planPagesReadOn;

/// Everything that is not the text itself: the heart (PLAN.md §46) and
/// today's reading first (the TodayCard, PLAN.md §45), then prayer times and the adhan, My Day, the
/// adhkar, the duas, translation and tafsir, the khatm planner and settings.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final plan = ref.watch(khatmProvider.select((b) => b.active));
    final pending = ref.watch(readingSessionProvider.select((s) => s.pending));
    final clock = ref.read(clockProvider)();
    final now = adhkarNow(clock);
    // The next prayer, once a place is known.
    final next = prayerTimetable(ref.watch(prayerSettingsProvider), clock, ref.watch(wallClockProvider))?.next;
    final anyTask = ref.watch(dayTasksProvider.select((b) => b.tasks.isNotEmpty));
    final today = todaysTasks(ref);
    final done = today.where((t) => t.done).length;
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, title: Text(l.navMore)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(RubricSpace.gutter, 0, RubricSpace.gutter, RubricSpace.s8),
        children: [
          const SizedBox(height: RubricSpace.s2),
          // The heart above the reading (PLAN.md §46), unless hidden.
          if (ref.watch(heartShownProvider)) ...[
            const HeartCard(),
            const SizedBox(height: RubricSpace.s3),
          ],
          const TodayCard(),
          const SizedBox(height: RubricSpace.s4),
          RubricGroup(
            children: [
              RubricRow(
                label: l.prayerTimes,
                detail: next == null
                    ? l.prayerTimesDetail
                    : l.prayerNext(prayerName(l, next.prayer), clockLabel(context, next.at)),
                trailing: Icon(Icons.chevron_right, color: c.inkSecondary),
                onTap: () => AppRoutes.prayer(context),
              ),
              RubricRow(
                label: l.myDay,
                detail: !anyTask
                    ? l.myDayDetail
                    : today.isEmpty
                        ? l.myDayNothingToday
                        : l.myDayProgress(done, today.length),
                trailing: Icon(Icons.chevron_right, color: c.inkSecondary),
                onTap: () => AppRoutes.myDay(context),
              ),
              RubricRow(
                label: l.adhkar,
                // What this time of day calls for, else what is there.
                detail: now == null ? l.adhkarDetail : l.adhkarNowDetail(collectionTitle(l, now)),
                trailing: Icon(Icons.chevron_right, color: c.inkSecondary),
                onTap: () => AppRoutes.adhkar(context),
              ),
              RubricRow(
                label: l.duas,
                detail: l.duasDetail,
                trailing: Icon(Icons.chevron_right, color: c.inkSecondary),
                onTap: () => AppRoutes.duas(context),
              ),
              RubricRow(
                label: l.translationAndTafsir,
                detail: l.translationAndTafsirDetail,
                trailing: Icon(Icons.chevron_right, color: c.inkSecondary),
                // Opens at the ayah the reader is on.
                onTap: () => AppRoutes.study(context, verseId: ref.read(readingPositionProvider)),
              ),
              RubricRow(
                label: l.khatmPlanner,
                // A plan running: today's part of it and how long is left
                // (the khatm's place since it left Bookmarks, PLAN.md §45).
                detail: plan == null
                    ? l.khatmPlannerDetail
                    : '${l.todayProgress(planPagesReadOn(plan, pending, clock), plan.todayTarget(dateOnly(clock)))} · '
                        '${khatmTimeLine(l, plan, dateOnly(clock))}',
                trailing: Icon(Icons.chevron_right, color: c.inkSecondary),
                onTap: () => AppRoutes.khatm(context),
              ),
              RubricRow(
                label: l.settings,
                trailing: Icon(Icons.chevron_right, color: c.inkSecondary),
                onTap: () => AppRoutes.settings(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
