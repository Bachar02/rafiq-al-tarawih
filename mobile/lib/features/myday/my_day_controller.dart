import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/day_tasks.dart';
import '../../data/khatm.dart' show dateOnly;
import '../../data/reading_store.dart';
import '../notifications/notification_planner.dart';

/// My Day's tasks (PLAN.md §42, Phase E). Every change is saved before it
/// is shown (the reading store's rule): a change that could not be saved
/// returns false and leaves the tasks as they were. Changes are made one
/// at a time, in order.
class DayTasksController extends Notifier<DayTasks> {
  late ReadingStore _store;
  Future<void> _saving = Future.value();

  @override
  DayTasks build() {
    _store = ref.read(readingStoreProvider);
    return _store.dayTasks();
  }

  DateTime get _today => dateOnly(ref.read(clockProvider)());

  /// An id no task has: from the clock, made unique.
  String newId() {
    var n = ref.read(clockProvider)().microsecondsSinceEpoch;
    String id() => 't${n.toRadixString(36)}';
    while (state.byId(id()) != null) {
      n++;
    }
    return id();
  }

  /// [task] added, or in place of the one with its id.
  Future<bool> save(DayTask task) {
    final before = state.byId(task.id);
    return _commit((t) => t.withTask(task, today: _today), reminders: task.remind || (before?.remind ?? false));
  }

  Future<bool> delete(String id) {
    final before = state.byId(id);
    if (before == null) return Future.value(true);
    return _commit((t) => t.withoutTask(id, today: _today), reminders: before.remind);
  }

  /// [id] done (or not) today. A task reminded of today is not reminded
  /// once done.
  Future<bool> setDone(String id, bool done) {
    final task = state.byId(id);
    if (task == null) return Future.value(false);
    return _commit((t) => t.withDone(id, _today, done, today: _today), reminders: task.remind);
  }

  /// [id] done on [day]: Done pressed on its notification (PLAN.md §44,
  /// P2). Done stays done: the same press twice changes nothing.
  Future<bool> markDone(String id, DateTime day) {
    final task = state.byId(id);
    if (task == null || state.isDone(id, day)) return Future.value(true);
    return _commit((t) => t.withDone(id, dateOnly(day), true, today: _today), reminders: task.remind);
  }

  Future<bool> _commit(DayTasks Function(DayTasks) change, {required bool reminders}) {
    final result = _saving.then((_) async {
      final next = change(state);
      if (next == state) return true;
      if (!await _store.saveDayTasks(next)) return false;
      state = next;
      // Forced: the last reminder turned off must still cancel what an
      // earlier run of the app scheduled.
      if (reminders) unawaited(syncTaskReminders(ref, force: true));
      return true;
    });
    _saving = result.then((_) {}, onError: (Object _) {});
    return result;
  }
}

/// The task reminders sent to the phone again (a task, the place or the
/// prayer times changed).
Future<void> syncTaskReminders(Ref ref, {bool force = false}) =>
    ref.read(notificationPlannerProvider).sync(force: force, only: const {NotificationSourceId.tasks});
