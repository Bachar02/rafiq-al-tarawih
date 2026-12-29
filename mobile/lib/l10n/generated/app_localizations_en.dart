// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Rafiq';

  @override
  String get needsYourAction => 'Needs your action';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get undo => 'Undo';

  @override
  String get clear => 'Clear';

  @override
  String get settings => 'Settings';

  @override
  String get statusReady => 'Ready to follow';

  @override
  String get statusStopped => 'Not following';

  @override
  String get statusConnecting => 'Getting ready…';

  @override
  String get statusListening => 'Listening for the imam';

  @override
  String get statusFollowing => 'Following the imam';

  @override
  String get statusFatiha => 'Al-Fatiha';

  @override
  String get statusNoNewMatch => 'No new match yet';

  @override
  String get statusLittleSound => 'Little sound';

  @override
  String get statusNotSure => 'Not sure';

  @override
  String get statusNotMatching => 'Not matching the Quran';

  @override
  String get statusReconnecting => 'Reconnecting…';

  @override
  String get statusStopping => 'Stopping…';

  @override
  String get captionReady => 'Start following when the imam begins. No setup needed.';

  @override
  String get captionStopped => 'Showing the last position.';

  @override
  String get captionConnecting => 'Loading the speech model. The first time takes a little longer.';

  @override
  String get captionListening => 'The ayah appears after a few words.';

  @override
  String get captionNoNewMatch => 'Sound is coming in, but nothing new has matched the Quran for over 10 seconds.';

  @override
  String get captionLittleSound => 'The microphone has picked up very little for over 10 seconds.';

  @override
  String captionStillShowing(int ayah) {
    return 'Still showing ayah $ayah.';
  }

  @override
  String captionStillShowingConfirmed(int ayah) {
    return 'Still showing ayah $ayah, the last confirmed ayah.';
  }

  @override
  String get captionNotSure => 'Holding the last sure ayah.';

  @override
  String get captionNotMatching =>
      'Holding the last sure ayah. This happens during duʿāʾ or when the words aren\'t clear.';

  @override
  String get captionReconnecting => 'The microphone keeps listening meanwhile.';

  @override
  String get statusRepeated => 'Repeated words';

  @override
  String captionRepeatedInSurah(String surah) {
    return 'These words repeat in $surah. Waiting for more words to tell which ayah.';
  }

  @override
  String get captionRepeatedAcross =>
      'These words are in more than one surah. Waiting for more words, or choose below.';

  @override
  String get chooseAyahInText => 'Choose the ayah in the text';

  @override
  String semSurahAyahUnknown(String surah) {
    return 'Surah $surah, ayah not yet known';
  }

  @override
  String get overlineAyah => 'AYAH';

  @override
  String get overlineLastSure => 'LAST SURE';

  @override
  String get semNoPosition => 'No position yet';

  @override
  String semSurahAyah(String surah, int ayah) {
    return 'Surah $surah, ayah $ayah';
  }

  @override
  String semSurahAyahNotSure(String surah, int ayah) {
    return 'Surah $surah, ayah $ayah, not sure';
  }

  @override
  String get hintOpenSurahList => 'open the surah list';

  @override
  String get tooltipSurahs => 'Surahs';

  @override
  String juzNumber(int juz) {
    return 'Juz $juz';
  }

  @override
  String pageNumber(int page) {
    return 'Page $page';
  }

  @override
  String juzPage(int juz, int page) {
    return 'Juz $juz · Page $page';
  }

  @override
  String hizbStart(int hizb) {
    return 'Hizb $hizb';
  }

  @override
  String hizbQuarter(int hizb) {
    return '¼ Hizb $hizb';
  }

  @override
  String hizbHalf(int hizb) {
    return '½ Hizb $hizb';
  }

  @override
  String hizbThreeQuarters(int hizb) {
    return '¾ Hizb $hizb';
  }

  @override
  String ayahCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ayahs',
      one: '1 ayah',
    );
    return '$_temp0';
  }

  @override
  String surahHeaderMeta(String name, int number, String ayahs) {
    return '$name · $number · $ayahs';
  }

  @override
  String semSurahHeader(String name, int number) {
    return 'Surah $name, $number';
  }

  @override
  String get tooltipStayOnSurah => 'Stay on this surah';

  @override
  String tooltipLocked(String scope) {
    return 'Locked to $scope. Tap to unlock.';
  }

  @override
  String get tooltipTonight => 'Tonight\'s starting point';

  @override
  String get tooltipBackToReading => 'Back to reading';

  @override
  String get tooltipRemoveHint => 'Remove hint';

  @override
  String hintTonightSurah(String surah) {
    return 'Tonight: $surah';
  }

  @override
  String hintTonightJuz(int juz) {
    return 'Tonight: Juz $juz';
  }

  @override
  String lastNightEnded(String place) {
    return 'Last night ended at $place.';
  }

  @override
  String get noticePausedTitle => 'Following paused';

  @override
  String get noticePausedBody => 'The app went to the background. The last position stays on screen.';

  @override
  String get actionResume => 'Resume';

  @override
  String get actionTryAgain => 'Try again';

  @override
  String get noticeMicPermissionTitle => 'Rafiq needs the microphone';

  @override
  String get noticeMicPermissionBody =>
      'It listens to the imam\'s recitation to find the ayah. If you denied it before, allow it in your phone settings: Apps → Rafiq → Permissions → Microphone.';

  @override
  String get noticeMicStoppedTitle => 'The microphone stopped working';

  @override
  String get noticeMicStoppedBody =>
      'Rafiq could not use the microphone. Check that no other app is recording, then try again.';

  @override
  String get noticeUnreachableTitle => 'Can\'t reach the recognition server';

  @override
  String get noticeUnreachableBody =>
      'This build recognises on a computer on the same Wi-Fi. Check that it\'s running and that the address in Settings is right.';

  @override
  String get actionTestConnection => 'Test connection';

  @override
  String get noticeServerStoppedTitle => 'Recognition stopped';

  @override
  String get emptyListening => 'Keep the phone where it can hear the imam.';

  @override
  String get emptyIdle => 'Rafiq listens to the imam and shows the surah and ayah, live.';

  @override
  String get browseSurahs => 'Browse surahs';

  @override
  String get controlPreparing => 'Preparing…';

  @override
  String get controlFinishing => 'Finishing the last words…';

  @override
  String get controlStop => 'Stop following';

  @override
  String get controlStart => 'Start following';

  @override
  String get semStartFollowing => 'Start following the imam';

  @override
  String get hearingSound => 'Hearing sound';

  @override
  String get veryLittleSound => 'Very little sound';

  @override
  String get backToImam => 'Back to the imam';

  @override
  String backToImamAt(String ref) {
    return 'Back to the imam · $ref';
  }

  @override
  String ayahSheetTitle(String surah, int ayah) {
    return '$surah · ayah $ayah';
  }

  @override
  String get imamJumpExplanation => 'Rafiq jumps to this ayah and keeps following from it.';

  @override
  String get startFirstExplanation => 'Start following first, then tap the ayah the imam is on.';

  @override
  String get imamIsHere => 'The imam is here';

  @override
  String get unlockAll => 'Unlock: search the whole Quran again';

  @override
  String stayOnSurah(String surah) {
    return 'Stay on $surah';
  }

  @override
  String get stayOnThisSurah => 'Stay on this surah';

  @override
  String get lockExplanation =>
      'Rafiq looks only in this surah and the one after it, and moves on with the imam. Al-Fatiha is still recognised at each rakʿah.';

  @override
  String lockedSnack(String surah) {
    return 'Staying on $surah, then the next surah';
  }

  @override
  String get hintSheetTitle => 'Tonight\'s starting point';

  @override
  String get hintSheetExplanation =>
      'Optional. Rafiq finds the imam without it; a hint only makes the first ayah appear sooner.';

  @override
  String get hintSheetRestarts => 'Changing it restarts listening.';

  @override
  String get hintNone => 'None';

  @override
  String get hintSurah => 'Surah';

  @override
  String get hintJuz => 'Juz';

  @override
  String get hintNoneExplanation => 'No hint: Rafiq searches the whole Quran.';

  @override
  String get searchByNameOrNumber => 'Search by name or number';

  @override
  String get introTitle => 'Taraweeh mode';

  @override
  String get introLead => 'Rafiq listens to the imam and shows the ayah being recited, live.';

  @override
  String get introMic => 'It uses the microphone only while following. The screen stays on.';

  @override
  String get introHafs => 'It follows recitation in Ḥafṣ ʿan ʿĀṣim only.';

  @override
  String get introCorrect =>
      'If it is ever wrong, tap the ayah the imam is on. When unsure, it says so rather than guess.';

  @override
  String get notNow => 'Not now';

  @override
  String semAyah(int ayah) {
    return 'Ayah $ayah';
  }

  @override
  String semAyahImamHere(int ayah) {
    return 'Ayah $ayah, the imam is here';
  }

  @override
  String get hintMarkImam => 'mark where the imam is';

  @override
  String get hintAyahActions => 'ayah actions';

  @override
  String get tooltipNavigate => 'Surahs, juz and bookmarks';

  @override
  String get tooltipSearch => 'Search the Quran';

  @override
  String semReaderBar(String surah, int ayah, int juz, int page) {
    return '$surah, ayah $ayah. Juz $juz, page $page. Open the index';
  }

  @override
  String get taraweeh => 'Taraweeh';

  @override
  String get semTaraweehEntry => 'Taraweeh: follow the imam';

  @override
  String get bookmark => 'Bookmark';

  @override
  String get removeBookmark => 'Remove bookmark';

  @override
  String get copyAyah => 'Copy the ayah';

  @override
  String bookmarked(String ref) {
    return 'Bookmarked $ref';
  }

  @override
  String get bookmarkFailed => 'Could not save the bookmark. Try again.';

  @override
  String get bookmarkRemoved => 'Bookmark removed';

  @override
  String get bookmarkRemoveFailed => 'Could not remove the bookmark. Try again.';

  @override
  String copied(String ref) {
    return 'Copied $ref';
  }

  @override
  String get goTo => 'Go to';

  @override
  String get tabSurahs => 'Surahs';

  @override
  String get tabJuz => 'Juz';

  @override
  String get tabPages => 'Pages';

  @override
  String get tabBookmarks => 'Bookmarks';

  @override
  String fromPlacePage(String place, int page) {
    return 'From $place · Page $page';
  }

  @override
  String fromPlaceJuz(String place, int juz) {
    return 'From $place · Juz $juz';
  }

  @override
  String get whereTaraweehEnded => 'Where Taraweeh ended';

  @override
  String get taraweehEndedHere => 'Taraweeh ended here';

  @override
  String get taraweehEndUnknown => 'Not clear from what was heard. Tap an ayah to set it.';

  @override
  String taraweehEndSet(String place) {
    return 'Taraweeh ended at $place';
  }

  @override
  String get today => 'today';

  @override
  String get yesterday => 'yesterday';

  @override
  String daysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get noBookmarks => 'No bookmarks yet. Tap an ayah while reading to bookmark it.';

  @override
  String get searchHint => 'Surah, 2:255, page 50, or Arabic words';

  @override
  String searchFirstOf(int shown, int total) {
    return 'First $shown of $total ayahs';
  }

  @override
  String searchTooShort(int count) {
    return 'Type at least $count letters to search the text.';
  }

  @override
  String searchNothing(String query) {
    return 'Nothing found for “$query”.';
  }

  @override
  String get searchBy => 'Search by';

  @override
  String get searchHelpSurah => 'A surah: Al-Kahf, الكهف, or 18';

  @override
  String get searchHelpAyah => 'An ayah: 2:255';

  @override
  String get searchHelpPlace => 'A page or juz: page 50, juz 30';

  @override
  String get searchHelpWords => 'Words of the Quran, in Arabic: ٱلْحَمْدُ لِلَّهِ (with or without tashkeel)';

  @override
  String surahNumberAyahs(int number, String ayahs) {
    return 'Surah $number · $ayahs';
  }

  @override
  String get groupReading => 'Reading';

  @override
  String get quranTextSize => 'Quran text size';

  @override
  String get appearance => 'Appearance';

  @override
  String get appearanceExplanation => 'The reader follows your phone. Taraweeh mode has its own setting below.';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get themeSystem => 'System';

  @override
  String get language => 'Language';

  @override
  String get languageExplanation => 'Quran text is always shown as revealed, in Arabic.';

  @override
  String get languageSystem => 'System';

  @override
  String get groupTaraweeh => 'Taraweeh';

  @override
  String get darkDuringTaraweeh => 'Dark during Taraweeh';

  @override
  String get darkDuringTaraweehDetail => 'Taraweeh mode stays dark, whatever the reader uses';

  @override
  String get keepScreenOn => 'Keep screen on while following';

  @override
  String get keepScreenOnDetail => 'Recommended during prayer';

  @override
  String get groupRecitation => 'Recitation';

  @override
  String get riwaya => 'Riwāya';

  @override
  String get hafs => 'Ḥafṣ ʿan ʿĀṣim';

  @override
  String get hafsOnly =>
      'Rafiq recognises and numbers ayahs in the Ḥafṣ riwāya only. Qālūn and Warsh are not supported yet.';

  @override
  String get groupServer => 'Recognition server';

  @override
  String get serverExplanation =>
      'Taraweeh mode then recognises on this computer instead of the phone. For development only.';

  @override
  String get serverAddress => 'Server address';

  @override
  String get serverHelp =>
      'Start the server on the computer with:  python -m rafiq_server --host 0.0.0.0\nthen enter its Wi-Fi address and port. On the Android emulator, use 10.0.2.2:8765.';

  @override
  String get groupDeveloper => 'Developer';

  @override
  String get showDiagnostics => 'Show diagnostics';

  @override
  String get showDiagnosticsDetail => 'What the speech model hears, for testing';

  @override
  String get asrBench => 'On-device speech benchmark';

  @override
  String get asrBenchDetail =>
      'How fast this phone recognises recitation. For development: its test clips come from the server.';

  @override
  String get groupAbout => 'About';

  @override
  String get aboutLead =>
      'Rafiq is a companion for your days with the Quran: read it, follow the imam in Taraweeh, keep your daily habit and pray on time.';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get privacyRowDetail => 'What Rafiq keeps and what it never sends';

  @override
  String get privacyEffective => 'Effective 7 December 2026. Published by BACHAR BOUGUERRA ZINA.';

  @override
  String get privacyShort =>
      'Rafiq has no account, no ads, no analytics and no trackers. The developer does not collect, receive, sell or share your data. What the app needs, it processes and keeps on your phone.';

  @override
  String get privacyMicTitle => 'Microphone';

  @override
  String get privacyMic =>
      'In Taraweeh mode, Rafiq listens to the recitation to find the surah and ayah. The audio is processed on your phone while you listen. It is not saved and not sent anywhere. The microphone is used only if you allow it, and only for this.';

  @override
  String get privacyLocationTitle => 'Location';

  @override
  String get privacyLocation =>
      'For prayer times, Rafiq can read your phone’s approximate location, only if you allow it. It is used on the phone to find your town and compute the times, and is kept on the phone. Rafiq does not ask for your precise location and does not follow your location in the background. You can choose your town by hand instead.';

  @override
  String get privacyStoredTitle => 'What is kept on your phone';

  @override
  String get privacyStored =>
      'Your settings, reading progress, bookmarks, notes, remembrance and prayer records (including days you mark as excused), your chosen town and your reminders. Uninstalling the app, or clearing its data in Android’s settings, deletes them from the phone.';

  @override
  String get privacyBackupTitle => 'Backups and sharing you start';

  @override
  String get privacyBackup =>
      'You can export a backup file, or share an ayah or an image, to a destination you choose; that service’s own policy applies there. If Android’s backup is on, Android may also include the app’s data in your Google account backup. You manage this in your phone’s settings, and the developer has no access to it.';

  @override
  String get privacyPermissionsTitle => 'Notifications and other permissions';

  @override
  String get privacyPermissions =>
      'Notifications, alarms, “appear on top” and start-at-boot are used only to deliver the reminders and the adhan you turn on. They collect nothing.';

  @override
  String get privacyPlayTitle => 'Google Play';

  @override
  String get privacyPlay =>
      'If you install Rafiq from Google Play, Google Play delivers the app and its speech model, under Google’s privacy policy.';

  @override
  String get privacyChildrenTitle => 'Children';

  @override
  String get privacyChildren =>
      'Rafiq is intended for people aged 13 and over. It collects no personal data from anyone.';

  @override
  String get privacyContactTitle => 'Contact';

  @override
  String get privacyOnline => 'This policy online, where any change is published:';

  @override
  String get textSizeSize => 'Size';

  @override
  String get textSizeNote => 'The ayah numbers and line spacing scale with the text.';

  @override
  String get healthFailed => 'Failed';

  @override
  String healthConnected(int ms, String device) {
    return 'Connected · $ms ms · speech model $device';
  }

  @override
  String get healthReadyOnFirstUse => 'ready on first use';

  @override
  String healthNoAsr(int ms) {
    return 'Connected · $ms ms · speech recognition NOT installed';
  }

  @override
  String get layout => 'Layout';

  @override
  String get layoutExplanation =>
      'Scroll reads the Quran as one continuous text. Pages turn the 604 pages of the Madinah mushaf.';

  @override
  String get layoutScroll => 'Scroll';

  @override
  String get layoutPages => 'Pages';

  @override
  String get tooltipPageView => 'Read page by page';

  @override
  String get tooltipScrollView => 'Read as one scroll';

  @override
  String get share => 'Share';

  @override
  String get shareAyah => 'Share the ayah';

  @override
  String get shareAsImage => 'Share as an image';

  @override
  String get shareAsText => 'Share as text';

  @override
  String get shareFailed => 'Could not share. Try again.';

  @override
  String get dailyGoal => 'Daily reading goal';

  @override
  String get dailyGoalExplanation =>
      'A page counts once it has stayed on screen long enough to read, and you confirm it after reading. 20 pages a day is a juz: the whole Quran in a month.';

  @override
  String get dailyGoalOff => 'Off';

  @override
  String pagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String todayProgress(int read, int goal) {
    return 'Today $read/$goal';
  }

  @override
  String semTodayProgress(int read, int goal) {
    return '$read of $goal pages read today';
  }

  @override
  String khatmProgress(int page, int total, int percent) {
    return 'Page $page of $total · $percent%';
  }

  @override
  String get navRead => 'Read';

  @override
  String get navSurahs => 'Surahs';

  @override
  String get navBookmarks => 'Bookmarks';

  @override
  String get navMore => 'More';

  @override
  String get continueReading => 'Continue reading';

  @override
  String bookmarksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bookmarks',
      one: '1 bookmark',
      zero: 'Bookmarks',
    );
    return '$_temp0';
  }

  @override
  String get sortBookmarks => 'Sort bookmarks';

  @override
  String get sortNewest => 'Newest first';

  @override
  String get sortQuranOrder => 'In Quran order';

  @override
  String get noBookmarksHint => 'No bookmarks yet. While reading, press and hold an ayah to bookmark it.';

  @override
  String get scrubberLabel => 'Go through the Quran';

  @override
  String get tooltipOpenSurahs => 'Surahs, juz and pages';

  @override
  String get translation => 'Translation';

  @override
  String get tafsir => 'Tafsir';

  @override
  String get khatmPlanner => 'Khatm planner';

  @override
  String get khatmPlannerDetail => 'Plan a complete reading and follow it day by day';

  @override
  String get khatmExplanation =>
      'Read the whole Quran by a date you choose. Today’s target adapts as you go: read ahead and the days after ask less.';

  @override
  String get khatmFinishIn => 'Finish in';

  @override
  String khatmDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get khatmJuzADay => 'A juz a day';

  @override
  String get khatmPickDate => 'Pick a date';

  @override
  String get khatmLastDay => 'Last day of the khatm';

  @override
  String get khatmStartAt => 'Start';

  @override
  String get khatmFromHere => 'Where I am reading';

  @override
  String get khatmFromBeginning => 'From the beginning';

  @override
  String khatmPreview(int pages, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: 'About $pages pages a day',
      one: 'About 1 page a day',
    );
    return '$_temp0 · ends $date';
  }

  @override
  String get khatmStart => 'Start khatm';

  @override
  String khatmPagesRead(int read) {
    return '$read of 604 pages read';
  }

  @override
  String khatmToday(int read, int target) {
    return 'Today: $read of $target pages';
  }

  @override
  String khatmDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left',
      one: 'Last day',
    );
    return '$_temp0';
  }

  @override
  String khatmEnds(String date) {
    return 'ends $date';
  }

  @override
  String get khatmPastEnd => 'Past the planned end';

  @override
  String khatmPagesLeft(int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages pages left',
      one: '1 page left',
    );
    return '$_temp0';
  }

  @override
  String khatmContinue(int page) {
    return 'Continue khatm (page $page)';
  }

  @override
  String get khatmChangeEnd => 'Change end date';

  @override
  String get khatmStop => 'Stop this khatm';

  @override
  String get khatmStopTitle => 'Stop this khatm?';

  @override
  String get khatmStopBody =>
      'The pages read in this plan will be forgotten. Your reading log and finished khatms are kept.';

  @override
  String get khatmStopConfirm => 'Stop';

  @override
  String get khatmSaveFailed => 'Could not save the khatm plan. Try again.';

  @override
  String get khatmFinished => 'Finished khatms';

  @override
  String khatmCompletedOn(String date) {
    return 'Completed $date';
  }

  @override
  String khatmInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'in $days days',
      one: 'in 1 day',
    );
    return '$_temp0';
  }

  @override
  String get khatmComplete => 'Khatm complete';

  @override
  String get khatmSection => 'Khatm';

  @override
  String khatmCard(int read) {
    return '$read of 604 pages';
  }

  @override
  String semKhatmToday(int read, int target) {
    return 'Khatm: $read of $target pages read today';
  }

  @override
  String get addNote => 'Add a note';

  @override
  String get editNote => 'Edit note';

  @override
  String noteOn(String reference) {
    return 'Note on $reference';
  }

  @override
  String get noteHint => 'Write your note';

  @override
  String get saveNote => 'Save';

  @override
  String get deleteNote => 'Delete note';

  @override
  String get noteSaved => 'Note saved';

  @override
  String get noteDeleted => 'Note deleted';

  @override
  String get noteSaveFailed => 'Could not save the note. Your text is still here.';

  @override
  String get noteDeleteFailed => 'Could not delete the note.';

  @override
  String get notes => 'Notes';

  @override
  String get semNote => 'note';

  @override
  String notesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '1 note',
      zero: 'Notes',
    );
    return '$_temp0';
  }

  @override
  String get noNotesHint => 'Tap an ayah, then Add a note. Your notes appear here.';

  @override
  String get reviewTitle => 'Count this reading?';

  @override
  String get reviewExplanation => 'These pages stayed on screen long enough to read. Untick any you did not read.';

  @override
  String reviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Count $count pages',
      one: 'Count 1 page',
      zero: 'Count nothing',
    );
    return '$_temp0';
  }

  @override
  String get reviewNotNow => 'Not now';

  @override
  String get reviewDiscard => 'Don’t count these';

  @override
  String reviewCounted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages counted',
      one: '1 page counted',
    );
    return '$_temp0';
  }

  @override
  String get reviewFailed => 'Could not save your reading. It is still waiting; try again.';

  @override
  String reviewWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages waiting to be counted',
      one: '1 page waiting to be counted',
    );
    return '$_temp0';
  }

  @override
  String get reviewAction => 'Review';

  @override
  String get khatmMap => 'Pages read';

  @override
  String get khatmMapHint =>
      'Tap a juz to mark its pages read or unread: to fix a mistake, or to add reading from a paper mushaf.';

  @override
  String semJuzTile(int juz, int read, int total) {
    return 'Juz $juz, $read of $total pages read';
  }

  @override
  String khatmJuzPages(int first, int last, int read, int total) {
    return 'Pages $first–$last · $read of $total read';
  }

  @override
  String get khatmMarkAllRead => 'Mark all read';

  @override
  String get khatmMarkAllUnread => 'Mark all unread';

  @override
  String get translationAndTafsir => 'Translation and tafsir';

  @override
  String get translationAndTafsirDetail => 'The meaning of each ayah, from trusted publishers';

  @override
  String get chooseTranslation => 'Choose a translation';

  @override
  String get chooseTafsir => 'Choose a tafsir';

  @override
  String get chooseTextExplanation => 'Each text is shown exactly as its publisher issued it.';

  @override
  String get chooseText => 'Choose the text';

  @override
  String get textLanguageEn => 'English';

  @override
  String get textLanguageFr => 'French';

  @override
  String get textLanguageAr => 'Arabic';

  @override
  String inLanguage(String language) {
    return 'In $language';
  }

  @override
  String textSourceLine(String credit, String version) {
    return '$credit · version $version · QuranEnc.com';
  }

  @override
  String get translationNote => 'A translation conveys the meanings of the Quran; it is not the Quran itself.';

  @override
  String get footnotes => 'Footnotes';

  @override
  String get previousAyah => 'Previous ayah';

  @override
  String get nextAyah => 'Next ayah';

  @override
  String get textLoadFailed => 'This text could not be opened. Reinstalling Rafiq should fix it.';

  @override
  String get yourReading => 'Your reading';

  @override
  String readingRun(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days in a row',
      one: '1 day in a row',
    );
    return '$_temp0';
  }

  @override
  String get readingRunNone => 'Read a page today to start.';

  @override
  String readingBestRun(String days) {
    return 'Longest: $days in a row';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String daysReadThisYear(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days read this year',
      one: '1 day read this year',
      zero: 'No days read yet this year',
    );
    return '$_temp0';
  }

  @override
  String get pagesThisMonth => 'Pages this month';

  @override
  String get daysThisYear => 'Days read this year';

  @override
  String dayPages(String day, String pages) {
    return '$day: $pages';
  }

  @override
  String get lastSevenDays => 'Last 7 days';

  @override
  String get chartLess => 'Less';

  @override
  String get chartMore => 'More';

  @override
  String semReadingGrid(int weeks, String days) {
    return 'Reading chart, the last $weeks weeks: $days.';
  }

  @override
  String daysWithReading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days read',
      one: '1 day read',
      zero: 'no day read',
    );
    return '$_temp0';
  }

  @override
  String get consistencyHadith => '“The most beloved deeds to Allah are the most consistent, even if they are small.”';

  @override
  String get consistencyHadithSource => 'Al-Bukhari and Muslim';

  @override
  String get dailyReminder => 'Daily reminder';

  @override
  String dailyReminderDetail(String time) {
    return 'Around $time, on days you haven’t read yet';
  }

  @override
  String get dailyReminderOff => 'A notification on days you haven’t read yet';

  @override
  String get reminderTime => 'Reminder time';

  @override
  String get reminderOfferTitle => 'A daily reminder?';

  @override
  String get reminderOfferBody =>
      'Rafiq can remind you each day at a time you choose. On days you have already read, it stays quiet.';

  @override
  String reminderOfferAt(String time) {
    return 'Remind me at $time';
  }

  @override
  String get reminderOtherTime => 'Another time';

  @override
  String reminderSet(String time) {
    return 'Reminder set for $time';
  }

  @override
  String get reminderBlocked => 'Notifications are off for Rafiq. You can turn them on in the phone’s settings.';

  @override
  String get reminderChannel => 'Daily reading reminder';

  @override
  String get reminderTitle => 'Your daily reading';

  @override
  String reminderBody(String surah, int page) {
    return 'Continue at $surah, page $page.';
  }

  @override
  String reminderBodyTarget(String pages, String surah, int page) {
    return '$pages today. Continue at $surah, page $page.';
  }

  @override
  String goalKhatmToday(String pages) {
    return 'Khatm today: $pages';
  }

  @override
  String get backToNotes => 'Back to notes';

  @override
  String get backToBookmarks => 'Back to bookmarks';

  @override
  String get backToSurahs => 'Back to surahs';

  @override
  String get backToKhatm => 'Back to the khatm';

  @override
  String get backToSearch => 'Back to search';

  @override
  String get adhkar => 'Adhkar';

  @override
  String get adhkarDetail => 'Morning, evening, after prayer, before sleep';

  @override
  String adhkarNowDetail(String collection) {
    return 'Now: $collection';
  }

  @override
  String get adhkarMorning => 'Morning adhkar';

  @override
  String get adhkarEvening => 'Evening adhkar';

  @override
  String get adhkarPrayer => 'After prayer';

  @override
  String get adhkarSleep => 'Before sleep';

  @override
  String get adhkarAnytime => 'Any time';

  @override
  String get adhkarMorningWhen => 'After Fajr';

  @override
  String get adhkarEveningWhen => 'After Asr';

  @override
  String get adhkarPrayerWhen => 'After each obligatory prayer';

  @override
  String get adhkarSleepWhen => 'In bed, before sleeping';

  @override
  String get adhkarAnytimeWhen => 'Short adhkar for the whole day';

  @override
  String get adhkarNow => 'Now';

  @override
  String adhkarProgress(int done, int total) {
    return '$done of $total today';
  }

  @override
  String get adhkarDoneToday => 'Done today';

  @override
  String get adhkarTapToCount => 'Tap a dhikr each time you say it.';

  @override
  String get adhkarStartAgain => 'Start again';

  @override
  String get adhkarStartedAgain => 'Started again';

  @override
  String get adhkarAllDone => 'All done. May Allah accept it from you.';

  @override
  String adhkarSources(String first, String second) {
    return '$first and $second';
  }

  @override
  String semDhikrCount(int said, int count) {
    return '$said of $count';
  }

  @override
  String get semDhikrDone => 'Done';

  @override
  String get hintDhikrCount => 'count';

  @override
  String get dhikrReminders => 'Dhikr reminders';

  @override
  String get dhikrRemindersOff => 'A short dhikr at the top of the screen now and then, even when Rafiq is closed';

  @override
  String dhikrRemindersDetail(String every, String from, String to) {
    return '$every, from $from to $to';
  }

  @override
  String dhikrEvery(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'Every $hours hours',
      one: 'Every hour',
    );
    return '$_temp0';
  }

  @override
  String get dhikrHowOften => 'How often';

  @override
  String get dhikrRemindersSet => 'Dhikr reminders on';

  @override
  String get dhikrNotificationTitle => 'Remember Allah';

  @override
  String dhikrHowOftenExplanation(String from, String to) {
    return 'A short dhikr between $from and $to, in a small card at the top right of the screen. It stays until you tap it. Android may move it a little to save battery.';
  }

  @override
  String get dhikrOnScreen => 'On the screen';

  @override
  String get dhikrOnScreenOn => 'A small card at the top right, until you tap it';

  @override
  String get dhikrOnScreenOff => 'Not allowed: each dhikr waits in the notifications';

  @override
  String get dhikrOnScreenAsk =>
      'Rafiq shows each dhikr in a small card at the top right of the screen, over other apps, until you tap it. On the next screen, find Rafiq in the list and allow it to appear on top.';

  @override
  String get dhikrUseNotifications => 'Use notifications instead';

  @override
  String get dhikrShowNow => 'Show one now';

  @override
  String get dhikrTapToClose => 'Tap to close';

  @override
  String get prayerTimes => 'Prayer times';

  @override
  String get prayerTimesDetail => 'For where you are, with the adhan';

  @override
  String prayerNext(String prayer, String time) {
    return 'Next: $prayer, $time';
  }

  @override
  String get prayerFajr => 'Fajr';

  @override
  String get prayerSunrise => 'Sunrise';

  @override
  String get prayerDhuhr => 'Dhuhr';

  @override
  String get prayerAsr => 'Asr';

  @override
  String get prayerMaghrib => 'Maghrib';

  @override
  String get prayerIsha => 'Isha';

  @override
  String get prayerIntroTitle => 'Prayer times where you are';

  @override
  String get prayerIntroBody =>
      'Rafiq computes them on your phone, from the position of the sun. Your place stays on your phone.';

  @override
  String get useMyLocation => 'Use my location';

  @override
  String get useMyLocationDetail => 'Approximate, read once, kept on your phone';

  @override
  String get chooseCity => 'Choose a city';

  @override
  String get prayerNextLabel => 'Next prayer';

  @override
  String prayerIn(String duration) {
    return 'in $duration';
  }

  @override
  String get prayerNow => 'now';

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String durationHours(int hours) {
    return '$hours h';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get prayerPlace => 'Place';

  @override
  String get prayerPlaceLocated => 'From your location';

  @override
  String placeAndCountry(String city, String country) {
    return '$city, $country';
  }

  @override
  String get placeTitle => 'Your place';

  @override
  String get searchCity => 'Search for a city';

  @override
  String get placeHelp =>
      'Prayer times depend on where you are. Use your location, or type the name of your city. Either way, it stays on your phone.';

  @override
  String noCityFound(String query) {
    return 'No city found for “$query”. Try another spelling, or a larger town nearby.';
  }

  @override
  String get locating => 'Finding your position…';

  @override
  String get locationDenied => 'Location is not allowed for Rafiq. You can choose a city instead.';

  @override
  String get locationDeniedForever =>
      'Location is turned off for Rafiq. Allow it in the phone’s settings, or choose a city.';

  @override
  String get locationServiceOff => 'Location is turned off on this phone. Turn it on, or choose a city.';

  @override
  String get locationUnavailable => 'Your position could not be found. Try again in a moment, or choose a city.';

  @override
  String get openSettings => 'Open settings';

  @override
  String get prayerNotSaved => 'This could not be saved. The phone’s storage may be full.';

  @override
  String get prayerUnavailable => 'Prayer times cannot be computed for this place.';

  @override
  String get adhan => 'Adhan';

  @override
  String get adhanOffDetail => 'The call to prayer at each prayer time, even when Rafiq is closed';

  @override
  String get adhanOnDetail => 'Tap a prayer above to choose how it is called';

  @override
  String get adhanSet => 'Adhan on';

  @override
  String get prayerBarGroup => 'Notification bar';

  @override
  String get prayerBar => 'Prayer times in the notification bar';

  @override
  String get prayerBarDetail => 'Today’s prayers and the time left until the next, always at hand';

  @override
  String get prayerBarChannel => 'Prayer times';

  @override
  String get prayerBarSet => 'Prayer times are in the notification bar';

  @override
  String adhanFor(String prayer) {
    return 'Adhan for $prayer';
  }

  @override
  String get adhanAlertExplanation =>
      'The sound follows the phone’s notification volume, and stays quiet when the phone is on silent.';

  @override
  String get alertSound => 'Adhan';

  @override
  String get alertVibrate => 'Vibration';

  @override
  String get alertSilent => 'Silent notification';

  @override
  String get alertOff => 'Off';

  @override
  String semAdhanAlert(String alert) {
    return 'Adhan: $alert';
  }

  @override
  String get hintAdhanAlert => 'choose how it is called';

  @override
  String get adhanSound => 'Recording';

  @override
  String get adhanSoundFull => 'The whole adhan';

  @override
  String get adhanSoundTakbir => 'The opening takbir only';

  @override
  String get adhanSoundExplanation =>
      'The whole adhan lasts about two and a half minutes, its opening takbir half a minute. Swipe the notification away to stop it.';

  @override
  String get adhanTest => 'Test the adhan';

  @override
  String get adhanTestDetail => 'Calls it now, as at prayer time';

  @override
  String get adhanTestTitle => 'Adhan test';

  @override
  String get adhanTestBody => 'This is how Rafiq will call the adhan. Swipe to stop.';

  @override
  String get adhanLateTitle => 'The adhan may come late';

  @override
  String get adhanLateBody =>
      'Android lets Rafiq call the adhan on the minute only if Rafiq may set alarms. Until then, each prayer gets a silent notification that may come up to an hour late.';

  @override
  String get adhanAllowAlarms => 'Allow alarms';

  @override
  String get adhanExactAsk =>
      'One more step: on the next screen, allow Rafiq to set alarms and reminders, so that the adhan comes on the minute.';

  @override
  String get continueAction => 'Continue';

  @override
  String get adhanBlockedTitle => 'Notifications are off';

  @override
  String get adhanChannelFull => 'Adhan: the whole adhan';

  @override
  String get adhanChannelTakbir => 'Adhan: the takbir only';

  @override
  String get adhanChannelVibrate => 'Adhan: vibration';

  @override
  String get adhanChannelSilent => 'Adhan: silent';

  @override
  String adhanNotificationTitle(String prayer, String time) {
    return '$prayer · $time';
  }

  @override
  String adhanNotificationBody(String place) {
    return 'It is time to pray · $place';
  }

  @override
  String get adhanRenewTitle => 'Open Rafiq to keep the adhan';

  @override
  String get adhanRenewBody => 'Rafiq prepares the adhan a month ahead. Open it once to prepare the next month.';

  @override
  String get groupCalculation => 'Calculation';

  @override
  String get prayerMethod => 'Method';

  @override
  String get prayerMethodExplanation =>
      'Mosques follow their country’s authority for Fajr and Isha. Rafiq picks it from your place. Change it if your mosque follows another.';

  @override
  String methodAutomatic(String method) {
    return 'Automatic: $method';
  }

  @override
  String get methodMuslimWorldLeague => 'Muslim World League';

  @override
  String get methodTunisia => 'Tunisia';

  @override
  String get methodAlgeria => 'Algeria';

  @override
  String get methodMorocco => 'Morocco';

  @override
  String get methodEgypt => 'Egypt';

  @override
  String get methodUmmAlQura => 'Umm al-Qura, Makkah';

  @override
  String get methodGulf => 'Gulf region';

  @override
  String get methodDubai => 'Dubai';

  @override
  String get methodKuwait => 'Kuwait';

  @override
  String get methodQatar => 'Qatar';

  @override
  String get methodJordan => 'Jordan';

  @override
  String get methodTurkiye => 'Türkiye (Diyanet)';

  @override
  String get methodFrance => 'France (UOIF, 12°)';

  @override
  String get methodKarachi => 'Karachi (Pakistan, India, Bangladesh)';

  @override
  String get methodNorthAmerica => 'North America (ISNA)';

  @override
  String get methodMoonsighting => 'Moonsighting Committee';

  @override
  String get methodSingapore => 'Singapore, Malaysia';

  @override
  String get methodIndonesia => 'Indonesia';

  @override
  String get methodRussia => 'Russia';

  @override
  String get methodPortugal => 'Portugal';

  @override
  String get methodTehran => 'Tehran';

  @override
  String get methodJafari => 'Jafari';

  @override
  String get asrTime => 'Asr';

  @override
  String get asrExplanation =>
      'Asr begins when a shadow is as long as what casts it, or twice as long in the Hanafi school.';

  @override
  String get asrStandard => 'Maliki, Shafi’i, Hanbali';

  @override
  String get asrHanafi => 'Hanafi (later)';

  @override
  String get adjustTimes => 'Adjust the times';

  @override
  String get adjustTimesNone => 'As computed';

  @override
  String adjustTimesSome(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times adjusted',
      one: '1 time adjusted',
    );
    return '$_temp0';
  }

  @override
  String get adjustExplanation => 'Add or take away minutes so that a time matches your mosque’s.';

  @override
  String offsetMinutes(String signed) {
    return '$signed min';
  }

  @override
  String semEarlier(String prayer) {
    return '$prayer: one minute earlier';
  }

  @override
  String semLater(String prayer) {
    return '$prayer: one minute later';
  }

  @override
  String get prayerNote => 'Computed on your phone. A mosque’s timetable may differ by a minute or two.';

  @override
  String get noticeModelTitle => 'The speech model could not start';

  @override
  String get noticeModelBody =>
      'Rafiq recognises the recitation on this phone, and its speech model did not load. Close other apps and try again. If it keeps happening, restart the phone.';

  @override
  String get noticeModelMissingTitle => 'This build has no speech model';

  @override
  String get noticeModelMissingBody =>
      'It was built without one. Install a complete build, or recognise on a computer (Settings → Developer).';

  @override
  String get noticeModelDownloadingTitle => 'Downloading the speech model';

  @override
  String get noticeModelDownloadingBody =>
      'Google Play is bringing it to this phone. Taraweeh mode can start once it is here; the rest of the app works meanwhile.';

  @override
  String noticeModelProgress(String done, String total) {
    return '$done of $total MB';
  }

  @override
  String get noticeModelWifiTitle => 'The speech model is waiting for Wi-Fi';

  @override
  String get noticeModelWifiBody => 'Google Play will download it on Wi-Fi. It can also use mobile data now.';

  @override
  String get actionUseMobileData => 'Use mobile data';

  @override
  String get noticeModelReadyTitle => 'The speech model is ready';

  @override
  String get actionStart => 'Start';

  @override
  String get noticeModelFailedTitle => 'The speech model could not be downloaded';

  @override
  String get noticeModelFailedNetwork => 'Check the internet connection, then try again.';

  @override
  String get noticeModelFailedStorage => 'The phone needs about 55 MB free. Free some space, then try again.';

  @override
  String get noticeModelFailedNotFromPlay =>
      'This copy of Rafiq was not installed from Google Play. Install it from Google Play to get the speech model.';

  @override
  String get noticeModelFailedOther => 'Google Play could not deliver it. Try again in a moment.';

  @override
  String warningFellBehind(String seconds) {
    return 'The phone fell behind and skipped $seconds s to catch up with the imam.';
  }

  @override
  String get introOffline =>
      'Everything happens on this phone, without internet. The recitation is never recorded or sent.';

  @override
  String get useServer => 'Recognise on a computer';

  @override
  String get useServerDetail => 'For development: the recognition server on the same Wi-Fi, instead of this phone';

  @override
  String get wordHighlight => 'Highlight the word (experimental)';

  @override
  String get wordHighlightDetail => 'In Taraweeh mode, the word being recited is marked while the phone is sure of it';

  @override
  String get wordStale => 'Hide the word after';

  @override
  String wordStaleSeconds(String seconds) {
    return '$seconds s without new recognition';
  }

  @override
  String get duas => 'Duas';

  @override
  String get duasDetail => 'For forgiveness, worry, travel, illness and more';

  @override
  String duasCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count duas',
      one: '1 dua',
    );
    return '$_temp0';
  }

  @override
  String get duasNone => 'No duas in this version of Rafiq.';

  @override
  String get myDuas => 'My duas';

  @override
  String get duasByPurpose => 'By purpose';

  @override
  String get myDuaAdd => 'Write a dua';

  @override
  String get myDuaAddDetail => 'In your own words, kept on this phone';

  @override
  String get myDuaNew => 'New dua';

  @override
  String get myDuaEdit => 'Edit dua';

  @override
  String get myDuaTitleHint => 'Title (optional)';

  @override
  String get myDuaTextHint => 'Write your dua';

  @override
  String get myDuaSave => 'Save';

  @override
  String get myDuaEditAction => 'Edit';

  @override
  String get myDuaDelete => 'Delete';

  @override
  String get myDuaDeleted => 'Dua deleted';

  @override
  String get myDuaDiscardTitle => 'Discard your changes?';

  @override
  String get myDuaDiscard => 'Discard';

  @override
  String get myDuaKeepEditing => 'Keep editing';

  @override
  String get myDuaNotSaved => 'Could not save on this phone. Try again.';

  @override
  String duaTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times',
      one: '1 time',
    );
    return '$_temp0';
  }

  @override
  String get groupData => 'Your data';

  @override
  String get backupSave => 'Save a backup';

  @override
  String get backupSaveDetail =>
      'Bookmarks, notes, khatm, reading history and settings, in one file you keep: before deleting Rafiq, or for a new phone';

  @override
  String get backupRestore => 'Restore a backup';

  @override
  String get backupRestoreDetail => 'From a file Rafiq saved';

  @override
  String get backupSaved => 'Backup saved';

  @override
  String get backupSaveFailed => 'The backup could not be saved. Try another place.';

  @override
  String get backupOpenFailed => 'That file could not be read.';

  @override
  String get backupNotABackup => 'This file is not a Rafiq backup.';

  @override
  String get backupTooNew => 'This backup comes from a newer Rafiq. Update Rafiq, then try again.';

  @override
  String backupRestoreAsk(String date) {
    return 'Restore the backup of $date?';
  }

  @override
  String get backupRestoreWarning =>
      'Everything Rafiq holds on this phone is replaced by the backup: bookmarks, notes, khatm, reading history and settings.';

  @override
  String get backupRestoreConfirm => 'Restore';

  @override
  String get backupRestored => 'Backup restored';

  @override
  String runCelebration(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days in a row. Keep going!',
      one: '1 day in a row. Keep going!',
    );
    return '$_temp0';
  }

  @override
  String khatmNumber(int number) {
    return 'Your khatm number $number';
  }

  @override
  String get khatmStartAnother => 'Start another khatm';

  @override
  String khatmFinishedCount(int count) {
    return 'Finished khatms · $count';
  }

  @override
  String get khatmsCompleted => 'Khatms completed';

  @override
  String get khatmsCompletedDetail => 'Your own reading, with the khatm planner';

  @override
  String get taraweehKhatmAsk => 'Did the imam complete the Quran?';

  @override
  String taraweehKhatmAskBody(String night, String place) {
    return '$night, Taraweeh reached $place. A Taraweeh khatm is counted only if you confirm it.';
  }

  @override
  String get taraweehKhatmYes => 'Yes, the khatm was completed';

  @override
  String get taraweehKhatmNotYet => 'Not yet';

  @override
  String get taraweehKhatmSaved => 'Taraweeh khatm saved';

  @override
  String get taraweehNightTonight => 'Tonight';

  @override
  String get taraweehNightLast => 'Last night';

  @override
  String taraweehNightOn(String date) {
    return 'On the night of $date';
  }

  @override
  String get taraweehKhatms => 'Khatms in Taraweeh';

  @override
  String get taraweehKhatmsDetail => 'With the imam, as you confirmed them';

  @override
  String taraweehKhatmsCount(int count) {
    return 'Taraweeh khatms · $count';
  }

  @override
  String taraweehKhatmNight(String date) {
    return 'Night of $date';
  }

  @override
  String get taraweehKhatmSaveFailed => 'Could not save your answer. Try again.';

  @override
  String get notesChannel => 'Al-Kahf, Ramadan and encouragement';

  @override
  String get noteKahfTitle => 'Friday: Surat Al-Kahf';

  @override
  String get noteKahfBody => 'Tap to open Al-Kahf.';

  @override
  String noteRunTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days of reading',
      one: '1 day of reading',
    );
    return '$_temp0';
  }

  @override
  String get noteRunBody => 'If you have a moment tonight, one page is enough.';

  @override
  String get noteBackTitle => 'Your reading is waiting';

  @override
  String noteBackBody(String surah, int page) {
    return 'One page is enough to come back: $surah, page $page.';
  }

  @override
  String get moreReminders => 'More reminders';

  @override
  String get noteKahfSetting => 'Al-Kahf on Fridays';

  @override
  String get noteKahfDetail => 'Every Friday at 9:00, whatever else is sent';

  @override
  String get noteEncouragementSetting => 'Encouragement';

  @override
  String get noteEncouragementDetail =>
      'Now and then about your days of reading, and a word to come back after a few days';

  @override
  String get notesLimit =>
      'Al-Kahf comes every Friday; the others within the amount chosen above, never at night or near a prayer.';

  @override
  String get hijriDate => 'Hijri date';

  @override
  String hijriDateFormat(int day, String month, int year) {
    return '$day $month $year AH';
  }

  @override
  String get hijriMuharram => 'Muharram';

  @override
  String get hijriSafar => 'Safar';

  @override
  String get hijriRabiAwwal => 'Rabi’ al-Awwal';

  @override
  String get hijriRabiThani => 'Rabi’ al-Thani';

  @override
  String get hijriJumadaUla => 'Jumada al-Ula';

  @override
  String get hijriJumadaAkhirah => 'Jumada al-Akhirah';

  @override
  String get hijriRajab => 'Rajab';

  @override
  String get hijriShaban => 'Sha’ban';

  @override
  String get hijriRamadan => 'Ramadan';

  @override
  String get hijriShawwal => 'Shawwal';

  @override
  String get hijriDhulQidah => 'Dhu al-Qi’dah';

  @override
  String get hijriDhulHijjah => 'Dhu al-Hijjah';

  @override
  String get hijriDateExplanation =>
      'Calculated on the phone, it can differ by a day or two from the date announced where you live. Choose today’s date as it is announced there.';

  @override
  String hijriCalculated(String date) {
    return '$date · as calculated';
  }

  @override
  String get noteRamadanTitle => 'Ramadan is near';

  @override
  String noteRamadanBody(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Expected in $_temp0, by the calculated Hijri date.';
  }

  @override
  String get noteRamadanPlan => 'Plan a khatm for the month?';

  @override
  String get noteLastTenTitle => 'The last ten nights of Ramadan';

  @override
  String get noteLastTenBody => 'They begin tonight, by the Hijri date in Settings.';

  @override
  String get noteRamadanSetting => 'Ramadan is near';

  @override
  String get noteRamadanDetail => 'Three days before Ramadan, by the Hijri date';

  @override
  String get noteLastTenSetting => 'The last ten nights';

  @override
  String get noteLastTenDetail => 'On the afternoon before the 21st night';

  @override
  String get ayahForYouToday => 'An ayah for you today';

  @override
  String get momentForReflection => 'A moment for reflection';

  @override
  String get ayahChannel => 'An ayah for you today';

  @override
  String get ayahSetting => 'An ayah for you today';

  @override
  String get ayahDetail => 'Once a day at a random time, an ayah in Arabic; tap it for its meaning';

  @override
  String get myDay => 'My Day';

  @override
  String get myDayDetail => 'Your tasks around the prayers';

  @override
  String myDayProgress(int done, int total) {
    return '$done of $total done today';
  }

  @override
  String get myDayNothingToday => 'Nothing planned for today';

  @override
  String get myDayAllDone => 'All done for today';

  @override
  String myDayNext(String title) {
    return 'Next: $title';
  }

  @override
  String get myDayIntroTitle => 'Plan your day around the prayers';

  @override
  String get myDayIntroBody =>
      'Add what you want to do each day: a page after Fajr, the evening adhkar before Maghrib, or something at a set time. Tick each one off when it is done. Reminders are up to you, task by task.';

  @override
  String get myDayOtherDays => 'Other days';

  @override
  String get taskAdd => 'Add a task';

  @override
  String get taskNew => 'New task';

  @override
  String get taskEdit => 'Edit task';

  @override
  String get taskTitleHint => 'What do you want to do?';

  @override
  String get taskSave => 'Save';

  @override
  String get taskWhen => 'When';

  @override
  String get taskAroundPrayer => 'Around a prayer';

  @override
  String get taskAtSetTime => 'At a set time';

  @override
  String get taskPrayer => 'Prayer';

  @override
  String get taskOffset => 'Before or after';

  @override
  String get taskTime => 'Time';

  @override
  String taskTodayAt(String time) {
    return 'Today at $time';
  }

  @override
  String get taskPrayerNeedsPlace => 'Tasks around a prayer need the prayer times: set your place first.';

  @override
  String get taskSetPlace => 'Set my place';

  @override
  String get taskNeedsPlaceTitle => 'Prayer times needed';

  @override
  String get taskNeedsPlaceBody =>
      'Tasks around a prayer wait until your place is set, with no reminder. Tasks at a set time keep working.';

  @override
  String get taskUnavailable => 'Needs the prayer times';

  @override
  String get taskRepeat => 'Repeat';

  @override
  String get taskEveryDay => 'Every day';

  @override
  String get taskSomeDays => 'On some days';

  @override
  String get taskOneDay => 'One day only';

  @override
  String get taskDays => 'Days';

  @override
  String get taskDay => 'Day';

  @override
  String taskOnceOn(String date) {
    return 'Once, $date';
  }

  @override
  String get taskRemind => 'Remind me';

  @override
  String get taskRemindDetail => 'A notification at its time';

  @override
  String get taskDelete => 'Delete task';

  @override
  String get taskDeleted => 'Task deleted';

  @override
  String get taskNotSaved => 'Could not save. Try again.';

  @override
  String taskFull(int max) {
    return 'Up to $max tasks';
  }

  @override
  String taskAtPrayer(String prayer) {
    return 'At $prayer';
  }

  @override
  String taskAfterPrayer(int minutes, String prayer) {
    return '$minutes min after $prayer';
  }

  @override
  String taskBeforePrayer(int minutes, String prayer) {
    return '$minutes min before $prayer';
  }

  @override
  String get taskAtPrayerTime => 'At the prayer time';

  @override
  String taskMinutesAfter(int minutes) {
    return '$minutes min after';
  }

  @override
  String taskMinutesBefore(int minutes) {
    return '$minutes min before';
  }

  @override
  String get taskChannel => 'My Day reminders';

  @override
  String get taskRemindersLateTitle => 'Reminders may come late';

  @override
  String get taskRemindersLateBody =>
      'Android lets Rafiq remind you on the minute only if Rafiq may set alarms. Until then, a reminder may come up to an hour late.';

  @override
  String get hintEditTask => 'edit';

  @override
  String myDayStillToDo(String title) {
    return 'Still to do: $title';
  }

  @override
  String get notifyLog => 'Notification log';

  @override
  String get notifyLogRowDetail => 'What became of each reminder, kept on this phone only';

  @override
  String get notifyLogDetail =>
      'What became of each reminder in the last 30 days: what the reminders will learn from. Kept on this phone only.';

  @override
  String get notifyLogEmpty => 'Nothing yet.';

  @override
  String get notifyLogLatest => 'Latest';

  @override
  String notifyLogCounts(int delivered, int opened, int followed, int shown) {
    return '$delivered delivered · $opened opened · $followed followed by the act · $shown left in the shade';
  }

  @override
  String notifyLogDhikr(int shown, int closed, int opened) {
    return '$shown shown · $closed cards closed · $opened opened';
  }

  @override
  String notifyLogSessions(int count) {
    return 'Reading sessions: $count';
  }

  @override
  String get notifyKindReading => 'Daily reading';

  @override
  String get notifyKindNotes => 'Notes';

  @override
  String get notifyKindTasks => 'My Day';

  @override
  String get notifyKindAyah => 'An ayah for you today';

  @override
  String get notifyKindDhikr => 'Dhikr';

  @override
  String get notifyOutcomeFollowed => 'followed';

  @override
  String get notifyOutcomeOpened => 'opened';

  @override
  String get notifyOutcomeNone => 'no response';

  @override
  String get notifyOutcomeWaiting => 'waiting';

  @override
  String get notifyOutcomeDismissed => 'swiped away';

  @override
  String get notifications => 'Notifications';

  @override
  String get notifyPausedShort => 'Paused';

  @override
  String get notifyLevelQuestion => 'How much should Rafiq remind you?';

  @override
  String get notifyLevelMine => 'Only what I set';

  @override
  String get notifyLevelMineDetail =>
      'The adhan, your tasks, Al-Kahf on Fridays and the reminders you turned on. No other notes from Rafiq.';

  @override
  String get notifyLevelBalanced => 'Balanced';

  @override
  String get notifyLevelBalancedDetail => 'Also one note a day at most from Rafiq, never at night or near a prayer.';

  @override
  String get notifyLevelMore => 'More';

  @override
  String get notifyLevelMoreDetail =>
      'Also up to two notes a day from Rafiq, two hours apart, never at night or near a prayer.';

  @override
  String get pauseAll => 'Pause all reminders';

  @override
  String get pauseAllDetail => 'For a day, a few days, or until you turn them back on';

  @override
  String get pauseExplanation => 'Nothing from Rafiq until then. No reason needed.';

  @override
  String get pauseDay => 'For a day';

  @override
  String get pauseThreeDays => 'For 3 days';

  @override
  String get pauseWeek => 'For a week';

  @override
  String get pauseUntilOn => 'Until I turn them back on';

  @override
  String get pauseKeepAdhan => 'Keep the adhan';

  @override
  String get pauseKeepAdhanDetail => 'At its times, as you set it';

  @override
  String pausedUntil(String when) {
    return 'Paused until $when';
  }

  @override
  String get pausedIndefinitely => 'Paused until you turn them back on';

  @override
  String get pauseAdhanKept => 'The adhan keeps its times';

  @override
  String get pauseAdhanToo => 'The adhan is paused too';

  @override
  String get resume => 'Resume';

  @override
  String get remindersResumed => 'Reminders are on again';

  @override
  String get remindersPaused => 'Reminders paused';

  @override
  String get notifySetElsewhere => 'Set where they belong';

  @override
  String get adhanRowDetail => 'Each prayer\'s alert, in Prayer times';

  @override
  String myDayRemindCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks remind you',
      one: '1 task reminds you',
      zero: 'No task reminds you',
    );
    return '$_temp0';
  }

  @override
  String get phoneNotificationSettings => 'Phone notification settings';

  @override
  String get phoneNotificationSettingsDetail => 'Sounds, and each kind\'s channel, in Android\'s own settings';

  @override
  String get notifyActionDone => 'Done';

  @override
  String get notifyActionLater => 'Later';

  @override
  String get notifyActionNotToday => 'Not today';

  @override
  String get myDayWeek => 'This week';

  @override
  String myDayWeekDone(String day) {
    return '$day: done';
  }

  @override
  String myDayWeekPlanned(String day) {
    return '$day: planned';
  }

  @override
  String get myDayWeekLegend => 'A filled dot: done. An empty one: planned.';

  @override
  String get reminderLastTitle => 'Whenever you are ready';

  @override
  String reminderLastBody(String surah, int page) {
    return 'Your place is kept: $surah, page $page. Rafiq will not remind you again until you open it.';
  }

  @override
  String welcomeBack(String surah, int page) {
    return 'Welcome back. Your place is kept: $surah, page $page.';
  }

  @override
  String get welcomeBackContinue => 'Continue';

  @override
  String get ayahAskTitle => 'Keep the daily ayah?';

  @override
  String get ayahAskBody =>
      'It has not been opened for two weeks, and that is fine. Keep it if you like seeing it, or turn it off. You can change this later in Settings → Notifications.';

  @override
  String get ayahAskKeep => 'Keep it';

  @override
  String get ayahAskOff => 'Turn it off';

  @override
  String get ayahAskOffDone => 'The daily ayah is off.';

  @override
  String get learnedOfferTitle => 'Remind you at your usual time?';

  @override
  String learnedOfferClock(String usual, String time) {
    return 'You often begin reading around $usual. Rafiq could remind you a little before, at $time, on days you haven’t read yet.';
  }

  @override
  String learnedOfferPrayer(String usual, String time) {
    return 'You often begin reading $usual. Rafiq could remind you $time instead, on days you haven’t read yet.';
  }

  @override
  String get learnedOfferYes => 'Use this time';

  @override
  String learnedOfferNo(String time) {
    return 'Keep $time';
  }

  @override
  String get learnedSet => 'Rafiq will remind you at your usual time.';

  @override
  String reminderLearnedDetail(String time) {
    return 'At your usual time, $time, on days you haven’t read yet';
  }

  @override
  String get learnedTitle => 'What Rafiq has learned';

  @override
  String get learnedRowDetail => 'Your usual reading time. Kept on this phone only';

  @override
  String get learnedIntro => 'Rafiq learns only from when you begin reading, on this phone. Nothing leaves it.';

  @override
  String get learnedReading => 'Your reading time';

  @override
  String get learnedNotYet => 'Not enough yet: Rafiq learns from about two weeks of reading.';

  @override
  String get learnedUnsteady => 'No usual time: your reading times vary, and that is fine.';

  @override
  String learnedHabit(String time) {
    return 'Usually around $time';
  }

  @override
  String learnedSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'From $count reading sessions',
      one: 'From 1 reading session',
      zero: 'No reading session remembered',
    );
    return '$_temp0';
  }

  @override
  String get learnedInUse => 'Your reminder uses it';

  @override
  String get learnedRamadan => 'Ramadan is kept apart';

  @override
  String learnedRamadanCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions of Ramadan, not mixed with the others',
      one: '1 session of Ramadan, not mixed with the others',
      zero: 'Its evenings are not your usual ones: nothing learned from them',
    );
    return '$_temp0';
  }

  @override
  String get learnedForget => 'Forget what Rafiq has learned';

  @override
  String get learnedForgetBody =>
      'Your reading times and what became of each reminder are deleted. Your reading, tasks and settings are kept.';

  @override
  String get learnedForgetConfirm => 'Forget';

  @override
  String get learnedForgotten => 'Forgotten. Rafiq starts learning again.';

  @override
  String get wReadingKeptTitle => 'A few minutes with the Quran';

  @override
  String wReadingKeptBody(String surah, int page) {
    return 'Your place is kept: $surah, page $page.';
  }

  @override
  String get wReadingFewTitle => 'A page or two';

  @override
  String wReadingFewBody(String surah, int page) {
    return 'Pick up at $surah, page $page. A few lines are a good start too.';
  }

  @override
  String get wReadingEveningTitle => 'Before the day ends';

  @override
  String wReadingEveningBody(String surah, int page) {
    return 'One page is enough: $surah, page $page.';
  }

  @override
  String get wReadingMorningTitle => 'To begin the day';

  @override
  String wReadingMorningBody(String surah, int page) {
    return '$surah, page $page, whenever you have a moment.';
  }

  @override
  String get wReadingKhatmTitle => 'Your khatm';

  @override
  String wReadingKhatmBody(String surah, String pages, int page) {
    return '$pages today, from $surah, page $page.';
  }

  @override
  String get wKahfFridayTitle => 'It is Friday';

  @override
  String get wKahfFridayBody => 'Surat Al-Kahf is one tap away.';

  @override
  String wRamadanPlanTitle(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Ramadan in $_temp0';
  }

  @override
  String get wRamadanPlanBody => 'A good time to plan the month’s reading.';

  @override
  String get wRamadanPaceTitle => 'Ramadan is coming';

  @override
  String get wRamadanPaceBody => 'Plan a khatm for the month, at your own pace.';

  @override
  String get wLastTenTonightTitle => 'The last ten nights begin tonight';

  @override
  String get wLastTenTonightBody => 'Your place is kept for tonight’s reading.';

  @override
  String get wLastTenHereTitle => 'Tonight: the last ten nights';

  @override
  String get wLastTenHereBody => 'Rafiq is here whenever you want to read.';

  @override
  String wRunPlaceTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days of reading',
      one: '1 day of reading',
    );
    return '$_temp0';
  }

  @override
  String wRunPlaceBody(String surah, int page) {
    return 'Your place is kept: $surah, page $page.';
  }

  @override
  String wRunWithTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days with the Quran',
      one: '1 day with the Quran',
    );
    return '$_temp0';
  }

  @override
  String get wRunWithBody => 'A page tonight, whenever suits you.';

  @override
  String get wBackKeptTitle => 'Your place is kept';

  @override
  String wBackKeptBody(String surah, int page) {
    return '$surah, page $page, whenever you are ready.';
  }

  @override
  String get wBackPickTitle => 'Pick up where you left off';

  @override
  String wBackPickBody(String surah, int page) {
    return '$surah, page $page. One page is a fine start.';
  }

  @override
  String get glanceToday => 'Today';

  @override
  String glancePagesToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'pages today',
      one: 'page today',
    );
    return '$_temp0';
  }

  @override
  String glanceFraction(int read, int total) {
    return '$read / $total';
  }

  @override
  String glanceContinue(String surah, int page) {
    return 'Continue · $surah, p. $page';
  }

  @override
  String get glanceOpen => 'Open Rafiq';

  @override
  String get glanceSetPlace => 'Set your place in Rafiq';

  @override
  String glanceTaraweeh(int juz) {
    return 'Taraweeh · juz $juz of 30';
  }

  @override
  String get heartTitle => 'Today\'s light';

  @override
  String get heartStateVeiled => 'Veiled';

  @override
  String get heartStateClearing => 'Clearing';

  @override
  String get heartStateClear => 'Clear';

  @override
  String get heartStateShining => 'Shining';

  @override
  String get heartStateLuminous => 'Luminous';

  @override
  String get heartSentenceVeiled => 'The light is veiled. It never goes out.';

  @override
  String get heartSentenceClearing => 'The veil is clearing, little by little.';

  @override
  String get heartSentenceClear => 'The light is clear today.';

  @override
  String get heartSentenceShining => 'The light is shining today.';

  @override
  String get heartSentenceLuminous => 'The light is luminous. May it stay with you.';

  @override
  String get heartWelcome => 'Welcome back. The light was only resting.';

  @override
  String get heartFirstDay => 'Your light begins here. It grows with what you note.';

  @override
  String get heartClosing => 'A reflection of what you noted, nothing more. Only God knows the hearts.';

  @override
  String get heartTodaysPrayers => 'Today’s prayers';

  @override
  String heartDayPrayers(String day) {
    return '$day’s prayers';
  }

  @override
  String get heartYesterday => 'Yesterday';

  @override
  String get heartToday => 'Today';

  @override
  String heartFajrBegins(String time) {
    return 'Fajr begins at $time';
  }

  @override
  String get heartQuran => 'Quran';

  @override
  String heartPages(int read, int target) {
    return '$read of $target pages';
  }

  @override
  String get heartTaraweeh => 'Taraweeh';

  @override
  String get heartRemembrance => 'Remembrance';

  @override
  String get heartMorning => 'Morning';

  @override
  String get heartEvening => 'Evening';

  @override
  String get heartLast30 => 'Last 30 days';

  @override
  String get heartStripFirst => 'Your days will gather here.';

  @override
  String get heartExcused => 'Excused from prayer';

  @override
  String get heartExcusedToday => 'Excused from prayer · today';

  @override
  String get heartExcusedDays => 'Excused from prayer · until you end it';

  @override
  String get heartHeld => 'Your light is held steady.';

  @override
  String get heartResume => 'Resume prayers';

  @override
  String get heartExcusedBody => 'Your light stays steady while you’re excused. No reason is asked.';

  @override
  String get heartExcusedSeveral => 'Several days, until I end it';

  @override
  String get heartDone => 'Done';

  @override
  String get heartNoPlace => 'Set your location to see prayer times';

  @override
  String get heartNoPlaceCaption => 'Without prayer times, any prayer can be noted.';

  @override
  String get heartIntroTitle => 'A gentle light for your day';

  @override
  String get heartIntroBody =>
      'This heart reflects your day of worship. It brightens as you note your prayers, your Quran and your remembrance, and rests on quieter days. It’s private, and its light never goes out.';

  @override
  String get heartBegin => 'Begin';

  @override
  String get heartHide => 'Hide it';

  @override
  String get heartIntroNote => 'You can hide it anytime in Settings.';

  @override
  String get heartSetting => 'Show the heart';

  @override
  String get heartSettingDetail => 'In More, with prayer checks on Prayer times';

  @override
  String semHeartCard(String state, String list) {
    return 'Today’s light: $state. Noted: $list.';
  }

  @override
  String semHeartCardExcused(String state) {
    return 'Today’s light: $state.';
  }

  @override
  String get semHeartNone => 'nothing yet';

  @override
  String semHeart(String state, String sentence) {
    return 'Today’s light: $state. $sentence';
  }

  @override
  String semPrayerNoted(String prayer) {
    return '$prayer, noted';
  }

  @override
  String semPrayerNotNoted(String prayer) {
    return '$prayer, not noted';
  }

  @override
  String semPrayerNotYet(String prayer) {
    return '$prayer, not yet time';
  }

  @override
  String get semHintNote => 'note';

  @override
  String get semHintUndo => 'undo';

  @override
  String semHeartAnnounce(String state) {
    return 'The light is now $state.';
  }

  @override
  String semHeartStrip(String state) {
    return 'Last 30 days, each day\'s light at its end. Today: $state.';
  }

  @override
  String get heartCalendarCaption => 'Each day\'s light at its end';

  @override
  String heartDayPrayerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prayers',
      one: '1 prayer',
    );
    return '$_temp0';
  }

  @override
  String get heartDayAdhkarMorning => 'morning adhkar';

  @override
  String get heartDayAdhkarEvening => 'evening adhkar';

  @override
  String get heartDayAdhkarBoth => 'morning and evening adhkar';

  @override
  String get heartDayAdhkarOther => 'adhkar';

  @override
  String get heartDayNothing => 'nothing noted';

  @override
  String get aboutVersion => 'Version';

  @override
  String get aboutFeedback => 'Send feedback';

  @override
  String get aboutFeedbackDetail => 'A question, a mistake, an idea: write to the developer';

  @override
  String aboutFeedbackNoApp(String email) {
    return 'No email app on this phone. The address is copied: $email';
  }

  @override
  String get aboutCredits => 'Sources and credits';

  @override
  String get aboutCreditsDetail => 'Where the Quran text, translations, adhkar and data come from';

  @override
  String get developerShown => 'Developer settings shown';

  @override
  String get developerHide => 'Hide developer settings';

  @override
  String get privacyContact => 'If you write to this address, your message is used only to answer you.';

  @override
  String get progressTitle => 'Your progress';

  @override
  String get chartConsistency => 'Consistency';

  @override
  String get chartReading => 'Reading';

  @override
  String get chartPrayers => 'Prayers';

  @override
  String get chartConsistencyCaption => 'Each day’s prayers, Quran and adhkar, counted as the heart counts them';

  @override
  String get chartPrayersCaption => 'The prayers you noted each day';

  @override
  String daysWithDeeds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days with something noted',
      one: '1 day with something noted',
      zero: 'nothing noted',
    );
    return '$_temp0';
  }

  @override
  String semConsistencyGrid(int weeks, String days) {
    return 'Consistency chart, the last $weeks weeks: $days.';
  }

  @override
  String semPrayersGrid(int weeks, String prayers) {
    return 'Prayers chart, the last $weeks weeks: $prayers.';
  }
}
