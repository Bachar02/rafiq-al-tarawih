/// Local notifications, scheduled on the phone: the daily reading reminder,
/// the dhikr that comes now and then, and the adhan at each prayer time.
/// Nothing leaves the phone.
library;

import 'dart:convert' show jsonDecode;
import 'dart:io' show Platform;
import 'dart:math' show Random;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../data/notify_inbox.dart' show InboxEntry;
import '../data/notify_log.dart' show notifyKey;
import 'notification_ids.dart';
import 'notify_actions.dart';

export 'notification_ids.dart';

/// A button on a notification (PLAN.md §44, P2): [id] is a `NotifyAction`,
/// [label] what it says, in the interface language.
typedef NotifyButton = ({String id, String label});

/// One notification: when (local time) and what it says.
class Reminder {
  const Reminder({
    required this.at,
    required this.title,
    required this.body,
    this.expanded,
    this.tone,
    this.slot = 0,
    this.payload,
    this.topic,
    this.wording,
  });

  final DateTime at;
  final String title;

  /// One line when collapsed.
  final String body;

  /// The whole text when expanded, if more than [body].
  final String? expanded;

  /// How it makes itself known ([ReminderKind.adhan] only: the other kinds
  /// each have one fixed way).
  final ReminderTone? tone;

  /// Its place among its kind's ids ([ReminderKind.adhan] only): the same
  /// prayer of the same day keeps its slot from one scheduling to the next.
  final int slot;

  /// What tapping it opens ([ReminderKind.note] only: the other kinds each
  /// open one place).
  final String? payload;

  /// What it is about, for the notification log (PLAN.md §44): `reading`,
  /// `kahf`, `task:<id>`… Its payload then carries [tag], so a tap says which
  /// one it was. None for the adhan, which is never logged.
  final String? topic;

  /// Which wording it uses (PLAN.md §44, P5), for the log to learn from.
  final String? wording;

  /// The log's key for this notification, carried in its payload.
  String? get tag => topic == null ? null : notifyKey(topic!, at);

  @override
  bool operator ==(Object other) =>
      other is Reminder &&
      other.payload == payload &&
      other.topic == topic &&
      other.wording == wording &&
      other.at == at &&
      other.title == title &&
      other.body == body &&
      other.expanded == expanded &&
      other.tone == tone &&
      other.slot == slot;

  @override
  int get hashCode => Object.hash(at, title, body, expanded, tone, slot, payload, topic, wording);
}

/// A payload and the notification's [Reminder.tag], as the phone carries
/// them: `<payload>#<tag>`.
String taggedPayload(String payload, String? tag) => tag == null ? payload : '$payload#$tag';

/// What a tapped payload opens, without its tag.
String payloadRoute(String payload) {
  final i = payload.indexOf('#');
  return i < 0 ? payload : payload.substring(0, i);
}

/// The tag a tapped payload carries, if any.
String? payloadTag(String payload) {
  final i = payload.indexOf('#');
  return i < 0 || i == payload.length - 1 ? null : payload.substring(i + 1);
}

/// What the app's own Android code saw happen while the app was not
/// looking (PLAN.md §44): an ayah posted or swiped away, a dhikr shown or
/// its card closed.
@immutable
class NativeNotifyEvent {
  const NativeNotifyEvent(this.kind, this.at);

  static const ayahPosted = 'ayah_posted';
  static const ayahDismissed = 'ayah_dismissed';
  static const dhikrShown = 'dhikr_shown';
  static const dhikrClosed = 'dhikr_closed';

  final String kind;
  final DateTime at;

  @override
  bool operator ==(Object other) => other is NativeNotifyEvent && other.kind == kind && other.at == at;

  @override
  int get hashCode => Object.hash(kind, at);
}

/// The events Android's side sends (a JSON list of `{k, t}`, `t` in epoch
/// milliseconds); unreadable items are skipped.
List<NativeNotifyEvent> parseNativeEvents(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final list = jsonDecode(raw);
    if (list is! List) return const [];
    return [
      for (final e in list)
        if (e is Map && e['k'] is String && e['t'] is int)
          NativeNotifyEvent(e['k'] as String, DateTime.fromMillisecondsSinceEpoch(e['t'] as int)),
    ];
  } on FormatException {
    return const [];
  }
}

/// How an adhan makes itself known: a recording, a vibration, or neither.
/// Android fixes sound and vibration per notification channel, so each tone
/// is a channel of its own, which the user can also tune in the phone's
/// settings under [channelName].
@immutable
class ReminderTone {
  /// The adhan: [sound] is a raw resource of the Android app, without its
  /// extension. It also vibrates, which is all that is left of it when the
  /// phone is set to vibrate.
  const ReminderTone.sound(String this.sound, {required this.channelName}) : vibrate = true;

  /// A vibration, no sound.
  const ReminderTone.vibrate({required this.channelName})
      : sound = null,
        vibrate = true;

  /// Neither: a notification to be seen.
  const ReminderTone.silent({required this.channelName})
      : sound = null,
        vibrate = false;

  final String? sound;
  final bool vibrate;

  /// The channel's name in the phone's notification settings, in the
  /// interface language.
  final String channelName;

  /// One channel per recording, one for the vibration, one for silence.
  String get channelId => sound ?? (vibrate ? 'adhan_vibrate' : 'adhan_silent');

  bool get isSilent => sound == null && !vibrate;

  @override
  bool operator ==(Object other) =>
      other is ReminderTone && other.sound == sound && other.vibrate == vibrate && other.channelName == channelName;

  @override
  int get hashCode => Object.hash(sound, vibrate, channelName);
}

bool sameReminders(List<Reminder> a, List<Reminder> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// The kinds of notification [Reminders.replace] schedules, each with its
/// own channels (the user can silence one in Android's settings and keep the
/// others) and its own ids, so replacing one never touches the others. The
/// dhikr is apart: a rule, not a list ([Reminders.scheduleDhikr]).
enum ReminderKind {
  /// The daily reading reminder: a notification at the top of the screen.
  reading,

  /// The adhan: at the prayer's minute where Android allows it, each with
  /// its own [Reminder.tone].
  adhan,

  /// Notes (Al-Kahf on Fridays, encouragement): in the shade, never on the
  /// minute, each opening its own place ([Reminder.payload]).
  note,

  /// My Day's tasks: at the time the user gave, on the minute where Android
  /// allows it (the user chose that time), opening My Day.
  task,
}

/// What a reading reminder opens when tapped: the reader, where the user
/// left off.
const readingPayload = 'reading';

/// What a dhikr notification opens when tapped.
const dhikrPayload = 'adhkar';

/// What the Friday note opens: the reader at the start of Al-Kahf.
const kahfPayload = 'kahf';

/// A Ramadan note (PLAN.md §42, Phase C part 2): the khatm screen, to plan
/// the month's khatm.
const khatmPayload = 'khatm';

/// A task reminder (PLAN.md §42, Phase E): My Day.
const myDayPayload = 'myday';

/// "An ayah for you today" (PLAN.md §42, Phase D): `ayah|<verse id>`, the
/// passage's first ayah, opened with its meaning.
const ayahPayloadPrefix = 'ayah|';

/// The verse an ayah payload opens, or null when [payload] is not one.
int? ayahPayloadVerse(String payload) =>
    payload.startsWith(ayahPayloadPrefix) ? int.tryParse(payload.substring(ayahPayloadPrefix.length)) : null;

/// What the native side sends when an ayah notification is tapped:
/// `ayah:<verse id>` (android/.../Ayah.kt), the prayer times in the
/// notification bar's `prayer` (android/.../PrayerBar.kt), and the dhikr's
/// `adhkar`.
String? payloadOfNativeOpen(String? open) {
  if (open == null) return null;
  if (open.startsWith('ayah:')) return '$ayahPayloadPrefix${open.substring(5)}';
  if (open == adhanPayload) return adhanPayload;
  return dhikrPayload;
}

/// One passage as the ayah reminder shows it: [reference] above it (the
/// surah's name and the numbers, in the interface language) and the ayahs
/// in Arabic from the app's Quran text. [verseId], its first ayah, is what
/// a tap opens, with the meaning. [ramadanOnly]: drawn only in Ramadan.
@immutable
class AyahText {
  const AyahText({
    required this.id,
    required this.arabic,
    required this.reference,
    required this.verseId,
    this.ramadanOnly = false,
  });

  final String id;
  final String arabic;
  final String reference;
  final int verseId;
  final bool ramadanOnly;

  Map<String, Object?> toMap() =>
      {'id': id, 'arabic': arabic, 'reference': reference, 'verse': verseId, 'ramadanOnly': ramadanOnly};

  @override
  bool operator ==(Object other) =>
      other is AyahText &&
      other.id == id &&
      other.arabic == arabic &&
      other.reference == reference &&
      other.verseId == verseId &&
      other.ramadanOnly == ramadanOnly;

  @override
  int get hashCode => Object.hash(id, arabic, reference, verseId, ramadanOnly);
}

/// A span of time: [start] inclusive, [end] exclusive.
typedef TimeSpan = ({DateTime start, DateTime end});

/// "An ayah for you today" as a rule the phone follows by itself
/// (android/.../Ayah.kt), like the dhikr: once a day at a minute drawn for
/// that day between [fromHour] and [toHour], moved out of the [avoid] spans
/// (the prayers of the coming weeks), none at or before [quietUntil]
/// (Taraweeh). Each comes from a shuffled bag of [items], the passages
/// marked [AyahText.ramadanOnly] only within [ramadan]; the [titles] take
/// turns. No [items]: off.
@immutable
class AyahPlan {
  const AyahPlan({
    required this.titles,
    required this.fromHour,
    required this.toHour,
    required this.items,
    this.avoid = const [],
    this.ramadan = const [],
    this.quietUntil,
  });

  static const off = AyahPlan(titles: [], fromHour: 0, toHour: 0, items: []);

  final List<String> titles;
  final int fromHour;
  final int toHour;
  final List<AyahText> items;
  final List<TimeSpan> avoid;
  final List<TimeSpan> ramadan;
  final DateTime? quietUntil;

  bool get isOff => items.isEmpty;

  /// The same rule, quiet until [until] as well (a pause, PLAN.md §44).
  AyahPlan quietTill(DateTime until) => AyahPlan(
        titles: titles,
        fromHour: fromHour,
        toHour: toHour,
        items: items,
        avoid: avoid,
        ramadan: ramadan,
        quietUntil: quietUntil != null && quietUntil!.isAfter(until) ? quietUntil : until,
      );

  static List<List<int>> _spans(List<TimeSpan> spans) => [
        for (final s in spans) [s.start.millisecondsSinceEpoch, s.end.millisecondsSinceEpoch],
      ];

  Map<String, Object?> toMap() => {
        'titles': titles,
        'from': fromHour,
        'to': toHour,
        'quietUntil': quietUntil?.millisecondsSinceEpoch,
        'avoid': _spans(avoid),
        'ramadan': _spans(ramadan),
        'items': [for (final i in items) i.toMap()],
      };

  @override
  bool operator ==(Object other) =>
      other is AyahPlan &&
      listEquals(other.titles, titles) &&
      other.fromHour == fromHour &&
      other.toHour == toHour &&
      other.quietUntil == quietUntil &&
      listEquals(other.avoid, avoid) &&
      listEquals(other.ramadan, ramadan) &&
      listEquals(other.items, items);

  @override
  int get hashCode => Object.hash(Object.hashAll(titles), fromHour, toHour, quietUntil, avoid.length, items.length);
}

/// One dhikr as the reminders show it: the Arabic words, how to say them in
/// Latin letters ([said]), and what they mean. [said] and [meaning] are for
/// an interface that is not Arabic.
@immutable
class DhikrText {
  const DhikrText({required this.id, required this.arabic, this.said, this.meaning});

  /// The dhikr's id: the same dhikr in another language keeps it.
  final String id;
  final String arabic;
  final String? said;
  final String? meaning;

  /// Everything, one per line: the expanded notification.
  String get expanded => [arabic, if (said != null) said!, if (meaning != null) meaning!].join('\n');

  Map<String, Object?> toMap() => {'id': id, 'arabic': arabic, 'said': said, 'meaning': meaning};

  @override
  bool operator ==(Object other) =>
      other is DhikrText && other.id == id && other.arabic == arabic && other.said == said && other.meaning == meaning;

  @override
  int get hashCode => Object.hash(id, arabic, said, meaning);
}

/// The dhikr reminders as a rule the phone follows by itself, for as long
/// as it is on: one on the hour every [everyHours] hours from [fromHour] to
/// [toHour] each day (local time), none at or before [quietUntil], each
/// drawn when it comes from [items] (see [DhikrDeck]). No [items]: off. A
/// slot inside one of the [avoid] spans (the prayer windows, PLAN.md §44
/// D2) comes at the span's end instead.
///
/// android/.../Dhikr.kt follows the same rule; [times] is it in Dart.
@immutable
class DhikrPlan {
  const DhikrPlan({
    required this.title,
    required this.everyHours,
    required this.fromHour,
    required this.toHour,
    required this.items,
    this.quietUntil,
    this.avoid = const [],
  });

  /// No reminders.
  static const off = DhikrPlan(title: '', everyHours: 1, fromHour: 0, toHour: 0, items: []);

  /// Above each dhikr: the card's and the notification's title.
  final String title;
  final int everyHours;
  final int fromHour;
  final int toHour;
  final DateTime? quietUntil;
  final List<DhikrText> items;
  final List<TimeSpan> avoid;

  bool get isOff => items.isEmpty;

  /// The same rule, quiet until [until] as well (a pause, PLAN.md §44).
  DhikrPlan quietTill(DateTime until) => DhikrPlan(
        title: title,
        everyHours: everyHours,
        fromHour: fromHour,
        toHour: toHour,
        items: items,
        avoid: avoid,
        quietUntil: quietUntil != null && quietUntil!.isAfter(until) ? quietUntil : until,
      );

  /// [at], or the end of the [avoid] span it falls in.
  DateTime _clear(DateTime at) {
    for (final s in avoid) {
      if (!at.isBefore(s.start) && at.isBefore(s.end)) return s.end;
    }
    return at;
  }

  /// The slots after [now] (and after [quietUntil]) on each of the [days]
  /// days from [now]'s, moved out of the [avoid] spans (two that land on
  /// the same minute are one).
  List<DateTime> times({required DateTime now, required int days}) {
    final quiet = quietUntil;
    final after = quiet != null && quiet.isAfter(now) ? quiet : now;
    final step = everyHours < 1 ? 1 : everyHours;
    final slots = <DateTime>{
      for (var d = 0; d < days; d++)
        for (var h = fromHour; h <= toHour; h += step)
          if (_clear(DateTime(now.year, now.month, now.day + d, h)) case final at when at.isAfter(after)) at,
    };
    return slots.toList()..sort();
  }

  Map<String, Object?> toMap() => {
        'title': title,
        'every': everyHours,
        'from': fromHour,
        'to': toHour,
        'quietUntil': quietUntil?.millisecondsSinceEpoch,
        'avoid': [
          for (final s in avoid) [s.start.millisecondsSinceEpoch, s.end.millisecondsSinceEpoch],
        ],
        'items': [for (final i in items) i.toMap()],
      };

  @override
  bool operator ==(Object other) =>
      other is DhikrPlan &&
      other.title == title &&
      other.everyHours == everyHours &&
      other.fromHour == fromHour &&
      other.toHour == toHour &&
      other.quietUntil == quietUntil &&
      listEquals(other.avoid, avoid) &&
      listEquals(other.items, items);

  @override
  int get hashCode => Object.hash(title, everyHours, fromHour, toHour, quietUntil, avoid.length, Object.hashAll(items));
}

/// Which dhikr comes next: a shuffled bag. Every one of the adhkar comes
/// once, in a random order, before the bag is shuffled again; the first of
/// a round is never the last of the round before, so the same dhikr never
/// comes twice in a row. (android/.../Dhikr.kt draws the same way.)
class DhikrDeck {
  DhikrDeck([Random? random]) : _random = random ?? Random();

  final Random _random;
  final _bag = <String>[];
  String? _last;

  /// The next of [items] (not empty). Adhkar no longer offered drop out of
  /// the bag; new ones join at the next shuffle.
  DhikrText draw(List<DhikrText> items) {
    assert(items.isNotEmpty);
    final byId = {for (final i in items) i.id: i};
    _bag.removeWhere((id) => !byId.containsKey(id));
    if (_bag.isEmpty) {
      _bag.addAll(byId.keys.toList()..shuffle(_random));
      if (_bag.length > 1 && _bag.first == _last) _bag.add(_bag.removeAt(0));
    }
    final id = _bag.removeAt(0);
    _last = id;
    return byId[id]!;
  }
}

/// Where the plugin schedules the dhikr (not Android): this many days ahead.
const dhikrDays = 14;

int dhikrNotificationId(DateTime at) {
  final day = DateTime.utc(at.year, at.month, at.day).difference(DateTime.utc(2000)).inDays;
  return dhikrIdBase + (day * 24 + at.hour) % dhikrIdCycle;
}

/// What an adhan notification opens when tapped. Its payload starts with
/// this; the rest tells one scheduling from another (see [isAdhanPayload]).
const adhanPayload = 'prayer';

bool isAdhanPayload(String payload) => payload == adhanPayload || payload.startsWith('$adhanPayload|');

/// How long an adhan stays in the shade: by then the prayer is under way.
const adhanShownFor = Duration(minutes: 30);

/// The slots of a day's adhans: [adhanSlotsPerDay] for each of
/// [adhanSlotDays] days, after which the days come round again.
const adhanSlotsPerDay = 8;
const adhanSlotDays = 60;

/// The slot of the [index]th notification (0..7) of the calendar day
/// [year]-[month]-[day].
int adhanSlot(int year, int month, int day, int index) {
  assert(index >= 0 && index < adhanSlotsPerDay);
  final days = DateTime.utc(year, month, day).difference(DateTime.utc(2000)).inDays;
  return (days % adhanSlotDays) * adhanSlotsPerDay + index;
}

/// The phone's notifications (tests replace it).
abstract interface class Reminders {
  /// Asks for permission to notify (Android 13+). True if notifications
  /// can be shown.
  Future<bool> requestPermission();

  /// Replaces every scheduled notification of [kind] with [reminders]
  /// (none: cancel them all). [channelName] is the name Android shows in the
  /// app's notification settings, in the interface language. [buttons]: on
  /// each of them (PLAN.md §44, P2).
  Future<void> replace(
    List<Reminder> reminders, {
    required String channelName,
    ReminderKind kind,
    List<NotifyButton> buttons,
  });

  /// From now on, the dhikr reminders follow [plan] ([DhikrPlan.off]: none).
  /// [closeLabel] is what a screen reader says closes a dhikr's card.
  Future<void> scheduleDhikr(DhikrPlan plan, {required String channelName, required String closeLabel});

  /// From now on, "An ayah for you today" follows [plan] ([AyahPlan.off]:
  /// none). Android only: elsewhere nothing is scheduled.
  Future<void> scheduleAyahs(AyahPlan plan, {required String channelName});

  /// Calls [handler] with the payload of a notification the user taps,
  /// including one that launched the app.
  Future<void> onOpen(void Function(String payload) handler);

  /// Whether notifications are allowed for the app. Never asks.
  Future<bool> allowed();

  /// Whether a notification can be scheduled for an exact minute. Android 12
  /// and later keep that for apps the user allows to set alarms ("Alarms &
  /// reminders"); without it a notification may come up to an hour late.
  Future<bool> canScheduleExact();

  /// Opens the phone's "Alarms & reminders" setting for the app, and says
  /// whether exact scheduling is allowed once the user comes back.
  Future<bool> requestExact();

  /// Shows [reminder] now, whatever its time: the adhan's test.
  Future<void> show(Reminder reminder);

  /// Whether a dhikr can be shown in its card on the screen, over other
  /// apps: Android's "Appear on top" permission. False elsewhere.
  Future<bool> canShowOnScreen();

  /// Opens the phone's "Appear on top" setting for the app, and says whether
  /// it is allowed once the user comes back.
  Future<bool> requestShowOnScreen();

  /// Shows a dhikr now, drawn from [plan]'s adhkar the way the scheduled
  /// ones are.
  Future<void> showDhikr(DhikrPlan plan, {required String channelName, required String closeLabel});

  /// What the app's own Android code saw since last asked (the ayah, the
  /// dhikr), oldest first; taking them clears them. None elsewhere.
  Future<List<NativeNotifyEvent>> takeEvents();

  /// The ids of the app's notifications still in the shade now. (Android's
  /// list gives ids, not payloads: the notification log knows which
  /// notification each id was given at the last scheduling.)
  Future<Set<int>> shownIds();

  /// Opens the phone's notification settings for the app.
  Future<void> openSettings();

  /// The buttons pressed since last asked (PLAN.md §44, P2), oldest first;
  /// taking them clears them.
  Future<List<InboxEntry>> takeActions();

  /// The Later notifications, scheduled or in the shade: id → payload.
  Future<Map<int, String?>> laterNotes();

  /// Withdraws the Later notification [id], scheduled or shown.
  Future<void> cancelLater(int id);
}

/// [Reminders] through flutter_local_notifications.
class LocalReminders implements Reminders {
  LocalReminders([FlutterLocalNotificationsPlugin? plugin]) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _ready;
  void Function(String payload)? _onOpen;
  bool _launchHandled = false;

  /// A channel of high importance, so the reminder shows at the top of the
  /// screen. Android fixes a channel's importance once created, so the
  /// first one (`daily_reading`, of default importance: the shade only) is
  /// deleted and this one takes its place.
  static const _readingChannel = 'reading_reminder';
  static const _oldReadingChannel = 'daily_reading';
  static const _readingGroup = 'reading';
  static const _dhikrChannel = 'adhkar';

  /// The app's own Android code: the dhikr's alarms, its card on the screen,
  /// and the "Appear on top" permission (android/.../Dhikr.kt).
  static const _native = MethodChannel('app.rafiq.rafiq/dhikr');

  /// The dhikr is the app's own on Android; elsewhere the plugin notifies.
  static bool get _nativeDhikr => Platform.isAndroid;

  /// What 0.8 and earlier left: the plugin's dhikr notifications and the
  /// default-importance reading channel, cleared by the first scheduling of
  /// each process.
  bool _oldCleared = false;

  /// The first adhans of a new process are scheduled this many at once; the
  /// rest follow one at a time, [_breath] apart (see [_replaceAdhan]).
  static const _atOnce = 12;
  static const _breath = Duration(milliseconds: 40);

  /// Nothing scheduled by this process yet: its first adhans are all set
  /// again, whatever the plugin's list says.
  bool _adhanUnchecked = true;

  /// The monochrome book drawn in the status bar (res/drawable).
  static const _icon = 'ic_stat_rafiq';

  Future<void> _init() => _ready ??= initializePlugin(
        _plugin,
        onOpen: (response) {
          final payload = response.payload;
          // A button is the background handler's (onNotificationAction).
          if (payload != null && response.actionId == null) _onOpen?.call(payload);
        },
        onAction: onNotificationAction,
      );

  /// The plugin made ready: by the app ([onOpen] for a tap, [onAction] for a
  /// button, in a background isolate), and by the buttons' isolate itself
  /// (neither: what the app gave is kept).
  static Future<void> initializePlugin(
    FlutterLocalNotificationsPlugin plugin, {
    DidReceiveNotificationResponseCallback? onOpen,
    DidReceiveBackgroundNotificationResponseCallback? onAction,
  }) =>
      plugin
          .initialize(
            settings: const InitializationSettings(
              android: AndroidInitializationSettings(_icon),
              iOS: DarwinInitializationSettings(
                requestAlertPermission: false,
                requestBadgePermission: false,
                requestSoundPermission: false,
              ),
            ),
            onDidReceiveNotificationResponse: onOpen,
            onDidReceiveBackgroundNotificationResponse: onAction,
          )
          .then((_) {});

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _android;
    if (android != null) {
      // Null below Android 13, where no permission is asked: then whether
      // the user turned notifications off for the app decides.
      final granted = await android.requestNotificationsPermission();
      return granted ?? await android.areNotificationsEnabled() ?? true;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    return await ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<void> onOpen(void Function(String payload) handler) async {
    _onOpen = handler;
    await _init();
    if (_nativeDhikr) {
      // A dhikr's notification (no "Appear on top") opens the app itself.
      _native.setMethodCallHandler((call) async {
        if (call.method == 'open') _onOpen?.call(payloadOfNativeOpen(call.arguments as String?)!);
      });
    }
    if (_launchHandled) return;
    _launchHandled = true;
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final payload = launch?.notificationResponse?.payload;
    if ((launch?.didNotificationLaunchApp ?? false) && payload != null) {
      handler(payload);
    } else if (_nativeDhikr) {
      final open = payloadOfNativeOpen(await _native.invokeMethod<String>('takeLaunchOpen'));
      if (open != null) handler(open);
    }
  }

  @override
  Future<void> replace(
    List<Reminder> reminders, {
    required String channelName,
    ReminderKind kind = ReminderKind.reading,
    List<NotifyButton> buttons = const [],
  }) async {
    await _init();
    await _clearOld();
    switch (kind) {
      case ReminderKind.reading:
        await _replaceReading(reminders, channelName, buttons);
      case ReminderKind.adhan:
        await _replaceAdhan(reminders);
      case ReminderKind.note:
        await _replaceNotes(reminders, channelName);
      case ReminderKind.task:
        await _replaceTasks(reminders, channelName, buttons);
    }
  }

  @override
  Future<List<InboxEntry>> takeActions() async {
    if (!Platform.isAndroid) return const [];
    return PrefsActionInbox().take();
  }

  @override
  Future<Map<int, String?>> laterNotes() async {
    await _init();
    bool later(int? id) => id != null && id >= laterIdBase && id < laterIdBase + laterIdCount;
    return {
      for (final p in await _plugin.pendingNotificationRequests())
        if (later(p.id)) p.id: p.payload,
      for (final n in await _android?.getActiveNotifications() ?? const <ActiveNotification>[])
        if (later(n.id)) n.id!: n.payload,
    };
  }

  @override
  Future<void> cancelLater(int id) async {
    await _init();
    await _plugin.cancel(id: id);
  }

  @override
  Future<void> scheduleDhikr(DhikrPlan plan, {required String channelName, required String closeLabel}) async {
    await _init();
    await _clearOld();
    if (_nativeDhikr) {
      await _native.invokeMethod<void>('schedule', {
        'plan': plan.isOff ? null : plan.toMap(),
        'channelName': channelName,
        'closeLabel': closeLabel,
      });
    } else {
      await _replaceDhikr(plan, channelName);
    }
  }

  @override
  Future<void> scheduleAyahs(AyahPlan plan, {required String channelName}) async {
    // Android only (android/.../Ayah.kt): the app ships for Android; there
    // is no plugin fallback to keep a daily draw going elsewhere.
    if (!_nativeDhikr) return;
    await _native.invokeMethod<void>('scheduleAyah', {
      'plan': plan.isOff ? null : plan.toMap(),
      'channelName': channelName,
    });
  }

  /// Not Android: which dhikr each notification brings.
  final _deck = DhikrDeck();

  Future<void> _clearOld() async {
    if (_oldCleared || !Platform.isAndroid) return;
    _oldCleared = true;
    await _android?.deleteNotificationChannel(channelId: _oldReadingChannel);
    for (final p in await _plugin.pendingNotificationRequests()) {
      if (p.id >= dhikrIdBase && p.id < dhikrIdBase + dhikrIdCycle) await _plugin.cancel(id: p.id);
    }
  }

  @override
  Future<bool> canShowOnScreen() async =>
      _nativeDhikr && (await _native.invokeMethod<bool>('canShowOnScreen') ?? false);

  @override
  Future<bool> requestShowOnScreen() async =>
      _nativeDhikr && (await _native.invokeMethod<bool>('requestShowOnScreen') ?? false);

  @override
  Future<void> showDhikr(DhikrPlan plan, {required String channelName, required String closeLabel}) async {
    if (plan.isOff) return;
    if (_nativeDhikr) {
      await _native.invokeMethod<void>('show', {
        'plan': plan.toMap(),
        'channelName': channelName,
        'closeLabel': closeLabel,
      });
      return;
    }
    await _init();
    final text = _deck.draw(plan.items);
    await _plugin.show(
      id: dhikrIdBase + dhikrIdCycle - 1,
      title: plan.title,
      body: text.arabic,
      notificationDetails: _dhikrDetails(text, channelName),
      payload: dhikrPayload,
    );
  }

  @override
  Future<List<NativeNotifyEvent>> takeEvents() async {
    if (!_nativeDhikr) return const [];
    return parseNativeEvents(await _native.invokeMethod<String>('takeEvents'));
  }

  @override
  Future<void> openSettings() async {
    if (Platform.isAndroid) await _native.invokeMethod<void>('openNotificationSettings');
  }

  @override
  Future<Set<int>> shownIds() async {
    await _init();
    final android = _android;
    if (android == null) return const {};
    return {
      for (final n in await android.getActiveNotifications())
        if (n.id case final id?) id,
    };
  }

  @override
  Future<bool> allowed() async {
    await _init();
    return await _android?.areNotificationsEnabled() ?? true;
  }

  @override
  Future<bool> canScheduleExact() async {
    await _init();
    // Not Android: notifications are always on time.
    return await _android?.canScheduleExactNotifications() ?? true;
  }

  @override
  Future<bool> requestExact() async {
    await _init();
    final android = _android;
    if (android == null) return true;
    await android.requestExactAlarmsPermission();
    return await android.canScheduleExactNotifications() ?? true;
  }

  @override
  Future<void> show(Reminder reminder) async {
    await _init();
    await _plugin.show(
      id: adhanTestId,
      title: reminder.title,
      body: reminder.body,
      notificationDetails: _adhanDetails(reminder),
      payload: adhanPayload,
    );
  }

  /// The buttons as Android shows them: handled in the background
  /// (onNotificationAction), which withdraws the notification itself after
  /// reading its text (Later shows it again).
  static List<AndroidNotificationAction> _actions(List<NotifyButton> buttons) => [
        for (final b in buttons)
          AndroidNotificationAction(b.id, b.label, showsUserInterface: false, cancelNotification: false),
      ];

  /// How the reading reminder shows, and its Later.
  static NotificationDetails readingDetails(String channelName, List<NotifyButton> buttons) => NotificationDetails(
        android: AndroidNotificationDetails(
          _readingChannel,
          channelName,
          icon: _icon,
          // At the top of the screen, with the phone's notification sound.
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
          visibility: NotificationVisibility.public,
          // Its own group: Android 16 marks an ungrouped notification silent
          // when another of the app's is already in the shade (see the adhan's).
          groupKey: _readingGroup,
          actions: _actions(buttons),
        ),
        iOS: const DarwinNotificationDetails(),
      );

  Future<void> _replaceReading(List<Reminder> reminders, String channelName, List<NotifyButton> buttons) async {
    // Cancelling also clears one already shown: read today, it goes.
    for (var id = readingIdBase; id < readingIdBase + readingIdCount; id++) {
      await _plugin.cancel(id: id);
    }
    final details = readingDetails(channelName, buttons);
    // On the minute when Android allows it (the adhan asks), else within
    // Android's window (up to an hour).
    final mode =
        await canScheduleExact() ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
    for (final (i, r) in reminders.take(readingIdCount).indexed) {
      await _schedule(readingIdBase + i, r, details, mode: mode, payload: r.payload ?? readingPayload);
    }
  }

  static const _noteChannel = 'notes';
  static const _noteGroup = 'notes';

  /// Notes: all cancelled (one already shown goes too: what it asked is
  /// done, or a newer note says it), then the new ones, within Android's
  /// window. A note needs no exact minute.
  Future<void> _replaceNotes(List<Reminder> reminders, String channelName) async {
    for (var id = noteIdBase; id < noteIdBase + noteIdCount; id++) {
      await _plugin.cancel(id: id);
    }
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _noteChannel,
        channelName,
        icon: _icon,
        // In the shade with the phone's sound, not over what the user does.
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        category: AndroidNotificationCategory.reminder,
        visibility: NotificationVisibility.public,
        // Its own group (Android 16 silences an ungrouped newcomer).
        groupKey: _noteGroup,
      ),
      iOS: const DarwinNotificationDetails(),
    );
    for (final (i, r) in reminders.take(noteIdCount).indexed) {
      await _schedule(noteIdBase + i, r, details, payload: r.payload ?? readingPayload);
    }
  }

  static const _taskChannel = 'tasks';
  static const _taskGroup = 'tasks';

  /// My Day's tasks: all cancelled (one shown goes too: done, or a newer
  /// list says it), then the new ones, on the minute where Android allows
  /// it (a time the user chose, like the reading reminder), else within
  /// Android's window.
  /// How a task reminder shows, and its Later.
  static NotificationDetails taskDetails(String channelName, List<NotifyButton> buttons) => NotificationDetails(
        android: AndroidNotificationDetails(
          _taskChannel,
          channelName,
          icon: _icon,
          // At the top of the screen with the phone's sound: the user asked
          // to be told at that time.
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
          visibility: NotificationVisibility.public,
          // Its own group (Android 16 silences an ungrouped newcomer).
          groupKey: _taskGroup,
          actions: _actions(buttons),
        ),
        iOS: const DarwinNotificationDetails(),
      );

  Future<void> _replaceTasks(List<Reminder> reminders, String channelName, List<NotifyButton> buttons) async {
    for (var id = taskIdBase; id < taskIdBase + taskIdCount; id++) {
      await _plugin.cancel(id: id);
    }
    if (reminders.isEmpty) return;
    final details = taskDetails(channelName, buttons);
    final mode =
        await canScheduleExact() ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
    for (final (i, r) in reminders.take(taskIdCount).indexed) {
      await _schedule(taskIdBase + i, r, details, mode: mode, payload: r.payload ?? myDayPayload);
    }
  }

  /// Not Android: no code of the app's own runs at a dhikr's time, so the
  /// plugin schedules the next [dhikrDays] days of them, each dhikr drawn
  /// now. Moved on whenever the app sends the plan again (daily at most).
  Future<void> _replaceDhikr(DhikrPlan plan, String channelName) async {
    for (final p in await _plugin.pendingNotificationRequests()) {
      if (p.id >= dhikrIdBase && p.id < dhikrIdBase + dhikrIdCycle) await _plugin.cancel(id: p.id);
    }
    if (plan.isOff) return;
    for (final at in plan.times(now: DateTime.now(), days: dhikrDays)) {
      final text = _deck.draw(plan.items);
      await _schedule(
        dhikrNotificationId(at),
        Reminder(at: at, title: plan.title, body: text.arabic, expanded: text.expanded),
        _dhikrDetails(text, channelName),
        payload: dhikrPayload,
      );
    }
  }

  /// The adhans: a month of them, each at its prayer's minute if Android
  /// allows exact alarms, else whenever Android delivers it.
  ///
  /// As for the dhikr, only what changed is cancelled or scheduled. But the
  /// plugin's list of what is pending is its own record, not Android's: a
  /// phone that force-stops the app (or a maker's battery saver that does
  /// the same when the app is swiped away) drops every alarm and leaves the
  /// record as it was. So the first time a process schedules, every adhan
  /// is set again: the next few at once, the rest spaced out so that
  /// opening the app stays smooth.
  Future<void> _replaceAdhan(List<Reminder> reminders) async {
    final exact = await canScheduleExact();
    bool ours(int id) => id >= adhanIdBase && id < adhanIdBase + adhanIdCycle && id != adhanTestId;
    final pending = {
      for (final p in await _plugin.pendingNotificationRequests())
        if (ours(p.id)) p.id: p,
    };
    final wanted = {for (final r in reminders) adhanIdBase + r.slot: r};
    // The payload tells the channel and the mode: a change of tone, or of
    // the permission, is a change even when the words are the same.
    String payload(Reminder r) => '$adhanPayload|${r.tone?.channelId}|${exact ? 'exact' : 'inexact'}';
    bool same(PendingNotificationRequest p, Reminder r) =>
        p.title == r.title && p.body == r.body && p.payload == payload(r);
    final unchecked = _adhanUnchecked;
    _adhanUnchecked = false;
    for (final MapEntry(key: id, value: p) in pending.entries) {
      final r = wanted[id];
      if (r == null || !same(p, r)) await _plugin.cancel(id: id);
    }
    var set = 0;
    for (final MapEntry(key: id, value: r) in wanted.entries) {
      final p = pending[id];
      if (!unchecked && p != null && same(p, r)) continue;
      if (unchecked && set >= _atOnce) await Future<void>.delayed(_breath);
      await _schedule(
        id,
        r,
        _adhanDetails(r),
        payload: payload(r),
        mode: exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
      );
      set++;
    }
  }

  static const _adhanGroup = 'adhan';

  /// A long buzz, a pause, and again: felt in a pocket, unlike a message.
  static final _vibration = Int64List.fromList([0, 600, 300, 600, 300, 900]);

  NotificationDetails _adhanDetails(Reminder r) {
    final tone = r.tone!;
    final sound = tone.sound;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        tone.channelId,
        tone.channelName,
        icon: _icon,
        // Heard or felt: at the top of the screen. Silent: in the shade.
        importance: tone.isSilent ? Importance.defaultImportance : Importance.high,
        priority: tone.isSilent ? Priority.defaultPriority : Priority.high,
        playSound: sound != null,
        sound: sound == null ? null : RawResourceAndroidNotificationSound(sound),
        enableVibration: tone.vibrate,
        vibrationPattern: tone.vibrate ? _vibration : null,
        timeoutAfter: adhanShownFor.inMilliseconds,
        // A reminder: Android 16's notification cooldown lets reminders
        // through at full volume.
        category: AndroidNotificationCategory.reminder,
        visibility: NotificationVisibility.public,
        // A group of the app's own. Android 16 gathers an app's ungrouped
        // notifications into one group, and silences one that arrives while
        // another is still in the shade (the reading reminder, an earlier
        // adhan): it marks the newcomer silent before it sounds. One that
        // names its group is left alone until it has been heard.
        groupKey: _adhanGroup,
      ),
      iOS: DarwinNotificationDetails(presentSound: sound != null),
    );
  }

  /// Not Android: a notification, silent, that waits until it is seen.
  NotificationDetails _dhikrDetails(DhikrText text, String channelName) => NotificationDetails(
        android: AndroidNotificationDetails(
          _dhikrChannel,
          channelName,
          icon: _icon,
          importance: Importance.high,
          priority: Priority.high,
          playSound: false,
          enableVibration: false,
          category: AndroidNotificationCategory.reminder,
          visibility: NotificationVisibility.public,
          // The whole dhikr, how to say it and its meaning when expanded.
          styleInformation: BigTextStyleInformation(text.expanded),
        ),
        iOS: const DarwinNotificationDetails(presentSound: false),
      );

  Future<void> _schedule(
    int id,
    Reminder r,
    NotificationDetails details, {
    String? payload,
    // Within minutes is fine for a reminder, and inexact alarms need no
    // special permission. Only the adhan asks for the minute.
    AndroidScheduleMode mode = AndroidScheduleMode.inexactAllowWhileIdle,
  }) =>
      scheduleOn(_plugin, id, r, details, payload: payload == null ? null : taggedPayload(payload, r.tag), mode: mode);

  /// [r] scheduled with [plugin] as notification [id], carrying [payload]
  /// as given.
  static Future<void> scheduleOn(
    FlutterLocalNotificationsPlugin plugin,
    int id,
    Reminder r,
    NotificationDetails details, {
    String? payload,
    AndroidScheduleMode mode = AndroidScheduleMode.inexactAllowWhileIdle,
  }) =>
      plugin.zonedSchedule(
        id: id,
        // The local wall-clock time, converted to an instant now: the
        // phone's own time zone rules (daylight saving included) place it.
        scheduledDate: tz.TZDateTime.from(r.at, tz.UTC),
        notificationDetails: details,
        androidScheduleMode: mode,
        title: r.title,
        body: r.body,
        payload: payload,
      );
}

/// [ActionPhone] through the plugin, in the buttons' isolate.
class PluginActionPhone implements ActionPhone {
  PluginActionPhone(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<List<ShadeNote>> shown() async => [
        for (final n in await _android?.getActiveNotifications() ?? const <ActiveNotification>[])
          if (n.id case final id?) (id: id, title: n.title, body: n.body, payload: n.payload),
      ];

  @override
  Future<Map<int, String?>> pendingLater() async => {
        for (final p in await _plugin.pendingNotificationRequests())
          if (p.id >= laterIdBase && p.id < laterIdBase + laterIdCount) p.id: p.payload,
      };

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<void> scheduleLater(
    int id,
    Reminder reminder, {
    required ReminderKind kind,
    required String payload,
    required String channelName,
    required List<NotifyButton> buttons,
  }) async {
    // Later is a time the user chose: on the minute where Android allows it.
    final exact = await _android?.canScheduleExactNotifications() ?? true;
    await LocalReminders.scheduleOn(
      _plugin,
      id,
      reminder,
      kind == ReminderKind.task
          ? LocalReminders.taskDetails(channelName, buttons)
          : LocalReminders.readingDetails(channelName, buttons),
      payload: payload,
      mode: exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
