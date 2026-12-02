import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/prayer/prayer_times.dart';
import '../../data/khatm.dart' show dateOnly;
import '../../data/notify_inbox.dart' show InboxEntry, NotifyAction;
import '../../data/notify_log.dart';
import '../../data/reading_store.dart' show ReadingLog;
import '../../data/reading_times.dart';
import '../../services/reminders.dart';
import 'notification_planner.dart' show NotificationSourceId;

/// What became of each notification (PLAN.md §44, P0).
final notifyLogProvider = NotifierProvider<NotifyLogController, NotifyLog>(NotifyLogController.new);

/// When reading sessions began (PLAN.md §44, P0).
final readingTimesProvider = NotifierProvider<ReadingTimesController, ReadingTimes>(ReadingTimesController.new);

/// Keeps the notification log: what the planner sent, what the phone
/// delivered, what was tapped, and whether what each was for happened.
///
/// Every change goes through one queue, so a tap arriving while the planner
/// records a scheduling never loses either. A failed save is not an error:
/// the next change saves everything again. Nothing here may stop a
/// notification from being scheduled or a tap from opening its screen.
class NotifyLogController extends Notifier<NotifyLog> {
  Future<void> _queue = Future.value();

  @override
  NotifyLog build() => ref.read(readingStoreProvider).notifyLog();

  DateTime get _now => ref.read(clockProvider)();

  /// The planner scheduled [reminders] for [kind] (the adhan is not logged).
  Future<void> sent(ReminderKind kind, List<Reminder> reminders) {
    final logged = switch (kind) {
      ReminderKind.reading => NotifyKind.reading,
      ReminderKind.note => NotifyKind.note,
      ReminderKind.task => NotifyKind.task,
      ReminderKind.adhan => null,
    };
    if (logged == null) return Future.value();
    // Every reminder, in the order the phone gives them ids (reading, notes
    // and tasks all set a topic; one without would keep its place empty).
    final planned = [for (final r in reminders) PlannedNote(r.topic ?? '', _minute(r.at), r.wording)];
    return _step((log) async => log.sending(logged, planned, _now));
  }

  /// Before the planner plans: what the phone delivered and saw, the outcomes
  /// whose window has passed, and what is too old.
  /// [shade]: the ids in the shade, asked for before the planner schedules
  /// anything (else asked now).
  Future<void> refresh({Future<Set<int>?>? shade}) => _step((log) async {
        final reminders = ref.read(remindersProvider);
        final events = await reminders.takeEvents();
        final now = _now;
        var next = _apply(log, events).settled(now);
        if (next.entries.any((e) => !e.resolved && !now.isBefore(e.at.add(NotifyLog.window)))) {
          Set<String>? shown;
          try {
            final ids = await (shade ?? reminders.shownIds());
            shown = ids == null ? null : shownKeys(next, ids);
          } catch (_) {
            shown = null;
          }
          next = next.resolved(now, followed: followed, shown: shown);
        }
        return next.pruned(now);
      });

  /// A notification was tapped: [payload] as the phone gave it (tag and all).
  Future<void> tapped(String payload) => _step((log) async {
        final now = _now;
        final route = payloadRoute(payload);
        if (payloadTag(payload) case final tag?) return log.opened(tag, now);
        if (ayahPayloadVerse(route) != null) {
          // The ayah's tap carries no tag: what Android's side posted first.
          final events = await ref.read(remindersProvider).takeEvents();
          return _apply(log, events).openedLatest(NotifyTopic.ayah, now);
        }
        if (route == dhikrPayload) return log.dhikrCounted(ReadingLog.dayKey(now), opened: 1);
        return log;
      });

  /// The user paused reminders until [until] (P3: a run passes over it).
  Future<void> paused(DateTime until) => _step((log) async => log.pausedFrom(_now, until));

  /// The user resumed before the pause's end.
  Future<void> resumed() => _step((log) async => log.resumedAt(_now));

  /// The app came on screen: when it last was before, or null.
  DateTime? shown() {
    final before = state.lastShown;
    unawaited(_step((log) async => log.shownAt(_now)));
    return before;
  }

  /// Forget (PLAN.md §44, D13): the log emptied, saved.
  Future<void> forget() => _step((log) async => NotifyLog.empty);

  /// The daily ayah's question was asked now (D14).
  Future<void> ayahAsked() => _step((log) async => log.ayahAsked(_now));

  /// A button pressed on a notification (P2), as the inbox gave it.
  Future<void> acted(InboxEntry e) => _step((log) async => log.acted(e.key, e.action, e.at));

  /// Whether what [e] was for happened within [NotifyLog.window] (PLAN.md
  /// §44, D10): the act, not the tap.
  bool followed(NotifyEntry e) {
    final end = e.at.add(NotifyLog.window);
    bool read() => ref.read(readingTimesProvider).between(e.at, end).isNotEmpty;
    bool opened() => e.openedAt != null && e.openedAt!.isBefore(end);
    final topic = e.topic;
    if (topic.startsWith(NotifyTopic.taskPrefix)) {
      final id = topic.substring(NotifyTopic.taskPrefix.length);
      return e.action == NotifyAction.done || ref.read(dayTasksProvider).isDone(id, dateOnly(e.at));
    }
    return switch (topic) {
      NotifyTopic.reading || NotifyTopic.run || NotifyTopic.back || NotifyTopic.lastTen => read(),
      NotifyTopic.kahf => read() && _kahfReadOn(dateOnly(e.at)),
      _ => opened(),
    };
  }

  bool _kahfReadOn(DateTime day) {
    final quran = ref.read(quranProvider);
    final first = quran.pageOf(quran.verseId(18, 1)!), last = quran.pageOf(quran.verseId(18, 110)!);
    final pages = {
      ...ref.read(readingProgressProvider).on(day),
      ...ref.read(readingSessionProvider).pending.on(day),
    };
    return pages.any((p) => p >= first && p <= last);
  }

  /// The keys of the notifications whose [ids] are still in the shade:
  /// each kind's ids were given in the order of its last scheduling.
  static Set<String> shownKeys(NotifyLog log, Set<int> ids) {
    Iterable<int> places(int base, int count) => [
          for (final id in ids)
            if (id >= base && id < base + count) id - base
        ];
    NotifyEntry? ayah;
    for (final e in log.entries) {
      if (e.topic == NotifyTopic.ayah) ayah = e;
    }
    return {
      ...log.keysAt(NotifyKind.reading, places(readingIdBase, readingIdCount)),
      ...log.keysAt(NotifyKind.note, places(noteIdBase, noteIdCount)),
      ...log.keysAt(NotifyKind.task, places(taskIdBase, taskIdCount)),
      // The ayah: one at a time, the latest delivered.
      if (ids.contains(ayahNoteId) && ayah != null) ayah.key,
    };
  }

  static NotifyLog _apply(NotifyLog log, List<NativeNotifyEvent> events) {
    for (final e in events) {
      log = switch (e.kind) {
        NativeNotifyEvent.ayahPosted => log.delivered(NotifyTopic.ayah, _minute(e.at)),
        NativeNotifyEvent.ayahDismissed => log.dismissedLatest(NotifyTopic.ayah, e.at),
        NativeNotifyEvent.dhikrShown => log.dhikrCounted(ReadingLog.dayKey(e.at), shown: 1),
        NativeNotifyEvent.dhikrClosed => log.dhikrCounted(ReadingLog.dayKey(e.at), closed: 1),
        _ => log,
      };
    }
    return log;
  }

  static DateTime _minute(DateTime t) => DateTime(t.year, t.month, t.day, t.hour, t.minute);

  Future<void> _step(Future<NotifyLog> Function(NotifyLog log) change) {
    final next = _queue.then((_) async {
      if (!ref.mounted) return;
      final before = state;
      final after = await change(before);
      if (!ref.mounted || identical(after, before) || after == before) return;
      state = after;
      if (!await ref.read(readingStoreProvider).saveNotifyLog(after)) {
        debugPrint('notification log: not saved (saved again with the next change)');
      }
    }).catchError((Object e, StackTrace stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack, library: 'notification log'));
    });
    _queue = next;
    return next;
  }
}

/// Records when reading sessions begin: a page read after [ReadingTimes.gap]
/// without one (PLAN.md §44, P0). With the prayer before it, where a place
/// is set, and whether it was a day of Ramadan.
class ReadingTimesController extends Notifier<ReadingTimes> {
  DateTime? _lastPage;

  @override
  ReadingTimes build() => ref.read(readingStoreProvider).readingTimes();

  /// A page was read at [now] (it stayed on screen long enough).
  void pageRead(DateTime now) {
    final last = _lastPage ?? state.last?.at;
    _lastPage = now;
    if (last != null && !now.isBefore(last) && now.difference(last) < ReadingTimes.gap) return;
    final firstToday = state.last == null || dateOnly(state.last!.at) != dateOnly(now);
    state = state.adding(startAt(now));
    // The day's first reading, in the open app: the day's reading reminder
    // and reading notes are withdrawn now, not when the app is next hidden
    // (PLAN.md §44, D11).
    if (firstToday) {
      unawaited(ref
          .read(notificationPlannerProvider)
          .sync(only: const {NotificationSourceId.reading, NotificationSourceId.notes}));
    }
    unawaited(ref.read(readingStoreProvider).saveReadingTimes(state).then((ok) {
      if (!ok) debugPrint('reading times: not saved (saved again with the next session)');
    }));
  }

  /// Forget (PLAN.md §44, D13): no session remembered, saved.
  Future<void> forget() async {
    _lastPage = null;
    state = ReadingTimes.empty;
    if (!await ref.read(readingStoreProvider).saveReadingTimes(state)) {
      debugPrint('reading times: not saved (saved again with the next session)');
    }
  }

  /// The session start at [now]: to the minute, after which prayer.
  ReadingStart startAt(DateTime now) {
    final at = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    final dayOf = ref.read(dayContextProvider);
    final wallClock = ref.read(wallClockProvider);
    final today = dayOf(dateOnly(at));
    ({Prayer prayer, DateTime at})? before;
    if (today.prayer case final times?) {
      for (final p in Prayer.called) {
        final t = wallClock(times.at(p));
        if (!t.isAfter(at)) before = (prayer: p, at: t);
      }
      // Before Fajr: after yesterday's Isha.
      if (before == null) {
        final yesterday = dayOf(DateTime(at.year, at.month, at.day - 1)).prayer;
        if (yesterday != null) before = (prayer: Prayer.isha, at: wallClock(yesterday.at(Prayer.isha)));
      }
    }
    return ReadingStart(
      at: at,
      prayer: before?.prayer.name,
      afterPrayer: before == null ? null : at.difference(before.at).inMinutes,
      ramadan: today.isRamadan,
    );
  }
}
