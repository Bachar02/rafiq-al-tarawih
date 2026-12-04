/// What is worth celebrating, worked out from what the app already keeps
/// (PLAN.md §42, F3): the counted reading log and the khatm book.
///
/// Nothing here is an event that was recorded: a milestone is recomputed from
/// the data whenever it is asked for, so it cannot drift from it and a
/// restored backup is right at once. Only the ids already celebrated are
/// stored ([CelebrationStore]), so each is said once.
///
/// Pages still waiting for review are not celebrated: they may never be
/// counted.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'khatm.dart';
import 'reading_stats.dart';
import 'reading_store.dart';

/// Something to celebrate, with an id that names it for good.
@immutable
sealed class Milestone {
  const Milestone();

  /// Stable across launches and backups: the same milestone, the same id.
  String get id;
}

/// A run of days with counted reading reached [threshold] days (it is
/// [days] long now: counting several days at once can pass a threshold).
final class RunMilestone extends Milestone {
  const RunMilestone({required this.days, required this.threshold, required this.startedOn});

  final int days;
  final int threshold;

  /// The run's first day: a later run reaching the same length is another
  /// milestone.
  final DateTime startedOn;

  @override
  String get id => 'run:$threshold:${ReadingLog.dayKey(startedOn)}';

  @override
  bool operator ==(Object other) =>
      other is RunMilestone && other.days == days && other.threshold == threshold && other.startedOn == startedOn;

  @override
  int get hashCode => Object.hash(days, threshold, startedOn);

  @override
  String toString() => 'RunMilestone($days days, $threshold from ${ReadingLog.dayKey(startedOn)})';
}

/// A khatm completed with the planner: the [number]th the app keeps.
final class KhatmMilestone extends Milestone {
  const KhatmMilestone({required this.record, required this.number});

  final KhatmRecord record;
  final int number;

  @override
  String get id => 'khatm:${ReadingLog.dayKey(record.startedOn)}:${ReadingLog.dayKey(record.completedOn)}';

  @override
  bool operator ==(Object other) => other is KhatmMilestone && other.record == record && other.number == number;

  @override
  int get hashCode => Object.hash(record, number);

  @override
  String toString() => 'KhatmMilestone($number, $record)';
}

/// The run lengths worth a word; after a year, each further year.
const runThresholds = [3, 7, 14, 30, 60, 100, 365];

/// The largest threshold a run of [days] has reached, or null below the first.
int? runThreshold(int days) {
  if (days >= 365) return days ~/ 365 * 365;
  int? reached;
  for (final t in runThresholds) {
    if (days >= t) reached = t;
  }
  return reached;
}

/// A khatm completed this many days ago or less is still celebrated (the
/// app may not have been opened since); an older one never is, so a long
/// history does not celebrate itself when this feature first arrives.
const khatmCelebratedFor = 7;

/// The milestones true on [now]: khatms first (newest first), then the run.
List<Milestone> milestonesOn(
  DateTime now, {
  required ReadingLog counted,
  required KhatmBook khatm,
}) {
  final today = dateOnly(now);
  final out = <Milestone>[];
  final finished = khatm.finished; // newest first
  for (final (i, record) in finished.indexed) {
    final age = daysBetween(record.completedOn, today);
    if (age < 0 || age > khatmCelebratedFor) continue;
    out.add(KhatmMilestone(record: record, number: finished.length - i));
  }
  final stats = ReadingStats(counted, const ReadingLog(), now);
  final run = stats.currentRun;
  final threshold = runThreshold(run);
  if (threshold != null) {
    out.add(RunMilestone(days: run, threshold: threshold, startedOn: stats.currentRunStart!));
  }
  return out;
}

/// The ids of the milestones already celebrated.
///
/// No readable record (this version's first launch, a backup made before
/// it, or a damaged record) is not "nothing celebrated": the app then marks
/// whatever is already reached as celebrated, without a word
/// ([Celebrations.start]), so a history is never celebrated after the fact.
class CelebrationStore {
  CelebrationStore(this._prefs);

  final SharedPreferences _prefs;

  static const key = 'celebrated.v1';

  /// Ids kept: the oldest go first (by then their milestone is long past).
  static const keep = 200;

  /// Null if there is no readable record.
  List<String>? _load() {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map || json['v'] != 1 || json['ids'] is! List) return null;
      return [
        for (final id in json['ids'] as List)
          if (id is String) id
      ];
    } on FormatException {
      return null;
    }
  }

  /// A readable record exists: celebrations have started on this data.
  bool get started => _load() != null;

  /// Set once the runs reached under the current rule (days in a row only,
  /// PLAN.md §47.9) were marked celebrated: a run the rule change starts on
  /// another day is history, not news. (The rest-day rule's own flag,
  /// `celebrated.runs_with_rest`, is no longer read.)
  static const runsKey = 'celebrated.runs_in_a_row';

  bool get runsMarked => _prefs.getBool(runsKey) ?? false;

  Future<bool> markRuns() => _prefs.setBool(runsKey, true);

  Set<String> celebrated() => (_load() ?? const []).toSet();

  /// Adds [ids], saved; false if they could not be saved.
  Future<bool> add(Iterable<String> ids) {
    final all = [...?_load()];
    for (final id in ids) {
      all
        ..remove(id)
        ..add(id);
    }
    final kept = all.length > keep ? all.sublist(all.length - keep) : all;
    return _prefs.setString(key, jsonEncode({'v': 1, 'ids': kept}));
  }
}
