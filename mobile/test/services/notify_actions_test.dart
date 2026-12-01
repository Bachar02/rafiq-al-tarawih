import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/core/prayer/prayer_times.dart';
import 'package:rafiq/data/notify_inbox.dart';
import 'package:rafiq/data/notify_log.dart' show notifyKey;
import 'package:rafiq/data/prayer_settings.dart';
import 'package:rafiq/data/settings.dart';
import 'package:rafiq/features/notifications/notification_policy.dart';
import 'package:rafiq/l10n/l10n.dart';
import 'package:rafiq/services/notify_actions.dart';
import 'package:rafiq/services/reminders.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../support/fakes.dart';

/// The phone as the buttons' handler sees it: the shade, the Later
/// notifications scheduled, what was withdrawn.
class FakeActionPhone implements ActionPhone {
  final shade = <ShadeNote>[];
  final pending = <int, String?>{};
  final cancelled = <int>[];
  final later =
      <int, ({Reminder reminder, ReminderKind kind, String payload, String channel, List<NotifyButton> buttons})>{};

  @override
  Future<List<ShadeNote>> shown() async => List.of(shade);

  @override
  Future<Map<int, String?>> pendingLater() async => Map.of(pending);

  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
    shade.removeWhere((n) => n.id == id);
    pending.remove(id);
  }

  @override
  Future<void> scheduleLater(
    int id,
    Reminder reminder, {
    required ReminderKind kind,
    required String payload,
    required String channelName,
    required List<NotifyButton> buttons,
  }) async {
    pending[id] = payload;
    later[id] = (reminder: reminder, kind: kind, payload: payload, channel: channelName, buttons: buttons);
  }
}

class MemoryInbox implements ActionInbox {
  final entries = <InboxEntry>[];

  @override
  Future<void> add(InboxEntry entry) async => entries.add(entry);

  @override
  Future<List<InboxEntry>> take() async {
    final taken = List.of(entries);
    entries.clear();
    return taken;
  }
}

/// The buttons (PLAN.md §44, P2): what a press does on the phone and in
/// the inbox, before the app is even opened. Wednesday 4 November 2026.
void main() {
  final l = lookupAppLocalizations(const Locale('en'));
  late FakeActionPhone phone;
  late MemoryInbox inbox;

  final taskKey = notifyKey('task:w', DateTime(2026, 11, 4, 14));
  final taskPayload = taggedPayload(myDayPayload, taskKey);
  final readingKey = notifyKey('reading', DateTime(2026, 11, 4, 20));
  final readingPayloadTagged = taggedPayload(readingPayload, readingKey);
  final tunis = const PrayerSettings().withPlace(loadCities().located(36.8065, 10.1815));

  NotifyActionHandler handler(DateTime now, {AppSettings settings = const AppSettings(), PrayerSettings? prayer}) =>
      NotifyActionHandler(
        phone: phone,
        inbox: inbox,
        settings: settings,
        prayer: prayer ?? const PrayerSettings(),
        l10n: l,
        clock: () => now,
        wallClock: tunisClock,
      );

  setUp(() {
    phone = FakeActionPhone();
    inbox = MemoryInbox();
  });

  test('the buttons of each kind: tasks Done and Later, reading Later and Not today, the rest none (D6)', () {
    expect(buttonsFor(ReminderKind.task, l), [(id: 'done', label: 'Done'), (id: 'later', label: 'Later')]);
    expect(buttonsFor(ReminderKind.reading, l), [(id: 'later', label: 'Later'), (id: 'notToday', label: 'Not today')]);
    expect(buttonsFor(ReminderKind.note, l), isEmpty);
    expect(buttonsFor(ReminderKind.adhan, l), isEmpty);
  });

  group('Later', () {
    test('a task: the same notification half an hour on, with its buttons; the inbox says so', () async {
      phone.shade.add((id: taskIdBase, title: 'Walk', body: '14:00', payload: taskPayload));
      final now = DateTime(2026, 11, 4, 14, 2);
      await handler(now).handle(id: taskIdBase, actionId: 'later', payload: taskPayload);
      expect(phone.cancelled, [taskIdBase]);
      final later = phone.later[laterIdBase]!;
      expect(later.reminder.at, now.add(laterForTask));
      expect((later.reminder.title, later.reminder.body), ('Walk', '14:00'));
      expect(later.payload, taskPayload, reason: 'the same tag: Done on it ticks the same day');
      expect(later.kind, ReminderKind.task);
      expect(later.channel, l.taskChannel);
      expect(later.buttons, buttonsFor(ReminderKind.task, l));
      expect(inbox.entries, [InboxEntry(action: 'later', key: taskKey, at: now, laterAt: now.add(laterForTask))]);
    });

    test('the reading reminder: an hour on, Later and Not today again', () async {
      phone.shade.add((id: 0, title: 'Your daily reading', body: 'Continue', payload: readingPayloadTagged));
      final now = DateTime(2026, 11, 4, 20, 5);
      await handler(now).handle(id: 0, actionId: 'later', payload: readingPayloadTagged);
      final later = phone.later[laterIdBase]!;
      expect(later.reminder.at, now.add(laterForReading));
      expect(later.kind, ReminderKind.reading);
      expect(later.buttons, buttonsFor(ReminderKind.reading, l));
    });

    test('never inside a prayer window: moved to its end (D2)', () async {
      final asr = tunisClock(tunis.timesOn(DateTime(2026, 11, 4))!.at(Prayer.asr));
      // Pressed so that half an hour on falls 5 minutes before Asr.
      final now = asr.subtract(const Duration(minutes: 35));
      phone.shade.add((id: taskIdBase, title: 'Walk', body: '', payload: taskPayload));
      await handler(now, prayer: tunis).handle(id: taskIdBase, actionId: 'later', payload: taskPayload);
      expect(phone.later[laterIdBase]!.reminder.at, asr.add(PrayerWindows.after));
    });

    test('pressed again on its Later notification: the same id moves on, never two', () async {
      phone.shade.add((id: taskIdBase, title: 'Walk', body: '', payload: taskPayload));
      final first = DateTime(2026, 11, 4, 14, 2);
      await handler(first).handle(id: taskIdBase, actionId: 'later', payload: taskPayload);
      // It comes, and Later is pressed on it.
      phone.pending.remove(laterIdBase);
      phone.shade.add((id: laterIdBase, title: 'Walk', body: '', payload: taskPayload));
      final second = first.add(const Duration(minutes: 31));
      await handler(second).handle(id: laterIdBase, actionId: 'later', payload: taskPayload);
      expect(phone.pending.keys, [laterIdBase]);
      expect(phone.later[laterIdBase]!.reminder.at, second.add(laterForTask));
    });

    test('the same press delivered twice: one Later notification', () async {
      phone.shade.add((id: taskIdBase, title: 'Walk', body: '', payload: taskPayload));
      final now = DateTime(2026, 11, 4, 14, 2);
      await handler(now).handle(id: taskIdBase, actionId: 'later', payload: taskPayload);
      await handler(now).handle(id: taskIdBase, actionId: 'later', payload: taskPayload);
      expect(phone.pending, hasLength(1), reason: 'the second found nothing in the shade to bring back');
    });

    test('paused: nothing scheduled; the inbox still says it was pressed', () async {
      phone.shade.add((id: taskIdBase, title: 'Walk', body: '', payload: taskPayload));
      final now = DateTime(2026, 11, 4, 14, 2);
      final paused = AppSettings(pausedUntilMs: DateTime(2026, 11, 5).millisecondsSinceEpoch);
      await handler(now, settings: paused).handle(id: taskIdBase, actionId: 'later', payload: taskPayload);
      expect(phone.later, isEmpty);
      expect(inbox.entries.single.laterAt, isNull);
    });
  });

  test('Done: the notification and its Later go; the inbox has the tick for the app', () async {
    phone.shade.add((id: taskIdBase + 3, title: 'Walk', body: '', payload: taskPayload));
    phone.pending[laterIdBase + 2] = taskPayload;
    phone.pending[laterIdBase + 5] = taggedPayload(myDayPayload, notifyKey('task:x', DateTime(2026, 11, 4, 15)));
    final now = DateTime(2026, 11, 4, 14, 2);
    await handler(now).handle(id: taskIdBase + 3, actionId: 'done', payload: taskPayload);
    expect(phone.cancelled, [taskIdBase + 3, laterIdBase + 2]);
    expect(phone.pending.keys, [laterIdBase + 5], reason: 'another task keeps its Later');
    expect(inbox.entries, [InboxEntry(action: 'done', key: taskKey, at: now)]);
  });

  test('Not today: the reading reminder and any of its Later notifications go', () async {
    phone.shade.add((id: 0, title: 'Your daily reading', body: '', payload: readingPayloadTagged));
    phone.pending[laterIdBase] = taggedPayload(readingPayload, notifyKey('reading', DateTime(2026, 11, 3, 20)));
    phone.pending[laterIdBase + 1] = taskPayload;
    final now = DateTime(2026, 11, 4, 20, 1);
    await handler(now).handle(id: 0, actionId: 'notToday', payload: readingPayloadTagged);
    expect(phone.pending.keys, [laterIdBase + 1]);
    expect(inbox.entries.single.action, 'notToday');
  });

  test('what is not ours: withdrawn, nothing written', () async {
    await handler(DateTime(2026, 11, 4)).handle(id: 5, actionId: 'later', payload: readingPayload);
    await handler(DateTime(2026, 11, 4)).handle(id: 5, actionId: 'later', payload: 'kahf#kahf@2026-11-06T09:00');
    expect(phone.cancelled, [5, 5]);
    await handler(DateTime(2026, 11, 4)).handle(id: 5, actionId: 'open', payload: taskPayload);
    await handler(DateTime(2026, 11, 4)).handle(id: 5, actionId: null, payload: taskPayload);
    expect(phone.cancelled, [5, 5], reason: 'an unknown button or a tap: left alone');
    expect(inbox.entries, isEmpty);
  });

  group('the Later ids (3300–3307)', () {
    String p(String topic) => taggedPayload(myDayPayload, notifyKey(topic, DateTime(2026, 11, 4, 14)));

    test('its own id again; else a free one; else one only shown; else one by the key', () {
      expect(pickLaterId(taskKey, pending: {}, shown: {}), laterIdBase);
      expect(pickLaterId(taskKey, pending: {laterIdBase: p('task:a'), laterIdBase + 4: taskPayload}, shown: {}),
          laterIdBase + 4);
      expect(pickLaterId(taskKey, pending: {laterIdBase: p('task:a')}, shown: {laterIdBase + 1: p('task:b')}),
          laterIdBase + 2);
      final full = {for (var i = 0; i < laterIdCount; i++) laterIdBase + i: p('task:$i')};
      expect(pickLaterId(taskKey, pending: {...full}..remove(laterIdBase + 6), shown: {laterIdBase + 6: p('task:6')}),
          laterIdBase + 6);
      final id = pickLaterId(taskKey, pending: full, shown: {});
      expect(id, inInclusiveRange(laterIdBase, laterIdBase + laterIdCount - 1));
      expect(pickLaterId(taskKey, pending: full, shown: {}), id, reason: 'the same key, the same id');
    });

    test('in the id table and the alarm budget', () {
      expect(notificationIdRanges.where((r) => r.name == 'later').single.first, 3300);
      expect(AlarmBudget.later, laterIdCount);
      expect(AlarmBudget.unassigned, greaterThanOrEqualTo(100));
    });
  });

  test('a prayer window that ends in another: past both', () {
    final w = [
      (start: DateTime(2026, 1, 1, 12), end: DateTime(2026, 1, 1, 13)),
      (start: DateTime(2026, 1, 1, 12, 50), end: DateTime(2026, 1, 1, 13, 30)),
    ];
    expect(PrayerWindows.clear(DateTime(2026, 1, 1, 12, 10), w), DateTime(2026, 1, 1, 13, 30));
    expect(PrayerWindows.clear(DateTime(2026, 1, 1, 11), w), DateTime(2026, 1, 1, 11));
  });

  group('the inbox', () {
    test('an entry read back; anything else skipped', () {
      final e = InboxEntry(
          action: 'later', key: taskKey, at: DateTime(2026, 11, 4, 14, 2, 7), laterAt: DateTime(2026, 11, 4, 14, 32));
      expect(InboxEntry.fromJson(e.toJson()), e);
      expect(
          InboxEntry.fromJson(InboxEntry(action: 'done', key: taskKey, at: DateTime(2026)).toJson())!.laterAt, isNull);
      for (final bad in [
        null,
        3,
        'not json',
        '[]',
        jsonEncode({'a': 'open', 'k': taskKey, 't': 1}),
        jsonEncode({'a': 'done', 'k': '', 't': 1}),
        jsonEncode({'a': 'done', 'k': taskKey, 't': '1'}),
        jsonEncode({'a': 'later', 'k': taskKey, 't': 1, 'l': 'soon'}),
      ]) {
        expect(InboxEntry.fromJson(bad), isNull, reason: '$bad');
      }
    });

    test('its own file: presses kept apart, taken oldest first, then gone', () async {
      SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
      final store = PrefsActionInbox(SharedPreferencesAsync());
      final a = InboxEntry(action: 'done', key: taskKey, at: DateTime(2026, 11, 4, 14, 3));
      final b = InboxEntry(action: 'later', key: readingKey, at: DateTime(2026, 11, 4, 14, 1));
      await store.add(a);
      await store.add(b);
      await SharedPreferencesAsync().setString('press.bad', 'x');
      expect(await store.take(), [b, a]);
      expect(await store.take(), isEmpty);
    });
  });
}
