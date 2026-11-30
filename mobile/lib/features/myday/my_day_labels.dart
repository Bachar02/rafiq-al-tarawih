import 'package:intl/intl.dart' show DateFormat;

import '../../data/day_tasks.dart';
import '../../l10n/l10n.dart';
import '../prayer/prayer_controller.dart' show prayerName;

/// The offsets a task can take around a prayer, in minutes (negative:
/// before it), as the editor offers them.
const taskOffsets = [-120, -90, -60, -45, -30, -20, -15, -10, -5, 0, 5, 10, 15, 20, 30, 45, 60, 90, 120, 180];

/// "15 min after Fajr", "10 min before Maghrib", "At Isha".
String prayerTimingLabel(AppLocalizations l, PrayerTiming timing) {
  final name = prayerName(l, timing.prayer);
  final m = timing.minutes;
  if (m == 0) return l.taskAtPrayer(name);
  return m > 0 ? l.taskAfterPrayer(m, name) : l.taskBeforePrayer(-m, name);
}

/// "15 min after", "At the prayer time", "10 min before": an offset alone.
String taskOffsetLabel(AppLocalizations l, int minutes) {
  if (minutes == 0) return l.taskAtPrayerTime;
  return minutes > 0 ? l.taskMinutesAfter(minutes) : l.taskMinutesBefore(-minutes);
}

/// [weekday] (1 Monday..7 Sunday), short, in [locale].
String weekdayShort(String locale, int weekday) => DateFormat.E(locale).format(DateTime(2024, 1, weekday));

/// "Every day", "Mon, Wed, Fri" (from [firstDay]), "Once, Tue 3 Dec".
/// Uses the date symbols the screens load: not for a notification.
String repeatLabel(AppLocalizations l, TaskRepeat repeat, {int firstDay = DateTime.monday}) => switch (repeat) {
      EveryDay() => l.taskEveryDay,
      OnWeekdays(:final days) => days.length == 7
          ? l.taskEveryDay
          : [
              for (var i = 0; i < 7; i++)
                if (days.contains((firstDay - 1 + i) % 7 + 1)) weekdayShort(l.localeName, (firstDay - 1 + i) % 7 + 1),
            ].join(', '),
      Once(:final day) => l.taskOnceOn(DateFormat.MMMEd(l.localeName).format(day)),
    };
