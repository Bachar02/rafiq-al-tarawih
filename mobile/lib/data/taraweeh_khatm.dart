/// Taraweeh khatms: the nights the imam completed the Quran, as the user
/// confirmed them (PLAN.md §42.2).
///
/// Recognition never counts one. When the ledger says Taraweeh ended in the
/// last juz, the app asks once, after the night, and only a "yes" is kept.
/// [taraweehKhatmQuestion] decides whether there is something to ask; the
/// record keeps the answers. Both are pure and immutable.
library;

import 'package:flutter/foundation.dart';

import 'quran.dart';
import 'taraweeh_ledger.dart';

/// A khatm completed with the imam, confirmed by the user.
@immutable
class TaraweehKhatm {
  const TaraweehKhatm({required this.night, required this.verseId, required this.confirmedAt});

  /// The night ([Night.key]: its evening's date).
  final String night;

  /// Where Taraweeh ended that night.
  final int verseId;
  final DateTime confirmedAt;

  /// The night's evening, as a date.
  DateTime get day {
    final parts = night.split('-').map(int.parse).toList();
    return DateTime(parts[0], parts[1], parts[2]);
  }

  Map<String, Object> toJson() =>
      {'night': night, 'verse': verseId, 'confirmed': confirmedAt.toUtc().toIso8601String()};

  static TaraweehKhatm? fromJson(Object? json) {
    if (json is! Map) return null;
    final night = json['night'], verse = json['verse'];
    final confirmed = DateTime.tryParse('${json['confirmed']}');
    if (night is! String || !_nightKey.hasMatch(night) || verse is! int || confirmed == null) return null;
    if (verse < 1 || verse > Quran.verseCount) return null;
    return TaraweehKhatm(night: night, verseId: verse, confirmedAt: confirmed.toLocal());
  }

  @override
  bool operator ==(Object other) =>
      other is TaraweehKhatm && other.night == night && other.verseId == verseId && other.confirmedAt == confirmedAt;

  @override
  int get hashCode => Object.hash(night, verseId, confirmedAt);

  @override
  String toString() => 'TaraweehKhatm($night, $verseId)';
}

final _nightKey = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// The confirmed khatms (oldest night first, one per night, kept forever)
/// and the recent "Not yet" answers (by night: when it was given).
@immutable
class TaraweehKhatms {
  TaraweehKhatms({List<TaraweehKhatm> khatms = const [], Map<String, DateTime> notYet = const {}})
      : khatms =
            List<TaraweehKhatm>.unmodifiable(<TaraweehKhatm>[...khatms]..sort((a, b) => a.night.compareTo(b.night))),
        notYet = Map.unmodifiable(notYet);

  static final empty = TaraweehKhatms();

  final List<TaraweehKhatm> khatms;
  final Map<String, DateTime> notYet;

  /// "Not yet" answers kept: two Ramadans of nights, as the ledger.
  static const notYetKept = TaraweehLedger.maxNights;

  int get count => khatms.length;

  bool confirmed(String night) => khatms.any((k) => k.night == night);

  /// [night] confirmed. Confirming a night again changes nothing.
  TaraweehKhatms confirm(String night, int verseId, DateTime at) => confirmed(night)
      ? this
      : TaraweehKhatms(
          khatms: [...khatms, TaraweehKhatm(night: night, verseId: verseId, confirmedAt: at)],
          notYet: {...notYet}..remove(night),
        );

  /// Undo of [confirm].
  TaraweehKhatms unconfirm(String night) => confirmed(night)
      ? TaraweehKhatms(khatms: [
          for (final k in khatms)
            if (k.night != night) k
        ], notYet: notYet)
      : this;

  /// "Not yet" for [night], at [at]; only the latest nights are kept.
  TaraweehKhatms notYetFor(String night, DateTime at) {
    final answers = {...notYet, night: at};
    final keys = answers.keys.toList()..sort();
    for (final old in keys.take(keys.length > notYetKept ? keys.length - notYetKept : 0)) {
      answers.remove(old);
    }
    return TaraweehKhatms(khatms: khatms, notYet: answers);
  }

  Map<String, Object> toJson() => {
        'v': 1,
        'khatms': [for (final k in khatms) k.toJson()],
        'not_yet': {for (final e in notYet.entries) e.key: e.value.toUtc().toIso8601String()},
      };

  /// Null if unreadable as a whole; an unreadable part is left out and
  /// [dropped] is told (the store then keeps the original aside).
  static TaraweehKhatms? fromJson(Object? json, {void Function()? dropped}) {
    if (json is! Map || json['v'] != 1 || json['khatms'] is! List) return null;
    final khatms = <String, TaraweehKhatm>{};
    for (final item in json['khatms'] as List) {
      final k = TaraweehKhatm.fromJson(item);
      if (k == null || khatms.containsKey(k.night)) {
        dropped?.call();
      } else {
        khatms[k.night] = k;
      }
    }
    final notYet = <String, DateTime>{};
    final raw = json['not_yet'];
    if (raw is Map) {
      for (final e in raw.entries) {
        final at = DateTime.tryParse('${e.value}');
        if (e.key is String && _nightKey.hasMatch(e.key as String) && at != null) {
          notYet[e.key as String] = at.toLocal();
        } else {
          dropped?.call();
        }
      }
    } else if (raw != null) {
      dropped?.call();
    }
    return TaraweehKhatms(khatms: khatms.values.toList(), notYet: notYet);
  }

  @override
  bool operator ==(Object other) =>
      other is TaraweehKhatms && listEquals(other.khatms, khatms) && mapEquals(other.notYet, notYet);

  @override
  int get hashCode => Object.hash(Object.hashAll(khatms), notYet.length);
}

/// What to ask: did the imam complete the Quran on [night]?
@immutable
class TaraweehKhatmQuestion {
  const TaraweehKhatmQuestion({required this.night, required this.verseId, required this.at});

  final String night;

  /// Where Taraweeh ended that night (in the last juz).
  final int verseId;

  /// When that end was reached (heard, or set by hand).
  final DateTime at;

  /// Seen in this run of the app: a dismissed question is asked again only
  /// when this changes (or the app opens again).
  String get id => '$night@${at.toUtc().toIso8601String()}';

  @override
  bool operator ==(Object other) =>
      other is TaraweehKhatmQuestion && other.night == night && other.verseId == verseId && other.at == at;

  @override
  int get hashCode => Object.hash(night, verseId, at);

  @override
  String toString() => 'TaraweehKhatmQuestion($night, $verseId)';
}

/// The question is asked this long after the night's end was reached, at
/// most: by then a later night (or a correction) is what to ask about.
const taraweehKhatmAskFor = Duration(days: 3);

/// Whether to ask if the imam completed the Quran, and about which night
/// (PLAN.md §42.2). Asked about the latest night with a reliable end when:
/// it ended in the last juz; within [taraweehKhatmAskFor]; not confirmed;
/// not in the cycle of a confirmed khatm (every night since it in the last
/// juz); and not answered "Not yet", unless the night's passage moved on
/// after that answer.
TaraweehKhatmQuestion? taraweehKhatmQuestion({
  required TaraweehLedger ledger,
  required TaraweehKhatms khatms,
  required Quran quran,
  required DateTime now,
}) {
  final history = ledger.history(quran);
  final latest = history.lastOrNull;
  if (latest == null || quran.juzOf(latest.verseId) != quran.juzCount) return null;
  if (now.difference(latest.at) > taraweehKhatmAskFor) return null;
  if (khatms.confirmed(latest.night)) return null;
  final lastKhatm = khatms.khatms.lastOrNull;
  if (lastKhatm != null) {
    // A khatm confirmed for a later night than any kept: nothing to add.
    if (lastKhatm.night.compareTo(latest.night) > 0) return null;
    final since = history.where((h) => h.night.compareTo(lastKhatm.night) > 0);
    if (since.every((h) => quran.juzOf(h.verseId) == quran.juzCount)) return null; // the same cycle
  }
  final notYet = khatms.notYet[latest.night];
  if (notYet != null && !latest.at.isAfter(notYet)) return null;
  return TaraweehKhatmQuestion(night: latest.night, verseId: latest.verseId, at: latest.at);
}
