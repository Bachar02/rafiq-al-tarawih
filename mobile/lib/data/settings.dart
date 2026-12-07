import 'package:flutter/material.dart' show Locale, ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/calendar/hijri.dart' show maxHijriAdjustment;

/// The interface language. [system] follows the phone (English when the
/// phone's language is not one Rafiq has).
enum AppLanguage {
  system(null),
  en(Locale('en')),
  fr(Locale('fr')),
  ar(Locale('ar'));

  const AppLanguage(this.locale);

  /// Null for [system].
  final Locale? locale;
}

/// How the reader shows the Quran: one continuous scroll, or the 604
/// Madinah-mushaf pages turned one at a time.
enum ReadingLayout { scroll, pages }

/// How much the app reminds on its own initiative (PLAN.md §44, D1): the
/// notes a day it may add to what the user set themselves.
enum NotifyLevel {
  /// Only what the user set: the adhan, tasks, the reminders turned on.
  mine(0),

  /// One note a day at most (the default).
  balanced(1),

  /// Two a day at most (as before §44).
  more(2);

  const NotifyLevel(this.notesPerDay);

  final int notesPerDay;
}

/// User settings. Immutable; changed through [SettingsStore].
class AppSettings {
  const AppSettings({
    this.serverAddress = defaultServerAddress,
    this.keepScreenOn = true,
    this.textScale = 1.0,
    this.showDiagnostics = false,
    this.themeMode = ThemeMode.system,
    this.darkDuringTaraweeh = true,
    this.taraweehIntroSeen = false,
    this.language = AppLanguage.system,
    this.readingLayout = ReadingLayout.scroll,
    this.dailyGoalPages = 0,
    this.bookmarksInQuranOrder = false,
    this.translationKey,
    this.tafsirKey,
    this.reminderOn = false,
    this.reminderMinutes = defaultReminderMinutes,
    this.reminderOffered = false,
    this.reminderLearned = '',
    this.reminderLearnedOffered = false,
    this.dhikrRemindersOn = false,
    this.dhikrEveryHours = defaultDhikrEveryHours,
    this.noteKahf = true,
    this.noteEncouragement = true,
    this.noteRamadan = true,
    this.noteLastTenNights = true,
    this.hijriAdjustment = 0,
    this.ayahRemindersOn = false,
    this.notifyLevel = NotifyLevel.balanced,
    this.pausedUntilMs = 0,
    this.pauseKeepsAdhan = true,
    this.useServer = false,
    this.wordHighlight = false,
    this.wordStaleSeconds = defaultWordStaleSeconds,
    this.heartShown = true,
    this.heartIntroSeen = false,
    this.developerShown = false,
  });

  /// The daily reading goals offered, in pages; 0 is off. 20 pages is a juz
  /// a day: the whole Quran in a month.
  static const dailyGoals = [0, 5, 10, 20, 40];

  /// The Android emulator's alias for the host machine. On a real phone this
  /// becomes the laptop's Wi-Fi address (the server prints it).
  static const defaultServerAddress = '10.0.2.2:8765';

  final String serverAddress;

  /// Recognise on the development server at [serverAddress] instead of on
  /// the phone (Settings → Developer). Off: Taraweeh mode is fully offline.
  final bool useServer;

  /// Highlight the word being recited in Taraweeh mode (Settings → Developer,
  /// experimental, off by default; PLAN.md §33). Hidden whenever the engine
  /// is not sure, and once the evidence for it is older than
  /// [wordStaleSeconds].
  final bool wordHighlight;
  final double wordStaleSeconds;

  /// Settings → Developer shown: hidden until the version under About is
  /// tapped seven times (the sideload build only; never in the Play build,
  /// see `developerToolsProvider`). While hidden, the developer settings
  /// above are not in effect.
  final bool developerShown;

  /// The heart (PLAN.md §46) at the top of More and the prayer checks on
  /// Prayer times. On by default; off hides both, the records stay.
  final bool heartShown;

  /// The heart's one-time introduction was shown.
  final bool heartIntroSeen;

  /// The thresholds offered for developer testing, in seconds.
  static const wordStaleChoices = [0.75, 1.0, 1.5, 2.0, 3.0];
  static const defaultWordStaleSeconds = 1.5;

  final bool keepScreenOn;

  /// Multiplier for Quran text size, [minTextScale] .. [maxTextScale]: the
  /// range validated with the Quran font (shaping, marks, line breaks).
  final double textScale;

  static const minTextScale = 0.85;
  static const maxTextScale = 1.6;

  /// Show the live transcript feed (for field testing).
  final bool showDiagnostics;

  /// The reader follows the phone by default. A value saved by an earlier
  /// version (which defaulted to dark) is kept as it is.
  final ThemeMode themeMode;

  /// Taraweeh mode is always dark, whatever [themeMode]: it is at night, in
  /// a dim prayer hall.
  final bool darkDuringTaraweeh;

  /// The first-run Taraweeh introduction (microphone, Ḥafṣ only, where to
  /// put the phone) has been shown. It is never shown again.
  final bool taraweehIntroSeen;

  final AppLanguage language;

  final ReadingLayout readingLayout;

  /// Pages a day, or 0 for no goal.
  final int dailyGoalPages;

  /// The Bookmarks tab lists in Quran order (else newest first).
  final bool bookmarksInQuranOrder;

  /// The translation and the tafsir the user chose (QuranEnc keys). Null
  /// until they choose: then one in the interface language is shown.
  final String? translationKey;
  final String? tafsirKey;

  /// The daily reading reminder (a local notification), and its time in
  /// minutes after midnight. Off until the user turns it on.
  final bool reminderOn;
  final int reminderMinutes;

  /// The reminder was offered once (after the first counted reading).
  final bool reminderOffered;

  /// A learned time the user accepted for the reminder (PLAN.md §44, P4):
  /// `LearnedReminder.stored`, empty for none ([reminderMinutes] then).
  final String reminderLearned;

  /// The learned time was offered (once: never switched on silently).
  final bool reminderLearnedOffered;

  /// 20:00: after the day's work, before sleep.
  static const defaultReminderMinutes = 20 * 60;

  /// A dhikr that pops up at the top of the screen every [dhikrEveryHours]
  /// through the day. Off until the user turns it on.
  final bool dhikrRemindersOn;
  final int dhikrEveryHours;

  /// Notes (PLAN.md §42, Phase C), each its own setting: Al-Kahf on a
  /// Friday morning; a word when a run of days is at stake or reading has
  /// stopped for a while. On by default; at most two notes a day in all.
  final bool noteKahf;
  final bool noteEncouragement;

  /// Notes by the Hijri calendar (Phase C, part 2), each its own setting:
  /// Ramadan is near; the last ten nights begin tonight. On by default,
  /// within the same two a day.
  final bool noteRamadan;
  final bool noteLastTenNights;

  /// Days added to the calculated Hijri date (−2..+2), to match the
  /// announcement where the user lives (lib/core/calendar/hijri.dart).
  final int hijriAdjustment;

  /// "An ayah for you today" (Phase D): once a day at a random time, an
  /// ayah in Arabic, its meaning a tap away. Off until the user turns it on.
  final bool ayahRemindersOn;

  /// How many notes a day the app may add on its own (PLAN.md §44, D1).
  final NotifyLevel notifyLevel;

  /// Every reminder paused until then (epoch milliseconds; 0: not paused;
  /// [pausedForever]: until the user turns them back on). PLAN.md §44, D5.
  final int pausedUntilMs;

  /// The adhan keeps its times during a pause.
  final bool pauseKeepsAdhan;

  /// "Until I turn them back on".
  static final pausedForever = DateTime(9999).millisecondsSinceEpoch;

  /// When the pause ends, if one is set (it may be over).
  DateTime? get pausedUntil => pausedUntilMs == 0 ? null : DateTime.fromMillisecondsSinceEpoch(pausedUntilMs);

  /// Paused at [now].
  bool pausedAt(DateTime now) => pausedUntilMs != 0 && pausedUntilMs > now.millisecondsSinceEpoch;

  /// The intervals offered, in hours.
  static const dhikrIntervals = [1, 2, 3, 4];
  static const defaultDhikrEveryHours = 2;

  AppSettings copyWith({
    String? serverAddress,
    bool? keepScreenOn,
    double? textScale,
    bool? showDiagnostics,
    ThemeMode? themeMode,
    bool? darkDuringTaraweeh,
    bool? taraweehIntroSeen,
    AppLanguage? language,
    ReadingLayout? readingLayout,
    int? dailyGoalPages,
    bool? bookmarksInQuranOrder,
    String? translationKey,
    String? tafsirKey,
    bool? reminderOn,
    int? reminderMinutes,
    bool? reminderOffered,
    String? reminderLearned,
    bool? reminderLearnedOffered,
    bool? dhikrRemindersOn,
    int? dhikrEveryHours,
    bool? noteKahf,
    bool? noteEncouragement,
    bool? noteRamadan,
    bool? noteLastTenNights,
    int? hijriAdjustment,
    bool? ayahRemindersOn,
    NotifyLevel? notifyLevel,
    int? pausedUntilMs,
    bool? pauseKeepsAdhan,
    bool? useServer,
    bool? wordHighlight,
    double? wordStaleSeconds,
    bool? heartShown,
    bool? developerShown,
    bool? heartIntroSeen,
  }) =>
      AppSettings(
        serverAddress: serverAddress ?? this.serverAddress,
        keepScreenOn: keepScreenOn ?? this.keepScreenOn,
        textScale: textScale ?? this.textScale,
        showDiagnostics: showDiagnostics ?? this.showDiagnostics,
        themeMode: themeMode ?? this.themeMode,
        darkDuringTaraweeh: darkDuringTaraweeh ?? this.darkDuringTaraweeh,
        taraweehIntroSeen: taraweehIntroSeen ?? this.taraweehIntroSeen,
        language: language ?? this.language,
        readingLayout: readingLayout ?? this.readingLayout,
        dailyGoalPages: dailyGoalPages ?? this.dailyGoalPages,
        bookmarksInQuranOrder: bookmarksInQuranOrder ?? this.bookmarksInQuranOrder,
        translationKey: translationKey ?? this.translationKey,
        tafsirKey: tafsirKey ?? this.tafsirKey,
        reminderOn: reminderOn ?? this.reminderOn,
        reminderMinutes: reminderMinutes ?? this.reminderMinutes,
        reminderOffered: reminderOffered ?? this.reminderOffered,
        reminderLearned: reminderLearned ?? this.reminderLearned,
        reminderLearnedOffered: reminderLearnedOffered ?? this.reminderLearnedOffered,
        dhikrRemindersOn: dhikrRemindersOn ?? this.dhikrRemindersOn,
        dhikrEveryHours: dhikrEveryHours ?? this.dhikrEveryHours,
        noteKahf: noteKahf ?? this.noteKahf,
        noteEncouragement: noteEncouragement ?? this.noteEncouragement,
        noteRamadan: noteRamadan ?? this.noteRamadan,
        noteLastTenNights: noteLastTenNights ?? this.noteLastTenNights,
        hijriAdjustment: hijriAdjustment ?? this.hijriAdjustment,
        ayahRemindersOn: ayahRemindersOn ?? this.ayahRemindersOn,
        notifyLevel: notifyLevel ?? this.notifyLevel,
        pausedUntilMs: pausedUntilMs ?? this.pausedUntilMs,
        pauseKeepsAdhan: pauseKeepsAdhan ?? this.pauseKeepsAdhan,
        useServer: useServer ?? this.useServer,
        wordHighlight: wordHighlight ?? this.wordHighlight,
        wordStaleSeconds: wordStaleSeconds ?? this.wordStaleSeconds,
        heartShown: heartShown ?? this.heartShown,
        heartIntroSeen: heartIntroSeen ?? this.heartIntroSeen,
        developerShown: developerShown ?? this.developerShown,
      );
}

/// Persists [AppSettings] in shared preferences.
class SettingsStore {
  SettingsStore(this._prefs);

  final SharedPreferences _prefs;

  static const _server = 'server_address';
  static const _keepOn = 'keep_screen_on';
  static const _scale = 'text_scale';
  static const _diag = 'show_diagnostics';
  static const _theme = 'theme_mode';
  static const _darkTaraweeh = 'dark_during_taraweeh';
  static const _introSeen = 'taraweeh_intro_seen';
  static const _language = 'language';
  static const _layout = 'reading_layout';
  static const _goal = 'daily_goal_pages';
  static const _bookmarkOrder = 'bookmarks_quran_order';
  static const _translation = 'translation_key';
  static const _tafsir = 'tafsir_key';
  static const _reminder = 'reminder_on';
  static const _reminderAt = 'reminder_minutes';
  static const _reminderOffered = 'reminder_offered';
  static const _reminderLearned = 'reminder_learned';
  static const _reminderLearnedOffered = 'reminder_learned_offered';
  static const _dhikr = 'dhikr_reminders_on';
  static const _dhikrEvery = 'dhikr_every_hours';
  static const _noteKahf = 'note_kahf';
  static const _noteEncouragement = 'note_encouragement';
  static const _noteRamadan = 'note_ramadan';
  static const _noteLastTen = 'note_last_ten_nights';
  static const _hijriAdjustment = 'hijri_adjustment';
  static const _ayahReminders = 'ayah_reminders_on';
  static const _notifyLevel = 'notify_level';
  static const _pausedUntil = 'notify_paused_until';
  static const _pauseKeepsAdhan = 'notify_pause_keeps_adhan';
  static const _useServer = 'recognition_server';
  static const _wordHighlight = 'word_highlight';
  static const _wordStale = 'word_stale_seconds';
  static const _heartShown = 'heart_shown';
  static const _heartIntroSeen = 'heart_intro_seen';
  static const _developerShown = 'developer_shown';

  AppSettings load() {
    const d = AppSettings();
    return AppSettings(
      serverAddress: _prefs.getString(_server) ?? d.serverAddress,
      keepScreenOn: _prefs.getBool(_keepOn) ?? d.keepScreenOn,
      textScale: (_prefs.getDouble(_scale) ?? d.textScale)
          .clamp(AppSettings.minTextScale, AppSettings.maxTextScale)
          .toDouble(),
      showDiagnostics: _prefs.getBool(_diag) ?? d.showDiagnostics,
      themeMode: ThemeMode.values.asNameMap()[_prefs.getString(_theme)] ?? d.themeMode,
      darkDuringTaraweeh: _prefs.getBool(_darkTaraweeh) ?? d.darkDuringTaraweeh,
      taraweehIntroSeen: _prefs.getBool(_introSeen) ?? d.taraweehIntroSeen,
      language: AppLanguage.values.asNameMap()[_prefs.getString(_language)] ?? d.language,
      readingLayout: ReadingLayout.values.asNameMap()[_prefs.getString(_layout)] ?? d.readingLayout,
      dailyGoalPages: _knownGoal(_prefs.getInt(_goal)) ?? d.dailyGoalPages,
      bookmarksInQuranOrder: _prefs.getBool(_bookmarkOrder) ?? d.bookmarksInQuranOrder,
      // A key no longer bundled falls back to the default where it is used.
      translationKey: _prefs.getString(_translation),
      tafsirKey: _prefs.getString(_tafsir),
      reminderOn: _prefs.getBool(_reminder) ?? d.reminderOn,
      reminderMinutes: _validMinutes(_prefs.getInt(_reminderAt)) ?? d.reminderMinutes,
      reminderOffered: _prefs.getBool(_reminderOffered) ?? d.reminderOffered,
      reminderLearned: _prefs.getString(_reminderLearned) ?? d.reminderLearned,
      reminderLearnedOffered: _prefs.getBool(_reminderLearnedOffered) ?? d.reminderLearnedOffered,
      dhikrRemindersOn: _prefs.getBool(_dhikr) ?? d.dhikrRemindersOn,
      dhikrEveryHours: _knownInterval(_prefs.getInt(_dhikrEvery)) ?? d.dhikrEveryHours,
      noteKahf: _prefs.getBool(_noteKahf) ?? d.noteKahf,
      noteEncouragement: _prefs.getBool(_noteEncouragement) ?? d.noteEncouragement,
      noteRamadan: _prefs.getBool(_noteRamadan) ?? d.noteRamadan,
      noteLastTenNights: _prefs.getBool(_noteLastTen) ?? d.noteLastTenNights,
      hijriAdjustment: _validAdjustment(_prefs.getInt(_hijriAdjustment)) ?? d.hijriAdjustment,
      ayahRemindersOn: _prefs.getBool(_ayahReminders) ?? d.ayahRemindersOn,
      notifyLevel: NotifyLevel.values.asNameMap()[_prefs.getString(_notifyLevel)] ?? d.notifyLevel,
      pausedUntilMs: _validPause(_prefs.getInt(_pausedUntil)) ?? d.pausedUntilMs,
      pauseKeepsAdhan: _prefs.getBool(_pauseKeepsAdhan) ?? d.pauseKeepsAdhan,
      useServer: _prefs.getBool(_useServer) ?? d.useServer,
      wordHighlight: _prefs.getBool(_wordHighlight) ?? d.wordHighlight,
      wordStaleSeconds: _knownStale(_prefs.getDouble(_wordStale)) ?? d.wordStaleSeconds,
      heartShown: _prefs.getBool(_heartShown) ?? d.heartShown,
      heartIntroSeen: _prefs.getBool(_heartIntroSeen) ?? d.heartIntroSeen,
      developerShown: _prefs.getBool(_developerShown) ?? d.developerShown,
    );
  }

  Future<void> save(AppSettings s) async {
    await _prefs.setString(_server, s.serverAddress.trim());
    await _prefs.setBool(_keepOn, s.keepScreenOn);
    await _prefs.setDouble(_scale, s.textScale);
    await _prefs.setBool(_diag, s.showDiagnostics);
    await _prefs.setString(_theme, s.themeMode.name);
    await _prefs.setBool(_darkTaraweeh, s.darkDuringTaraweeh);
    await _prefs.setBool(_introSeen, s.taraweehIntroSeen);
    await _prefs.setString(_language, s.language.name);
    await _prefs.setString(_layout, s.readingLayout.name);
    await _prefs.setInt(_goal, s.dailyGoalPages);
    await _prefs.setBool(_bookmarkOrder, s.bookmarksInQuranOrder);
    if (s.translationKey != null) await _prefs.setString(_translation, s.translationKey!);
    if (s.tafsirKey != null) await _prefs.setString(_tafsir, s.tafsirKey!);
    await _prefs.setBool(_reminder, s.reminderOn);
    await _prefs.setInt(_reminderAt, s.reminderMinutes);
    await _prefs.setBool(_reminderOffered, s.reminderOffered);
    await _prefs.setString(_reminderLearned, s.reminderLearned);
    await _prefs.setBool(_reminderLearnedOffered, s.reminderLearnedOffered);
    await _prefs.setBool(_dhikr, s.dhikrRemindersOn);
    await _prefs.setInt(_dhikrEvery, s.dhikrEveryHours);
    await _prefs.setBool(_noteKahf, s.noteKahf);
    await _prefs.setBool(_noteEncouragement, s.noteEncouragement);
    await _prefs.setBool(_noteRamadan, s.noteRamadan);
    await _prefs.setBool(_noteLastTen, s.noteLastTenNights);
    await _prefs.setInt(_hijriAdjustment, s.hijriAdjustment);
    await _prefs.setBool(_ayahReminders, s.ayahRemindersOn);
    await _prefs.setString(_notifyLevel, s.notifyLevel.name);
    await _prefs.setInt(_pausedUntil, s.pausedUntilMs);
    await _prefs.setBool(_pauseKeepsAdhan, s.pauseKeepsAdhan);
    await _prefs.setBool(_useServer, s.useServer);
    await _prefs.setBool(_wordHighlight, s.wordHighlight);
    await _prefs.setDouble(_wordStale, s.wordStaleSeconds);
    await _prefs.setBool(_heartShown, s.heartShown);
    await _prefs.setBool(_heartIntroSeen, s.heartIntroSeen);
    await _prefs.setBool(_developerShown, s.developerShown);
  }

  static int? _validAdjustment(int? days) => days != null && days.abs() <= maxHijriAdjustment ? days : null;

  static int? _validPause(int? ms) => ms != null && ms >= 0 && ms <= AppSettings.pausedForever ? ms : null;

  static int? _validMinutes(int? m) => m != null && m >= 0 && m < 24 * 60 ? m : null;

  static int? _knownInterval(int? hours) => AppSettings.dhikrIntervals.contains(hours) ? hours : null;

  static double? _knownStale(double? s) => AppSettings.wordStaleChoices.contains(s) ? s : null;

  static int? _knownGoal(int? pages) => AppSettings.dailyGoals.contains(pages) ? pages : null;
}
