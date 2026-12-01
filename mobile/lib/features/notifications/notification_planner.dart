import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/khatm.dart' show dateOnly;
import '../adhkar/dhikr_reminders.dart' show DhikrSource;
import '../myday/task_source.dart';
import '../prayer/adhan_sync.dart' show AdhanSource;
import '../progress/reminder.dart' show ReadingReminderSource;
import 'ayah_source.dart';
import 'notes_source.dart';
import 'notify_journal.dart';
import 'notification_policy.dart';

export 'notification_policy.dart';

/// One kind of notification: what it wants scheduled now (PLAN.md §42.3).
/// Pure of scheduling: the planner decides whether and how it reaches the
/// phone.
abstract interface class NotificationSource {
  NotificationSourceId get id;

  /// Turned on (and able to show something): when off since the app
  /// started, the phone's notifications are left alone.
  bool get isOn;

  SourceOutput plan(PlanContext context);
}

/// Keeps the phone's notifications in step with the app, for every kind at
/// once (PLAN.md §42.3). Each source says what it wants; the planner owns
/// the rest, once for all:
/// - one queue per source (two schedulings of a kind never interleave; kinds
///   have their own ids, so a long adhan scheduling never holds up another);
/// - the change check: a source whose output did not change is not sent
///   again, except a rule (the dhikr, the ayah), sent again once a day;
/// - [sync] with `force` sends whatever this run sent before (after a
///   restore, or when the user turns something on or off);
/// - off since the app started: nothing is sent (turning off sends);
/// - the Taraweeh quiet, one for all sources ([taraweeh]);
/// - a pause the user asked for (PLAN.md §44, D5): nothing until it ends,
///   except the adhan unless the user paused it too;
/// - the alarm budget ([AlarmBudget]);
/// - a source that fails never stops another, and never throws to the app.
class NotificationPlanner {
  NotificationPlanner(this._ref, {List<NotificationSource>? sources})
      : sources = sources ??
            [
              ReadingReminderSource(_ref),
              DhikrSource(_ref),
              AdhanSource(_ref),
              NotesSource(_ref),
              AyahSource(_ref),
              TaskSource(_ref),
            ];

  final Ref _ref;
  final List<NotificationSource> sources;

  /// Taraweeh mode keeps the adhan silent and the dhikr away this long: the
  /// microphone is listening to the imam, and nothing may cover his ayah.
  static const taraweehQuiet = Duration(hours: 3);

  DateTime? _quietUntil;
  final _sent = <NotificationSourceId, SourceOutput>{};
  final _sentOn = <NotificationSourceId, DateTime>{};
  final _queues = <NotificationSourceId, Future<void>>{};

  DateTime get _now => _ref.read(clockProvider)();

  /// The context sources plan in now. [exact]: whether Android lets alarms
  /// come on the minute (asked of the phone once per scheduling).
  PlanContext context({required bool exact}) {
    final quiet = _quietUntil;
    final now = _now;
    return PlanContext(now: now, exact: exact, quietUntil: quiet != null && quiet.isAfter(now) ? quiet : null);
  }

  NotificationSource source(NotificationSourceId id) => sources.firstWhere((s) => s.id == id);

  /// Sends what changed, for [only] these sources (all by default).
  /// [force]: send whatever this run sent before, changed or not. Completes
  /// when every source asked has been dealt with. Never throws.
  Future<void> sync({bool force = false, Set<NotificationSourceId>? only}) {
    // What came of the notifications so far (PLAN.md §44): first in the
    // log's queue, never holding up a scheduling.
    // The shade first: the sources below may withdraw what is in it.
    final shade = _shade();
    unawaited(_log((log) => log.refresh(shade: shade)));
    return Future.wait([
      for (final s in sources)
        if (only == null || only.contains(s.id)) _enqueue(s, force),
    ]);
  }

  /// The ids still in the shade, asked of the phone before any scheduling
  /// (the phone answers in order); null when it cannot say.
  Future<Set<int>?> _shade() async {
    try {
      return await _ref.read(remindersProvider).shownIds();
    } catch (_) {
      return null;
    }
  }

  /// The notification log, when the app has one: it must never stop a
  /// scheduling, so its failures are reported and go no further.
  Future<void> _log(Future<void> Function(NotifyLogController log) step) async {
    try {
      await step(_ref.read(notifyLogProvider.notifier));
    } catch (e, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack, library: 'notification log'));
    }
  }

  /// Taraweeh mode began (or ended): quiet for [taraweehQuiet] (or no more).
  Future<void> taraweeh({required bool on}) {
    _quietUntil = on ? _now.add(taraweehQuiet) : null;
    return sync();
  }

  Future<void> _enqueue(NotificationSource source, bool force) {
    final next = (_queues[source.id] ?? Future.value()).then((_) => _syncOne(source, force));
    _queues[source.id] = next;
    return next;
  }

  Future<void> _syncOne(NotificationSource source, bool force) async {
    try {
      final id = source.id;
      if (!force && !source.isOn && !_sent.containsKey(id)) return;
      final reminders = _ref.read(remindersProvider);
      final exact = !source.isOn || await reminders.canScheduleExact();
      final next = AlarmBudget.fit(id, _paused(id, source.plan(context(exact: exact))));
      final today = dateOnly(_now);
      final rule = next is RuleOutput || next is AyahRuleOutput;
      final unchanged = _sent[id] == next && (!rule || next.isEmpty || _sentOn[id] == today);
      if (!force && unchanged) return;
      switch (next) {
        case ScheduledOutput(:final kind, reminders: final list, :final channelName):
          await reminders.replace(list, channelName: channelName, kind: kind);
          await _log((log) => log.sent(kind, list));
        case RuleOutput(:final plan, :final channelName, :final closeLabel):
          await reminders.scheduleDhikr(plan, channelName: channelName, closeLabel: closeLabel);
        case AyahRuleOutput(:final plan, :final channelName):
          await reminders.scheduleAyahs(plan, channelName: channelName);
      }
      _sent[id] = next;
      _sentOn[id] = today;
    } catch (e, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: e, stack: stack, library: 'notifications (${source.id.name})'),
      );
    }
  }

  /// [output] without what falls in the user's pause (PLAN.md §44, D5): the
  /// lists keep what comes after it, the rules the phone follows are quiet
  /// until it ends. The adhan keeps its times unless the user paused it too.
  SourceOutput _paused(NotificationSourceId id, SourceOutput output) {
    final settings = _ref.read(settingsProvider);
    final until = settings.pausedUntil;
    if (until == null || !settings.pausedAt(_now)) return output;
    if (id == NotificationSourceId.adhan && settings.pauseKeepsAdhan) return output;
    return switch (output) {
      ScheduledOutput(:final kind, :final reminders, :final channelName) => ScheduledOutput(
          kind,
          [
            for (final r in reminders)
              if (r.at.isAfter(until)) r
          ],
          channelName: channelName,
        ),
      RuleOutput(:final plan, :final channelName, :final closeLabel) =>
        plan.isOff ? output : RuleOutput(plan.quietTill(until), channelName: channelName, closeLabel: closeLabel),
      AyahRuleOutput(:final plan, :final channelName) =>
        plan.isOff ? output : AyahRuleOutput(plan.quietTill(until), channelName: channelName),
    };
  }

  /// For tests: what was last sent for [id] in this run.
  @visibleForTesting
  SourceOutput? sent(NotificationSourceId id) => _sent[id];
}
