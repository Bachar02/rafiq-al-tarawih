import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/notifications/gentle_prompts.dart';
import '../features/notifications/learned_screen.dart' show maybeOfferLearnedTime;
import '../features/adhkar/adhkar_screen.dart';
import '../features/bookmarks/bookmarks_screen.dart';
import '../features/glance/glance_bridge.dart';
import '../features/glance/glance_inputs.dart';
import '../features/glance/glance_sync.dart';
import '../features/heart/heart_controller.dart' show quranTargetsProvider;
import '../features/listen/taraweeh_khatm_prompt.dart';
import '../features/more/more_screen.dart';
import '../features/navigate/navigate_screen.dart';
import '../features/prayer/prayer_bar.dart' show prayerBarSyncProvider;
import '../features/notifications/notify_journal.dart';
import '../features/reader/reader_screen.dart';
import '../features/reader/reading_review_sheet.dart';
import '../l10n/l10n.dart';
import '../services/reminders.dart'
    show
        ayahPayloadVerse,
        dhikrPayload,
        isAdhanPayload,
        kahfPayload,
        khatmPayload,
        myDayPayload,
        payloadRoute,
        readingPayload;
import 'navigation.dart';
import 'providers.dart';
import 'routes.dart';

/// The app's frame: a labelled bar at the bottom. Read · Adhkar · Bookmarks ·
/// Taraweeh · More; the surah index opens from the reader's title.
///
/// The reader is always alive underneath (its place and scroll survive a
/// visit elsewhere); the other tabs are built fresh on each visit, so their
/// lists open at the current place. Taraweeh is a button, not a tab: it opens
/// the full-screen mode and starts listening. Back from any tab returns to
/// the reader; back from the reader leaves the app.
///
/// When a reading session is over (the app opens on pages read last time,
/// or comes back after a while), the shell asks the user to count them.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  /// Bar positions; Taraweeh sits between Bookmarks and More.
  static const _taraweeh = 3;

  /// The surah index is part of reading: Read stays lit while it is open.
  static int _indexOf(HomeTab tab) => switch (tab) {
        HomeTab.read || HomeTab.surahs => 0,
        HomeTab.adhkar => 1,
        HomeTab.bookmarks => 2,
        HomeTab.more => 4,
      };

  bool _reviewing = false;

  /// The daily reminders are rescheduled whenever the app is shown or
  /// hidden: their text (today's target, where to continue) stays true, and
  /// a day already read gets none. Dhikr reminders move their two weeks on,
  /// and the adhans their month.
  late final AppLifecycleListener _lifecycle;

  /// [force]: whatever this run of the app scheduled before (a backup was
  /// just restored: what it says is on or off decides, not this phone's).
  void _syncReminders({bool force = false}) {
    unawaited(ref.read(notificationPlannerProvider).sync(force: force));
  }

  /// Hidden: the home-screen widget gets today as it now stands (PLAN.md §45).
  void _hidden() {
    _syncReminders();
    unawaited(ref.read(glanceSyncProvider).push());
    unawaited(ref.read(prayerBarSyncProvider).push());
  }

  /// On screen again, perhaps in another town: a place that came from the
  /// phone's location follows it (which schedules the adhans again).
  void _shown({bool force = false}) {
    // A new day since the adhkar were last counted: they show from zero.
    ref.read(adhkarDayProvider.notifier).rollOver();
    _syncReminders(force: force);
    // The widget, if one is placed, as the app now stands; after a restore
    // from the restored data, at once.
    unawaited(ref.read(glanceSyncProvider).push(force: force));
    // The prayer times in the notification bar move their month on (PLAN.md §53.3).
    unawaited(ref.read(prayerBarSyncProvider).push(force: force));
    ref.read(prayerSettingsProvider.notifier).followLocation();
    _welcomeBack();
    _askTaraweehKhatmSoon();
  }

  /// Back after [welcomeBackAfter] or more (PLAN.md §44, P3): a warm word
  /// and where to continue, never how long it was.
  void _welcomeBack() {
    final now = ref.read(clockProvider)();
    final last = ref.read(notifyLogProvider.notifier).shown();
    if (last == null || now.difference(last) < welcomeBackAfter) return;
    _greeting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _greet());
  }

  /// The word waiting to be said.
  bool _greeting = false;

  /// Said only with nothing on top: behind a sheet (the reading review) it
  /// would pass unseen, so the review says it when it closes.
  void _greet() {
    if (!mounted || !_greeting || _reviewing || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _greeting = false;
    final l = context.l10n;
    final quran = ref.read(quranProvider);
    final resume = ref.read(resumeVerseProvider);
    final surah = ref.read(surahNamesProvider).of(quran.verse(resume).surah);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(l.welcomeBack(surah, quran.pageOf(resume))),
      action: SnackBarAction(
        label: l.welcomeBackContinue,
        onPressed: () => ref.read(readerRequestsProvider.notifier).open(resume, mark: true),
      ),
    ));
  }

  /// Back from the shade over the open app, where a button may have been
  /// pressed (PLAN.md §44, P2): what it said is applied now (a task ticked
  /// shows ticked), not only when the app is next shown.
  void _takeActions() {
    final planner = ref.read(notificationPlannerProvider);
    unawaited(planner.takeActions().then((any) => any ? planner.sync() : null));
  }

  bool _asking = false;

  /// Did the imam complete the Quran? (PLAN.md §42.2) Asked when the app is
  /// shown, after the reading review, and when Taraweeh mode closes: only
  /// with nothing on top, so never over Taraweeh mode or another sheet.
  /// After the next frame: whatever the same moment starts first (the
  /// reading review, as the app opens or comes back) goes first, and this
  /// follows it.
  void _askTaraweehKhatmSoon() {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => unawaited(_askTaraweehKhatm()))
      ..scheduleFrame();
  }

  Future<void> _askTaraweehKhatm() async {
    if (!mounted || _asking || _reviewing || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _asking = true;
    try {
      await askTaraweehKhatm(Navigator.of(context), ProviderScope.containerOf(context, listen: false));
      // Then, with nothing else on top, the daily ayah's question (D14).
      if (mounted && !_reviewing && (ModalRoute.of(context)?.isCurrent ?? true)) await maybeAskAboutAyah(context, ref);
      // And, once, the learned reading time (D8).
      if (mounted && !_reviewing && (ModalRoute.of(context)?.isCurrent ?? true)) {
        await maybeOfferLearnedTime(context, ref);
      }
    } finally {
      _asking = false;
    }
  }

  Future<void> _openTaraweeh() async {
    await AppRoutes.taraweeh(context);
    _askTaraweehKhatmSoon();
  }

  /// A reading reminder tapped (or one that launched the app): the reader,
  /// where the user left off ([resumeVerseProvider]: the khatm's place), the
  /// ayah marked. Screens opened over it close; Taraweeh mode, and a sheet
  /// such as the reading review, stay.
  /// A dhikr reminder: the adhkar.
  /// Ramadan is near: the khatm screen.
  /// An ayah for you today: the passage with its meaning.
  /// An adhan: the prayer times, once (a second tap finds them open).
  /// A task reminder: My Day, once.
  void _opened(String tapped) {
    if (!mounted) return;
    // What was tapped, for the reminders (PLAN.md §44); then where it opens.
    unawaited(ref.read(notifyLogProvider.notifier).tapped(tapped));
    final payload = payloadRoute(tapped);
    if (payload == readingPayload) {
      Navigator.of(context).popUntil(
        (route) => route.isFirst || route is PopupRoute || route.settings.name == AppRoutes.taraweehName,
      );
      ref.read(readerRequestsProvider.notifier).open(ref.read(resumeVerseProvider), mark: true);
    } else if (payload == kahfPayload) {
      // The Friday note: Al-Kahf from its first ayah.
      Navigator.of(context).popUntil(
        (route) => route.isFirst || route is PopupRoute || route.settings.name == AppRoutes.taraweehName,
      );
      ref.read(readerRequestsProvider.notifier).open(ref.read(quranProvider).verseId(18, 1)!, mark: true);
    } else if (payload == khatmPayload) {
      // Ramadan is near: the khatm screen, once (a second tap finds it open).
      Navigator.of(context).popUntil((route) => route.settings.name != AppRoutes.khatmName);
      AppRoutes.khatm(context);
    } else if (ayahPayloadVerse(payload) case final verse?) {
      // An ayah for you today: the passage with its meaning (the
      // translation unchanged, its footnotes and credit), over the reader.
      Navigator.of(context).popUntil(
        (route) => route.isFirst || route is PopupRoute || route.settings.name == AppRoutes.taraweehName,
      );
      if (verse >= 1 && verse <= ref.read(quranProvider).verses.length) AppRoutes.study(context, verseId: verse);
    } else if (payload == dhikrPayload) {
      AppRoutes.adhkar(context);
    } else if (payload == myDayPayload) {
      // Screens opened over My Day (a task being edited) close with it.
      Navigator.of(context).popUntil(
        (route) => route.settings.name != AppRoutes.myDayName && route.settings.name != AppRoutes.taskEditName,
      );
      AppRoutes.myDay(context);
    } else if (isAdhanPayload(payload)) {
      Navigator.of(context).popUntil((route) => route.settings.name != AppRoutes.prayerName);
      AppRoutes.prayer(context);
    }
  }

  /// A tap on the home-screen widget (PLAN.md §45): its own way in, never
  /// logged as a notification's (the wordings and the back-off learn only
  /// from notifications). With Taraweeh mode open it only brings the app
  /// forward. `glance:read`: the reader at the place to continue, as the
  /// reading reminder; `glance:chart`: the Reading screen; `glance:prayer`:
  /// the prayer times.
  void _glanceTapped(String tapped) {
    if (!mounted || ref.read(glanceSyncProvider).taraweehOpen) return;
    switch (tapped) {
      case glanceReadPayload:
        Navigator.of(context).popUntil((route) => route.isFirst || route is PopupRoute);
        ref.read(readerRequestsProvider.notifier).open(ref.read(resumeVerseProvider), mark: true);
      case glanceChartPayload:
        Navigator.of(context).popUntil((route) => route.settings.name != AppRoutes.readingName);
        AppRoutes.reading(context);
      case glancePrayerPayload:
        Navigator.of(context).popUntil((route) => route.settings.name != AppRoutes.prayerName);
        AppRoutes.prayer(context);
    }
  }

  Future<void> _listenForTaps() async {
    try {
      await ref.read(remindersProvider).onOpen(_opened);
    } catch (e, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack, library: 'reminders'));
    }
    try {
      await ref.read(glanceBridgeProvider).onTap(_glanceTapped);
    } catch (e, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack, library: 'home-screen widget'));
    }
  }

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onShow: _shown, onHide: _hidden, onResume: _takeActions);
    // First, before any reading is counted: what was reached before this
    // version (or before a restored backup) is not celebrated.
    ref.read(celebrationsProvider).start();
    final restored = ref.read(restoredProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _shown(force: restored);
      _listenForTaps();
      if (restored && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.backupRestored)));
      }
    });
    // Pages left from last time: ask once the app is on screen.
    if (ref.read(readingSessionProvider).ask > 0) WidgetsBinding.instance.addPostFrameCallback((_) => _review());
  }

  /// The widget writes as the phone does: its language, 12 or 24 hours.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ref.read(glanceSyncProvider).format = glanceFormatOf(context);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Ask about the waiting pages, unless something else is on top (Taraweeh
  /// mode, a sheet): then the next session end asks.
  Future<void> _review() async {
    if (!mounted || _reviewing || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _reviewing = true;
    await showReadingReview(context, ref);
    _reviewing = false;
    // The greeting held back while the sheet was up.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => _greet())
      ..scheduleFrame();
    _askTaraweehKhatmSoon();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(readingSessionProvider.select((s) => s.ask), (_, __) => _review());
    // What the home-screen widget shows changed: a new snapshot once it settles.
    ref.listen(glanceInputsProvider, (_, __) => ref.read(glanceSyncProvider).soon());
    // The prayer times in the notification bar: a setting, the place or the language changed.
    ref.listen(prayerSettingsProvider, (_, __) => unawaited(ref.read(prayerBarSyncProvider).push()));
    ref.listen(appLocaleProvider, (_, __) => unawaited(ref.read(prayerBarSyncProvider).push()));
    // Each day's Quran target is kept as the day goes, heart shown or not (PLAN.md §52).
    ref.listen(quranTargetsProvider, (_, __) {});
    final l = context.l10n;
    final tab = ref.watch(homeTabProvider);
    final tabs = ref.read(homeTabProvider.notifier);

    return PopScope(
      canPop: tab == HomeTab.read,
      onPopInvokedWithResult: (didPop, _) {
        // On the Read tab, the reader's way back (if any) handles it.
        if (!didPop && tab != HomeTab.read) tabs.select(HomeTab.read);
      },
      child: Scaffold(
        body: Stack(
          children: [
            Offstage(
              offstage: tab != HomeTab.read,
              child: TickerMode(enabled: tab == HomeTab.read, child: const ReaderScreen()),
            ),
            if (tab == HomeTab.surahs) const _SurahsTab(),
            if (tab == HomeTab.adhkar) const AdhkarScreen(),
            if (tab == HomeTab.bookmarks) const BookmarksScreen(),
            if (tab == HomeTab.more) const MoreScreen(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _indexOf(tab),
          onDestinationSelected: (i) => switch (i) {
            0 => tabs.select(HomeTab.read),
            1 => tabs.select(HomeTab.adhkar),
            2 => tabs.select(HomeTab.bookmarks),
            _taraweeh => _openTaraweeh(),
            _ => tabs.select(HomeTab.more),
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              selectedIcon: const Icon(Icons.menu_book),
              label: l.navRead,
            ),
            // The adhkar in one tap, every morning and evening (a tester's
            // request, PLAN.md §53.7), where the surah index was.
            NavigationDestination(
              icon: const Icon(Icons.wb_twilight_outlined),
              selectedIcon: const Icon(Icons.wb_twilight),
              label: l.adhkar,
            ),
            NavigationDestination(
              icon: const Icon(Icons.bookmarks_outlined),
              selectedIcon: const Icon(Icons.bookmarks),
              label: l.navBookmarks,
            ),
            NavigationDestination(
              icon: const Icon(Icons.mic_none),
              label: l.taraweeh,
              tooltip: l.semTaraweehEntry,
            ),
            NavigationDestination(
              icon: const Icon(Icons.more_horiz),
              label: l.navMore,
            ),
          ],
        ),
      ),
    );
  }
}

/// The Surahs tab: the index, opening the chosen place in the reader.
class _SurahsTab extends ConsumerWidget {
  const _SurahsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(automaticallyImplyLeading: false, title: Text(context.l10n.navSurahs)),
        body: QuranIndex(
          current: ref.read(readingPositionProvider),
          onOpen: (verse) =>
              ref.read(readerRequestsProvider.notifier).open(verse, from: const TabOrigin(HomeTab.surahs)),
        ),
      );
}
