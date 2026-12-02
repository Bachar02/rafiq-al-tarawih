/// Which wording a notification uses (PLAN.md §44, P5, D9): among those
/// eligible that day, the best by a slow-learning estimate of how often it
/// was followed by the act, pushed down when used recently.
///
/// The words themselves are in the app's strings (English, French, Arabic),
/// approved by the owner before they ship; here only their ids and when
/// each may be used. Pure.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable;

/// What a wording's eligibility looks at.
@immutable
class WordingContext {
  const WordingContext({required this.at, this.hasTarget = false, this.khatm = false, this.backoffDay = 0});

  /// When the notification comes (local).
  final DateTime at;

  /// The day has a page target (a khatm's, or the daily goal).
  final bool hasTarget;

  /// A khatm is planned.
  final bool khatm;

  /// Days after the app was last opened (the reading reminder's back-off).
  final int backoffDay;
}

/// One wording: its id (also its log key) and when it may be used.
@immutable
class Wording {
  const Wording(this.id, {this.when = _always, this.rest = Duration.zero});

  final String id;
  final bool Function(WordingContext c) when;

  /// Not used again this soon after a use: what makes a wording rarer than
  /// the others.
  final Duration rest;

  static bool _always(WordingContext c) => true;
}

/// What the log says of one wording: how many were settled, how many of
/// those were followed, and when it was last used.
@immutable
class WordingRecord {
  const WordingRecord({this.sent = 0, this.followed = 0, this.lastUsed});

  final int sent;
  final int followed;
  final DateTime? lastUsed;

  WordingRecord usedAt(DateTime at) => WordingRecord(
        sent: sent,
        followed: followed,
        lastUsed: lastUsed == null || at.isAfter(lastUsed!) ? at : lastUsed,
      );
}

/// The choice.
abstract final class WordingPicker {
  /// The prior: as if each wording had been sent this many times and
  /// followed half of them. A few days never decide (slow learning).
  static const prior = 20;

  /// How much a use pushes a wording down, and how fast that fades: halved
  /// every [recencyHalfLife].
  static const recencyWeight = 0.5;
  static const recencyHalfLife = Duration(days: 3);

  /// The estimated rate of [r] being followed.
  static double rate(WordingRecord r) => (r.followed + prior / 2) / (r.sent + prior);

  /// The push down for [r] at [at].
  static double recency(WordingRecord r, DateTime at) {
    final last = r.lastUsed;
    if (last == null || last.isAfter(at)) return last == null ? 0 : recencyWeight;
    final halves = at.difference(last).inMinutes / recencyHalfLife.inMinutes;
    return recencyWeight * math.pow(0.5, halves);
  }

  /// The wordings of [catalog] for [contexts] (in time order), each the
  /// best eligible at its time; a wording picked counts as used for those
  /// after it. Ties go to the earlier in [catalog]. [records] by id.
  static List<String> pick(
    List<Wording> catalog,
    List<WordingContext> contexts,
    Map<String, WordingRecord> records,
  ) {
    final known = {...records};
    final out = <String>[];
    for (final c in contexts) {
      Wording? best;
      var bestScore = double.negativeInfinity;
      for (final w in catalog) {
        if (!w.when(c)) continue;
        final r = known[w.id] ?? const WordingRecord();
        final last = r.lastUsed;
        if (last != null && c.at.difference(last) < w.rest) continue;
        final score = rate(r) - recency(r, c.at);
        if (score > bestScore) {
          best = w;
          bestScore = score;
        }
      }
      final id = (best ?? catalog.first).id;
      out.add(id);
      known[id] = (known[id] ?? const WordingRecord()).usedAt(c.at);
    }
    return out;
  }
}

/// The catalogs, as the owner approved them (D9, 2026-12-02). Their order
/// breaks ties: among wordings never used, the earlier comes first.
abstract final class Wordings {
  static final reading = [
    Wording('reading.target', when: (c) => c.hasTarget),
    Wording('reading.khatm', when: (c) => c.khatm && c.hasTarget),
    const Wording('reading.today'),
    const Wording('reading.kept'),
    const Wording('reading.few'),
    Wording('reading.evening', when: (c) => c.at.hour >= 17),
    Wording('reading.morning', when: (c) => c.at.hour < 12),
  ];

  static const kahf = [Wording('kahf.today'), Wording('kahf.friday')];

  static const run = [
    Wording('run.today'),
    Wording('run.place'),
    Wording('run.with', rest: Duration(days: 14)),
  ];

  static const back = [Wording('back.today'), Wording('back.kept'), Wording('back.pick')];

  /// Once a year each, longer ago than the log remembers: they take turns
  /// by the Hijri year ([yearly]).
  static const ramadan = ['ramadan.today', 'ramadan.plan', 'ramadan.pace'];

  /// With a khatm already planned, nothing asks to plan one.
  static const ramadanPlanned = ['ramadan.today'];

  static const lastTen = ['lastTen.today', 'lastTen.tonight', 'lastTen.here'];

  /// The wording of [catalog] for Hijri year [year]: the next one each year.
  static String yearly(List<String> catalog, int year) => catalog[year % catalog.length];
}
