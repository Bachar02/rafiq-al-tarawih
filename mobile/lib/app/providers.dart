/// Dependency wiring. Every platform or network dependency is a provider, so
/// tests override it with a fake and Phase 6 swaps the engine in one place.
library;

import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/audio/audio_source.dart';
import '../core/calendar/day_context.dart';
import '../core/recognition/recognition_engine.dart';
import '../data/adhkar.dart';
import '../data/ayah_catalog.dart';
import '../data/cities.dart';
import '../data/day_tasks.dart';
import '../data/duas.dart';
import '../data/khatm.dart';
import '../data/milestones.dart';
import '../data/note.dart';
import '../data/prayer_settings.dart';
import '../data/quran.dart';
import '../data/reading_stats.dart';
import '../data/reading_store.dart';
import '../data/settings.dart';
import '../data/study_text.dart';
import '../data/surah_names.dart';
import '../data/taraweeh_khatm.dart';
import '../data/taraweeh_ledger.dart';
import '../l10n/l10n.dart';
import '../features/adhkar/adhkar_controller.dart';
import '../features/khatm/khatm_controller.dart';
import '../features/myday/my_day_controller.dart';
import '../features/progress/celebrations.dart';
import '../features/listen/listen_controller.dart';
import '../features/notes/notes_controller.dart';
import '../features/prayer/adhan_sync.dart';
import '../features/prayer/prayer_controller.dart';
import '../features/listen/listen_state.dart';
import '../features/listen/taraweeh_khatm_prompt.dart';
import '../features/notifications/notification_planner.dart';
import '../features/listen/taraweeh_position.dart';
import '../features/reader/bookmarks.dart';
import '../features/reader/reading_position.dart';
import '../features/search/quran_search.dart';
import '../services/backup_files.dart';
import '../services/location.dart';
import '../services/mic_audio_source.dart';
import '../services/ondevice/model_store.dart';
import '../services/ondevice/model_pack.dart';
import '../services/ondevice/ondevice_engine.dart';
import '../services/ondevice/ondevice_transcriber.dart';
import '../services/reminders.dart';
import '../services/haptics.dart';
import '../services/screen_awake.dart';
import '../services/server_health.dart';
import '../services/server_recognition_engine.dart';
import '../services/sharer.dart';
import '../features/reader/reading_progress.dart';
import '../features/reader/reading_session.dart';

/// Loaded once at startup (see main.dart) and injected with an override.
final quranProvider = Provider<Quran>((ref) => throw UnimplementedError('quranProvider must be overridden'));

/// Curated surah display names. main.dart overrides this with the bundled
/// table; without it, the Quran data's own transliteration is used.
final surahTableProvider = Provider<SurahNames>((ref) => SurahNames.fallback(ref.watch(quranProvider)));

/// The interface locale: the user's choice, or the phone's language if
/// Rafiq has it, else English. The one place the app decides its language.
final appLocaleProvider = Provider<Locale>((ref) {
  final chosen = ref.watch(settingsProvider.select((s) => s.language)).locale;
  return chosen ?? resolveAppLocale(WidgetsBinding.instance.platformDispatcher.locales);
});

/// Surah names in the interface language (Arabic: each surah's own name).
final surahNamesProvider = Provider<SurahNames>((ref) {
  final language = NameLanguage.values.asNameMap()[ref.watch(appLocaleProvider).languageCode] ?? NameLanguage.en;
  return ref.watch(surahTableProvider).inLanguage(language);
});

/// The bundled translations and tafsirs (main.dart loads the catalog; the
/// texts themselves load on first use).
final studyCatalogProvider = Provider<StudyCatalog>((ref) => StudyCatalog.empty);

/// Reads one bundled text (tests replace it to read from files, or to fail).
final studyTextLoaderProvider = Provider<StudyTextLoader>((ref) => loadBundledStudyText);

/// A whole translation or tafsir, by key: loaded once, then kept.
final studyTextProvider = FutureProvider.family<StudyText, String>((ref, key) {
  final source = ref.watch(studyCatalogProvider).byKey(key);
  if (source == null) throw ArgumentError.value(key, 'key', 'not a bundled text');
  return ref.watch(studyTextLoaderProvider)(source);
  // A bundled file that fails to parse will not parse on a second try.
}, retry: (_, __) => null);

/// The translation or tafsir shown: the user's choice, else one in the
/// interface language (see [StudyCatalog.pick]). Null if none is bundled.
final studySourceProvider = Provider.family<StudySource?, StudyKind>((ref, kind) {
  final settings = ref.watch(settingsProvider);
  return ref.watch(studyCatalogProvider).pick(
        kind,
        languageCode: ref.watch(appLocaleProvider).languageCode,
        chosen: kind == StudyKind.translation ? settings.translationKey : settings.tafsirKey,
      );
});

/// The bundled adhkar (main.dart loads them; without them the Adhkar screen
/// is empty and nothing else changes).
final adhkarProvider = Provider<Adhkar>((ref) => Adhkar.empty);

/// The bundled duas (main.dart loads them; without them the Duas screen is
/// empty and nothing else changes).
final duasProvider = Provider<Duas>((ref) => Duas.empty);

/// The passages "An ayah for you today" may show (PLAN.md §42, Phase D):
/// read at startup, none if the file cannot be read.
final ayahCatalogProvider = Provider<AyahCatalog>((ref) => AyahCatalog.empty);

/// Loaded once at startup (see main.dart) and injected with an override.
final adhkarStoreProvider =
    Provider<AdhkarStore>((ref) => throw UnimplementedError('adhkarStoreProvider must be overridden'));

/// Today's adhkar counts.
final adhkarDayProvider = NotifierProvider<AdhkarDayController, AdhkarDay>(AdhkarDayController.new);

/// Loaded once at startup (see main.dart) and injected with an override.
final settingsStoreProvider =
    Provider<SettingsStore>((ref) => throw UnimplementedError('settingsStoreProvider must be overridden'));

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

/// Loaded once at startup (see main.dart) and injected with an override.
final readingStoreProvider =
    Provider<ReadingStore>((ref) => throw UnimplementedError('readingStoreProvider must be overridden'));

/// The personal reading position (verse id at the top of the reader).
final readingPositionProvider = NotifierProvider<ReadingPositionController, int>(ReadingPositionController.new);

/// Search over the bundled Quran (its text index is built on first use).
final quranSearchProvider =
    Provider<QuranSearch>((ref) => QuranSearch(ref.watch(quranProvider), ref.watch(surahNamesProvider)));

/// The time (tests replace it to cross midnight without waiting).
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// What the reader proposes as read (time on the page), waiting for the
/// user's review.
final readingSessionProvider = NotifierProvider<ReadingSessionController, ReadingSession>(ReadingSessionController.new);

/// Pages read each day, as the user counted them: the daily goal.
final readingProgressProvider = NotifierProvider<ReadingProgressController, ReadingLog>(ReadingProgressController.new);

/// What the reading chart shows: pages per day (counted, and waiting for
/// review), runs and totals, as of the last change.
final readingStatsProvider = Provider<ReadingStats>(
  (ref) => ReadingStats(
    ref.watch(readingProgressProvider),
    ref.watch(readingSessionProvider.select((s) => s.pending)),
    ref.read(clockProvider)(),
  ),
);

/// Where to continue reading (see [resumeVerse]): what the reading reminder
/// names and opens, and where the khatm's Continue goes.
final resumeVerseProvider = Provider<int>(
  (ref) => resumeVerse(
    ref.watch(quranProvider),
    position: ref.watch(readingPositionProvider),
    khatm: ref.watch(khatmProvider.select((b) => b.active)),
    uncounted: ref.watch(readingSessionProvider.select((s) => s.pending)).days.values.expand((pages) => pages),
  ),
);

/// Keeps every scheduled notification in step with the app: the reading
/// reminder, the dhikr, the adhan (PLAN.md §42.3).
final notificationPlannerProvider = Provider<NotificationPlanner>(NotificationPlanner.new);

/// Loaded once at startup (see main.dart) and injected with an override.
final prayerStoreProvider =
    Provider<PrayerSettingsStore>((ref) => throw UnimplementedError('prayerStoreProvider must be overridden'));

/// The place the prayer times are for, how they are computed, and how each
/// prayer's adhan is called.
final prayerSettingsProvider = NotifierProvider<PrayerSettingsController, PrayerSettings>(PrayerSettingsController.new);

/// Reads the bundled list of towns (tests replace it to read from files).
final citiesLoaderProvider = Provider<Future<Cities> Function()>((ref) => loadBundledCities);

/// The towns a place can be chosen from, and that name a position: read
/// the first time a place is set, then kept. Empty if the list cannot be
/// read: a position still gives prayer times, named by its coordinates.
final citiesProvider = FutureProvider<Cities>((ref) async {
  try {
    return await ref.watch(citiesLoaderProvider)();
  } catch (e, stack) {
    FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack, library: 'prayer times'));
    return Cities.empty;
  }
});

/// The phone's location, read once when the user asks (tests override it).
final locationProvider = Provider<LocationSource>((ref) => const DeviceLocation());

/// What the phone's clock shows for an instant (tests fix the time zone).
final wallClockProvider = Provider<DateTime Function(DateTime utc)>((ref) => (utc) => utc.toLocal());

/// Whether Android lets the adhan be shown, and on the minute. Read again
/// when the app comes back from the phone's settings.
final adhanStatusProvider = FutureProvider.autoDispose<AdhanStatus>((ref) async {
  final reminders = ref.watch(remindersProvider);
  return (allowed: await reminders.allowed(), exact: await reminders.canScheduleExact());
});

/// What kind of day a calendar day is (PLAN.md §42, F2): its Hijri date,
/// moved by the user's adjustment, and its prayer times where a place is
/// set.
final dayContextProvider = Provider<DayContext Function(DateTime day)>((ref) {
  final adjustment = ref.watch(settingsProvider.select((s) => s.hijriAdjustment));
  final prayer = ref.watch(prayerSettingsProvider);
  return (day) => DayContext.of(day, hijriAdjustment: adjustment, prayer: prayer.timesOn(day));
});

/// The khatm plan, if one is running, and the finished khatms.
final khatmProvider = NotifierProvider<KhatmController, KhatmBook>(KhatmController.new);

/// The Taraweeh khatms the user confirmed (PLAN.md §42.2), apart from the
/// planner's.
final taraweehKhatmsProvider = NotifierProvider<TaraweehKhatmController, TaraweehKhatms>(TaraweehKhatmController.new);

/// The milestones already celebrated (PLAN.md §42, F3). Part of the backup
/// like every stored key.
final celebrationStoreProvider = Provider<CelebrationStore>((ref) => CelebrationStore(ref.watch(preferencesProvider)));

/// The milestones reached and not celebrated yet, each handed out once.
final celebrationsProvider = Provider<Celebrations>(Celebrations.new);

/// My Day: the user's tasks around the prayers, and what was done each day
/// (PLAN.md §42, Phase E).
final dayTasksProvider = NotifierProvider<DayTasksController, DayTasks>(DayTasksController.new);

/// The user's notes, newest edit first, one per ayah.
final notesProvider = NotifierProvider<NotesController, List<Note>>(NotesController.new);

/// Bookmarked ayahs, newest first.
final bookmarksProvider = NotifierProvider<BookmarksController, List<Bookmark>>(BookmarksController.new);

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(settingsStoreProvider).load();

  Future<void> update(AppSettings Function(AppSettings) change) async {
    state = change(state);
    await ref.read(settingsStoreProvider).save(state);
  }
}

final audioSourceProvider = Provider<AudioSource>((ref) {
  final source = MicAudioSource();
  ref.onDispose(source.dispose);
  return source;
});

/// The speech model's asset pack from Google Play: the play build only
/// (`--flavor play`); null where the model is bundled (PLAN.md §43).
final modelPackProvider = Provider<ModelPack?>((ref) => appFlavor == 'play' ? PlayModelPack() : null);

/// The pack's state while something shows it: now, then every change.
final modelPackStateProvider = StreamProvider.autoDispose<PackState>((ref) async* {
  final pack = ref.watch(modelPackProvider);
  if (pack == null) return;
  yield await pack.state();
  yield* pack.changes;
});

/// The speech model for this build: from the asset pack (play) or the bundle.
Future<ModelPaths> prepareModel(ModelPack? pack) => pack == null ? ModelStore.prepare() : ModelStore.fromPack(pack);

/// Whether this build has developer tools at all: never the Google Play
/// build, which recognises on the phone only, whatever a restored backup
/// says (the privacy policy).
final developerBuildProvider = Provider<bool>((ref) => appFlavor != 'play');

/// Settings → Developer, and the developer settings in effect: in a build
/// that has them ([developerBuildProvider]), once the version under About
/// was tapped seven times. Hidden, they are all off, whatever is stored.
final developerToolsProvider = Provider<bool>(
    (ref) => ref.watch(developerBuildProvider) && ref.watch(settingsProvider.select((s) => s.developerShown)));

/// The recognition transcript under Taraweeh mode (Settings → Developer).
final diagnosticsShownProvider = Provider<bool>(
    (ref) => ref.watch(developerToolsProvider) && ref.watch(settingsProvider.select((s) => s.showDiagnostics)));

/// The experimental word highlight (Settings → Developer, PLAN.md §33).
final wordHighlightProvider = Provider<bool>(
    (ref) => ref.watch(developerToolsProvider) && ref.watch(settingsProvider.select((s) => s.wordHighlight)));

/// Recognition on the phone (the default), or on the development server
/// when Settings → Developer says so.
final engineFactoryProvider = Provider<RecognitionEngineFactory>((ref) {
  if (ref.watch(developerToolsProvider) && ref.watch(settingsProvider.select((s) => s.useServer))) {
    return (address) => ServerRecognitionEngine(address);
  }
  final quran = ref.watch(quranProvider);
  final words = ref.watch(wordHighlightProvider);
  final pack = ref.watch(modelPackProvider);
  return (_) => OnDeviceRecognitionEngine(
        quran: quran,
        prepare: () async => whisperLoader(await prepareModel(pack)),
        wordTracking: words,
      );
});

/// The phone's notifications: the daily reading reminder, dhikr reminders
/// and the adhan (tests override it).
final remindersProvider = Provider<Reminders>((ref) => LocalReminders());

/// Where everything the user has is stored (main.dart loads it once and
/// overrides this): a backup copies it, a restore replaces it.
final preferencesProvider =
    Provider<SharedPreferences>((ref) => throw UnimplementedError('preferencesProvider must be overridden'));

/// Where a backup is saved to and opened from (tests override it).
final backupFilesProvider = Provider<BackupFiles>((ref) => const PlatformBackupFiles());

/// True when the app was opened again after a backup was restored
/// ([AppScope]): the reminders are scheduled again from what was restored.
final restoredProvider = Provider<bool>((ref) => false);

/// The phone's share sheet (tests override it).
final sharerProvider = Provider<Sharer>((ref) => const PlatformSharer());

final screenAwakeProvider = Provider<ScreenAwake>((ref) => const WakelockScreenAwake());

/// The vibrations that say something (PLAN.md §53.2).
final hapticsProvider = Provider<Haptics>((ref) => const PlatformHaptics());

final healthCheckerProvider = Provider<HealthChecker>((ref) => checkServerHealth);

final listenControllerProvider = NotifierProvider<ListenController, ListenState>(ListenController.new);

/// Taraweeh night by night (independent of the reading position).
final taraweehLedgerProvider =
    NotifierProvider<TaraweehProgressController, TaraweehLedger>(TaraweehProgressController.new);

/// Where Taraweeh stopped, as the ledger infers it (or the user set it).
final taraweehPositionProvider =
    Provider<TaraweehProgress?>((ref) => ref.watch(taraweehLedgerProvider).progress(ref.watch(quranProvider)));
