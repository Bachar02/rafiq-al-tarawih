/// The user's own duas (PLAN.md §53.4): written by the user, in any
/// language, kept on this phone and in its backups (a backup carries every
/// preference). Nothing of the app's own religious text is here: only what
/// the user typed.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

@immutable
class MyDua {
  const MyDua({required this.id, required this.title, required this.text});

  /// The longest title and text kept (a long dua fits; a pasted book does not).
  static const maxTitle = 80;
  static const maxText = 4000;

  final String id;

  /// Empty: the dua is known by its first line.
  final String title;
  final String text;

  /// What a list shows: the title, else the text's first line.
  String get heading {
    if (title.trim().isNotEmpty) return title.trim();
    final first = text.trim().split('\n').first.trim();
    return first;
  }

  MyDua copyWith({String? title, String? text}) => MyDua(id: id, title: title ?? this.title, text: text ?? this.text);

  Map<String, Object?> toJson() => {'id': id, 'title': title, 'text': text};

  static MyDua? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'], title = json['title'], text = json['text'];
    if (id is! String || id.isEmpty || text is! String || text.trim().isEmpty) return null;
    return MyDua(id: id, title: title is String ? title : '', text: text);
  }

  @override
  bool operator ==(Object other) => other is MyDua && other.id == id && other.title == title && other.text == text;

  @override
  int get hashCode => Object.hash(id, title, text);
}

/// Keeps the user's duas on the phone, in their order. A record that cannot
/// be read is copied aside before anything is written over it (the rule of
/// `reading_store.dart`): the words took the user some care.
class MyDuasStore {
  MyDuasStore(this._prefs);

  static const key = 'my_duas.v1';

  final SharedPreferences _prefs;

  /// Set when the record could not be read, until it is copied aside.
  String? _unreadable;

  List<MyDua> load() {
    final Object? raw;
    try {
      raw = _prefs.get(key);
    } catch (_) {
      return const [];
    }
    if (raw == null) return const [];
    try {
      final json = raw is String ? jsonDecode(raw) : null;
      if (json is! Map || json['v'] != 1 || json['duas'] is! List) throw const FormatException('not version 1');
      final list = json['duas'] as List;
      final duas = list.map(MyDua.fromJson).whereType<MyDua>().toList();
      // Some entries could not be read: kept aside before the next write.
      if (duas.length != list.length) _unreadable = raw as String;
      return List.unmodifiable(duas);
    } catch (_) {
      _unreadable = raw is String ? raw : '$raw';
      return const [];
    }
  }

  Future<bool> save(List<MyDua> duas) async {
    try {
      final aside = _unreadable;
      if (aside != null) {
        await _prefs.setString('$key.unreadable.${DateTime.now().microsecondsSinceEpoch}', aside);
        _unreadable = null;
      }
      return await _prefs.setString(
        key,
        jsonEncode({
          'v': 1,
          'duas': [for (final d in duas) d.toJson()],
        }),
      );
    } catch (_) {
      return false;
    }
  }
}
