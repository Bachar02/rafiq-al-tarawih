/// Every notification id the app uses, in one table (PLAN.md §42.3).
///
/// Android knows a notification, and the alarm that brings it, by its id:
/// two kinds sharing an id replace or cancel each other. Each kind owns a
/// range here, checked disjoint by a test; a new kind adds a row. The values
/// never change: alarms already pending on a phone carry over an update.
library;

import 'package:flutter/foundation.dart' show immutable;

/// [count] ids from [first].
@immutable
class IdRange {
  const IdRange(this.name, this.first, this.count);

  final String name;
  final int first;
  final int count;

  int get last => first + count - 1;

  bool contains(int id) => id >= first && id <= last;

  bool overlaps(IdRange other) => first <= other.last && other.first <= last;

  @override
  String toString() => '$name $first–$last';
}

/// The daily reading reminder: a week of them, with room to spare.
const readingIdBase = 0;
const readingIdCount = 16;

/// Dhikr ids, where the plugin schedules them (not Android): [dhikrIdBase] +
/// the hour's place in a cycle of [dhikrIdCycle] hours (about three weeks),
/// so each hour scheduled ahead has its own id. On Android these ids only
/// name what flutter_local_notifications scheduled up to 0.8, cancelled
/// once: the app's own code now shows the dhikr ([dhikrCardId]).
const dhikrIdBase = 1000;
const dhikrIdCycle = 500;

/// The dhikr notification posted by the app's own Android code
/// (android/.../Dhikr.kt, `DhikrNotification.ID`).
const dhikrCardId = 1500;

/// Adhan ids: [adhanIdBase] + a slot (a day's prayer), below [adhanIdBase] +
/// [adhanIdCycle]. The last id is the adhan's test.
const adhanIdBase = 2000;
const adhanIdCycle = 500;
const adhanTestId = adhanIdBase + adhanIdCycle - 1;

/// Notes (PLAN.md §42, Phase C): Al-Kahf on Fridays, encouragement. Two a
/// day at most, a fortnight ahead, with room to spare.
const noteIdBase = 3000;
const noteIdCount = 48;

/// "An ayah for you today", posted by the app's own Android code
/// (android/.../Ayah.kt, `AyahNotification.ID`): one at a time.
const ayahNoteId = 3100;

/// My Day's task reminders (PLAN.md §42, Phase E): a week of the tasks the
/// user asked to be reminded of, the soonest first.
const taskIdBase = 3200;
const taskIdCount = 64;

/// "Later" pressed on a task or the reading reminder (PLAN.md §44, P2): the
/// same notification again, scheduled by the button's handler. A few at a
/// time; the same notification snoozed again keeps its id.
const laterIdBase = 3300;
const laterIdCount = 8;

/// The prayer times in the notification bar (PLAN.md §53.3), posted by the
/// app's own Android code (android/.../PrayerBar.kt, `PrayerBar.ID`): one,
/// drawn again at each prayer.
const prayerBarId = 3400;

/// The table.
const notificationIdRanges = [
  IdRange('reading', readingIdBase, readingIdCount),
  IdRange('dhikr', dhikrIdBase, dhikrIdCycle),
  IdRange('dhikr card', dhikrCardId, 1),
  IdRange('adhan', adhanIdBase, adhanIdCycle),
  IdRange('notes', noteIdBase, noteIdCount),
  IdRange('ayah', ayahNoteId, 1),
  IdRange('tasks', taskIdBase, taskIdCount),
  IdRange('later', laterIdBase, laterIdCount),
  IdRange('prayer bar', prayerBarId, 1),
];
