/// The buttons on notifications (PLAN.md §44, P2, D6–D7): Done and Later on
/// a task, Later and Not today on the daily reading reminder.
///
/// A button is handled by the plugin in a background isolate, whether or not
/// the app is running. The handler withdraws the notification, schedules
/// Later's notification itself (it must come even if the app is never
/// opened), and writes what was pressed to an inbox: never the app's own
/// records. The app takes the inbox each time it plans ([Reminders.takeActions])
/// and applies it: the log, the task's tick, the day's quiet.
library;

import 'dart:ui' show DartPluginRegistrant, PlatformDispatcher;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_android/shared_preferences_android.dart';

import '../data/notify_inbox.dart';
import '../data/notify_log.dart' show NotifyKind, NotifyTopic, parseNotifyKey;
import '../data/prayer_settings.dart';
import '../data/settings.dart';
import '../features/notifications/notification_policy.dart' show PrayerWindows;
import '../l10n/l10n.dart';
import 'reminders.dart';

/// How long Later waits (D6): a task half an hour, the reading an hour.
const laterForTask = Duration(minutes: 30);
const laterForReading = Duration(hours: 1);

/// The buttons of a kind, in [l]'s words: none for notes, the ayah, the
/// adhan.
List<NotifyButton> buttonsFor(ReminderKind kind, AppLocalizations l) => switch (kind) {
      ReminderKind.task => [
          (id: NotifyAction.done, label: l.notifyActionDone),
          (id: NotifyAction.later, label: l.notifyActionLater),
        ],
      ReminderKind.reading => [
          (id: NotifyAction.later, label: l.notifyActionLater),
          (id: NotifyAction.notToday, label: l.notifyActionNotToday),
        ],
      ReminderKind.adhan || ReminderKind.note => const [],
    };

/// A notification of the app's in the shade, as Android lists it.
typedef ShadeNote = ({int id, String? title, String? body, String? payload});

/// What the handler needs of the phone (tests replace it).
abstract interface class ActionPhone {
  /// The app's notifications in the shade now.
  Future<List<ShadeNote>> shown();

  /// The Later notifications scheduled and not yet shown: id → payload.
  Future<Map<int, String?>> pendingLater();

  Future<void> cancel(int id);

  /// [reminder] again at its time, as a Later notification of [kind] with
  /// id [id], carrying [payload] as it was (tag and all).
  Future<void> scheduleLater(
    int id,
    Reminder reminder, {
    required ReminderKind kind,
    required String payload,
    required String channelName,
    required List<NotifyButton> buttons,
  });
}

/// Where presses wait for the app (tests replace it).
abstract interface class ActionInbox {
  Future<void> add(InboxEntry entry);

  /// Everything waiting, oldest first; taking it clears it.
  Future<List<InboxEntry>> take();
}

/// The id Later uses for [key]: the one its notification already has in
/// the Later range (pressed again: the same one moves, never two); else a
/// free one; else one only shown (replaced when it comes); else one by the
/// key (never more than [laterIdCount] at a time).
@visibleForTesting
int pickLaterId(String key, {required Map<int, String?> pending, required Map<int, String?> shown}) {
  final ids = [for (var i = 0; i < laterIdCount; i++) laterIdBase + i];
  String? keyOf(String? payload) => payload == null ? null : payloadTag(payload);
  for (final id in ids) {
    if (keyOf(pending[id]) == key || keyOf(shown[id]) == key) return id;
  }
  for (final id in ids) {
    if (!pending.containsKey(id) && !shown.containsKey(id)) return id;
  }
  for (final id in ids) {
    if (!pending.containsKey(id)) return id;
  }
  return laterIdBase + key.codeUnits.fold(0, (a, b) => (a * 31 + b) & 0x7fffffff) % laterIdCount;
}

/// What a press does on the phone, then the inbox. Reads the user's
/// settings, writes nothing of the app's.
class NotifyActionHandler {
  NotifyActionHandler({
    required this.phone,
    required this.inbox,
    required this.settings,
    required this.prayer,
    required this.l10n,
    DateTime Function()? clock,
    DateTime Function(DateTime utc)? wallClock,
  })  : _clock = clock ?? DateTime.now,
        _wallClock = wallClock ?? ((t) => t.toLocal());

  final ActionPhone phone;
  final ActionInbox inbox;
  final AppSettings settings;
  final PrayerSettings prayer;
  final AppLocalizations l10n;
  final DateTime Function() _clock;
  final DateTime Function(DateTime utc) _wallClock;

  /// [actionId] pressed on the notification [id] whose payload is [payload].
  Future<void> handle({required int id, required String? actionId, required String? payload}) async {
    if (actionId == null || !NotifyAction.all.contains(actionId) || payload == null) return;
    final key = payloadTag(payload);
    final parsed = key == null ? null : parseNotifyKey(key);
    final kind = parsed == null ? null : NotifyTopic.kindOf(parsed.topic);
    final reminderKind = switch (kind) {
      NotifyKind.task => ReminderKind.task,
      NotifyKind.reading => ReminderKind.reading,
      _ => null,
    };
    if (key == null || reminderKind == null) {
      await phone.cancel(id);
      return;
    }
    final now = _clock();
    final shade = await phone.shown();
    ShadeNote? pressed;
    for (final n in shade) {
      if (n.id == id) pressed = n;
    }
    await phone.cancel(id);
    final pending = await phone.pendingLater();
    final shownLater = {
      for (final n in shade)
        if (n.id != id && n.id >= laterIdBase && n.id < laterIdBase + laterIdCount) n.id: n.payload,
    };

    // Later notifications that what was pressed makes pointless: the same
    // task done; any reading reminder on a day said to be quiet.
    bool moot(String? other) {
      final k = other == null ? null : payloadTag(other);
      if (k == null) return false;
      return switch (actionId) {
        NotifyAction.done => k == key,
        NotifyAction.notToday => parseNotifyKey(k)?.topic == NotifyTopic.reading,
        _ => false,
      };
    }

    for (final MapEntry(key: laterId, value: p) in {...pending, ...shownLater}.entries) {
      if (moot(p)) await phone.cancel(laterId);
    }

    DateTime? laterAt;
    if (actionId == NotifyAction.later && pressed != null && !settings.pausedAt(now)) {
      final wait = reminderKind == ReminderKind.task ? laterForTask : laterForReading;
      laterAt = PrayerWindows.clear(now.add(wait), _windows(now));
      final laterId = pickLaterId(key, pending: pending, shown: shownLater);
      await phone.scheduleLater(
        laterId,
        Reminder(at: laterAt, title: pressed.title ?? '', body: pressed.body ?? ''),
        kind: reminderKind,
        payload: payload,
        channelName: reminderKind == ReminderKind.task ? l10n.taskChannel : l10n.reminderChannel,
        buttons: buttonsFor(reminderKind, l10n),
      );
    }
    await inbox.add(InboxEntry(action: actionId, key: key, at: now, laterAt: laterAt));
  }

  /// The prayer windows of today and tomorrow (D2), where a place is set.
  List<TimeSpan> _windows(DateTime now) => [
        for (var d = 0; d < 2; d++)
          if (DateTime(now.year, now.month, now.day + d) case final day)
            if (prayer.timesOn(day) case final times?)
              ...PrayerWindows.of(times, friday: day.weekday == DateTime.friday, convert: _wallClock),
      ];
}

/// The inbox: its own small preferences file on Android, apart from the
/// app's records, written by the handler and taken by the app. Each press
/// is its own entry, so taking never loses one written meanwhile.
class PrefsActionInbox implements ActionInbox {
  PrefsActionInbox([SharedPreferencesAsync? prefs])
      : _prefs = prefs ??
            SharedPreferencesAsync(
              options: const SharedPreferencesAsyncAndroidOptions(
                backend: SharedPreferencesAndroidBackendLibrary.SharedPreferences,
                originalSharedPreferencesOptions: AndroidSharedPreferencesStoreOptions(fileName: 'rafiq_notify_inbox'),
              ),
            );

  final SharedPreferencesAsync _prefs;

  static const _prefix = 'press.';

  @override
  Future<void> add(InboxEntry entry) =>
      _prefs.setString('$_prefix${entry.at.microsecondsSinceEpoch}.${entry.action}', entry.toJson());

  @override
  Future<List<InboxEntry>> take() async {
    final all = await _prefs.getAll();
    final keys = [
      for (final k in all.keys)
        if (k.startsWith(_prefix)) k
    ];
    final entries = [
      for (final k in keys)
        if (InboxEntry.fromJson(all[k]) case final e?) e
    ]..sort((a, b) => a.at.compareTo(b.at));
    for (final k in keys) {
      await _prefs.remove(k);
    }
    return entries;
  }
}

/// The plugin's background entry point for a button (see
/// [LocalReminders]): it runs in an isolate of its own, perhaps with the
/// app closed. Never throws.
@pragma('vm:entry-point')
Future<void> onNotificationAction(NotificationResponse response) async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsStore(prefs).load();
    final locale = settings.language.locale ?? resolveAppLocale(PlatformDispatcher.instance.locales);
    final plugin = FlutterLocalNotificationsPlugin();
    await LocalReminders.initializePlugin(plugin);
    await NotifyActionHandler(
      phone: PluginActionPhone(plugin),
      inbox: PrefsActionInbox(),
      settings: settings,
      prayer: PrayerSettingsStore(prefs).load(),
      l10n: lookupAppLocalizations(locale),
    ).handle(id: response.id ?? -1, actionId: response.actionId, payload: response.payload);
  } catch (_) {
    // Nothing to tell: the app reads the inbox (or not) when next shown.
  }
}
