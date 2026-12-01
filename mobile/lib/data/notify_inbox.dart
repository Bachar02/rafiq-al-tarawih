/// A button pressed on a notification (PLAN.md §44, P2), as the buttons'
/// handler writes it while the app may not be running: only this inbox,
/// never the app's own records. The app takes the inbox when it is shown
/// and applies what it says.
///
/// Pure: the handler and the app share it.
library;

import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:flutter/foundation.dart' show immutable;

import 'reading_times.dart' show formatLocalMinute, parseLocalMinute;

/// The buttons (D6): tasks have Done and Later, the reading reminder Later
/// and Not today; notes and the ayah none.
abstract final class NotifyAction {
  static const done = 'done';
  static const later = 'later';
  static const notToday = 'notToday';

  static const all = {done, later, notToday};
}

/// One press: [action] on the notification [key] (its log key), at [at].
/// For Later, [laterAt] is when it comes again (null: not scheduled, as
/// while paused).
@immutable
class InboxEntry {
  const InboxEntry({required this.action, required this.key, required this.at, this.laterAt});

  final String action;
  final String key;
  final DateTime at;
  final DateTime? laterAt;

  String toJson() => jsonEncode({
        'a': action,
        'k': key,
        't': at.millisecondsSinceEpoch,
        if (laterAt != null) 'l': formatLocalMinute(laterAt!),
      });

  /// Null when [raw] is not one (skipped, never fatal).
  static InboxEntry? fromJson(Object? raw) {
    if (raw is! String) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return null;
      final action = json['a'], key = json['k'], at = json['t'], later = json['l'];
      if (action is! String || !NotifyAction.all.contains(action) || key is! String || key.isEmpty || at is! int) {
        return null;
      }
      final laterAt = later == null ? null : parseLocalMinute(later);
      if (later != null && laterAt == null) return null;
      return InboxEntry(action: action, key: key, at: DateTime.fromMillisecondsSinceEpoch(at), laterAt: laterAt);
    } on FormatException {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is InboxEntry && other.action == action && other.key == key && other.at == at && other.laterAt == laterAt;

  @override
  int get hashCode => Object.hash(action, key, at, laterAt);

  @override
  String toString() => 'InboxEntry($action $key $at${laterAt == null ? '' : ' → $laterAt'})';
}
