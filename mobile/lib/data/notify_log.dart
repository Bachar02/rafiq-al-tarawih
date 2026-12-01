/// What became of each notification (PLAN.md §44, P0): what was delivered,
/// whether it was opened, and whether what it was for happened. The
/// reminders learn from it; nothing leaves the phone. Kept in the reading
/// store (`notify_log.v1`), so in the backup.
///
/// Pure: the planner and the app feed it, the store saves it.
library;

import 'package:flutter/foundation.dart';

import 'notify_inbox.dart' show NotifyAction;
import 'reading_stats.dart' show PauseSpan;
import 'wordings.dart' show WordingRecord;
import 'reading_times.dart' show formatLocalMinute, parseLocalMinute;

/// Topics: what a notification is about. A task's is `task:<id>`.
abstract final class NotifyTopic {
  static const reading = 'reading';
  static const kahf = 'kahf';
  static const ramadan = 'ramadan';
  static const lastTen = 'lastTen';
  static const run = 'run';
  static const back = 'back';
  static const ayah = 'ayah';
  static const taskPrefix = 'task:';

  static String task(String id) => '$taskPrefix$id';

  /// The kind a topic belongs to, as the log's outbox and summary group it.
  static NotifyKind kindOf(String topic) => switch (topic) {
        reading => NotifyKind.reading,
        ayah => NotifyKind.ayah,
        _ when topic.startsWith(taskPrefix) => NotifyKind.task,
        _ => NotifyKind.note,
      };
}

/// The kinds the log keeps (the adhan is not logged: it never adapts).
enum NotifyKind { reading, note, task, ayah }

/// A notification's key: its topic and its minute. Two of a topic never
/// share a minute.
String notifyKey(String topic, DateTime at) => '$topic@${formatLocalMinute(at)}';

/// The topic and minute of a [notifyKey]; null when not one.
({String topic, DateTime at})? parseNotifyKey(String key) {
  final i = key.lastIndexOf('@');
  if (i <= 0) return null;
  final at = parseLocalMinute(key.substring(i + 1));
  return at == null ? null : (topic: key.substring(0, i), at: at);
}

/// A notification planned ahead, not due yet.
@immutable
class PlannedNote {
  const PlannedNote(this.topic, this.at, [this.wording]);

  final String topic;
  final DateTime at;

  /// The wording it uses (P5).
  final String? wording;

  String get key => notifyKey(topic, at);

  Map<String, Object> toJson() => {'t': topic, 'at': formatLocalMinute(at), if (wording != null) 'w': wording!};

  static PlannedNote? fromJson(Object? json) {
    if (json is! Map || json['t'] is! String || (json['w'] != null && json['w'] is! String)) return null;
    final at = parseLocalMinute(json['at']);
    return at == null ? null : PlannedNote(json['t'] as String, at, json['w'] as String?);
  }

  @override
  bool operator ==(Object other) =>
      other is PlannedNote && other.topic == topic && other.at == at && other.wording == wording;

  @override
  int get hashCode => Object.hash(topic, at, wording);
}

/// A notification that was delivered, and what came of it.
@immutable
class NotifyEntry {
  const NotifyEntry({
    required this.topic,
    required this.at,
    this.openedAt,
    this.action,
    this.followed,
    this.stillShown,
    this.dismissed = false,
    this.wording,
  });

  final String topic;

  /// The wording it used (P5).
  final String? wording;

  /// When it was due (delivered then, or within Android's window).
  final DateTime at;

  /// When it was tapped.
  final DateTime? openedAt;

  /// A button pressed on it (P2: `done`, `later`, `notToday`).
  final String? action;

  /// Whether what it was for happened within [NotifyLog.window]; null until
  /// that is known.
  final bool? followed;

  /// Still in the shade when [followed] was settled (never tapped, never
  /// swiped away). Null where unknown.
  final bool? stillShown;

  /// Swiped away: known only where the app posts it itself (the ayah).
  final bool dismissed;

  String get key => notifyKey(topic, at);

  NotifyKind get kind => NotifyTopic.kindOf(topic);

  bool get resolved => followed != null;

  NotifyEntry copyWith({DateTime? openedAt, String? action, bool? followed, bool? stillShown, bool? dismissed}) =>
      NotifyEntry(
        topic: topic,
        at: at,
        openedAt: openedAt ?? this.openedAt,
        action: action ?? this.action,
        followed: followed ?? this.followed,
        stillShown: stillShown ?? this.stillShown,
        dismissed: dismissed ?? this.dismissed,
        wording: wording,
      );

  Map<String, Object> toJson() => {
        't': topic,
        'at': formatLocalMinute(at),
        if (openedAt != null) 'o': formatLocalMinute(openedAt!),
        if (action != null) 'a': action!,
        if (followed != null) 'f': followed!,
        if (stillShown != null) 's': stillShown!,
        if (dismissed) 'd': true,
        if (wording != null) 'w': wording!,
      };

  static NotifyEntry? fromJson(Object? json) {
    if (json is! Map || json['t'] is! String) return null;
    final at = parseLocalMinute(json['at']);
    final opened = json['o'] == null ? null : parseLocalMinute(json['o']);
    final action = json['a'], followed = json['f'], shown = json['s'], dismissed = json['d'], wording = json['w'];
    if (at == null || (json['o'] != null && opened == null)) return null;
    if ((action != null && action is! String) ||
        (followed != null && followed is! bool) ||
        (shown != null && shown is! bool) ||
        (dismissed != null && dismissed is! bool) ||
        (wording != null && wording is! String)) {
      return null;
    }
    return NotifyEntry(
      topic: json['t'] as String,
      at: at,
      openedAt: opened,
      action: action as String?,
      followed: followed as bool?,
      stillShown: shown as bool?,
      dismissed: dismissed == true,
      wording: wording as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is NotifyEntry &&
      other.topic == topic &&
      other.at == at &&
      other.openedAt == openedAt &&
      other.action == action &&
      other.followed == followed &&
      other.stillShown == stillShown &&
      other.dismissed == dismissed &&
      other.wording == wording;

  @override
  int get hashCode => Object.hash(topic, at, openedAt, action, followed, stillShown, dismissed, wording);
}

/// A day of dhikr reminders: how many came, how many cards were closed (a
/// tap on the card), how many notifications opened the adhkar.
@immutable
class DhikrDay {
  const DhikrDay({this.shown = 0, this.closed = 0, this.opened = 0});

  final int shown;
  final int closed;
  final int opened;

  DhikrDay plus({int shown = 0, int closed = 0, int opened = 0}) =>
      DhikrDay(shown: this.shown + shown, closed: this.closed + closed, opened: this.opened + opened);

  List<int> toJson() => [shown, closed, opened];

  static DhikrDay? fromJson(Object? json) {
    if (json is! List || json.length != 3 || json.any((v) => v is! int || v < 0)) return null;
    return DhikrDay(shown: json[0] as int, closed: json[1] as int, opened: json[2] as int);
  }

  @override
  bool operator ==(Object other) =>
      other is DhikrDay && other.shown == shown && other.closed == closed && other.opened == opened;

  @override
  int get hashCode => Object.hash(shown, closed, opened);
}

/// The log: the delivered notifications (oldest first), the plan still
/// ahead by kind (the outbox), and the dhikr's days.
@immutable
class NotifyLog {
  const NotifyLog({
    this.entries = const [],
    this.outbox = const {},
    this.dhikr = const {},
    this.sent = const {},
    this.pauses = const [],
    this.lastShown,
    this.ayahAskedAt,
  });

  /// Pauses kept: enough for a year of runs.
  static const maxPauses = 30;

  static const empty = NotifyLog();

  /// Each wording's record (P5): delivered by [now] and settled, followed,
  /// last used.
  Map<String, WordingRecord> wordingRecords(DateTime now) {
    final out = <String, WordingRecord>{};
    for (final e in entries) {
      final id = e.wording;
      if (id == null || e.at.isAfter(now)) continue;
      final r = out[id] ?? const WordingRecord();
      out[id] = WordingRecord(
        sent: r.sent + (e.resolved ? 1 : 0),
        followed: r.followed + (e.followed == true ? 1 : 0),
        lastUsed: r.lastUsed == null || e.at.isAfter(r.lastUsed!) ? e.at : r.lastUsed,
      );
    }
    return out;
  }

  /// What a notification was for counts if it happened this soon after it
  /// (Duolingo's reward window: a lesson within 2 hours).
  static const window = Duration(hours: 2);

  /// Entries older than this are dropped, and at most [maxEntries] kept.
  static const keepDays = 90;
  static const maxEntries = 600;

  final List<NotifyEntry> entries;
  final Map<NotifyKind, List<PlannedNote>> outbox;

  /// By local day (`yyyy-mm-dd`).
  final Map<String, DhikrDay> dhikr;

  /// The keys of each kind's last scheduling, in the order the phone gave
  /// them ids (the kind's first id, then the next...): Android says which
  /// ids are still in the shade, not which notifications.
  final Map<NotifyKind, List<String>> sent;

  /// The pauses the user asked for (P3, D4: a run passes over them), oldest
  /// first, to the minute.
  final List<PauseSpan> pauses;

  /// When the app was last on screen (P3: "Welcome back").
  final DateTime? lastShown;

  /// When the daily ayah's question was last asked (P3, D14).
  final DateTime? ayahAskedAt;

  /// A pause from [from] to [until] began.
  NotifyLog pausedFrom(DateTime from, DateTime until) {
    final list = [...pauses, (from: _minute(from), to: _minute(until))];
    return _with(pauses: list.length > maxPauses ? list.sublist(list.length - maxPauses) : list);
  }

  /// The pause under way at [now] ended now (resumed before its end).
  NotifyLog resumedAt(DateTime now) {
    final i = pauses.lastIndexWhere((p) => !p.from.isAfter(now) && p.to.isAfter(now));
    if (i < 0) return this;
    return _with(pauses: [
      for (final (j, p) in pauses.indexed) j == i ? (from: p.from, to: _minute(now)) : p,
    ]);
  }

  NotifyLog shownAt(DateTime now) => _with(lastShown: _minute(now));

  NotifyLog ayahAsked(DateTime now) => _with(ayahAskedAt: _minute(now));

  static DateTime _minute(DateTime t) => DateTime(t.year, t.month, t.day, t.hour, t.minute);

  /// The keys of [kind]'s notifications whose places in its last scheduling
  /// are [places] (0 for the kind's first id).
  Set<String> keysAt(NotifyKind kind, Iterable<int> places) {
    final keys = sent[kind] ?? const [];
    return {
      for (final i in places)
        if (i >= 0 && i < keys.length && keys[i].isNotEmpty) keys[i],
    };
  }

  NotifyEntry? entry(String key) {
    for (final e in entries.reversed) {
      if (e.key == key) return e;
    }
    return null;
  }

  /// [kind]'s notifications delivered from [from]: how many, how many were
  /// opened, how many were followed by what they were for, how many were
  /// still in the shade when settled.
  ({int delivered, int opened, int followed, int shown}) countsOf(NotifyKind kind, DateTime from) {
    var delivered = 0, opened = 0, followed = 0, shown = 0;
    for (final e in entries) {
      if (e.kind != kind || e.at.isBefore(from)) continue;
      delivered++;
      if (e.openedAt != null) opened++;
      if (e.followed == true) followed++;
      if (e.stillShown == true) shown++;
    }
    return (delivered: delivered, opened: opened, followed: followed, shown: shown);
  }

  /// The dhikr's days from [from], added up.
  DhikrDay dhikrSince(DateTime from) {
    final first = formatLocalMinute(from).substring(0, 10);
    return dhikr.entries.where((e) => e.key.compareTo(first) >= 0).fold(
        const DhikrDay(), (sum, e) => sum.plus(shown: e.value.shown, closed: e.value.closed, opened: e.value.opened));
  }

  /// What was due by [now] moves from the outbox to the delivered entries.
  NotifyLog settled(DateTime now) {
    final due = <NotifyEntry>[];
    final ahead = <NotifyKind, List<PlannedNote>>{};
    for (final MapEntry(key: kind, value: list) in outbox.entries) {
      final rest = <PlannedNote>[];
      for (final p in list) {
        if (p.at.isAfter(now)) {
          rest.add(p);
        } else {
          due.add(NotifyEntry(topic: p.topic, at: p.at, wording: p.wording));
        }
      }
      if (rest.isNotEmpty) ahead[kind] = List.unmodifiable(rest);
    }
    if (due.isEmpty) return this;
    final known = {for (final e in entries) e.key};
    return _with(entries: [...entries, ...due.where((e) => known.add(e.key))], outbox: ahead);
  }

  /// [kind]'s plan is now [planned]: what was due by [now] is delivered
  /// first, and only what is still ahead is kept.
  NotifyLog sending(NotifyKind kind, List<PlannedNote> planned, DateTime now) {
    final log = settled(now);
    final ahead = [
      for (final p in planned)
        if (p.at.isAfter(now) && p.topic.isNotEmpty) p
    ];
    return log._with(
      outbox: {
        for (final e in log.outbox.entries)
          if (e.key != kind) e.key: e.value,
        if (ahead.isNotEmpty) kind: List.unmodifiable(ahead),
      },
      sent: {
        for (final e in log.sent.entries)
          if (e.key != kind) e.key: e.value,
        if (planned.isNotEmpty) kind: List.unmodifiable([for (final p in planned) p.topic.isEmpty ? '' : p.key]),
      },
    );
  }

  /// A notification delivered by the phone itself (the ayah) at [at].
  NotifyLog delivered(String topic, DateTime at) {
    final e = NotifyEntry(topic: topic, at: at);
    if (entry(e.key) != null) return this;
    return _with(entries: [...entries, e]);
  }

  /// The notification [key] was tapped at [now] (settled first: a tap can
  /// come before the app has planned again). One unknown to the log (from
  /// before it existed, or a lost record) is added from its key.
  NotifyLog opened(String key, DateTime now) {
    final log = settled(now);
    final known = log.entry(key);
    if (known != null) {
      return known.openedAt != null ? log : log._replace(known, known.copyWith(openedAt: now));
    }
    final parsed = parseNotifyKey(key);
    if (parsed == null || parsed.at.isAfter(now)) return log;
    return log._with(entries: [...log.entries, NotifyEntry(topic: parsed.topic, at: parsed.at, openedAt: now)]);
  }

  /// The latest notification of [topic] delivered by [now] (within a day),
  /// tapped: for those whose tap carries no key (the ayah).
  NotifyLog openedLatest(String topic, DateTime now) {
    final log = settled(now);
    final e = log._latest(topic, now);
    return e == null || e.openedAt != null ? log : log._replace(e, e.copyWith(openedAt: now));
  }

  /// The latest notification of [topic] delivered by [at] (within a day),
  /// swiped away.
  NotifyLog dismissedLatest(String topic, DateTime at) {
    final e = _latest(topic, at);
    return e == null || e.dismissed ? this : _replace(e, e.copyWith(dismissed: true));
  }

  /// A button [action] pressed on [key] at [now] (P2).
  NotifyLog acted(String key, String action, DateTime now) {
    final log = opened(key, now);
    final e = log.entry(key);
    return e == null ? log : log._replace(e, e.copyWith(action: action));
  }

  /// "Not today" was pressed on a reading reminder on [day]: nothing more
  /// about reading that day (P2).
  bool saidNotToday(DateTime day) => entries.any(
      (e) => e.action == NotifyAction.notToday && e.topic == NotifyTopic.reading && _sameDay(e.openedAt ?? e.at, day));

  static bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  NotifyEntry? _latest(String topic, DateTime by) {
    for (final e in entries.reversed) {
      if (e.topic == topic && !e.at.isAfter(by) && by.difference(e.at) < const Duration(days: 1)) return e;
    }
    return null;
  }

  /// Every entry whose [window] has passed by [now] gets its outcome:
  /// [followed] says whether what it was for happened, [shown] whether it is
  /// still in the shade (null: unknown).
  NotifyLog resolved(DateTime now, {required bool Function(NotifyEntry e) followed, Set<String>? shown}) {
    var changed = false;
    final out = <NotifyEntry>[];
    for (final e in entries) {
      if (e.resolved || now.isBefore(e.at.add(window))) {
        out.add(e);
      } else {
        out.add(e.copyWith(followed: followed(e), stillShown: shown?.contains(e.key)));
        changed = true;
      }
    }
    return changed ? _with(entries: out) : this;
  }

  /// A dhikr shown, its card closed, or its notification opened, on [day].
  NotifyLog dhikrCounted(String day, {int shown = 0, int closed = 0, int opened = 0}) => _with(dhikr: {
        ...dhikr,
        day: (dhikr[day] ?? const DhikrDay()).plus(shown: shown, closed: closed, opened: opened),
      });

  /// Without what is older than [keepDays] before [now], and at most
  /// [maxEntries] entries (the newest).
  NotifyLog pruned(DateTime now) {
    final cutoff = DateTime(now.year, now.month, now.day - keepDays);
    var kept = entries.where((e) => !e.at.isBefore(cutoff)).toList();
    if (kept.length > maxEntries) kept = kept.sublist(kept.length - maxEntries);
    final cutoffKey = formatLocalMinute(cutoff).substring(0, 10);
    final days = {
      for (final e in dhikr.entries)
        if (e.key.compareTo(cutoffKey) >= 0) e.key: e.value,
    };
    if (kept.length == entries.length && days.length == dhikr.length) return this;
    return _with(entries: kept, dhikr: days);
  }

  NotifyLog _replace(NotifyEntry old, NotifyEntry next) =>
      _with(entries: [for (final e in entries) identical(e, old) ? next : e]);

  NotifyLog _with({
    List<NotifyEntry>? entries,
    Map<NotifyKind, List<PlannedNote>>? outbox,
    Map<String, DhikrDay>? dhikr,
    Map<NotifyKind, List<String>>? sent,
    List<PauseSpan>? pauses,
    DateTime? lastShown,
    DateTime? ayahAskedAt,
  }) {
    final list = [...(entries ?? this.entries)]..sort((a, b) => a.at.compareTo(b.at));
    return NotifyLog(
      entries: List.unmodifiable(list),
      outbox: Map.unmodifiable(outbox ?? this.outbox),
      dhikr: Map.unmodifiable(dhikr ?? this.dhikr),
      sent: Map.unmodifiable(sent ?? this.sent),
      pauses: List.unmodifiable(pauses ?? this.pauses),
      lastShown: lastShown ?? this.lastShown,
      ayahAskedAt: ayahAskedAt ?? this.ayahAskedAt,
    );
  }

  Map<String, Object> toJson() => {
        'v': 1,
        'entries': [for (final e in entries) e.toJson()],
        'outbox': {
          for (final e in outbox.entries) e.key.name: [for (final p in e.value) p.toJson()],
        },
        'dhikr': {for (final e in dhikr.entries) e.key: e.value.toJson()},
        'sent': {for (final e in sent.entries) e.key.name: e.value},
        if (pauses.isNotEmpty)
          'pauses': [
            for (final p in pauses) [formatLocalMinute(p.from), formatLocalMinute(p.to)]
          ],
        if (lastShown != null) 'shown': formatLocalMinute(lastShown!),
        if (ayahAskedAt != null) 'ayahAsked': formatLocalMinute(ayahAskedAt!),
      };

  /// Null when the record is not one; [dropped] is called when a part could
  /// not be read (the store then keeps the original aside).
  static NotifyLog? fromJson(Object? json, {VoidCallback? dropped}) {
    if (json is! Map || json['v'] != 1 || json['entries'] is! List) return null;
    final entries = <NotifyEntry>[];
    for (final item in json['entries'] as List) {
      final e = NotifyEntry.fromJson(item);
      e == null ? dropped?.call() : entries.add(e);
    }
    final outbox = <NotifyKind, List<PlannedNote>>{};
    final rawOutbox = json['outbox'];
    if (rawOutbox is Map) {
      for (final MapEntry(:key, :value) in rawOutbox.entries) {
        final kind = NotifyKind.values.asNameMap()[key];
        if (kind == null || value is! List) {
          dropped?.call();
          continue;
        }
        final list = <PlannedNote>[];
        for (final item in value) {
          final p = PlannedNote.fromJson(item);
          p == null ? dropped?.call() : list.add(p);
        }
        if (list.isNotEmpty) outbox[kind] = List.unmodifiable(list);
      }
    } else if (rawOutbox != null) {
      dropped?.call();
    }
    final dhikr = <String, DhikrDay>{};
    final rawDhikr = json['dhikr'];
    if (rawDhikr is Map) {
      for (final MapEntry(:key, :value) in rawDhikr.entries) {
        final day = DhikrDay.fromJson(value);
        if (key is! String || day == null) {
          dropped?.call();
        } else {
          dhikr[key] = day;
        }
      }
    } else if (rawDhikr != null) {
      dropped?.call();
    }
    final sent = <NotifyKind, List<String>>{};
    final rawSent = json['sent'];
    if (rawSent is Map) {
      for (final MapEntry(:key, :value) in rawSent.entries) {
        final kind = NotifyKind.values.asNameMap()[key];
        if (kind == null || value is! List || value.any((k) => k is! String)) {
          dropped?.call();
        } else {
          sent[kind] = List.unmodifiable(value.cast<String>());
        }
      }
    } else if (rawSent != null) {
      dropped?.call();
    }
    final pauses = <PauseSpan>[];
    final rawPauses = json['pauses'];
    if (rawPauses is List) {
      for (final item in rawPauses) {
        final from = item is List && item.length == 2 ? parseLocalMinute(item[0]) : null;
        final to = item is List && item.length == 2 ? parseLocalMinute(item[1]) : null;
        if (from == null || to == null || to.isBefore(from)) {
          dropped?.call();
        } else {
          pauses.add((from: from, to: to));
        }
      }
    } else if (rawPauses != null) {
      dropped?.call();
    }
    DateTime? minuteOf(String key) {
      final raw = json[key];
      if (raw == null) return null;
      final at = parseLocalMinute(raw);
      if (at == null) dropped?.call();
      return at;
    }

    return const NotifyLog()._with(
      entries: entries,
      outbox: outbox,
      dhikr: dhikr,
      sent: sent,
      pauses: pauses,
      lastShown: minuteOf('shown'),
      ayahAskedAt: minuteOf('ayahAsked'),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is NotifyLog &&
      listEquals(other.entries, entries) &&
      mapEquals(other.dhikr, dhikr) &&
      other.outbox.length == outbox.length &&
      outbox.entries.every((e) => listEquals(other.outbox[e.key], e.value)) &&
      other.sent.length == sent.length &&
      sent.entries.every((e) => listEquals(other.sent[e.key], e.value)) &&
      listEquals(other.pauses, pauses) &&
      other.lastShown == lastShown &&
      other.ayahAskedAt == ayahAskedAt;

  @override
  int get hashCode => Object.hash(Object.hashAll(entries), outbox.length, dhikr.length);
}
