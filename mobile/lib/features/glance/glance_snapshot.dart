/// What the home-screen widget shows, decided here and only here (PLAN.md
/// §45.1): today and the next 7 days as if nothing more is read, every
/// text in the app's language. Android picks today's entry and the next
/// prayer by the clock, and draws; it never computes a rule. The schema is
/// documented in test/golden/glance/README.md.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show TextDirection;
import 'package:intl/intl.dart' show DateFormat;

import '../../app/components/charts/chart_tokens.dart';
import '../../app/components/charts/reading_grid.dart' show gridStart;
import '../../core/calendar/day_context.dart';
import '../../core/prayer/prayer_times.dart';
import '../../data/khatm.dart';
import '../../data/prayer_settings.dart';
import '../../data/quran.dart';
import '../../data/reading_stats.dart';
import '../../data/reading_store.dart';
import '../../data/surah_names.dart';
import '../../data/taraweeh_ledger.dart';
import '../../l10n/l10n.dart';
import '../khatm/khatm_screen.dart' show khatmTimeLine;
import '../prayer/prayer_controller.dart' show prayerName;
import '../progress/progress_screen.dart' show runLabel;
import '../reader/reading_session.dart' show pagesReadOn, planPagesReadOn;

/// Today's pages against today's target.
@immutable
class GlanceRing {
  const GlanceRing({
    required this.read,
    required this.target,
    required this.center,
    required this.caption,
    required this.done,
  });

  final int read;

  /// 0: no goal (no ring is drawn, only the count).
  final int target;

  /// Large, in the middle: `3 / 5`, `3` without a goal, `Today` at zero.
  final String center;

  /// Under it: `pages today`, or the target at zero (may be empty).
  final String caption;

  /// The target reached: a closed ring and a check, nothing louder.
  final bool done;

  /// How full the ring is, 0–1.
  double get fill => target <= 0 ? 0 : (read / target).clamp(0.0, 1.0);

  Map<String, Object?> toJson() => {'read': read, 'target': target, 'center': center, 'caption': caption, 'done': done};

  static GlanceRing fromJson(Map<String, Object?> j) => GlanceRing(
        read: j['read']! as int,
        target: j['target']! as int,
        center: j['center']! as String,
        caption: j['caption']! as String,
        done: j['done']! as bool,
      );

  @override
  bool operator ==(Object other) => other is GlanceRing && mapEquals(toJson(), other.toJson());

  @override
  int get hashCode => Object.hashAll(toJson().values);
}

/// The last 7 days, oldest first.
@immutable
class GlanceBars {
  const GlanceBars({required this.pages, required this.levels, required this.labels, required this.goal});

  final List<int> pages;
  final List<int> levels;

  /// Narrow weekday names; the last is the entry's day.
  final List<String> labels;

  /// 0: no goal line.
  final int goal;

  /// The value a full-height bar stands for.
  int get top => [goal, ...pages].reduce((a, b) => a > b ? a : b).clamp(1, 1 << 20);

  Map<String, Object?> toJson() => {'pages': pages, 'levels': levels, 'labels': labels, 'goal': goal};

  static GlanceBars fromJson(Map<String, Object?> j) => GlanceBars(
        pages: [...(j['pages']! as List).cast<int>()],
        levels: [...(j['levels']! as List).cast<int>()],
        labels: [...(j['labels']! as List).cast<String>()],
        goal: j['goal']! as int,
      );

  @override
  bool operator ==(Object other) => other is GlanceBars && jsonEncode(toJson()) == jsonEncode(other.toJson());

  @override
  int get hashCode => jsonEncode(toJson()).hashCode;
}

/// Weeks of days, column by column, each from the week's first day.
@immutable
class GlanceGrid {
  const GlanceGrid({required this.weeks, required this.levels, required this.today});

  final int weeks;

  /// `weeks × 7` levels (0–4); -1 for days after the entry's day.
  final List<int> levels;

  /// The entry's day's cell.
  final int today;

  Map<String, Object?> toJson() => {'weeks': weeks, 'levels': levels, 'today': today};

  static GlanceGrid fromJson(Map<String, Object?> j) => GlanceGrid(
        weeks: j['weeks']! as int,
        levels: [...(j['levels']! as List).cast<int>()],
        today: j['today']! as int,
      );

  @override
  bool operator ==(Object other) => other is GlanceGrid && jsonEncode(toJson()) == jsonEncode(other.toJson());

  @override
  int get hashCode => jsonEncode(toJson()).hashCode;
}

/// A bar of [read] of [total] with its words: the khatm, or Taraweeh's juz.
@immutable
class GlanceMeter {
  const GlanceMeter({required this.read, required this.total, required this.text, this.detail});

  final int read;
  final int total;
  final String text;

  /// The khatm's time line; none for Taraweeh.
  final String? detail;

  double get fill => total <= 0 ? 0 : (read / total).clamp(0.0, 1.0);

  Map<String, Object?> toJson({String readKey = 'read', String totalKey = 'total'}) => {
        readKey: read,
        totalKey: total,
        'text': text,
        if (detail != null) 'detail': detail,
      };

  @override
  bool operator ==(Object other) => other is GlanceMeter && mapEquals(toJson(), other.toJson());

  @override
  int get hashCode => Object.hashAll(toJson().values);
}

/// One of the day's five prayers.
@immutable
class GlancePrayer {
  const GlancePrayer({required this.name, required this.at, required this.time, required this.next});

  final String name;
  final DateTime at;

  /// As the phone shows times.
  final String time;

  /// The line said when this is the next prayer.
  final String next;

  Map<String, Object?> toJson() => {'name': name, 'at': at.millisecondsSinceEpoch, 'time': time, 'next': next};

  static GlancePrayer fromJson(Map<String, Object?> j) => GlancePrayer(
        name: j['name']! as String,
        at: DateTime.fromMillisecondsSinceEpoch(j['at']! as int),
        time: j['time']! as String,
        next: j['next']! as String,
      );

  @override
  bool operator ==(Object other) => other is GlancePrayer && mapEquals(toJson(), other.toJson());

  @override
  int get hashCode => Object.hashAll(toJson().values);
}

/// One day of the widget.
@immutable
class GlanceDay {
  const GlanceDay({
    required this.date,
    required this.ring,
    required this.run,
    required this.bars,
    required this.grid,
    required this.khatm,
    required this.taraweeh,
    required this.prayers,
    required this.resume,
    required this.say,
  });

  /// The local day.
  final DateTime date;
  final GlanceRing ring;
  final String run;
  final GlanceBars bars;
  final GlanceGrid grid;
  final GlanceMeter? khatm;
  final GlanceMeter? taraweeh;
  final List<GlancePrayer>? prayers;

  /// `Continue · Al-Baqarah, p. 42`.
  final String resume;

  /// The whole widget, for a screen reader.
  final String say;

  Map<String, Object?> toJson() => {
        'date': ReadingLog.dayKey(date),
        'ring': ring.toJson(),
        'run': run,
        'bars': bars.toJson(),
        'grid': grid.toJson(),
        'khatm': khatm?.toJson(),
        'taraweeh': taraweeh?.toJson(readKey: 'juz', totalKey: 'of'),
        'prayers': prayers == null ? null : [for (final p in prayers!) p.toJson()],
        'continue': resume,
        'say': say,
      };

  static GlanceDay fromJson(Map<String, Object?> j) {
    Map<String, Object?> m(Object? o) => (o! as Map).cast<String, Object?>();
    final khatm = j['khatm'] == null ? null : m(j['khatm']);
    final taraweeh = j['taraweeh'] == null ? null : m(j['taraweeh']);
    return GlanceDay(
      date: ReadingLog.parseDay(j['date']! as String)!,
      ring: GlanceRing.fromJson(m(j['ring'])),
      run: j['run']! as String,
      bars: GlanceBars.fromJson(m(j['bars'])),
      grid: GlanceGrid.fromJson(m(j['grid'])),
      khatm: khatm == null
          ? null
          : GlanceMeter(
              read: khatm['read']! as int,
              total: khatm['total']! as int,
              text: khatm['text']! as String,
              detail: khatm['detail'] as String?,
            ),
      taraweeh: taraweeh == null
          ? null
          : GlanceMeter(
              read: taraweeh['juz']! as int, total: taraweeh['of']! as int, text: taraweeh['text']! as String),
      prayers: j['prayers'] == null ? null : [for (final p in j['prayers']! as List) GlancePrayer.fromJson(m(p))],
      resume: j['continue']! as String,
      say: j['say']! as String,
    );
  }

  @override
  bool operator ==(Object other) => other is GlanceDay && jsonEncode(toJson()) == jsonEncode(other.toJson());

  @override
  int get hashCode => jsonEncode(toJson()).hashCode;

  /// The prayers still to come at [now], if this is today's entry: its own,
  /// then [tomorrow]'s. What Android decides by the clock, the same way (the
  /// widget mocks use it): the first is the next prayer, the second the one
  /// after it (PLAN.md §47.4).
  List<GlancePrayer> upcomingPrayers(DateTime now, {GlanceDay? tomorrow}) => [
        for (final p in [...?prayers, ...?tomorrow?.prayers])
          if (p.at.isAfter(now)) p,
      ];

  /// The first of [upcomingPrayers].
  GlancePrayer? nextPrayer(DateTime now, {GlanceDay? tomorrow}) => upcomingPrayers(now, tomorrow: tomorrow).firstOrNull;
}

/// The fixed texts of the widget.
@immutable
class GlanceText {
  const GlanceText({required this.title, required this.week, required this.khatm, required this.setPlace});

  final String title;
  final String week;
  final String khatm;
  final String setPlace;

  Map<String, Object?> toJson() => {'title': title, 'week': week, 'khatm': khatm, 'setPlace': setPlace};

  static GlanceText fromJson(Map<String, Object?> j) => GlanceText(
        title: j['title']! as String,
        week: j['week']! as String,
        khatm: j['khatm']! as String,
        setPlace: j['setPlace']! as String,
      );
}

/// How the phone writes things the snapshot cannot know by itself: times
/// (12 or 24 hours, as Android is set), the week's first day.
@immutable
class GlanceFormat {
  const GlanceFormat({required this.l, required this.time, required this.firstDayOfWeek, required this.dir});

  final AppLocalizations l;
  final String Function(DateTime at) time;

  /// 0 = Sunday, as [MaterialLocalizations.firstDayOfWeekIndex].
  final int firstDayOfWeek;
  final TextDirection dir;
}

/// Everything the snapshot is made from, as the app holds it.
@immutable
class GlanceInputs {
  const GlanceInputs({
    required this.now,
    required this.log,
    required this.pending,
    this.paused = const [],
    required this.dailyGoal,
    this.plan,
    required this.quran,
    required this.names,
    required this.resumeVerse,
    required this.prayer,
    required this.wallClock,
    this.hijriAdjustment = 0,
    this.taraweeh,
  });

  final DateTime now;

  /// Pages counted, and those still waiting for review (counted once).
  final ReadingLog log;
  final ReadingLog pending;
  final List<PauseSpan> paused;

  /// Pages a day without a khatm plan; 0 = no goal.
  final int dailyGoal;

  /// The khatm in progress: it sets the day's target.
  final KhatmPlan? plan;
  final Quran quran;
  final SurahNames names;

  /// Where the reader continues ([resumeVerse]).
  final int resumeVerse;
  final PrayerSettings prayer;
  final DateTime Function(DateTime utc) wallClock;
  final int hijriAdjustment;

  /// Where Taraweeh reached, if anywhere.
  final TaraweehProgress? taraweeh;

  /// The same, as of [now].
  GlanceInputs at(DateTime now) => GlanceInputs(
        now: now,
        log: log,
        pending: pending,
        paused: paused,
        dailyGoal: dailyGoal,
        plan: plan,
        quran: quran,
        names: names,
        resumeVerse: resumeVerse,
        prayer: prayer,
        wallClock: wallClock,
        hijriAdjustment: hijriAdjustment,
        taraweeh: taraweeh,
      );
}

/// The widget's whole picture, schema v1.
@immutable
class GlanceSnapshot {
  const GlanceSnapshot({
    required this.made,
    required this.locale,
    required this.dir,
    required this.place,
    required this.text,
    required this.idleTitle,
    required this.idleDetail,
    required this.days,
  });

  static const version = 1;

  /// Today and this many days after it.
  static const ahead = 7;

  final DateTime made;
  final String locale;
  final TextDirection dir;
  final String? place;
  final GlanceText text;
  final String idleTitle;
  final String idleDetail;
  final List<GlanceDay> days;

  /// The entry for [day], or null (the idle face).
  GlanceDay? dayOf(DateTime day) {
    final d = dateOnly(day);
    for (final e in days) {
      if (e.date == d) return e;
    }
    return null;
  }

  Map<String, Object?> toJson() => {
        'v': version,
        'made': made.millisecondsSinceEpoch,
        'locale': locale,
        'dir': dir == TextDirection.rtl ? 'rtl' : 'ltr',
        'place': place,
        'text': text.toJson(),
        'idle': {'title': idleTitle, 'detail': idleDetail},
        'days': [for (final d in days) d.toJson()],
      };

  /// The JSON Android reads.
  String encode() => jsonEncode(toJson());

  /// What decides whether the widget needs a new snapshot: everything but
  /// [made].
  String get content => jsonEncode({...toJson()}..remove('made'));

  /// Null unless [source] is a v1 snapshot.
  static GlanceSnapshot? decode(String source) {
    try {
      final j = (jsonDecode(source) as Map).cast<String, Object?>();
      if (j['v'] != version) return null;
      final idle = (j['idle']! as Map).cast<String, Object?>();
      return GlanceSnapshot(
        made: DateTime.fromMillisecondsSinceEpoch(j['made']! as int),
        locale: j['locale']! as String,
        dir: j['dir'] == 'rtl' ? TextDirection.rtl : TextDirection.ltr,
        place: j['place'] as String?,
        text: GlanceText.fromJson((j['text']! as Map).cast<String, Object?>()),
        idleTitle: idle['title']! as String,
        idleDetail: idle['detail']! as String,
        days: [for (final d in j['days']! as List) GlanceDay.fromJson((d as Map).cast<String, Object?>())],
      );
    } catch (_) {
      return null;
    }
  }

  /// The snapshot of [inputs] as [format] writes it.
  factory GlanceSnapshot.build(GlanceInputs inputs, GlanceFormat format) {
    final l = format.l;
    final today = dateOnly(inputs.now);
    final resume = _resume(inputs, l);
    final place = inputs.prayer.place?.name(l.localeName);
    // The days ahead see the same log: nothing more is read.
    final days = [
      for (var i = 0; i <= ahead; i++)
        _day(inputs, format, DateTime(today.year, today.month, today.day + i), today: today, resume: resume),
    ];
    return GlanceSnapshot(
      made: inputs.now,
      locale: l.localeName,
      dir: format.dir,
      place: place,
      text: GlanceText(
        title: l.yourReading,
        week: l.lastSevenDays,
        khatm: l.khatmSection,
        setPlace: l.glanceSetPlace,
      ),
      idleTitle: l.glanceOpen,
      idleDetail: resume,
      days: days,
    );
  }

  /// Where the reader continues, in words.
  static String _resume(GlanceInputs inputs, AppLocalizations l) {
    final verse = inputs.quran.verse(inputs.resumeVerse);
    return l.glanceContinue(inputs.names.of(verse.surah), inputs.quran.pageOf(inputs.resumeVerse));
  }

  /// One day as the widget shows it (today's by default): what the TodayCard
  /// shows too, so the app and the widget never disagree.
  static GlanceDay dayFor(GlanceInputs inputs, GlanceFormat format, [DateTime? day]) => _day(
        inputs,
        format,
        dateOnly(day ?? inputs.now),
        today: dateOnly(inputs.now),
        resume: _resume(inputs, format.l),
      );

  static GlanceDay _day(
    GlanceInputs inputs,
    GlanceFormat format,
    DateTime day, {
    required DateTime today,
    required String resume,
  }) {
    final l = format.l;
    final plan = inputs.plan;
    // As the reader bar counts: a khatm sets the target and counts its own
    // pages; otherwise the daily goal and every page read.
    final stats = ReadingStats(inputs.log, inputs.pending, day, paused: inputs.paused);
    final target = plan != null ? plan.todayTarget(day) : inputs.dailyGoal;
    final read = day != today
        ? 0
        : plan != null
            ? planPagesReadOn(plan, inputs.pending, day)
            : pagesReadOn(inputs.log, inputs.pending, day);
    final ring = GlanceRing(
      read: read,
      target: target,
      center: read == 0
          ? l.glanceToday
          : target > 0
              ? l.glanceFraction(read, target)
              : '$read',
      caption: read == 0 ? (target > 0 ? l.pagesCount(target) : '') : l.glancePagesToday(target > 0 ? target : read),
      done: target > 0 && read >= target,
    );

    final week = [for (var i = 6; i >= 0; i--) DateTime(day.year, day.month, day.day - i)];
    final weekPages = [for (final d in week) stats.pagesOn(d)];
    final narrow = DateFormat('EEEEE', l.localeName);
    final bars = GlanceBars(
      pages: weekPages,
      levels: [for (final p in weekPages) readingLevel(p)],
      labels: [for (final d in week) narrow.format(d)],
      goal: target,
    );

    const weeks = ChartTokens.widgetWeeks;
    final first = gridStart(day, weeks, format.firstDayOfWeek);
    var todayCell = 0;
    final cells = <int>[];
    for (var i = 0; i < weeks * 7; i++) {
      final d = DateTime(first.year, first.month, first.day + i);
      if (d == day) todayCell = i;
      cells.add(d.isAfter(day) ? -1 : readingLevel(stats.pagesOn(d)));
    }
    final grid = GlanceGrid(weeks: weeks, levels: cells, today: todayCell);

    final khatm = plan == null
        ? null
        : GlanceMeter(
            read: plan.read,
            total: Quran.pageCount,
            text: l.glanceFraction(plan.read, Quran.pageCount),
            detail: khatmTimeLine(l, plan, day),
          );

    final taraweeh = _taraweeh(l, inputs, day);

    final times = inputs.prayer.place == null ? null : inputs.prayer.timesOn(day);
    final prayers = times == null
        ? null
        : [
            for (final p in Prayer.values)
              if (p.isCalled) _prayer(l, format, p, inputs.wallClock(times.at(p))),
          ];

    final run = runLabel(l, stats);
    final say = [
      l.yourReading,
      if (target > 0)
        plan != null ? l.semKhatmToday(read, target) : l.semTodayProgress(read, target)
      else if (read > 0)
        '${ring.center} ${ring.caption}',
      run,
      if (khatm != null) '${l.khatmSection}: ${l.khatmPagesRead(khatm.read)}',
      if (taraweeh != null) taraweeh.text,
    ].join('. ');

    return GlanceDay(
      date: day,
      ring: ring,
      run: run,
      bars: bars,
      grid: grid,
      khatm: khatm,
      taraweeh: taraweeh,
      prayers: prayers,
      resume: resume,
      say: say,
    );
  }

  static GlancePrayer _prayer(AppLocalizations l, GlanceFormat format, Prayer p, DateTime at) {
    final name = prayerName(l, p);
    final time = format.time(at);
    return GlancePrayer(name: name, at: at, time: time, next: l.prayerNext(name, time));
  }

  /// Taraweeh's juz on a Ramadan day (or the eve of the first night), once
  /// Taraweeh has a place reached this Ramadan; else null.
  static GlanceMeter? _taraweeh(AppLocalizations l, GlanceInputs inputs, DateTime day) {
    final reached = inputs.taraweeh;
    if (reached == null) return null;
    final context = DayContext.of(day, hijriAdjustment: inputs.hijriAdjustment);
    final DateTime eve;
    if (context.isRamadan) {
      final start = DateTime(day.year, day.month, day.day - (context.hijri.day - 1));
      eve = DateTime(start.year, start.month, start.day - 1);
    } else if (context.isRamadanNight) {
      eve = day;
    } else {
      return null;
    }
    if (reached.at.isBefore(eve)) return null; // a past Ramadan's place
    final juz = inputs.quran.juzOf(reached.verseId);
    return GlanceMeter(read: juz, total: 30, text: l.glanceTaraweeh(juz));
  }
}
