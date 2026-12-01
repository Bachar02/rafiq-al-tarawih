/// When reading sessions began (PLAN.md §44, P0): what the reminders learn
/// the user's reading time from. Kept on the phone, in the reading store
/// (`reading_times.v1`), so in the backup.
library;

import 'package:flutter/foundation.dart';

/// The minute a reading session began.
@immutable
class ReadingStart {
  const ReadingStart({required this.at, this.prayer, this.afterPrayer, this.ramadan = false});

  /// Local wall-clock time, to the minute.
  final DateTime at;

  /// The prayer before [at] that day (`Prayer.name`), where a place was set;
  /// [afterPrayer] the minutes since it.
  final String? prayer;
  final int? afterPrayer;

  /// A day of Ramadan (by the app's Hijri date): kept apart, since habits
  /// change for the month.
  final bool ramadan;

  Map<String, Object> toJson() => {
        'at': formatLocalMinute(at),
        if (prayer != null) 'p': prayer!,
        if (afterPrayer != null) 'm': afterPrayer!,
        if (ramadan) 'r': true,
      };

  static ReadingStart? fromJson(Object? json) {
    if (json is! Map) return null;
    final at = parseLocalMinute(json['at']);
    final prayer = json['p'], after = json['m'], ramadan = json['r'];
    if (at == null || (prayer != null && prayer is! String) || (after != null && after is! int)) return null;
    if (ramadan != null && ramadan is! bool) return null;
    return ReadingStart(at: at, prayer: prayer as String?, afterPrayer: after as int?, ramadan: ramadan == true);
  }

  @override
  bool operator ==(Object other) =>
      other is ReadingStart &&
      other.at == at &&
      other.prayer == prayer &&
      other.afterPrayer == afterPrayer &&
      other.ramadan == ramadan;

  @override
  int get hashCode => Object.hash(at, prayer, afterPrayer, ramadan);
}

/// `yyyy-mm-ddThh:mm`, local, no zone: the wall clock the user lives by.
String formatLocalMinute(DateTime t) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${t.year.toString().padLeft(4, '0')}-${two(t.month)}-${two(t.day)}T${two(t.hour)}:${two(t.minute)}';
}

/// [formatLocalMinute] read back; null when not one.
DateTime? parseLocalMinute(Object? raw) {
  if (raw is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$').hasMatch(raw)) return null;
  return DateTime.tryParse(raw);
}

/// The recent session starts, oldest first.
@immutable
class ReadingTimes {
  const ReadingTimes([this.starts = const []]);

  static const empty = ReadingTimes();

  /// The latest sessions kept.
  static const keep = 90;

  /// Ramadan sessions kept beyond [keep], so last Ramadan's habits are
  /// still known when the next one begins.
  static const keepRamadan = 30;

  /// A page read after this long without one begins a new session.
  static const gap = Duration(minutes: 30);

  final List<ReadingStart> starts;

  ReadingStart? get last => starts.isEmpty ? null : starts.last;

  /// With [start] added, then the oldest dropped: the latest [keep], and
  /// the latest [keepRamadan] of Ramadan whatever their age.
  ReadingTimes adding(ReadingStart start) {
    final all = [...starts, start]..sort((a, b) => a.at.compareTo(b.at));
    final latest = all.length > keep ? all.sublist(all.length - keep) : all;
    final ramadanKept = latest.where((s) => s.ramadan).length;
    final older = all.sublist(0, all.length - latest.length).where((s) => s.ramadan).toList();
    final extra = keepRamadan - ramadanKept <= 0
        ? const <ReadingStart>[]
        : older.sublist(older.length - (keepRamadan - ramadanKept).clamp(0, older.length));
    return ReadingTimes(List.unmodifiable([...extra, ...latest]));
  }

  /// The sessions that began from [from] (inclusive) to [to] (exclusive).
  Iterable<ReadingStart> between(DateTime from, DateTime to) =>
      starts.where((s) => !s.at.isBefore(from) && s.at.isBefore(to));

  Map<String, Object> toJson() => {
        'v': 1,
        'starts': [for (final s in starts) s.toJson()],
      };

  /// Null when the record is not one; [dropped] is called when some starts
  /// could not be read (the record is then kept aside by the store).
  static ReadingTimes? fromJson(Object? json, {VoidCallback? dropped}) {
    if (json is! Map || json['v'] != 1 || json['starts'] is! List) return null;
    final out = <ReadingStart>[];
    for (final item in json['starts'] as List) {
      final s = ReadingStart.fromJson(item);
      if (s == null) {
        dropped?.call();
      } else {
        out.add(s);
      }
    }
    out.sort((a, b) => a.at.compareTo(b.at));
    return ReadingTimes(List.unmodifiable(out));
  }

  @override
  bool operator ==(Object other) => other is ReadingTimes && listEquals(other.starts, starts);

  @override
  int get hashCode => Object.hashAll(starts);
}
