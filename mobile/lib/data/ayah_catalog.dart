/// The passages "An ayah for you today" may show (PLAN.md §42, Phase D),
/// from the bundled `assets/nudges/ayahs.json`: references only. The Arabic
/// is the app's own Quran text; the meaning, the bundled translations,
/// unchanged, one tap away (assets/nudges/NOTICE.txt).
library;

import 'dart:convert';

import 'package:flutter/foundation.dart' show immutable;

import 'quran.dart';

/// Consecutive ayahs [from]–[to] of [surah], read as one.
@immutable
class AyahPassage {
  const AyahPassage({required this.theme, required this.surah, required this.from, required this.to});

  final String theme;
  final int surah;
  final int from;
  final int to;

  static const ramadanTheme = 'ramadan';

  /// Drawn only during Ramadan (fasting, the month, the Night of Decree).
  bool get ramadanOnly => theme == ramadanTheme;

  /// Stable across versions and languages: `2:186`, `94:5-8`.
  String get id => from == to ? '$surah:$from' : '$surah:$from-$to';

  /// `2:186`, `94:5–8`: as the reference is written under the ayah.
  String get reference => from == to ? '$surah:$from' : '$surah:$from–$to';

  Iterable<int> get ayahs sync* {
    for (var a = from; a <= to; a++) {
      yield a;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is AyahPassage && other.theme == theme && other.surah == surah && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(theme, surah, from, to);
}

class AyahCatalog {
  const AyahCatalog._(this.passages);

  /// None (a build without the file): the setting has nothing to show.
  static const empty = AyahCatalog._([]);

  final List<AyahPassage> passages;

  /// Parses and checks the file: version 1, each passage within its surah,
  /// [AyahPassage.from] ≤ [AyahPassage.to], a theme, no passage twice and
  /// none overlapping another. Throws [FormatException]: a broken file must
  /// fail the tests, not show a wrong ayah.
  factory AyahCatalog.fromJson(String raw, Quran quran) {
    const file = 'ayahs.json';
    final json = jsonDecode(raw);
    if (json is! Map<String, dynamic> || json['v'] != 1) throw const FormatException('$file: not version 1');
    final list = json['passages'];
    if (list is! List || list.isEmpty) throw const FormatException('$file: no passages');
    final passages = <AyahPassage>[];
    for (final p in list) {
      if (p is! Map<String, dynamic>) throw const FormatException('$file: a passage is not an object');
      final theme = p['theme'], surah = p['surah'], from = p['from'], to = p['to'];
      if (theme is! String || theme.isEmpty || surah is! int || from is! int || to is! int) {
        throw FormatException('$file: passage $p');
      }
      if (from > to || quran.verseId(surah, from) == null || quran.verseId(surah, to) == null) {
        throw FormatException('$file: $surah:$from-$to is not in the Quran');
      }
      final passage = AyahPassage(theme: theme, surah: surah, from: from, to: to);
      for (final other in passages) {
        if (other.surah == surah && other.from <= to && from <= other.to) {
          throw FormatException('$file: ${passage.id} overlaps ${other.id}');
        }
      }
      passages.add(passage);
    }
    return AyahCatalog._(List.unmodifiable(passages));
  }
}
