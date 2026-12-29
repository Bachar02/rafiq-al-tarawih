import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ar'), Locale('en'), Locale('fr')];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Rafiq'**
  String get appName;

  /// No description provided for @needsYourAction.
  ///
  /// In en, this message translates to:
  /// **'Needs your action'**
  String get needsYourAction;

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @statusReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to follow'**
  String get statusReady;

  /// No description provided for @statusStopped.
  ///
  /// In en, this message translates to:
  /// **'Not following'**
  String get statusStopped;

  /// No description provided for @statusConnecting.
  ///
  /// In en, this message translates to:
  /// **'Getting ready…'**
  String get statusConnecting;

  /// No description provided for @statusListening.
  ///
  /// In en, this message translates to:
  /// **'Listening for the imam'**
  String get statusListening;

  /// No description provided for @statusFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following the imam'**
  String get statusFollowing;

  /// No description provided for @statusFatiha.
  ///
  /// In en, this message translates to:
  /// **'Al-Fatiha'**
  String get statusFatiha;

  /// No description provided for @statusNoNewMatch.
  ///
  /// In en, this message translates to:
  /// **'No new match yet'**
  String get statusNoNewMatch;

  /// No description provided for @statusLittleSound.
  ///
  /// In en, this message translates to:
  /// **'Little sound'**
  String get statusLittleSound;

  /// No description provided for @statusNotSure.
  ///
  /// In en, this message translates to:
  /// **'Not sure'**
  String get statusNotSure;

  /// No description provided for @statusNotMatching.
  ///
  /// In en, this message translates to:
  /// **'Not matching the Quran'**
  String get statusNotMatching;

  /// No description provided for @statusReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get statusReconnecting;

  /// No description provided for @statusStopping.
  ///
  /// In en, this message translates to:
  /// **'Stopping…'**
  String get statusStopping;

  /// No description provided for @captionReady.
  ///
  /// In en, this message translates to:
  /// **'Start following when the imam begins. No setup needed.'**
  String get captionReady;

  /// No description provided for @captionStopped.
  ///
  /// In en, this message translates to:
  /// **'Showing the last position.'**
  String get captionStopped;

  /// No description provided for @captionConnecting.
  ///
  /// In en, this message translates to:
  /// **'Loading the speech model. The first time takes a little longer.'**
  String get captionConnecting;

  /// No description provided for @captionListening.
  ///
  /// In en, this message translates to:
  /// **'The ayah appears after a few words.'**
  String get captionListening;

  /// No description provided for @captionNoNewMatch.
  ///
  /// In en, this message translates to:
  /// **'Sound is coming in, but nothing new has matched the Quran for over 10 seconds.'**
  String get captionNoNewMatch;

  /// No description provided for @captionLittleSound.
  ///
  /// In en, this message translates to:
  /// **'The microphone has picked up very little for over 10 seconds.'**
  String get captionLittleSound;

  /// No description provided for @captionStillShowing.
  ///
  /// In en, this message translates to:
  /// **'Still showing ayah {ayah}.'**
  String captionStillShowing(int ayah);

  /// No description provided for @captionStillShowingConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Still showing ayah {ayah}, the last confirmed ayah.'**
  String captionStillShowingConfirmed(int ayah);

  /// No description provided for @captionNotSure.
  ///
  /// In en, this message translates to:
  /// **'Holding the last sure ayah.'**
  String get captionNotSure;

  /// No description provided for @captionNotMatching.
  ///
  /// In en, this message translates to:
  /// **'Holding the last sure ayah. This happens during duʿāʾ or when the words aren\'t clear.'**
  String get captionNotMatching;

  /// No description provided for @captionReconnecting.
  ///
  /// In en, this message translates to:
  /// **'The microphone keeps listening meanwhile.'**
  String get captionReconnecting;

  /// No description provided for @statusRepeated.
  ///
  /// In en, this message translates to:
  /// **'Repeated words'**
  String get statusRepeated;

  /// No description provided for @captionRepeatedInSurah.
  ///
  /// In en, this message translates to:
  /// **'These words repeat in {surah}. Waiting for more words to tell which ayah.'**
  String captionRepeatedInSurah(String surah);

  /// No description provided for @captionRepeatedAcross.
  ///
  /// In en, this message translates to:
  /// **'These words are in more than one surah. Waiting for more words, or choose below.'**
  String get captionRepeatedAcross;

  /// No description provided for @chooseAyahInText.
  ///
  /// In en, this message translates to:
  /// **'Choose the ayah in the text'**
  String get chooseAyahInText;

  /// No description provided for @semSurahAyahUnknown.
  ///
  /// In en, this message translates to:
  /// **'Surah {surah}, ayah not yet known'**
  String semSurahAyahUnknown(String surah);

  /// No description provided for @overlineAyah.
  ///
  /// In en, this message translates to:
  /// **'AYAH'**
  String get overlineAyah;

  /// No description provided for @overlineLastSure.
  ///
  /// In en, this message translates to:
  /// **'LAST SURE'**
  String get overlineLastSure;

  /// No description provided for @semNoPosition.
  ///
  /// In en, this message translates to:
  /// **'No position yet'**
  String get semNoPosition;

  /// No description provided for @semSurahAyah.
  ///
  /// In en, this message translates to:
  /// **'Surah {surah}, ayah {ayah}'**
  String semSurahAyah(String surah, int ayah);

  /// No description provided for @semSurahAyahNotSure.
  ///
  /// In en, this message translates to:
  /// **'Surah {surah}, ayah {ayah}, not sure'**
  String semSurahAyahNotSure(String surah, int ayah);

  /// No description provided for @hintOpenSurahList.
  ///
  /// In en, this message translates to:
  /// **'open the surah list'**
  String get hintOpenSurahList;

  /// No description provided for @tooltipSurahs.
  ///
  /// In en, this message translates to:
  /// **'Surahs'**
  String get tooltipSurahs;

  /// No description provided for @juzNumber.
  ///
  /// In en, this message translates to:
  /// **'Juz {juz}'**
  String juzNumber(int juz);

  /// No description provided for @pageNumber.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String pageNumber(int page);

  /// No description provided for @juzPage.
  ///
  /// In en, this message translates to:
  /// **'Juz {juz} · Page {page}'**
  String juzPage(int juz, int page);

  /// No description provided for @hizbStart.
  ///
  /// In en, this message translates to:
  /// **'Hizb {hizb}'**
  String hizbStart(int hizb);

  /// No description provided for @hizbQuarter.
  ///
  /// In en, this message translates to:
  /// **'¼ Hizb {hizb}'**
  String hizbQuarter(int hizb);

  /// No description provided for @hizbHalf.
  ///
  /// In en, this message translates to:
  /// **'½ Hizb {hizb}'**
  String hizbHalf(int hizb);

  /// No description provided for @hizbThreeQuarters.
  ///
  /// In en, this message translates to:
  /// **'¾ Hizb {hizb}'**
  String hizbThreeQuarters(int hizb);

  /// No description provided for @ayahCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 ayah} other{{count} ayahs}}'**
  String ayahCount(int count);

  /// No description provided for @surahHeaderMeta.
  ///
  /// In en, this message translates to:
  /// **'{name} · {number} · {ayahs}'**
  String surahHeaderMeta(String name, int number, String ayahs);

  /// No description provided for @semSurahHeader.
  ///
  /// In en, this message translates to:
  /// **'Surah {name}, {number}'**
  String semSurahHeader(String name, int number);

  /// No description provided for @tooltipStayOnSurah.
  ///
  /// In en, this message translates to:
  /// **'Stay on this surah'**
  String get tooltipStayOnSurah;

  /// No description provided for @tooltipLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked to {scope}. Tap to unlock.'**
  String tooltipLocked(String scope);

  /// No description provided for @tooltipTonight.
  ///
  /// In en, this message translates to:
  /// **'Tonight\'s starting point'**
  String get tooltipTonight;

  /// No description provided for @tooltipBackToReading.
  ///
  /// In en, this message translates to:
  /// **'Back to reading'**
  String get tooltipBackToReading;

  /// No description provided for @tooltipRemoveHint.
  ///
  /// In en, this message translates to:
  /// **'Remove hint'**
  String get tooltipRemoveHint;

  /// No description provided for @hintTonightSurah.
  ///
  /// In en, this message translates to:
  /// **'Tonight: {surah}'**
  String hintTonightSurah(String surah);

  /// No description provided for @hintTonightJuz.
  ///
  /// In en, this message translates to:
  /// **'Tonight: Juz {juz}'**
  String hintTonightJuz(int juz);

  /// No description provided for @lastNightEnded.
  ///
  /// In en, this message translates to:
  /// **'Last night ended at {place}.'**
  String lastNightEnded(String place);

  /// No description provided for @noticePausedTitle.
  ///
  /// In en, this message translates to:
  /// **'Following paused'**
  String get noticePausedTitle;

  /// No description provided for @noticePausedBody.
  ///
  /// In en, this message translates to:
  /// **'The app went to the background. The last position stays on screen.'**
  String get noticePausedBody;

  /// No description provided for @actionResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get actionResume;

  /// No description provided for @actionTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get actionTryAgain;

  /// No description provided for @noticeMicPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Rafiq needs the microphone'**
  String get noticeMicPermissionTitle;

  /// No description provided for @noticeMicPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'It listens to the imam\'s recitation to find the ayah. If you denied it before, allow it in your phone settings: Apps → Rafiq → Permissions → Microphone.'**
  String get noticeMicPermissionBody;

  /// No description provided for @noticeMicStoppedTitle.
  ///
  /// In en, this message translates to:
  /// **'The microphone stopped working'**
  String get noticeMicStoppedTitle;

  /// No description provided for @noticeMicStoppedBody.
  ///
  /// In en, this message translates to:
  /// **'Rafiq could not use the microphone. Check that no other app is recording, then try again.'**
  String get noticeMicStoppedBody;

  /// No description provided for @noticeUnreachableTitle.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the recognition server'**
  String get noticeUnreachableTitle;

  /// No description provided for @noticeUnreachableBody.
  ///
  /// In en, this message translates to:
  /// **'This build recognises on a computer on the same Wi-Fi. Check that it\'s running and that the address in Settings is right.'**
  String get noticeUnreachableBody;

  /// No description provided for @actionTestConnection.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get actionTestConnection;

  /// No description provided for @noticeServerStoppedTitle.
  ///
  /// In en, this message translates to:
  /// **'Recognition stopped'**
  String get noticeServerStoppedTitle;

  /// No description provided for @emptyListening.
  ///
  /// In en, this message translates to:
  /// **'Keep the phone where it can hear the imam.'**
  String get emptyListening;

  /// No description provided for @emptyIdle.
  ///
  /// In en, this message translates to:
  /// **'Rafiq listens to the imam and shows the surah and ayah, live.'**
  String get emptyIdle;

  /// No description provided for @browseSurahs.
  ///
  /// In en, this message translates to:
  /// **'Browse surahs'**
  String get browseSurahs;

  /// No description provided for @controlPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing…'**
  String get controlPreparing;

  /// No description provided for @controlFinishing.
  ///
  /// In en, this message translates to:
  /// **'Finishing the last words…'**
  String get controlFinishing;

  /// No description provided for @controlStop.
  ///
  /// In en, this message translates to:
  /// **'Stop following'**
  String get controlStop;

  /// No description provided for @controlStart.
  ///
  /// In en, this message translates to:
  /// **'Start following'**
  String get controlStart;

  /// No description provided for @semStartFollowing.
  ///
  /// In en, this message translates to:
  /// **'Start following the imam'**
  String get semStartFollowing;

  /// No description provided for @hearingSound.
  ///
  /// In en, this message translates to:
  /// **'Hearing sound'**
  String get hearingSound;

  /// No description provided for @veryLittleSound.
  ///
  /// In en, this message translates to:
  /// **'Very little sound'**
  String get veryLittleSound;

  /// No description provided for @backToImam.
  ///
  /// In en, this message translates to:
  /// **'Back to the imam'**
  String get backToImam;

  /// No description provided for @backToImamAt.
  ///
  /// In en, this message translates to:
  /// **'Back to the imam · {ref}'**
  String backToImamAt(String ref);

  /// No description provided for @ayahSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'{surah} · ayah {ayah}'**
  String ayahSheetTitle(String surah, int ayah);

  /// No description provided for @imamJumpExplanation.
  ///
  /// In en, this message translates to:
  /// **'Rafiq jumps to this ayah and keeps following from it.'**
  String get imamJumpExplanation;

  /// No description provided for @startFirstExplanation.
  ///
  /// In en, this message translates to:
  /// **'Start following first, then tap the ayah the imam is on.'**
  String get startFirstExplanation;

  /// No description provided for @imamIsHere.
  ///
  /// In en, this message translates to:
  /// **'The imam is here'**
  String get imamIsHere;

  /// No description provided for @unlockAll.
  ///
  /// In en, this message translates to:
  /// **'Unlock: search the whole Quran again'**
  String get unlockAll;

  /// No description provided for @stayOnSurah.
  ///
  /// In en, this message translates to:
  /// **'Stay on {surah}'**
  String stayOnSurah(String surah);

  /// No description provided for @stayOnThisSurah.
  ///
  /// In en, this message translates to:
  /// **'Stay on this surah'**
  String get stayOnThisSurah;

  /// No description provided for @lockExplanation.
  ///
  /// In en, this message translates to:
  /// **'Rafiq looks only in this surah and the one after it, and moves on with the imam. Al-Fatiha is still recognised at each rakʿah.'**
  String get lockExplanation;

  /// No description provided for @lockedSnack.
  ///
  /// In en, this message translates to:
  /// **'Staying on {surah}, then the next surah'**
  String lockedSnack(String surah);

  /// No description provided for @hintSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Tonight\'s starting point'**
  String get hintSheetTitle;

  /// No description provided for @hintSheetExplanation.
  ///
  /// In en, this message translates to:
  /// **'Optional. Rafiq finds the imam without it; a hint only makes the first ayah appear sooner.'**
  String get hintSheetExplanation;

  /// No description provided for @hintSheetRestarts.
  ///
  /// In en, this message translates to:
  /// **'Changing it restarts listening.'**
  String get hintSheetRestarts;

  /// No description provided for @hintNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get hintNone;

  /// No description provided for @hintSurah.
  ///
  /// In en, this message translates to:
  /// **'Surah'**
  String get hintSurah;

  /// No description provided for @hintJuz.
  ///
  /// In en, this message translates to:
  /// **'Juz'**
  String get hintJuz;

  /// No description provided for @hintNoneExplanation.
  ///
  /// In en, this message translates to:
  /// **'No hint: Rafiq searches the whole Quran.'**
  String get hintNoneExplanation;

  /// No description provided for @searchByNameOrNumber.
  ///
  /// In en, this message translates to:
  /// **'Search by name or number'**
  String get searchByNameOrNumber;

  /// No description provided for @introTitle.
  ///
  /// In en, this message translates to:
  /// **'Taraweeh mode'**
  String get introTitle;

  /// No description provided for @introLead.
  ///
  /// In en, this message translates to:
  /// **'Rafiq listens to the imam and shows the ayah being recited, live.'**
  String get introLead;

  /// No description provided for @introMic.
  ///
  /// In en, this message translates to:
  /// **'It uses the microphone only while following. The screen stays on.'**
  String get introMic;

  /// No description provided for @introHafs.
  ///
  /// In en, this message translates to:
  /// **'It follows recitation in Ḥafṣ ʿan ʿĀṣim only.'**
  String get introHafs;

  /// No description provided for @introCorrect.
  ///
  /// In en, this message translates to:
  /// **'If it is ever wrong, tap the ayah the imam is on. When unsure, it says so rather than guess.'**
  String get introCorrect;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @semAyah.
  ///
  /// In en, this message translates to:
  /// **'Ayah {ayah}'**
  String semAyah(int ayah);

  /// No description provided for @semAyahImamHere.
  ///
  /// In en, this message translates to:
  /// **'Ayah {ayah}, the imam is here'**
  String semAyahImamHere(int ayah);

  /// No description provided for @hintMarkImam.
  ///
  /// In en, this message translates to:
  /// **'mark where the imam is'**
  String get hintMarkImam;

  /// No description provided for @hintAyahActions.
  ///
  /// In en, this message translates to:
  /// **'ayah actions'**
  String get hintAyahActions;

  /// No description provided for @tooltipNavigate.
  ///
  /// In en, this message translates to:
  /// **'Surahs, juz and bookmarks'**
  String get tooltipNavigate;

  /// No description provided for @tooltipSearch.
  ///
  /// In en, this message translates to:
  /// **'Search the Quran'**
  String get tooltipSearch;

  /// No description provided for @semReaderBar.
  ///
  /// In en, this message translates to:
  /// **'{surah}, ayah {ayah}. Juz {juz}, page {page}. Open the index'**
  String semReaderBar(String surah, int ayah, int juz, int page);

  /// No description provided for @taraweeh.
  ///
  /// In en, this message translates to:
  /// **'Taraweeh'**
  String get taraweeh;

  /// No description provided for @semTaraweehEntry.
  ///
  /// In en, this message translates to:
  /// **'Taraweeh: follow the imam'**
  String get semTaraweehEntry;

  /// No description provided for @bookmark.
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get bookmark;

  /// No description provided for @removeBookmark.
  ///
  /// In en, this message translates to:
  /// **'Remove bookmark'**
  String get removeBookmark;

  /// No description provided for @copyAyah.
  ///
  /// In en, this message translates to:
  /// **'Copy the ayah'**
  String get copyAyah;

  /// No description provided for @bookmarked.
  ///
  /// In en, this message translates to:
  /// **'Bookmarked {ref}'**
  String bookmarked(String ref);

  /// No description provided for @bookmarkFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the bookmark. Try again.'**
  String get bookmarkFailed;

  /// No description provided for @bookmarkRemoved.
  ///
  /// In en, this message translates to:
  /// **'Bookmark removed'**
  String get bookmarkRemoved;

  /// No description provided for @bookmarkRemoveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not remove the bookmark. Try again.'**
  String get bookmarkRemoveFailed;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied {ref}'**
  String copied(String ref);

  /// No description provided for @goTo.
  ///
  /// In en, this message translates to:
  /// **'Go to'**
  String get goTo;

  /// No description provided for @tabSurahs.
  ///
  /// In en, this message translates to:
  /// **'Surahs'**
  String get tabSurahs;

  /// No description provided for @tabJuz.
  ///
  /// In en, this message translates to:
  /// **'Juz'**
  String get tabJuz;

  /// No description provided for @tabPages.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get tabPages;

  /// No description provided for @tabBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get tabBookmarks;

  /// No description provided for @fromPlacePage.
  ///
  /// In en, this message translates to:
  /// **'From {place} · Page {page}'**
  String fromPlacePage(String place, int page);

  /// No description provided for @fromPlaceJuz.
  ///
  /// In en, this message translates to:
  /// **'From {place} · Juz {juz}'**
  String fromPlaceJuz(String place, int juz);

  /// No description provided for @whereTaraweehEnded.
  ///
  /// In en, this message translates to:
  /// **'Where Taraweeh ended'**
  String get whereTaraweehEnded;

  /// No description provided for @taraweehEndedHere.
  ///
  /// In en, this message translates to:
  /// **'Taraweeh ended here'**
  String get taraweehEndedHere;

  /// No description provided for @taraweehEndUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not clear from what was heard. Tap an ayah to set it.'**
  String get taraweehEndUnknown;

  /// No description provided for @taraweehEndSet.
  ///
  /// In en, this message translates to:
  /// **'Taraweeh ended at {place}'**
  String taraweehEndSet(String place);

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'yesterday'**
  String get yesterday;

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day ago} other{{days} days ago}}'**
  String daysAgo(int days);

  /// No description provided for @noBookmarks.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks yet. Tap an ayah while reading to bookmark it.'**
  String get noBookmarks;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Surah, 2:255, page 50, or Arabic words'**
  String get searchHint;

  /// No description provided for @searchFirstOf.
  ///
  /// In en, this message translates to:
  /// **'First {shown} of {total} ayahs'**
  String searchFirstOf(int shown, int total);

  /// No description provided for @searchTooShort.
  ///
  /// In en, this message translates to:
  /// **'Type at least {count} letters to search the text.'**
  String searchTooShort(int count);

  /// No description provided for @searchNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing found for “{query}”.'**
  String searchNothing(String query);

  /// No description provided for @searchBy.
  ///
  /// In en, this message translates to:
  /// **'Search by'**
  String get searchBy;

  /// No description provided for @searchHelpSurah.
  ///
  /// In en, this message translates to:
  /// **'A surah: Al-Kahf, الكهف, or 18'**
  String get searchHelpSurah;

  /// No description provided for @searchHelpAyah.
  ///
  /// In en, this message translates to:
  /// **'An ayah: 2:255'**
  String get searchHelpAyah;

  /// No description provided for @searchHelpPlace.
  ///
  /// In en, this message translates to:
  /// **'A page or juz: page 50, juz 30'**
  String get searchHelpPlace;

  /// No description provided for @searchHelpWords.
  ///
  /// In en, this message translates to:
  /// **'Words of the Quran, in Arabic: ٱلْحَمْدُ لِلَّهِ (with or without tashkeel)'**
  String get searchHelpWords;

  /// No description provided for @surahNumberAyahs.
  ///
  /// In en, this message translates to:
  /// **'Surah {number} · {ayahs}'**
  String surahNumberAyahs(int number, String ayahs);

  /// No description provided for @groupReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get groupReading;

  /// No description provided for @quranTextSize.
  ///
  /// In en, this message translates to:
  /// **'Quran text size'**
  String get quranTextSize;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @appearanceExplanation.
  ///
  /// In en, this message translates to:
  /// **'The reader follows your phone. Taraweeh mode has its own setting below.'**
  String get appearanceExplanation;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageExplanation.
  ///
  /// In en, this message translates to:
  /// **'Quran text is always shown as revealed, in Arabic.'**
  String get languageExplanation;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// No description provided for @groupTaraweeh.
  ///
  /// In en, this message translates to:
  /// **'Taraweeh'**
  String get groupTaraweeh;

  /// No description provided for @darkDuringTaraweeh.
  ///
  /// In en, this message translates to:
  /// **'Dark during Taraweeh'**
  String get darkDuringTaraweeh;

  /// No description provided for @darkDuringTaraweehDetail.
  ///
  /// In en, this message translates to:
  /// **'Taraweeh mode stays dark, whatever the reader uses'**
  String get darkDuringTaraweehDetail;

  /// No description provided for @keepScreenOn.
  ///
  /// In en, this message translates to:
  /// **'Keep screen on while following'**
  String get keepScreenOn;

  /// No description provided for @keepScreenOnDetail.
  ///
  /// In en, this message translates to:
  /// **'Recommended during prayer'**
  String get keepScreenOnDetail;

  /// No description provided for @groupRecitation.
  ///
  /// In en, this message translates to:
  /// **'Recitation'**
  String get groupRecitation;

  /// No description provided for @riwaya.
  ///
  /// In en, this message translates to:
  /// **'Riwāya'**
  String get riwaya;

  /// No description provided for @hafs.
  ///
  /// In en, this message translates to:
  /// **'Ḥafṣ ʿan ʿĀṣim'**
  String get hafs;

  /// No description provided for @hafsOnly.
  ///
  /// In en, this message translates to:
  /// **'Rafiq recognises and numbers ayahs in the Ḥafṣ riwāya only. Qālūn and Warsh are not supported yet.'**
  String get hafsOnly;

  /// No description provided for @groupServer.
  ///
  /// In en, this message translates to:
  /// **'Recognition server'**
  String get groupServer;

  /// No description provided for @serverExplanation.
  ///
  /// In en, this message translates to:
  /// **'Taraweeh mode then recognises on this computer instead of the phone. For development only.'**
  String get serverExplanation;

  /// No description provided for @serverAddress.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get serverAddress;

  /// No description provided for @serverHelp.
  ///
  /// In en, this message translates to:
  /// **'Start the server on the computer with:  python -m rafiq_server --host 0.0.0.0\nthen enter its Wi-Fi address and port. On the Android emulator, use 10.0.2.2:8765.'**
  String get serverHelp;

  /// No description provided for @groupDeveloper.
  ///
  /// In en, this message translates to:
  /// **'Developer'**
  String get groupDeveloper;

  /// No description provided for @showDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Show diagnostics'**
  String get showDiagnostics;

  /// No description provided for @showDiagnosticsDetail.
  ///
  /// In en, this message translates to:
  /// **'What the speech model hears, for testing'**
  String get showDiagnosticsDetail;

  /// No description provided for @asrBench.
  ///
  /// In en, this message translates to:
  /// **'On-device speech benchmark'**
  String get asrBench;

  /// No description provided for @asrBenchDetail.
  ///
  /// In en, this message translates to:
  /// **'How fast this phone recognises recitation. For development: its test clips come from the server.'**
  String get asrBenchDetail;

  /// No description provided for @groupAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get groupAbout;

  /// No description provided for @aboutLead.
  ///
  /// In en, this message translates to:
  /// **'Rafiq is a companion for your days with the Quran: read it, follow the imam in Taraweeh, keep your daily habit and pray on time.'**
  String get aboutLead;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @privacyRowDetail.
  ///
  /// In en, this message translates to:
  /// **'What Rafiq keeps and what it never sends'**
  String get privacyRowDetail;

  /// No description provided for @privacyEffective.
  ///
  /// In en, this message translates to:
  /// **'Effective 7 December 2026. Published by BACHAR BOUGUERRA ZINA.'**
  String get privacyEffective;

  /// No description provided for @privacyShort.
  ///
  /// In en, this message translates to:
  /// **'Rafiq has no account, no ads, no analytics and no trackers. The developer does not collect, receive, sell or share your data. What the app needs, it processes and keeps on your phone.'**
  String get privacyShort;

  /// No description provided for @privacyMicTitle.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get privacyMicTitle;

  /// No description provided for @privacyMic.
  ///
  /// In en, this message translates to:
  /// **'In Taraweeh mode, Rafiq listens to the recitation to find the surah and ayah. The audio is processed on your phone while you listen. It is not saved and not sent anywhere. The microphone is used only if you allow it, and only for this.'**
  String get privacyMic;

  /// No description provided for @privacyLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get privacyLocationTitle;

  /// No description provided for @privacyLocation.
  ///
  /// In en, this message translates to:
  /// **'For prayer times, Rafiq can read your phone’s approximate location, only if you allow it. It is used on the phone to find your town and compute the times, and is kept on the phone. Rafiq does not ask for your precise location and does not follow your location in the background. You can choose your town by hand instead.'**
  String get privacyLocation;

  /// No description provided for @privacyStoredTitle.
  ///
  /// In en, this message translates to:
  /// **'What is kept on your phone'**
  String get privacyStoredTitle;

  /// No description provided for @privacyStored.
  ///
  /// In en, this message translates to:
  /// **'Your settings, reading progress, bookmarks, notes, remembrance and prayer records (including days you mark as excused), your chosen town and your reminders. Uninstalling the app, or clearing its data in Android’s settings, deletes them from the phone.'**
  String get privacyStored;

  /// No description provided for @privacyBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backups and sharing you start'**
  String get privacyBackupTitle;

  /// No description provided for @privacyBackup.
  ///
  /// In en, this message translates to:
  /// **'You can export a backup file, or share an ayah or an image, to a destination you choose; that service’s own policy applies there. If Android’s backup is on, Android may also include the app’s data in your Google account backup. You manage this in your phone’s settings, and the developer has no access to it.'**
  String get privacyBackup;

  /// No description provided for @privacyPermissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications and other permissions'**
  String get privacyPermissionsTitle;

  /// No description provided for @privacyPermissions.
  ///
  /// In en, this message translates to:
  /// **'Notifications, alarms, “appear on top” and start-at-boot are used only to deliver the reminders and the adhan you turn on. They collect nothing.'**
  String get privacyPermissions;

  /// No description provided for @privacyPlayTitle.
  ///
  /// In en, this message translates to:
  /// **'Google Play'**
  String get privacyPlayTitle;

  /// No description provided for @privacyPlay.
  ///
  /// In en, this message translates to:
  /// **'If you install Rafiq from Google Play, Google Play delivers the app and its speech model, under Google’s privacy policy.'**
  String get privacyPlay;

  /// No description provided for @privacyChildrenTitle.
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get privacyChildrenTitle;

  /// No description provided for @privacyChildren.
  ///
  /// In en, this message translates to:
  /// **'Rafiq is intended for people aged 13 and over. It collects no personal data from anyone.'**
  String get privacyChildren;

  /// No description provided for @privacyContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get privacyContactTitle;

  /// No description provided for @privacyOnline.
  ///
  /// In en, this message translates to:
  /// **'This policy online, where any change is published:'**
  String get privacyOnline;

  /// No description provided for @textSizeSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get textSizeSize;

  /// No description provided for @textSizeNote.
  ///
  /// In en, this message translates to:
  /// **'The ayah numbers and line spacing scale with the text.'**
  String get textSizeNote;

  /// No description provided for @healthFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get healthFailed;

  /// No description provided for @healthConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected · {ms} ms · speech model {device}'**
  String healthConnected(int ms, String device);

  /// No description provided for @healthReadyOnFirstUse.
  ///
  /// In en, this message translates to:
  /// **'ready on first use'**
  String get healthReadyOnFirstUse;

  /// No description provided for @healthNoAsr.
  ///
  /// In en, this message translates to:
  /// **'Connected · {ms} ms · speech recognition NOT installed'**
  String healthNoAsr(int ms);

  /// No description provided for @layout.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get layout;

  /// No description provided for @layoutExplanation.
  ///
  /// In en, this message translates to:
  /// **'Scroll reads the Quran as one continuous text. Pages turn the 604 pages of the Madinah mushaf.'**
  String get layoutExplanation;

  /// No description provided for @layoutScroll.
  ///
  /// In en, this message translates to:
  /// **'Scroll'**
  String get layoutScroll;

  /// No description provided for @layoutPages.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get layoutPages;

  /// No description provided for @tooltipPageView.
  ///
  /// In en, this message translates to:
  /// **'Read page by page'**
  String get tooltipPageView;

  /// No description provided for @tooltipScrollView.
  ///
  /// In en, this message translates to:
  /// **'Read as one scroll'**
  String get tooltipScrollView;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @shareAyah.
  ///
  /// In en, this message translates to:
  /// **'Share the ayah'**
  String get shareAyah;

  /// No description provided for @shareAsImage.
  ///
  /// In en, this message translates to:
  /// **'Share as an image'**
  String get shareAsImage;

  /// No description provided for @shareAsText.
  ///
  /// In en, this message translates to:
  /// **'Share as text'**
  String get shareAsText;

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not share. Try again.'**
  String get shareFailed;

  /// No description provided for @dailyGoal.
  ///
  /// In en, this message translates to:
  /// **'Daily reading goal'**
  String get dailyGoal;

  /// No description provided for @dailyGoalExplanation.
  ///
  /// In en, this message translates to:
  /// **'A page counts once it has stayed on screen long enough to read, and you confirm it after reading. 20 pages a day is a juz: the whole Quran in a month.'**
  String get dailyGoalExplanation;

  /// No description provided for @dailyGoalOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get dailyGoalOff;

  /// No description provided for @pagesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}}'**
  String pagesCount(int count);

  /// No description provided for @todayProgress.
  ///
  /// In en, this message translates to:
  /// **'Today {read}/{goal}'**
  String todayProgress(int read, int goal);

  /// No description provided for @semTodayProgress.
  ///
  /// In en, this message translates to:
  /// **'{read} of {goal} pages read today'**
  String semTodayProgress(int read, int goal);

  /// No description provided for @khatmProgress.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {total} · {percent}%'**
  String khatmProgress(int page, int total, int percent);

  /// No description provided for @navRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get navRead;

  /// No description provided for @navSurahs.
  ///
  /// In en, this message translates to:
  /// **'Surahs'**
  String get navSurahs;

  /// No description provided for @navBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get navBookmarks;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @continueReading.
  ///
  /// In en, this message translates to:
  /// **'Continue reading'**
  String get continueReading;

  /// No description provided for @bookmarksCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Bookmarks} =1{1 bookmark} other{{count} bookmarks}}'**
  String bookmarksCount(int count);

  /// No description provided for @sortBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Sort bookmarks'**
  String get sortBookmarks;

  /// No description provided for @sortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get sortNewest;

  /// No description provided for @sortQuranOrder.
  ///
  /// In en, this message translates to:
  /// **'In Quran order'**
  String get sortQuranOrder;

  /// No description provided for @noBookmarksHint.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks yet. While reading, press and hold an ayah to bookmark it.'**
  String get noBookmarksHint;

  /// No description provided for @scrubberLabel.
  ///
  /// In en, this message translates to:
  /// **'Go through the Quran'**
  String get scrubberLabel;

  /// No description provided for @tooltipOpenSurahs.
  ///
  /// In en, this message translates to:
  /// **'Surahs, juz and pages'**
  String get tooltipOpenSurahs;

  /// No description provided for @translation.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get translation;

  /// No description provided for @tafsir.
  ///
  /// In en, this message translates to:
  /// **'Tafsir'**
  String get tafsir;

  /// No description provided for @khatmPlanner.
  ///
  /// In en, this message translates to:
  /// **'Khatm planner'**
  String get khatmPlanner;

  /// No description provided for @khatmPlannerDetail.
  ///
  /// In en, this message translates to:
  /// **'Plan a complete reading and follow it day by day'**
  String get khatmPlannerDetail;

  /// No description provided for @khatmExplanation.
  ///
  /// In en, this message translates to:
  /// **'Read the whole Quran by a date you choose. Today’s target adapts as you go: read ahead and the days after ask less.'**
  String get khatmExplanation;

  /// No description provided for @khatmFinishIn.
  ///
  /// In en, this message translates to:
  /// **'Finish in'**
  String get khatmFinishIn;

  /// No description provided for @khatmDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day} other{{days} days}}'**
  String khatmDays(int days);

  /// No description provided for @khatmJuzADay.
  ///
  /// In en, this message translates to:
  /// **'A juz a day'**
  String get khatmJuzADay;

  /// No description provided for @khatmPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get khatmPickDate;

  /// No description provided for @khatmLastDay.
  ///
  /// In en, this message translates to:
  /// **'Last day of the khatm'**
  String get khatmLastDay;

  /// No description provided for @khatmStartAt.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get khatmStartAt;

  /// No description provided for @khatmFromHere.
  ///
  /// In en, this message translates to:
  /// **'Where I am reading'**
  String get khatmFromHere;

  /// No description provided for @khatmFromBeginning.
  ///
  /// In en, this message translates to:
  /// **'From the beginning'**
  String get khatmFromBeginning;

  /// No description provided for @khatmPreview.
  ///
  /// In en, this message translates to:
  /// **'{pages, plural, =1{About 1 page a day} other{About {pages} pages a day}} · ends {date}'**
  String khatmPreview(int pages, String date);

  /// No description provided for @khatmStart.
  ///
  /// In en, this message translates to:
  /// **'Start khatm'**
  String get khatmStart;

  /// No description provided for @khatmPagesRead.
  ///
  /// In en, this message translates to:
  /// **'{read} of 604 pages read'**
  String khatmPagesRead(int read);

  /// No description provided for @khatmToday.
  ///
  /// In en, this message translates to:
  /// **'Today: {read} of {target} pages'**
  String khatmToday(int read, int target);

  /// No description provided for @khatmDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Last day} other{{days} days left}}'**
  String khatmDaysLeft(int days);

  /// No description provided for @khatmEnds.
  ///
  /// In en, this message translates to:
  /// **'ends {date}'**
  String khatmEnds(String date);

  /// No description provided for @khatmPastEnd.
  ///
  /// In en, this message translates to:
  /// **'Past the planned end'**
  String get khatmPastEnd;

  /// No description provided for @khatmPagesLeft.
  ///
  /// In en, this message translates to:
  /// **'{pages, plural, =1{1 page left} other{{pages} pages left}}'**
  String khatmPagesLeft(int pages);

  /// No description provided for @khatmContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue khatm (page {page})'**
  String khatmContinue(int page);

  /// No description provided for @khatmChangeEnd.
  ///
  /// In en, this message translates to:
  /// **'Change end date'**
  String get khatmChangeEnd;

  /// No description provided for @khatmStop.
  ///
  /// In en, this message translates to:
  /// **'Stop this khatm'**
  String get khatmStop;

  /// No description provided for @khatmStopTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop this khatm?'**
  String get khatmStopTitle;

  /// No description provided for @khatmStopBody.
  ///
  /// In en, this message translates to:
  /// **'The pages read in this plan will be forgotten. Your reading log and finished khatms are kept.'**
  String get khatmStopBody;

  /// No description provided for @khatmStopConfirm.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get khatmStopConfirm;

  /// No description provided for @khatmSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the khatm plan. Try again.'**
  String get khatmSaveFailed;

  /// No description provided for @khatmFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished khatms'**
  String get khatmFinished;

  /// No description provided for @khatmCompletedOn.
  ///
  /// In en, this message translates to:
  /// **'Completed {date}'**
  String khatmCompletedOn(String date);

  /// No description provided for @khatmInDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{in 1 day} other{in {days} days}}'**
  String khatmInDays(int days);

  /// No description provided for @khatmComplete.
  ///
  /// In en, this message translates to:
  /// **'Khatm complete'**
  String get khatmComplete;

  /// No description provided for @khatmSection.
  ///
  /// In en, this message translates to:
  /// **'Khatm'**
  String get khatmSection;

  /// No description provided for @khatmCard.
  ///
  /// In en, this message translates to:
  /// **'{read} of 604 pages'**
  String khatmCard(int read);

  /// No description provided for @semKhatmToday.
  ///
  /// In en, this message translates to:
  /// **'Khatm: {read} of {target} pages read today'**
  String semKhatmToday(int read, int target);

  /// No description provided for @addNote.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get addNote;

  /// No description provided for @editNote.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get editNote;

  /// No description provided for @noteOn.
  ///
  /// In en, this message translates to:
  /// **'Note on {reference}'**
  String noteOn(String reference);

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'Write your note'**
  String get noteHint;

  /// No description provided for @saveNote.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveNote;

  /// No description provided for @deleteNote.
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get deleteNote;

  /// No description provided for @noteSaved.
  ///
  /// In en, this message translates to:
  /// **'Note saved'**
  String get noteSaved;

  /// No description provided for @noteDeleted.
  ///
  /// In en, this message translates to:
  /// **'Note deleted'**
  String get noteDeleted;

  /// No description provided for @noteSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the note. Your text is still here.'**
  String get noteSaveFailed;

  /// No description provided for @noteDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the note.'**
  String get noteDeleteFailed;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @semNote.
  ///
  /// In en, this message translates to:
  /// **'note'**
  String get semNote;

  /// No description provided for @notesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Notes} =1{1 note} other{{count} notes}}'**
  String notesCount(int count);

  /// No description provided for @noNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Tap an ayah, then Add a note. Your notes appear here.'**
  String get noNotesHint;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Count this reading?'**
  String get reviewTitle;

  /// No description provided for @reviewExplanation.
  ///
  /// In en, this message translates to:
  /// **'These pages stayed on screen long enough to read. Untick any you did not read.'**
  String get reviewExplanation;

  /// No description provided for @reviewCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Count nothing} =1{Count 1 page} other{Count {count} pages}}'**
  String reviewCount(int count);

  /// No description provided for @reviewNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get reviewNotNow;

  /// No description provided for @reviewDiscard.
  ///
  /// In en, this message translates to:
  /// **'Don’t count these'**
  String get reviewDiscard;

  /// No description provided for @reviewCounted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page counted} other{{count} pages counted}}'**
  String reviewCounted(int count);

  /// No description provided for @reviewFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save your reading. It is still waiting; try again.'**
  String get reviewFailed;

  /// No description provided for @reviewWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page waiting to be counted} other{{count} pages waiting to be counted}}'**
  String reviewWaiting(int count);

  /// No description provided for @reviewAction.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reviewAction;

  /// No description provided for @khatmMap.
  ///
  /// In en, this message translates to:
  /// **'Pages read'**
  String get khatmMap;

  /// No description provided for @khatmMapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a juz to mark its pages read or unread: to fix a mistake, or to add reading from a paper mushaf.'**
  String get khatmMapHint;

  /// No description provided for @semJuzTile.
  ///
  /// In en, this message translates to:
  /// **'Juz {juz}, {read} of {total} pages read'**
  String semJuzTile(int juz, int read, int total);

  /// No description provided for @khatmJuzPages.
  ///
  /// In en, this message translates to:
  /// **'Pages {first}–{last} · {read} of {total} read'**
  String khatmJuzPages(int first, int last, int read, int total);

  /// No description provided for @khatmMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get khatmMarkAllRead;

  /// No description provided for @khatmMarkAllUnread.
  ///
  /// In en, this message translates to:
  /// **'Mark all unread'**
  String get khatmMarkAllUnread;

  /// No description provided for @translationAndTafsir.
  ///
  /// In en, this message translates to:
  /// **'Translation and tafsir'**
  String get translationAndTafsir;

  /// No description provided for @translationAndTafsirDetail.
  ///
  /// In en, this message translates to:
  /// **'The meaning of each ayah, from trusted publishers'**
  String get translationAndTafsirDetail;

  /// No description provided for @chooseTranslation.
  ///
  /// In en, this message translates to:
  /// **'Choose a translation'**
  String get chooseTranslation;

  /// No description provided for @chooseTafsir.
  ///
  /// In en, this message translates to:
  /// **'Choose a tafsir'**
  String get chooseTafsir;

  /// No description provided for @chooseTextExplanation.
  ///
  /// In en, this message translates to:
  /// **'Each text is shown exactly as its publisher issued it.'**
  String get chooseTextExplanation;

  /// No description provided for @chooseText.
  ///
  /// In en, this message translates to:
  /// **'Choose the text'**
  String get chooseText;

  /// No description provided for @textLanguageEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get textLanguageEn;

  /// No description provided for @textLanguageFr.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get textLanguageFr;

  /// No description provided for @textLanguageAr.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get textLanguageAr;

  /// No description provided for @inLanguage.
  ///
  /// In en, this message translates to:
  /// **'In {language}'**
  String inLanguage(String language);

  /// No description provided for @textSourceLine.
  ///
  /// In en, this message translates to:
  /// **'{credit} · version {version} · QuranEnc.com'**
  String textSourceLine(String credit, String version);

  /// No description provided for @translationNote.
  ///
  /// In en, this message translates to:
  /// **'A translation conveys the meanings of the Quran; it is not the Quran itself.'**
  String get translationNote;

  /// No description provided for @footnotes.
  ///
  /// In en, this message translates to:
  /// **'Footnotes'**
  String get footnotes;

  /// No description provided for @previousAyah.
  ///
  /// In en, this message translates to:
  /// **'Previous ayah'**
  String get previousAyah;

  /// No description provided for @nextAyah.
  ///
  /// In en, this message translates to:
  /// **'Next ayah'**
  String get nextAyah;

  /// No description provided for @textLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'This text could not be opened. Reinstalling Rafiq should fix it.'**
  String get textLoadFailed;

  /// No description provided for @yourReading.
  ///
  /// In en, this message translates to:
  /// **'Your reading'**
  String get yourReading;

  /// No description provided for @readingRun.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day in a row} other{{count} days in a row}}'**
  String readingRun(int count);

  /// No description provided for @readingRunNone.
  ///
  /// In en, this message translates to:
  /// **'Read a page today to start.'**
  String get readingRunNone;

  /// No description provided for @readingBestRun.
  ///
  /// In en, this message translates to:
  /// **'Longest: {days} in a row'**
  String readingBestRun(String days);

  /// No description provided for @daysCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String daysCount(int count);

  /// No description provided for @daysReadThisYear.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No days read yet this year} =1{1 day read this year} other{{count} days read this year}}'**
  String daysReadThisYear(int count);

  /// No description provided for @pagesThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Pages this month'**
  String get pagesThisMonth;

  /// No description provided for @daysThisYear.
  ///
  /// In en, this message translates to:
  /// **'Days read this year'**
  String get daysThisYear;

  /// No description provided for @dayPages.
  ///
  /// In en, this message translates to:
  /// **'{day}: {pages}'**
  String dayPages(String day, String pages);

  /// No description provided for @lastSevenDays.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get lastSevenDays;

  /// No description provided for @chartLess.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get chartLess;

  /// No description provided for @chartMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get chartMore;

  /// No description provided for @semReadingGrid.
  ///
  /// In en, this message translates to:
  /// **'Reading chart, the last {weeks} weeks: {days}.'**
  String semReadingGrid(int weeks, String days);

  /// No description provided for @daysWithReading.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no day read} =1{1 day read} other{{count} days read}}'**
  String daysWithReading(int count);

  /// No description provided for @consistencyHadith.
  ///
  /// In en, this message translates to:
  /// **'“The most beloved deeds to Allah are the most consistent, even if they are small.”'**
  String get consistencyHadith;

  /// No description provided for @consistencyHadithSource.
  ///
  /// In en, this message translates to:
  /// **'Al-Bukhari and Muslim'**
  String get consistencyHadithSource;

  /// No description provided for @dailyReminder.
  ///
  /// In en, this message translates to:
  /// **'Daily reminder'**
  String get dailyReminder;

  /// No description provided for @dailyReminderDetail.
  ///
  /// In en, this message translates to:
  /// **'Around {time}, on days you haven’t read yet'**
  String dailyReminderDetail(String time);

  /// No description provided for @dailyReminderOff.
  ///
  /// In en, this message translates to:
  /// **'A notification on days you haven’t read yet'**
  String get dailyReminderOff;

  /// No description provided for @reminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get reminderTime;

  /// No description provided for @reminderOfferTitle.
  ///
  /// In en, this message translates to:
  /// **'A daily reminder?'**
  String get reminderOfferTitle;

  /// No description provided for @reminderOfferBody.
  ///
  /// In en, this message translates to:
  /// **'Rafiq can remind you each day at a time you choose. On days you have already read, it stays quiet.'**
  String get reminderOfferBody;

  /// No description provided for @reminderOfferAt.
  ///
  /// In en, this message translates to:
  /// **'Remind me at {time}'**
  String reminderOfferAt(String time);

  /// No description provided for @reminderOtherTime.
  ///
  /// In en, this message translates to:
  /// **'Another time'**
  String get reminderOtherTime;

  /// No description provided for @reminderSet.
  ///
  /// In en, this message translates to:
  /// **'Reminder set for {time}'**
  String reminderSet(String time);

  /// No description provided for @reminderBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for Rafiq. You can turn them on in the phone’s settings.'**
  String get reminderBlocked;

  /// No description provided for @reminderChannel.
  ///
  /// In en, this message translates to:
  /// **'Daily reading reminder'**
  String get reminderChannel;

  /// No description provided for @reminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Your daily reading'**
  String get reminderTitle;

  /// No description provided for @reminderBody.
  ///
  /// In en, this message translates to:
  /// **'Continue at {surah}, page {page}.'**
  String reminderBody(String surah, int page);

  /// No description provided for @reminderBodyTarget.
  ///
  /// In en, this message translates to:
  /// **'{pages} today. Continue at {surah}, page {page}.'**
  String reminderBodyTarget(String pages, String surah, int page);

  /// No description provided for @goalKhatmToday.
  ///
  /// In en, this message translates to:
  /// **'Khatm today: {pages}'**
  String goalKhatmToday(String pages);

  /// No description provided for @backToNotes.
  ///
  /// In en, this message translates to:
  /// **'Back to notes'**
  String get backToNotes;

  /// No description provided for @backToBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Back to bookmarks'**
  String get backToBookmarks;

  /// No description provided for @backToSurahs.
  ///
  /// In en, this message translates to:
  /// **'Back to surahs'**
  String get backToSurahs;

  /// No description provided for @backToKhatm.
  ///
  /// In en, this message translates to:
  /// **'Back to the khatm'**
  String get backToKhatm;

  /// No description provided for @backToSearch.
  ///
  /// In en, this message translates to:
  /// **'Back to search'**
  String get backToSearch;

  /// No description provided for @adhkar.
  ///
  /// In en, this message translates to:
  /// **'Adhkar'**
  String get adhkar;

  /// No description provided for @adhkarDetail.
  ///
  /// In en, this message translates to:
  /// **'Morning, evening, after prayer, before sleep'**
  String get adhkarDetail;

  /// No description provided for @adhkarNowDetail.
  ///
  /// In en, this message translates to:
  /// **'Now: {collection}'**
  String adhkarNowDetail(String collection);

  /// No description provided for @adhkarMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning adhkar'**
  String get adhkarMorning;

  /// No description provided for @adhkarEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening adhkar'**
  String get adhkarEvening;

  /// No description provided for @adhkarPrayer.
  ///
  /// In en, this message translates to:
  /// **'After prayer'**
  String get adhkarPrayer;

  /// No description provided for @adhkarSleep.
  ///
  /// In en, this message translates to:
  /// **'Before sleep'**
  String get adhkarSleep;

  /// No description provided for @adhkarAnytime.
  ///
  /// In en, this message translates to:
  /// **'Any time'**
  String get adhkarAnytime;

  /// No description provided for @adhkarMorningWhen.
  ///
  /// In en, this message translates to:
  /// **'After Fajr'**
  String get adhkarMorningWhen;

  /// No description provided for @adhkarEveningWhen.
  ///
  /// In en, this message translates to:
  /// **'After Asr'**
  String get adhkarEveningWhen;

  /// No description provided for @adhkarPrayerWhen.
  ///
  /// In en, this message translates to:
  /// **'After each obligatory prayer'**
  String get adhkarPrayerWhen;

  /// No description provided for @adhkarSleepWhen.
  ///
  /// In en, this message translates to:
  /// **'In bed, before sleeping'**
  String get adhkarSleepWhen;

  /// No description provided for @adhkarAnytimeWhen.
  ///
  /// In en, this message translates to:
  /// **'Short adhkar for the whole day'**
  String get adhkarAnytimeWhen;

  /// No description provided for @adhkarNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get adhkarNow;

  /// No description provided for @adhkarProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} today'**
  String adhkarProgress(int done, int total);

  /// No description provided for @adhkarDoneToday.
  ///
  /// In en, this message translates to:
  /// **'Done today'**
  String get adhkarDoneToday;

  /// No description provided for @adhkarTapToCount.
  ///
  /// In en, this message translates to:
  /// **'Tap a dhikr each time you say it.'**
  String get adhkarTapToCount;

  /// No description provided for @adhkarStartAgain.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get adhkarStartAgain;

  /// No description provided for @adhkarStartedAgain.
  ///
  /// In en, this message translates to:
  /// **'Started again'**
  String get adhkarStartedAgain;

  /// No description provided for @adhkarAllDone.
  ///
  /// In en, this message translates to:
  /// **'All done. May Allah accept it from you.'**
  String get adhkarAllDone;

  /// No description provided for @adhkarSources.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String adhkarSources(String first, String second);

  /// No description provided for @semDhikrCount.
  ///
  /// In en, this message translates to:
  /// **'{said} of {count}'**
  String semDhikrCount(int said, int count);

  /// No description provided for @semDhikrDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get semDhikrDone;

  /// No description provided for @hintDhikrCount.
  ///
  /// In en, this message translates to:
  /// **'count'**
  String get hintDhikrCount;

  /// No description provided for @dhikrReminders.
  ///
  /// In en, this message translates to:
  /// **'Dhikr reminders'**
  String get dhikrReminders;

  /// No description provided for @dhikrRemindersOff.
  ///
  /// In en, this message translates to:
  /// **'A short dhikr at the top of the screen now and then, even when Rafiq is closed'**
  String get dhikrRemindersOff;

  /// No description provided for @dhikrRemindersDetail.
  ///
  /// In en, this message translates to:
  /// **'{every}, from {from} to {to}'**
  String dhikrRemindersDetail(String every, String from, String to);

  /// No description provided for @dhikrEvery.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{Every hour} other{Every {hours} hours}}'**
  String dhikrEvery(int hours);

  /// No description provided for @dhikrHowOften.
  ///
  /// In en, this message translates to:
  /// **'How often'**
  String get dhikrHowOften;

  /// No description provided for @dhikrRemindersSet.
  ///
  /// In en, this message translates to:
  /// **'Dhikr reminders on'**
  String get dhikrRemindersSet;

  /// No description provided for @dhikrNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Remember Allah'**
  String get dhikrNotificationTitle;

  /// No description provided for @dhikrHowOftenExplanation.
  ///
  /// In en, this message translates to:
  /// **'A short dhikr between {from} and {to}, in a small card at the top right of the screen. It stays until you tap it. Android may move it a little to save battery.'**
  String dhikrHowOftenExplanation(String from, String to);

  /// No description provided for @dhikrOnScreen.
  ///
  /// In en, this message translates to:
  /// **'On the screen'**
  String get dhikrOnScreen;

  /// No description provided for @dhikrOnScreenOn.
  ///
  /// In en, this message translates to:
  /// **'A small card at the top right, until you tap it'**
  String get dhikrOnScreenOn;

  /// No description provided for @dhikrOnScreenOff.
  ///
  /// In en, this message translates to:
  /// **'Not allowed: each dhikr waits in the notifications'**
  String get dhikrOnScreenOff;

  /// No description provided for @dhikrOnScreenAsk.
  ///
  /// In en, this message translates to:
  /// **'Rafiq shows each dhikr in a small card at the top right of the screen, over other apps, until you tap it. On the next screen, find Rafiq in the list and allow it to appear on top.'**
  String get dhikrOnScreenAsk;

  /// No description provided for @dhikrUseNotifications.
  ///
  /// In en, this message translates to:
  /// **'Use notifications instead'**
  String get dhikrUseNotifications;

  /// No description provided for @dhikrShowNow.
  ///
  /// In en, this message translates to:
  /// **'Show one now'**
  String get dhikrShowNow;

  /// No description provided for @dhikrTapToClose.
  ///
  /// In en, this message translates to:
  /// **'Tap to close'**
  String get dhikrTapToClose;

  /// No description provided for @prayerTimes.
  ///
  /// In en, this message translates to:
  /// **'Prayer times'**
  String get prayerTimes;

  /// No description provided for @prayerTimesDetail.
  ///
  /// In en, this message translates to:
  /// **'For where you are, with the adhan'**
  String get prayerTimesDetail;

  /// No description provided for @prayerNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {prayer}, {time}'**
  String prayerNext(String prayer, String time);

  /// No description provided for @prayerFajr.
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get prayerFajr;

  /// No description provided for @prayerSunrise.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get prayerSunrise;

  /// No description provided for @prayerDhuhr.
  ///
  /// In en, this message translates to:
  /// **'Dhuhr'**
  String get prayerDhuhr;

  /// No description provided for @prayerAsr.
  ///
  /// In en, this message translates to:
  /// **'Asr'**
  String get prayerAsr;

  /// No description provided for @prayerMaghrib.
  ///
  /// In en, this message translates to:
  /// **'Maghrib'**
  String get prayerMaghrib;

  /// No description provided for @prayerIsha.
  ///
  /// In en, this message translates to:
  /// **'Isha'**
  String get prayerIsha;

  /// No description provided for @prayerIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer times where you are'**
  String get prayerIntroTitle;

  /// No description provided for @prayerIntroBody.
  ///
  /// In en, this message translates to:
  /// **'Rafiq computes them on your phone, from the position of the sun. Your place stays on your phone.'**
  String get prayerIntroBody;

  /// No description provided for @useMyLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get useMyLocation;

  /// No description provided for @useMyLocationDetail.
  ///
  /// In en, this message translates to:
  /// **'Approximate, read once, kept on your phone'**
  String get useMyLocationDetail;

  /// No description provided for @chooseCity.
  ///
  /// In en, this message translates to:
  /// **'Choose a city'**
  String get chooseCity;

  /// No description provided for @prayerNextLabel.
  ///
  /// In en, this message translates to:
  /// **'Next prayer'**
  String get prayerNextLabel;

  /// No description provided for @prayerIn.
  ///
  /// In en, this message translates to:
  /// **'in {duration}'**
  String prayerIn(String duration);

  /// No description provided for @prayerNow.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get prayerNow;

  /// No description provided for @durationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String durationHoursMinutes(int hours, int minutes);

  /// No description provided for @durationHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String durationHours(int hours);

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String durationMinutes(int minutes);

  /// No description provided for @prayerPlace.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get prayerPlace;

  /// No description provided for @prayerPlaceLocated.
  ///
  /// In en, this message translates to:
  /// **'From your location'**
  String get prayerPlaceLocated;

  /// No description provided for @placeAndCountry.
  ///
  /// In en, this message translates to:
  /// **'{city}, {country}'**
  String placeAndCountry(String city, String country);

  /// No description provided for @placeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your place'**
  String get placeTitle;

  /// No description provided for @searchCity.
  ///
  /// In en, this message translates to:
  /// **'Search for a city'**
  String get searchCity;

  /// No description provided for @placeHelp.
  ///
  /// In en, this message translates to:
  /// **'Prayer times depend on where you are. Use your location, or type the name of your city. Either way, it stays on your phone.'**
  String get placeHelp;

  /// No description provided for @noCityFound.
  ///
  /// In en, this message translates to:
  /// **'No city found for “{query}”. Try another spelling, or a larger town nearby.'**
  String noCityFound(String query);

  /// No description provided for @locating.
  ///
  /// In en, this message translates to:
  /// **'Finding your position…'**
  String get locating;

  /// No description provided for @locationDenied.
  ///
  /// In en, this message translates to:
  /// **'Location is not allowed for Rafiq. You can choose a city instead.'**
  String get locationDenied;

  /// No description provided for @locationDeniedForever.
  ///
  /// In en, this message translates to:
  /// **'Location is turned off for Rafiq. Allow it in the phone’s settings, or choose a city.'**
  String get locationDeniedForever;

  /// No description provided for @locationServiceOff.
  ///
  /// In en, this message translates to:
  /// **'Location is turned off on this phone. Turn it on, or choose a city.'**
  String get locationServiceOff;

  /// No description provided for @locationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Your position could not be found. Try again in a moment, or choose a city.'**
  String get locationUnavailable;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @prayerNotSaved.
  ///
  /// In en, this message translates to:
  /// **'This could not be saved. The phone’s storage may be full.'**
  String get prayerNotSaved;

  /// No description provided for @prayerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Prayer times cannot be computed for this place.'**
  String get prayerUnavailable;

  /// No description provided for @adhan.
  ///
  /// In en, this message translates to:
  /// **'Adhan'**
  String get adhan;

  /// No description provided for @adhanOffDetail.
  ///
  /// In en, this message translates to:
  /// **'The call to prayer at each prayer time, even when Rafiq is closed'**
  String get adhanOffDetail;

  /// No description provided for @adhanOnDetail.
  ///
  /// In en, this message translates to:
  /// **'Tap a prayer above to choose how it is called'**
  String get adhanOnDetail;

  /// No description provided for @adhanSet.
  ///
  /// In en, this message translates to:
  /// **'Adhan on'**
  String get adhanSet;

  /// Prayer times: the group of the prayer times in the notification bar.
  ///
  /// In en, this message translates to:
  /// **'Notification bar'**
  String get prayerBarGroup;

  /// Prayer times: the switch for a quiet notification that stays in the shade with the day's five prayers and a countdown to the next.
  ///
  /// In en, this message translates to:
  /// **'Prayer times in the notification bar'**
  String get prayerBar;

  /// Prayer times: under the notification bar switch.
  ///
  /// In en, this message translates to:
  /// **'Today’s prayers and the time left until the next, always at hand'**
  String get prayerBarDetail;

  /// The notification channel's name in Android's settings for the notification-bar prayer times.
  ///
  /// In en, this message translates to:
  /// **'Prayer times'**
  String get prayerBarChannel;

  /// Snackbar after the notification-bar prayer times are turned on.
  ///
  /// In en, this message translates to:
  /// **'Prayer times are in the notification bar'**
  String get prayerBarSet;

  /// No description provided for @adhanFor.
  ///
  /// In en, this message translates to:
  /// **'Adhan for {prayer}'**
  String adhanFor(String prayer);

  /// No description provided for @adhanAlertExplanation.
  ///
  /// In en, this message translates to:
  /// **'The sound follows the phone’s notification volume, and stays quiet when the phone is on silent.'**
  String get adhanAlertExplanation;

  /// No description provided for @alertSound.
  ///
  /// In en, this message translates to:
  /// **'Adhan'**
  String get alertSound;

  /// No description provided for @alertVibrate.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get alertVibrate;

  /// No description provided for @alertSilent.
  ///
  /// In en, this message translates to:
  /// **'Silent notification'**
  String get alertSilent;

  /// No description provided for @alertOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get alertOff;

  /// No description provided for @semAdhanAlert.
  ///
  /// In en, this message translates to:
  /// **'Adhan: {alert}'**
  String semAdhanAlert(String alert);

  /// No description provided for @hintAdhanAlert.
  ///
  /// In en, this message translates to:
  /// **'choose how it is called'**
  String get hintAdhanAlert;

  /// No description provided for @adhanSound.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get adhanSound;

  /// No description provided for @adhanSoundFull.
  ///
  /// In en, this message translates to:
  /// **'The whole adhan'**
  String get adhanSoundFull;

  /// No description provided for @adhanSoundTakbir.
  ///
  /// In en, this message translates to:
  /// **'The opening takbir only'**
  String get adhanSoundTakbir;

  /// No description provided for @adhanSoundExplanation.
  ///
  /// In en, this message translates to:
  /// **'The whole adhan lasts about two and a half minutes, its opening takbir half a minute. Swipe the notification away to stop it.'**
  String get adhanSoundExplanation;

  /// No description provided for @adhanTest.
  ///
  /// In en, this message translates to:
  /// **'Test the adhan'**
  String get adhanTest;

  /// No description provided for @adhanTestDetail.
  ///
  /// In en, this message translates to:
  /// **'Calls it now, as at prayer time'**
  String get adhanTestDetail;

  /// No description provided for @adhanTestTitle.
  ///
  /// In en, this message translates to:
  /// **'Adhan test'**
  String get adhanTestTitle;

  /// No description provided for @adhanTestBody.
  ///
  /// In en, this message translates to:
  /// **'This is how Rafiq will call the adhan. Swipe to stop.'**
  String get adhanTestBody;

  /// No description provided for @adhanLateTitle.
  ///
  /// In en, this message translates to:
  /// **'The adhan may come late'**
  String get adhanLateTitle;

  /// No description provided for @adhanLateBody.
  ///
  /// In en, this message translates to:
  /// **'Android lets Rafiq call the adhan on the minute only if Rafiq may set alarms. Until then, each prayer gets a silent notification that may come up to an hour late.'**
  String get adhanLateBody;

  /// No description provided for @adhanAllowAlarms.
  ///
  /// In en, this message translates to:
  /// **'Allow alarms'**
  String get adhanAllowAlarms;

  /// No description provided for @adhanExactAsk.
  ///
  /// In en, this message translates to:
  /// **'One more step: on the next screen, allow Rafiq to set alarms and reminders, so that the adhan comes on the minute.'**
  String get adhanExactAsk;

  /// No description provided for @continueAction.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueAction;

  /// No description provided for @adhanBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off'**
  String get adhanBlockedTitle;

  /// No description provided for @adhanChannelFull.
  ///
  /// In en, this message translates to:
  /// **'Adhan: the whole adhan'**
  String get adhanChannelFull;

  /// No description provided for @adhanChannelTakbir.
  ///
  /// In en, this message translates to:
  /// **'Adhan: the takbir only'**
  String get adhanChannelTakbir;

  /// No description provided for @adhanChannelVibrate.
  ///
  /// In en, this message translates to:
  /// **'Adhan: vibration'**
  String get adhanChannelVibrate;

  /// No description provided for @adhanChannelSilent.
  ///
  /// In en, this message translates to:
  /// **'Adhan: silent'**
  String get adhanChannelSilent;

  /// No description provided for @adhanNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'{prayer} · {time}'**
  String adhanNotificationTitle(String prayer, String time);

  /// No description provided for @adhanNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'It is time to pray · {place}'**
  String adhanNotificationBody(String place);

  /// No description provided for @adhanRenewTitle.
  ///
  /// In en, this message translates to:
  /// **'Open Rafiq to keep the adhan'**
  String get adhanRenewTitle;

  /// No description provided for @adhanRenewBody.
  ///
  /// In en, this message translates to:
  /// **'Rafiq prepares the adhan a month ahead. Open it once to prepare the next month.'**
  String get adhanRenewBody;

  /// No description provided for @groupCalculation.
  ///
  /// In en, this message translates to:
  /// **'Calculation'**
  String get groupCalculation;

  /// No description provided for @prayerMethod.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get prayerMethod;

  /// No description provided for @prayerMethodExplanation.
  ///
  /// In en, this message translates to:
  /// **'Mosques follow their country’s authority for Fajr and Isha. Rafiq picks it from your place. Change it if your mosque follows another.'**
  String get prayerMethodExplanation;

  /// No description provided for @methodAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic: {method}'**
  String methodAutomatic(String method);

  /// No description provided for @methodMuslimWorldLeague.
  ///
  /// In en, this message translates to:
  /// **'Muslim World League'**
  String get methodMuslimWorldLeague;

  /// No description provided for @methodTunisia.
  ///
  /// In en, this message translates to:
  /// **'Tunisia'**
  String get methodTunisia;

  /// No description provided for @methodAlgeria.
  ///
  /// In en, this message translates to:
  /// **'Algeria'**
  String get methodAlgeria;

  /// No description provided for @methodMorocco.
  ///
  /// In en, this message translates to:
  /// **'Morocco'**
  String get methodMorocco;

  /// No description provided for @methodEgypt.
  ///
  /// In en, this message translates to:
  /// **'Egypt'**
  String get methodEgypt;

  /// No description provided for @methodUmmAlQura.
  ///
  /// In en, this message translates to:
  /// **'Umm al-Qura, Makkah'**
  String get methodUmmAlQura;

  /// No description provided for @methodGulf.
  ///
  /// In en, this message translates to:
  /// **'Gulf region'**
  String get methodGulf;

  /// No description provided for @methodDubai.
  ///
  /// In en, this message translates to:
  /// **'Dubai'**
  String get methodDubai;

  /// No description provided for @methodKuwait.
  ///
  /// In en, this message translates to:
  /// **'Kuwait'**
  String get methodKuwait;

  /// No description provided for @methodQatar.
  ///
  /// In en, this message translates to:
  /// **'Qatar'**
  String get methodQatar;

  /// No description provided for @methodJordan.
  ///
  /// In en, this message translates to:
  /// **'Jordan'**
  String get methodJordan;

  /// No description provided for @methodTurkiye.
  ///
  /// In en, this message translates to:
  /// **'Türkiye (Diyanet)'**
  String get methodTurkiye;

  /// No description provided for @methodFrance.
  ///
  /// In en, this message translates to:
  /// **'France (UOIF, 12°)'**
  String get methodFrance;

  /// No description provided for @methodKarachi.
  ///
  /// In en, this message translates to:
  /// **'Karachi (Pakistan, India, Bangladesh)'**
  String get methodKarachi;

  /// No description provided for @methodNorthAmerica.
  ///
  /// In en, this message translates to:
  /// **'North America (ISNA)'**
  String get methodNorthAmerica;

  /// No description provided for @methodMoonsighting.
  ///
  /// In en, this message translates to:
  /// **'Moonsighting Committee'**
  String get methodMoonsighting;

  /// No description provided for @methodSingapore.
  ///
  /// In en, this message translates to:
  /// **'Singapore, Malaysia'**
  String get methodSingapore;

  /// No description provided for @methodIndonesia.
  ///
  /// In en, this message translates to:
  /// **'Indonesia'**
  String get methodIndonesia;

  /// No description provided for @methodRussia.
  ///
  /// In en, this message translates to:
  /// **'Russia'**
  String get methodRussia;

  /// No description provided for @methodPortugal.
  ///
  /// In en, this message translates to:
  /// **'Portugal'**
  String get methodPortugal;

  /// No description provided for @methodTehran.
  ///
  /// In en, this message translates to:
  /// **'Tehran'**
  String get methodTehran;

  /// No description provided for @methodJafari.
  ///
  /// In en, this message translates to:
  /// **'Jafari'**
  String get methodJafari;

  /// No description provided for @asrTime.
  ///
  /// In en, this message translates to:
  /// **'Asr'**
  String get asrTime;

  /// No description provided for @asrExplanation.
  ///
  /// In en, this message translates to:
  /// **'Asr begins when a shadow is as long as what casts it, or twice as long in the Hanafi school.'**
  String get asrExplanation;

  /// No description provided for @asrStandard.
  ///
  /// In en, this message translates to:
  /// **'Maliki, Shafi’i, Hanbali'**
  String get asrStandard;

  /// No description provided for @asrHanafi.
  ///
  /// In en, this message translates to:
  /// **'Hanafi (later)'**
  String get asrHanafi;

  /// No description provided for @adjustTimes.
  ///
  /// In en, this message translates to:
  /// **'Adjust the times'**
  String get adjustTimes;

  /// No description provided for @adjustTimesNone.
  ///
  /// In en, this message translates to:
  /// **'As computed'**
  String get adjustTimesNone;

  /// No description provided for @adjustTimesSome.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 time adjusted} other{{count} times adjusted}}'**
  String adjustTimesSome(int count);

  /// No description provided for @adjustExplanation.
  ///
  /// In en, this message translates to:
  /// **'Add or take away minutes so that a time matches your mosque’s.'**
  String get adjustExplanation;

  /// No description provided for @offsetMinutes.
  ///
  /// In en, this message translates to:
  /// **'{signed} min'**
  String offsetMinutes(String signed);

  /// No description provided for @semEarlier.
  ///
  /// In en, this message translates to:
  /// **'{prayer}: one minute earlier'**
  String semEarlier(String prayer);

  /// No description provided for @semLater.
  ///
  /// In en, this message translates to:
  /// **'{prayer}: one minute later'**
  String semLater(String prayer);

  /// No description provided for @prayerNote.
  ///
  /// In en, this message translates to:
  /// **'Computed on your phone. A mosque’s timetable may differ by a minute or two.'**
  String get prayerNote;

  /// No description provided for @noticeModelTitle.
  ///
  /// In en, this message translates to:
  /// **'The speech model could not start'**
  String get noticeModelTitle;

  /// No description provided for @noticeModelBody.
  ///
  /// In en, this message translates to:
  /// **'Rafiq recognises the recitation on this phone, and its speech model did not load. Close other apps and try again. If it keeps happening, restart the phone.'**
  String get noticeModelBody;

  /// No description provided for @noticeModelMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'This build has no speech model'**
  String get noticeModelMissingTitle;

  /// No description provided for @noticeModelMissingBody.
  ///
  /// In en, this message translates to:
  /// **'It was built without one. Install a complete build, or recognise on a computer (Settings → Developer).'**
  String get noticeModelMissingBody;

  /// No description provided for @noticeModelDownloadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloading the speech model'**
  String get noticeModelDownloadingTitle;

  /// No description provided for @noticeModelDownloadingBody.
  ///
  /// In en, this message translates to:
  /// **'Google Play is bringing it to this phone. Taraweeh mode can start once it is here; the rest of the app works meanwhile.'**
  String get noticeModelDownloadingBody;

  /// No description provided for @noticeModelProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} MB'**
  String noticeModelProgress(String done, String total);

  /// No description provided for @noticeModelWifiTitle.
  ///
  /// In en, this message translates to:
  /// **'The speech model is waiting for Wi-Fi'**
  String get noticeModelWifiTitle;

  /// No description provided for @noticeModelWifiBody.
  ///
  /// In en, this message translates to:
  /// **'Google Play will download it on Wi-Fi. It can also use mobile data now.'**
  String get noticeModelWifiBody;

  /// No description provided for @actionUseMobileData.
  ///
  /// In en, this message translates to:
  /// **'Use mobile data'**
  String get actionUseMobileData;

  /// No description provided for @noticeModelReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'The speech model is ready'**
  String get noticeModelReadyTitle;

  /// No description provided for @actionStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get actionStart;

  /// No description provided for @noticeModelFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The speech model could not be downloaded'**
  String get noticeModelFailedTitle;

  /// No description provided for @noticeModelFailedNetwork.
  ///
  /// In en, this message translates to:
  /// **'Check the internet connection, then try again.'**
  String get noticeModelFailedNetwork;

  /// No description provided for @noticeModelFailedStorage.
  ///
  /// In en, this message translates to:
  /// **'The phone needs about 55 MB free. Free some space, then try again.'**
  String get noticeModelFailedStorage;

  /// No description provided for @noticeModelFailedNotFromPlay.
  ///
  /// In en, this message translates to:
  /// **'This copy of Rafiq was not installed from Google Play. Install it from Google Play to get the speech model.'**
  String get noticeModelFailedNotFromPlay;

  /// No description provided for @noticeModelFailedOther.
  ///
  /// In en, this message translates to:
  /// **'Google Play could not deliver it. Try again in a moment.'**
  String get noticeModelFailedOther;

  /// No description provided for @warningFellBehind.
  ///
  /// In en, this message translates to:
  /// **'The phone fell behind and skipped {seconds} s to catch up with the imam.'**
  String warningFellBehind(String seconds);

  /// No description provided for @introOffline.
  ///
  /// In en, this message translates to:
  /// **'Everything happens on this phone, without internet. The recitation is never recorded or sent.'**
  String get introOffline;

  /// No description provided for @useServer.
  ///
  /// In en, this message translates to:
  /// **'Recognise on a computer'**
  String get useServer;

  /// No description provided for @useServerDetail.
  ///
  /// In en, this message translates to:
  /// **'For development: the recognition server on the same Wi-Fi, instead of this phone'**
  String get useServerDetail;

  /// No description provided for @wordHighlight.
  ///
  /// In en, this message translates to:
  /// **'Highlight the word (experimental)'**
  String get wordHighlight;

  /// No description provided for @wordHighlightDetail.
  ///
  /// In en, this message translates to:
  /// **'In Taraweeh mode, the word being recited is marked while the phone is sure of it'**
  String get wordHighlightDetail;

  /// No description provided for @wordStale.
  ///
  /// In en, this message translates to:
  /// **'Hide the word after'**
  String get wordStale;

  /// No description provided for @wordStaleSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s without new recognition'**
  String wordStaleSeconds(String seconds);

  /// No description provided for @duas.
  ///
  /// In en, this message translates to:
  /// **'Duas'**
  String get duas;

  /// No description provided for @duasDetail.
  ///
  /// In en, this message translates to:
  /// **'For forgiveness, worry, travel, illness and more'**
  String get duasDetail;

  /// No description provided for @duasCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 dua} other{{count} duas}}'**
  String duasCount(int count);

  /// No description provided for @duasNone.
  ///
  /// In en, this message translates to:
  /// **'No duas in this version of Rafiq.'**
  String get duasNone;

  /// Duas screen: the group of the user's own duas, written by them.
  ///
  /// In en, this message translates to:
  /// **'My duas'**
  String get myDuas;

  /// Duas screen: the group of the bundled duas, by purpose.
  ///
  /// In en, this message translates to:
  /// **'By purpose'**
  String get duasByPurpose;

  /// Duas screen: the row that opens a new dua of the user's own.
  ///
  /// In en, this message translates to:
  /// **'Write a dua'**
  String get myDuaAdd;

  /// Under 'Write a dua'.
  ///
  /// In en, this message translates to:
  /// **'In your own words, kept on this phone'**
  String get myDuaAddDetail;

  /// Title of the screen where the user writes a new dua.
  ///
  /// In en, this message translates to:
  /// **'New dua'**
  String get myDuaNew;

  /// Title of the screen where the user edits one of their duas.
  ///
  /// In en, this message translates to:
  /// **'Edit dua'**
  String get myDuaEdit;

  /// Hint of the optional title field of the user's dua.
  ///
  /// In en, this message translates to:
  /// **'Title (optional)'**
  String get myDuaTitleHint;

  /// Hint of the text field of the user's dua.
  ///
  /// In en, this message translates to:
  /// **'Write your dua'**
  String get myDuaTextHint;

  /// Saves the user's dua.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get myDuaSave;

  /// Tooltip: edit the user's dua.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get myDuaEditAction;

  /// Tooltip: delete the user's dua.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get myDuaDelete;

  /// Snackbar after the user deletes one of their duas (with Undo).
  ///
  /// In en, this message translates to:
  /// **'Dua deleted'**
  String get myDuaDeleted;

  /// Asked when leaving the dua editor with unsaved changes.
  ///
  /// In en, this message translates to:
  /// **'Discard your changes?'**
  String get myDuaDiscardTitle;

  /// Leaves the dua editor without saving.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get myDuaDiscard;

  /// Stays in the dua editor.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get myDuaKeepEditing;

  /// The phone refused to save the user's dua.
  ///
  /// In en, this message translates to:
  /// **'Could not save on this phone. Try again.'**
  String get myDuaNotSaved;

  /// No description provided for @duaTimes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 time} other{{count} times}}'**
  String duaTimes(int count);

  /// No description provided for @groupData.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get groupData;

  /// No description provided for @backupSave.
  ///
  /// In en, this message translates to:
  /// **'Save a backup'**
  String get backupSave;

  /// No description provided for @backupSaveDetail.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks, notes, khatm, reading history and settings, in one file you keep: before deleting Rafiq, or for a new phone'**
  String get backupSaveDetail;

  /// No description provided for @backupRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore a backup'**
  String get backupRestore;

  /// No description provided for @backupRestoreDetail.
  ///
  /// In en, this message translates to:
  /// **'From a file Rafiq saved'**
  String get backupRestoreDetail;

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get backupSaved;

  /// No description provided for @backupSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The backup could not be saved. Try another place.'**
  String get backupSaveFailed;

  /// No description provided for @backupOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'That file could not be read.'**
  String get backupOpenFailed;

  /// No description provided for @backupNotABackup.
  ///
  /// In en, this message translates to:
  /// **'This file is not a Rafiq backup.'**
  String get backupNotABackup;

  /// No description provided for @backupTooNew.
  ///
  /// In en, this message translates to:
  /// **'This backup comes from a newer Rafiq. Update Rafiq, then try again.'**
  String get backupTooNew;

  /// No description provided for @backupRestoreAsk.
  ///
  /// In en, this message translates to:
  /// **'Restore the backup of {date}?'**
  String backupRestoreAsk(String date);

  /// No description provided for @backupRestoreWarning.
  ///
  /// In en, this message translates to:
  /// **'Everything Rafiq holds on this phone is replaced by the backup: bookmarks, notes, khatm, reading history and settings.'**
  String get backupRestoreWarning;

  /// No description provided for @backupRestoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get backupRestoreConfirm;

  /// No description provided for @backupRestored.
  ///
  /// In en, this message translates to:
  /// **'Backup restored'**
  String get backupRestored;

  /// Said once when a run of days with counted reading reaches 3, 7, 14, 30, 60, 100 or 365 days, after the pages counted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day in a row. Keep going!} other{{count} days in a row. Keep going!}}'**
  String runCelebration(int count);

  /// In the khatm celebration: how many khatms the planner has kept, this one included.
  ///
  /// In en, this message translates to:
  /// **'Your khatm number {number}'**
  String khatmNumber(int number);

  /// No description provided for @khatmStartAnother.
  ///
  /// In en, this message translates to:
  /// **'Start another khatm'**
  String get khatmStartAnother;

  /// No description provided for @khatmFinishedCount.
  ///
  /// In en, this message translates to:
  /// **'Finished khatms · {count}'**
  String khatmFinishedCount(int count);

  /// No description provided for @khatmsCompleted.
  ///
  /// In en, this message translates to:
  /// **'Khatms completed'**
  String get khatmsCompleted;

  /// No description provided for @khatmsCompletedDetail.
  ///
  /// In en, this message translates to:
  /// **'Your own reading, with the khatm planner'**
  String get khatmsCompletedDetail;

  /// Asked once after a Taraweeh night that ended in the last juz. Recognition never counts a khatm: only a yes does.
  ///
  /// In en, this message translates to:
  /// **'Did the imam complete the Quran?'**
  String get taraweehKhatmAsk;

  /// No description provided for @taraweehKhatmAskBody.
  ///
  /// In en, this message translates to:
  /// **'{night}, Taraweeh reached {place}. A Taraweeh khatm is counted only if you confirm it.'**
  String taraweehKhatmAskBody(String night, String place);

  /// No description provided for @taraweehKhatmYes.
  ///
  /// In en, this message translates to:
  /// **'Yes, the khatm was completed'**
  String get taraweehKhatmYes;

  /// No description provided for @taraweehKhatmNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get taraweehKhatmNotYet;

  /// No description provided for @taraweehKhatmSaved.
  ///
  /// In en, this message translates to:
  /// **'Taraweeh khatm saved'**
  String get taraweehKhatmSaved;

  /// No description provided for @taraweehNightTonight.
  ///
  /// In en, this message translates to:
  /// **'Tonight'**
  String get taraweehNightTonight;

  /// No description provided for @taraweehNightLast.
  ///
  /// In en, this message translates to:
  /// **'Last night'**
  String get taraweehNightLast;

  /// No description provided for @taraweehNightOn.
  ///
  /// In en, this message translates to:
  /// **'On the night of {date}'**
  String taraweehNightOn(String date);

  /// No description provided for @taraweehKhatms.
  ///
  /// In en, this message translates to:
  /// **'Khatms in Taraweeh'**
  String get taraweehKhatms;

  /// No description provided for @taraweehKhatmsDetail.
  ///
  /// In en, this message translates to:
  /// **'With the imam, as you confirmed them'**
  String get taraweehKhatmsDetail;

  /// No description provided for @taraweehKhatmsCount.
  ///
  /// In en, this message translates to:
  /// **'Taraweeh khatms · {count}'**
  String taraweehKhatmsCount(int count);

  /// No description provided for @taraweehKhatmNight.
  ///
  /// In en, this message translates to:
  /// **'Night of {date}'**
  String taraweehKhatmNight(String date);

  /// No description provided for @taraweehKhatmSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save your answer. Try again.'**
  String get taraweehKhatmSaveFailed;

  /// No description provided for @notesChannel.
  ///
  /// In en, this message translates to:
  /// **'Al-Kahf, Ramadan and encouragement'**
  String get notesChannel;

  /// The Friday note. No hadith is quoted: the app writes no religious text (PLAN.md §42).
  ///
  /// In en, this message translates to:
  /// **'Friday: Surat Al-Kahf'**
  String get noteKahfTitle;

  /// No description provided for @noteKahfBody.
  ///
  /// In en, this message translates to:
  /// **'Tap to open Al-Kahf.'**
  String get noteKahfBody;

  /// No description provided for @noteRunTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day of reading} other{{count} days of reading}}'**
  String noteRunTitle(int count);

  /// No description provided for @noteRunBody.
  ///
  /// In en, this message translates to:
  /// **'If you have a moment tonight, one page is enough.'**
  String get noteRunBody;

  /// No description provided for @noteBackTitle.
  ///
  /// In en, this message translates to:
  /// **'Your reading is waiting'**
  String get noteBackTitle;

  /// No description provided for @noteBackBody.
  ///
  /// In en, this message translates to:
  /// **'One page is enough to come back: {surah}, page {page}.'**
  String noteBackBody(String surah, int page);

  /// No description provided for @moreReminders.
  ///
  /// In en, this message translates to:
  /// **'More reminders'**
  String get moreReminders;

  /// No description provided for @noteKahfSetting.
  ///
  /// In en, this message translates to:
  /// **'Al-Kahf on Fridays'**
  String get noteKahfSetting;

  /// No description provided for @noteKahfDetail.
  ///
  /// In en, this message translates to:
  /// **'Every Friday at 9:00, whatever else is sent'**
  String get noteKahfDetail;

  /// No description provided for @noteEncouragementSetting.
  ///
  /// In en, this message translates to:
  /// **'Encouragement'**
  String get noteEncouragementSetting;

  /// No description provided for @noteEncouragementDetail.
  ///
  /// In en, this message translates to:
  /// **'Now and then about your days of reading, and a word to come back after a few days'**
  String get noteEncouragementDetail;

  /// No description provided for @notesLimit.
  ///
  /// In en, this message translates to:
  /// **'Al-Kahf comes every Friday; the others within the amount chosen above, never at night or near a prayer.'**
  String get notesLimit;

  /// No description provided for @hijriDate.
  ///
  /// In en, this message translates to:
  /// **'Hijri date'**
  String get hijriDate;

  /// A Hijri date: day, month name, year.
  ///
  /// In en, this message translates to:
  /// **'{day} {month} {year} AH'**
  String hijriDateFormat(int day, String month, int year);

  /// No description provided for @hijriMuharram.
  ///
  /// In en, this message translates to:
  /// **'Muharram'**
  String get hijriMuharram;

  /// No description provided for @hijriSafar.
  ///
  /// In en, this message translates to:
  /// **'Safar'**
  String get hijriSafar;

  /// No description provided for @hijriRabiAwwal.
  ///
  /// In en, this message translates to:
  /// **'Rabi’ al-Awwal'**
  String get hijriRabiAwwal;

  /// No description provided for @hijriRabiThani.
  ///
  /// In en, this message translates to:
  /// **'Rabi’ al-Thani'**
  String get hijriRabiThani;

  /// No description provided for @hijriJumadaUla.
  ///
  /// In en, this message translates to:
  /// **'Jumada al-Ula'**
  String get hijriJumadaUla;

  /// No description provided for @hijriJumadaAkhirah.
  ///
  /// In en, this message translates to:
  /// **'Jumada al-Akhirah'**
  String get hijriJumadaAkhirah;

  /// No description provided for @hijriRajab.
  ///
  /// In en, this message translates to:
  /// **'Rajab'**
  String get hijriRajab;

  /// No description provided for @hijriShaban.
  ///
  /// In en, this message translates to:
  /// **'Sha’ban'**
  String get hijriShaban;

  /// No description provided for @hijriRamadan.
  ///
  /// In en, this message translates to:
  /// **'Ramadan'**
  String get hijriRamadan;

  /// No description provided for @hijriShawwal.
  ///
  /// In en, this message translates to:
  /// **'Shawwal'**
  String get hijriShawwal;

  /// No description provided for @hijriDhulQidah.
  ///
  /// In en, this message translates to:
  /// **'Dhu al-Qi’dah'**
  String get hijriDhulQidah;

  /// No description provided for @hijriDhulHijjah.
  ///
  /// In en, this message translates to:
  /// **'Dhu al-Hijjah'**
  String get hijriDhulHijjah;

  /// No description provided for @hijriDateExplanation.
  ///
  /// In en, this message translates to:
  /// **'Calculated on the phone, it can differ by a day or two from the date announced where you live. Choose today’s date as it is announced there.'**
  String get hijriDateExplanation;

  /// No description provided for @hijriCalculated.
  ///
  /// In en, this message translates to:
  /// **'{date} · as calculated'**
  String hijriCalculated(String date);

  /// Hijri notes (PLAN.md §42, Phase C part 2). No religious text is quoted.
  ///
  /// In en, this message translates to:
  /// **'Ramadan is near'**
  String get noteRamadanTitle;

  /// No description provided for @noteRamadanBody.
  ///
  /// In en, this message translates to:
  /// **'Expected in {days, plural, =1{1 day} other{{days} days}}, by the calculated Hijri date.'**
  String noteRamadanBody(int days);

  /// No description provided for @noteRamadanPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan a khatm for the month?'**
  String get noteRamadanPlan;

  /// No description provided for @noteLastTenTitle.
  ///
  /// In en, this message translates to:
  /// **'The last ten nights of Ramadan'**
  String get noteLastTenTitle;

  /// No description provided for @noteLastTenBody.
  ///
  /// In en, this message translates to:
  /// **'They begin tonight, by the Hijri date in Settings.'**
  String get noteLastTenBody;

  /// No description provided for @noteRamadanSetting.
  ///
  /// In en, this message translates to:
  /// **'Ramadan is near'**
  String get noteRamadanSetting;

  /// No description provided for @noteRamadanDetail.
  ///
  /// In en, this message translates to:
  /// **'Three days before Ramadan, by the Hijri date'**
  String get noteRamadanDetail;

  /// No description provided for @noteLastTenSetting.
  ///
  /// In en, this message translates to:
  /// **'The last ten nights'**
  String get noteLastTenSetting;

  /// No description provided for @noteLastTenDetail.
  ///
  /// In en, this message translates to:
  /// **'On the afternoon before the 21st night'**
  String get noteLastTenDetail;

  /// Titles of the random ayah reminder (PLAN.md §42, Phase D): neutral wording, never 'a sign' (the owner's rule).
  ///
  /// In en, this message translates to:
  /// **'An ayah for you today'**
  String get ayahForYouToday;

  /// No description provided for @momentForReflection.
  ///
  /// In en, this message translates to:
  /// **'A moment for reflection'**
  String get momentForReflection;

  /// No description provided for @ayahChannel.
  ///
  /// In en, this message translates to:
  /// **'An ayah for you today'**
  String get ayahChannel;

  /// No description provided for @ayahSetting.
  ///
  /// In en, this message translates to:
  /// **'An ayah for you today'**
  String get ayahSetting;

  /// No description provided for @ayahDetail.
  ///
  /// In en, this message translates to:
  /// **'Once a day at a random time, an ayah in Arabic; tap it for its meaning'**
  String get ayahDetail;

  /// My Day (PLAN.md §42, Phase E): the user's own tasks around the prayers. No religious text is written for it.
  ///
  /// In en, this message translates to:
  /// **'My Day'**
  String get myDay;

  /// No description provided for @myDayDetail.
  ///
  /// In en, this message translates to:
  /// **'Your tasks around the prayers'**
  String get myDayDetail;

  /// No description provided for @myDayProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done today'**
  String myDayProgress(int done, int total);

  /// No description provided for @myDayNothingToday.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned for today'**
  String get myDayNothingToday;

  /// No description provided for @myDayAllDone.
  ///
  /// In en, this message translates to:
  /// **'All done for today'**
  String get myDayAllDone;

  /// No description provided for @myDayNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {title}'**
  String myDayNext(String title);

  /// No description provided for @myDayIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan your day around the prayers'**
  String get myDayIntroTitle;

  /// No description provided for @myDayIntroBody.
  ///
  /// In en, this message translates to:
  /// **'Add what you want to do each day: a page after Fajr, the evening adhkar before Maghrib, or something at a set time. Tick each one off when it is done. Reminders are up to you, task by task.'**
  String get myDayIntroBody;

  /// No description provided for @myDayOtherDays.
  ///
  /// In en, this message translates to:
  /// **'Other days'**
  String get myDayOtherDays;

  /// No description provided for @taskAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a task'**
  String get taskAdd;

  /// No description provided for @taskNew.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get taskNew;

  /// No description provided for @taskEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get taskEdit;

  /// No description provided for @taskTitleHint.
  ///
  /// In en, this message translates to:
  /// **'What do you want to do?'**
  String get taskTitleHint;

  /// No description provided for @taskSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get taskSave;

  /// No description provided for @taskWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get taskWhen;

  /// No description provided for @taskAroundPrayer.
  ///
  /// In en, this message translates to:
  /// **'Around a prayer'**
  String get taskAroundPrayer;

  /// No description provided for @taskAtSetTime.
  ///
  /// In en, this message translates to:
  /// **'At a set time'**
  String get taskAtSetTime;

  /// No description provided for @taskPrayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get taskPrayer;

  /// No description provided for @taskOffset.
  ///
  /// In en, this message translates to:
  /// **'Before or after'**
  String get taskOffset;

  /// No description provided for @taskTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get taskTime;

  /// No description provided for @taskTodayAt.
  ///
  /// In en, this message translates to:
  /// **'Today at {time}'**
  String taskTodayAt(String time);

  /// No description provided for @taskPrayerNeedsPlace.
  ///
  /// In en, this message translates to:
  /// **'Tasks around a prayer need the prayer times: set your place first.'**
  String get taskPrayerNeedsPlace;

  /// No description provided for @taskSetPlace.
  ///
  /// In en, this message translates to:
  /// **'Set my place'**
  String get taskSetPlace;

  /// No description provided for @taskNeedsPlaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer times needed'**
  String get taskNeedsPlaceTitle;

  /// No description provided for @taskNeedsPlaceBody.
  ///
  /// In en, this message translates to:
  /// **'Tasks around a prayer wait until your place is set, with no reminder. Tasks at a set time keep working.'**
  String get taskNeedsPlaceBody;

  /// No description provided for @taskUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Needs the prayer times'**
  String get taskUnavailable;

  /// No description provided for @taskRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get taskRepeat;

  /// No description provided for @taskEveryDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get taskEveryDay;

  /// No description provided for @taskSomeDays.
  ///
  /// In en, this message translates to:
  /// **'On some days'**
  String get taskSomeDays;

  /// No description provided for @taskOneDay.
  ///
  /// In en, this message translates to:
  /// **'One day only'**
  String get taskOneDay;

  /// No description provided for @taskDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get taskDays;

  /// No description provided for @taskDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get taskDay;

  /// No description provided for @taskOnceOn.
  ///
  /// In en, this message translates to:
  /// **'Once, {date}'**
  String taskOnceOn(String date);

  /// No description provided for @taskRemind.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get taskRemind;

  /// No description provided for @taskRemindDetail.
  ///
  /// In en, this message translates to:
  /// **'A notification at its time'**
  String get taskRemindDetail;

  /// No description provided for @taskDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete task'**
  String get taskDelete;

  /// No description provided for @taskDeleted.
  ///
  /// In en, this message translates to:
  /// **'Task deleted'**
  String get taskDeleted;

  /// No description provided for @taskNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Try again.'**
  String get taskNotSaved;

  /// No description provided for @taskFull.
  ///
  /// In en, this message translates to:
  /// **'Up to {max} tasks'**
  String taskFull(int max);

  /// No description provided for @taskAtPrayer.
  ///
  /// In en, this message translates to:
  /// **'At {prayer}'**
  String taskAtPrayer(String prayer);

  /// No description provided for @taskAfterPrayer.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min after {prayer}'**
  String taskAfterPrayer(int minutes, String prayer);

  /// No description provided for @taskBeforePrayer.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min before {prayer}'**
  String taskBeforePrayer(int minutes, String prayer);

  /// No description provided for @taskAtPrayerTime.
  ///
  /// In en, this message translates to:
  /// **'At the prayer time'**
  String get taskAtPrayerTime;

  /// No description provided for @taskMinutesAfter.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min after'**
  String taskMinutesAfter(int minutes);

  /// No description provided for @taskMinutesBefore.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min before'**
  String taskMinutesBefore(int minutes);

  /// No description provided for @taskChannel.
  ///
  /// In en, this message translates to:
  /// **'My Day reminders'**
  String get taskChannel;

  /// No description provided for @taskRemindersLateTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders may come late'**
  String get taskRemindersLateTitle;

  /// No description provided for @taskRemindersLateBody.
  ///
  /// In en, this message translates to:
  /// **'Android lets Rafiq remind you on the minute only if Rafiq may set alarms. Until then, a reminder may come up to an hour late.'**
  String get taskRemindersLateBody;

  /// No description provided for @hintEditTask.
  ///
  /// In en, this message translates to:
  /// **'edit'**
  String get hintEditTask;

  /// My Day summary: a task not done whose time has passed (or has no time).
  ///
  /// In en, this message translates to:
  /// **'Still to do: {title}'**
  String myDayStillToDo(String title);

  /// No description provided for @notifyLog.
  ///
  /// In en, this message translates to:
  /// **'Notification log'**
  String get notifyLog;

  /// No description provided for @notifyLogRowDetail.
  ///
  /// In en, this message translates to:
  /// **'What became of each reminder, kept on this phone only'**
  String get notifyLogRowDetail;

  /// No description provided for @notifyLogDetail.
  ///
  /// In en, this message translates to:
  /// **'What became of each reminder in the last 30 days: what the reminders will learn from. Kept on this phone only.'**
  String get notifyLogDetail;

  /// No description provided for @notifyLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet.'**
  String get notifyLogEmpty;

  /// No description provided for @notifyLogLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest'**
  String get notifyLogLatest;

  /// Developer notification log: one kind's counts over 30 days.
  ///
  /// In en, this message translates to:
  /// **'{delivered} delivered · {opened} opened · {followed} followed by the act · {shown} left in the shade'**
  String notifyLogCounts(int delivered, int opened, int followed, int shown);

  /// Developer notification log: the dhikr's counts over 30 days.
  ///
  /// In en, this message translates to:
  /// **'{shown} shown · {closed} cards closed · {opened} opened'**
  String notifyLogDhikr(int shown, int closed, int opened);

  /// Developer notification log: reading sessions begun in 30 days.
  ///
  /// In en, this message translates to:
  /// **'Reading sessions: {count}'**
  String notifyLogSessions(int count);

  /// No description provided for @notifyKindReading.
  ///
  /// In en, this message translates to:
  /// **'Daily reading'**
  String get notifyKindReading;

  /// No description provided for @notifyKindNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notifyKindNotes;

  /// No description provided for @notifyKindTasks.
  ///
  /// In en, this message translates to:
  /// **'My Day'**
  String get notifyKindTasks;

  /// No description provided for @notifyKindAyah.
  ///
  /// In en, this message translates to:
  /// **'An ayah for you today'**
  String get notifyKindAyah;

  /// No description provided for @notifyKindDhikr.
  ///
  /// In en, this message translates to:
  /// **'Dhikr'**
  String get notifyKindDhikr;

  /// No description provided for @notifyOutcomeFollowed.
  ///
  /// In en, this message translates to:
  /// **'followed'**
  String get notifyOutcomeFollowed;

  /// No description provided for @notifyOutcomeOpened.
  ///
  /// In en, this message translates to:
  /// **'opened'**
  String get notifyOutcomeOpened;

  /// No description provided for @notifyOutcomeNone.
  ///
  /// In en, this message translates to:
  /// **'no response'**
  String get notifyOutcomeNone;

  /// No description provided for @notifyOutcomeWaiting.
  ///
  /// In en, this message translates to:
  /// **'waiting'**
  String get notifyOutcomeWaiting;

  /// No description provided for @notifyOutcomeDismissed.
  ///
  /// In en, this message translates to:
  /// **'swiped away'**
  String get notifyOutcomeDismissed;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @notifyPausedShort.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get notifyPausedShort;

  /// No description provided for @notifyLevelQuestion.
  ///
  /// In en, this message translates to:
  /// **'How much should Rafiq remind you?'**
  String get notifyLevelQuestion;

  /// No description provided for @notifyLevelMine.
  ///
  /// In en, this message translates to:
  /// **'Only what I set'**
  String get notifyLevelMine;

  /// No description provided for @notifyLevelMineDetail.
  ///
  /// In en, this message translates to:
  /// **'The adhan, your tasks, Al-Kahf on Fridays and the reminders you turned on. No other notes from Rafiq.'**
  String get notifyLevelMineDetail;

  /// No description provided for @notifyLevelBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get notifyLevelBalanced;

  /// No description provided for @notifyLevelBalancedDetail.
  ///
  /// In en, this message translates to:
  /// **'Also one note a day at most from Rafiq, never at night or near a prayer.'**
  String get notifyLevelBalancedDetail;

  /// No description provided for @notifyLevelMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get notifyLevelMore;

  /// No description provided for @notifyLevelMoreDetail.
  ///
  /// In en, this message translates to:
  /// **'Also up to two notes a day from Rafiq, two hours apart, never at night or near a prayer.'**
  String get notifyLevelMoreDetail;

  /// No description provided for @pauseAll.
  ///
  /// In en, this message translates to:
  /// **'Pause all reminders'**
  String get pauseAll;

  /// No description provided for @pauseAllDetail.
  ///
  /// In en, this message translates to:
  /// **'For a day, a few days, or until you turn them back on'**
  String get pauseAllDetail;

  /// No description provided for @pauseExplanation.
  ///
  /// In en, this message translates to:
  /// **'Nothing from Rafiq until then. No reason needed.'**
  String get pauseExplanation;

  /// No description provided for @pauseDay.
  ///
  /// In en, this message translates to:
  /// **'For a day'**
  String get pauseDay;

  /// No description provided for @pauseThreeDays.
  ///
  /// In en, this message translates to:
  /// **'For 3 days'**
  String get pauseThreeDays;

  /// No description provided for @pauseWeek.
  ///
  /// In en, this message translates to:
  /// **'For a week'**
  String get pauseWeek;

  /// No description provided for @pauseUntilOn.
  ///
  /// In en, this message translates to:
  /// **'Until I turn them back on'**
  String get pauseUntilOn;

  /// No description provided for @pauseKeepAdhan.
  ///
  /// In en, this message translates to:
  /// **'Keep the adhan'**
  String get pauseKeepAdhan;

  /// No description provided for @pauseKeepAdhanDetail.
  ///
  /// In en, this message translates to:
  /// **'At its times, as you set it'**
  String get pauseKeepAdhanDetail;

  /// Notifications screen: the pause's end, a date and a time.
  ///
  /// In en, this message translates to:
  /// **'Paused until {when}'**
  String pausedUntil(String when);

  /// No description provided for @pausedIndefinitely.
  ///
  /// In en, this message translates to:
  /// **'Paused until you turn them back on'**
  String get pausedIndefinitely;

  /// No description provided for @pauseAdhanKept.
  ///
  /// In en, this message translates to:
  /// **'The adhan keeps its times'**
  String get pauseAdhanKept;

  /// No description provided for @pauseAdhanToo.
  ///
  /// In en, this message translates to:
  /// **'The adhan is paused too'**
  String get pauseAdhanToo;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @remindersResumed.
  ///
  /// In en, this message translates to:
  /// **'Reminders are on again'**
  String get remindersResumed;

  /// No description provided for @remindersPaused.
  ///
  /// In en, this message translates to:
  /// **'Reminders paused'**
  String get remindersPaused;

  /// No description provided for @notifySetElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Set where they belong'**
  String get notifySetElsewhere;

  /// No description provided for @adhanRowDetail.
  ///
  /// In en, this message translates to:
  /// **'Each prayer\'s alert, in Prayer times'**
  String get adhanRowDetail;

  /// Notifications screen: how many My Day tasks have a reminder.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No task reminds you} =1{1 task reminds you} other{{count} tasks remind you}}'**
  String myDayRemindCount(int count);

  /// No description provided for @phoneNotificationSettings.
  ///
  /// In en, this message translates to:
  /// **'Phone notification settings'**
  String get phoneNotificationSettings;

  /// No description provided for @phoneNotificationSettingsDetail.
  ///
  /// In en, this message translates to:
  /// **'Sounds, and each kind\'s channel, in Android\'s own settings'**
  String get phoneNotificationSettingsDetail;

  /// A button on a task's notification (PLAN.md §44, P2): ticks the task.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get notifyActionDone;

  /// A button on a task (half an hour) or on the reading reminder (an hour): the same notification again then.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get notifyActionLater;

  /// A button on the reading reminder: nothing more about reading today. Gentle, no guilt.
  ///
  /// In en, this message translates to:
  /// **'Not today'**
  String get notifyActionNotToday;

  /// My Day: the last seven days, one row of dots per task (PLAN.md §44, D12). No counts, no word for what was not done.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get myDayWeek;

  /// What a screen reader says for a filled dot; day is the weekday's full name.
  ///
  /// In en, this message translates to:
  /// **'{day}: done'**
  String myDayWeekDone(String day);

  /// An empty dot: the task was planned that day and not ticked. Neutral, never "missed".
  ///
  /// In en, this message translates to:
  /// **'{day}: planned'**
  String myDayWeekPlanned(String day);

  /// Under the week: what the dots mean.
  ///
  /// In en, this message translates to:
  /// **'A filled dot: done. An empty one: planned.'**
  String get myDayWeekLegend;

  /// The reading reminder's last word, nine days after the app was last opened (D3); after it, nothing until the app is opened. No guilt.
  ///
  /// In en, this message translates to:
  /// **'Whenever you are ready'**
  String get reminderLastTitle;

  /// No description provided for @reminderLastBody.
  ///
  /// In en, this message translates to:
  /// **'Your place is kept: {surah}, page {page}. Rafiq will not remind you again until you open it.'**
  String reminderLastBody(String surah, int page);

  /// Said when the app is opened after three days or more away (PLAN.md §44, P3). Warm, no mention of the gap.
  ///
  /// In en, this message translates to:
  /// **'Welcome back. Your place is kept: {surah}, page {page}.'**
  String welcomeBack(String surah, int page);

  /// No description provided for @welcomeBackContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get welcomeBackContinue;

  /// Asked once in 60 days at most, when 'An ayah for you today' has not been opened for two weeks (D14). Either answer is fine.
  ///
  /// In en, this message translates to:
  /// **'Keep the daily ayah?'**
  String get ayahAskTitle;

  /// No description provided for @ayahAskBody.
  ///
  /// In en, this message translates to:
  /// **'It has not been opened for two weeks, and that is fine. Keep it if you like seeing it, or turn it off. You can change this later in Settings → Notifications.'**
  String get ayahAskBody;

  /// No description provided for @ayahAskKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get ayahAskKeep;

  /// No description provided for @ayahAskOff.
  ///
  /// In en, this message translates to:
  /// **'Turn it off'**
  String get ayahAskOff;

  /// No description provided for @ayahAskOffDone.
  ///
  /// In en, this message translates to:
  /// **'The daily ayah is off.'**
  String get ayahAskOffDone;

  /// Offered once, after about two weeks of reading (PLAN.md §44, P4, D8). Never switched on without asking.
  ///
  /// In en, this message translates to:
  /// **'Remind you at your usual time?'**
  String get learnedOfferTitle;

  /// No description provided for @learnedOfferClock.
  ///
  /// In en, this message translates to:
  /// **'You often begin reading around {usual}. Rafiq could remind you a little before, at {time}, on days you haven’t read yet.'**
  String learnedOfferClock(String usual, String time);

  /// usual and time read like "40 min after Isha".
  ///
  /// In en, this message translates to:
  /// **'You often begin reading {usual}. Rafiq could remind you {time} instead, on days you haven’t read yet.'**
  String learnedOfferPrayer(String usual, String time);

  /// No description provided for @learnedOfferYes.
  ///
  /// In en, this message translates to:
  /// **'Use this time'**
  String get learnedOfferYes;

  /// No description provided for @learnedOfferNo.
  ///
  /// In en, this message translates to:
  /// **'Keep {time}'**
  String learnedOfferNo(String time);

  /// No description provided for @learnedSet.
  ///
  /// In en, this message translates to:
  /// **'Rafiq will remind you at your usual time.'**
  String get learnedSet;

  /// No description provided for @reminderLearnedDetail.
  ///
  /// In en, this message translates to:
  /// **'At your usual time, {time}, on days you haven’t read yet'**
  String reminderLearnedDetail(String time);

  /// D13: what the reminders learned, visible, with Forget.
  ///
  /// In en, this message translates to:
  /// **'What Rafiq has learned'**
  String get learnedTitle;

  /// No description provided for @learnedRowDetail.
  ///
  /// In en, this message translates to:
  /// **'Your usual reading time. Kept on this phone only'**
  String get learnedRowDetail;

  /// No description provided for @learnedIntro.
  ///
  /// In en, this message translates to:
  /// **'Rafiq learns only from when you begin reading, on this phone. Nothing leaves it.'**
  String get learnedIntro;

  /// No description provided for @learnedReading.
  ///
  /// In en, this message translates to:
  /// **'Your reading time'**
  String get learnedReading;

  /// No description provided for @learnedNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not enough yet: Rafiq learns from about two weeks of reading.'**
  String get learnedNotYet;

  /// No description provided for @learnedUnsteady.
  ///
  /// In en, this message translates to:
  /// **'No usual time: your reading times vary, and that is fine.'**
  String get learnedUnsteady;

  /// No description provided for @learnedHabit.
  ///
  /// In en, this message translates to:
  /// **'Usually around {time}'**
  String learnedHabit(String time);

  /// No description provided for @learnedSessions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No reading session remembered} =1{From 1 reading session} other{From {count} reading sessions}}'**
  String learnedSessions(int count);

  /// No description provided for @learnedInUse.
  ///
  /// In en, this message translates to:
  /// **'Your reminder uses it'**
  String get learnedInUse;

  /// No description provided for @learnedRamadan.
  ///
  /// In en, this message translates to:
  /// **'Ramadan is kept apart'**
  String get learnedRamadan;

  /// No description provided for @learnedRamadanCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Its evenings are not your usual ones: nothing learned from them} =1{1 session of Ramadan, not mixed with the others} other{{count} sessions of Ramadan, not mixed with the others}}'**
  String learnedRamadanCount(int count);

  /// No description provided for @learnedForget.
  ///
  /// In en, this message translates to:
  /// **'Forget what Rafiq has learned'**
  String get learnedForget;

  /// No description provided for @learnedForgetBody.
  ///
  /// In en, this message translates to:
  /// **'Your reading times and what became of each reminder are deleted. Your reading, tasks and settings are kept.'**
  String get learnedForgetBody;

  /// No description provided for @learnedForgetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Forget'**
  String get learnedForgetConfirm;

  /// No description provided for @learnedForgotten.
  ///
  /// In en, this message translates to:
  /// **'Forgotten. Rafiq starts learning again.'**
  String get learnedForgotten;

  /// Notification wording reading.kept (title), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'A few minutes with the Quran'**
  String get wReadingKeptTitle;

  /// Notification wording reading.kept (body), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'Your place is kept: {surah}, page {page}.'**
  String wReadingKeptBody(String surah, int page);

  /// Notification wording reading.few (title), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'A page or two'**
  String get wReadingFewTitle;

  /// Notification wording reading.few (body), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'Pick up at {surah}, page {page}. A few lines are a good start too.'**
  String wReadingFewBody(String surah, int page);

  /// Notification wording reading.evening (title), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'Before the day ends'**
  String get wReadingEveningTitle;

  /// Notification wording reading.evening (body), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'One page is enough: {surah}, page {page}.'**
  String wReadingEveningBody(String surah, int page);

  /// Notification wording reading.morning (title), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'To begin the day'**
  String get wReadingMorningTitle;

  /// Notification wording reading.morning (body), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'{surah}, page {page}, whenever you have a moment.'**
  String wReadingMorningBody(String surah, int page);

  /// Notification wording reading.khatm (title), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'Your khatm'**
  String get wReadingKhatmTitle;

  /// Notification wording reading.khatm (body), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'{pages} today, from {surah}, page {page}.'**
  String wReadingKhatmBody(String surah, String pages, int page);

  /// Notification wording kahf.friday (title), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'It is Friday'**
  String get wKahfFridayTitle;

  /// Notification wording kahf.friday (body), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'Surat Al-Kahf is one tap away.'**
  String get wKahfFridayBody;

  /// Notification wording ramadan.plan (title), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'Ramadan in {days, plural, =1{1 day} other{{days} days}}'**
  String wRamadanPlanTitle(int days);

  /// Notification wording ramadan.plan (body), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'A good time to plan the month’s reading.'**
  String get wRamadanPlanBody;

  /// Notification wording ramadan.pace (title), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'Ramadan is coming'**
  String get wRamadanPaceTitle;

  /// Notification wording ramadan.pace (body), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'Plan a khatm for the month, at your own pace.'**
  String get wRamadanPaceBody;

  /// Notification wording lastTen.tonight (title), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'The last ten nights begin tonight'**
  String get wLastTenTonightTitle;

  /// Notification wording lastTen.tonight (body), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'Your place is kept for tonight’s reading.'**
  String get wLastTenTonightBody;

  /// Notification wording lastTen.here (title), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'Tonight: the last ten nights'**
  String get wLastTenHereTitle;

  /// Notification wording lastTen.here (body), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'Rafiq is here whenever you want to read.'**
  String get wLastTenHereBody;

  /// Notification wording run.place (title), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day of reading} other{{count} days of reading}}'**
  String wRunPlaceTitle(int count);

  /// Notification wording run.place (body), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'Your place is kept: {surah}, page {page}.'**
  String wRunPlaceBody(String surah, int page);

  /// Notification wording run.with (title), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day with the Quran} other{{count} days with the Quran}}'**
  String wRunWithTitle(int count);

  /// Notification wording run.with (body), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'A page tonight, whenever suits you.'**
  String get wRunWithBody;

  /// Notification wording back.kept (title), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'Your place is kept'**
  String get wBackKeptTitle;

  /// Notification wording back.kept (body), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'{surah}, page {page}, whenever you are ready.'**
  String wBackKeptBody(String surah, int page);

  /// Notification wording back.pick (title), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'Pick up where you left off'**
  String get wBackPickTitle;

  /// Notification wording back.pick (body), approved by the owner (PLAN.md §44, P5). No guilt, no urgency.
  ///
  /// In en, this message translates to:
  /// **'{surah}, page {page}. One page is a fine start.'**
  String wBackPickBody(String surah, int page);

  /// Home-screen widget and TodayCard (PLAN.md §45). In today's ring when nothing is read yet: neutral, no zero.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get glanceToday;

  /// Home-screen widget and TodayCard (PLAN.md §45). Under the ring's numbers ("3 / 5" or "3"); count is the target, or the pages read without a goal.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{page today} other{pages today}}'**
  String glancePagesToday(int count);

  /// Home-screen widget and TodayCard (PLAN.md §45). Pages read of a target or of the Quran. Arabic writes it without spaces, as the reader bar's 3/5, so it stays left to right.
  ///
  /// In en, this message translates to:
  /// **'{read} / {total}'**
  String glanceFraction(int read, int total);

  /// Home-screen widget and TodayCard (PLAN.md §45). Where the reader opens from the widget.
  ///
  /// In en, this message translates to:
  /// **'Continue · {surah}, p. {page}'**
  String glanceContinue(String surah, int page);

  /// Home-screen widget and TodayCard (PLAN.md §45). The widget's neutral face when its days have run out.
  ///
  /// In en, this message translates to:
  /// **'Open Rafiq'**
  String get glanceOpen;

  /// Home-screen widget and TodayCard (PLAN.md §45). The prayer row without a place; a tap opens Prayer times.
  ///
  /// In en, this message translates to:
  /// **'Set your place in Rafiq'**
  String get glanceSetPlace;

  /// Home-screen widget and TodayCard (PLAN.md §45). Ramadan only: the juz Taraweeh has reached.
  ///
  /// In en, this message translates to:
  /// **'Taraweeh · juz {juz} of 30'**
  String glanceTaraweeh(int juz);

  /// The heart (PLAN.md §46). The heart screen's title for screen readers (it has no visible title).
  ///
  /// In en, this message translates to:
  /// **'Today\'s light'**
  String get heartTitle;

  /// The heart (PLAN.md §46). State word (PLAN.md §47.3, set C): the light at its quietest, still veiled.
  ///
  /// In en, this message translates to:
  /// **'Veiled'**
  String get heartStateVeiled;

  /// The heart (PLAN.md §46). State word.
  ///
  /// In en, this message translates to:
  /// **'Clearing'**
  String get heartStateClearing;

  /// The heart (PLAN.md §46). State word.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get heartStateClear;

  /// The heart (PLAN.md §46). State word.
  ///
  /// In en, this message translates to:
  /// **'Shining'**
  String get heartStateShining;

  /// The heart (PLAN.md §46). State word: the brightest.
  ///
  /// In en, this message translates to:
  /// **'Luminous'**
  String get heartStateLuminous;

  /// The heart (PLAN.md §46). Sentence under the heart.
  ///
  /// In en, this message translates to:
  /// **'The light is veiled. It never goes out.'**
  String get heartSentenceVeiled;

  /// The heart (PLAN.md §46). Sentence under the heart.
  ///
  /// In en, this message translates to:
  /// **'The veil is clearing, little by little.'**
  String get heartSentenceClearing;

  /// The heart (PLAN.md §46). Sentence under the heart.
  ///
  /// In en, this message translates to:
  /// **'The light is clear today.'**
  String get heartSentenceClear;

  /// The heart (PLAN.md §46). Sentence under the heart.
  ///
  /// In en, this message translates to:
  /// **'The light is shining today.'**
  String get heartSentenceShining;

  /// The heart (PLAN.md §46). Sentence under the heart.
  ///
  /// In en, this message translates to:
  /// **'The light is luminous. May it stay with you.'**
  String get heartSentenceLuminous;

  /// The heart (PLAN.md §46). After three quiet days, until something is noted.
  ///
  /// In en, this message translates to:
  /// **'Welcome back. The light was only resting.'**
  String get heartWelcome;

  /// The heart (PLAN.md §46). The first day, nothing recorded before.
  ///
  /// In en, this message translates to:
  /// **'Your light begins here. It grows with what you note.'**
  String get heartFirstDay;

  /// The heart (PLAN.md §46). Caption at the foot of the screen. Owner to confirm the second sentence.
  ///
  /// In en, this message translates to:
  /// **'A reflection of what you noted, nothing more. Only God knows the hearts.'**
  String get heartClosing;

  /// The heart (PLAN.md §46). Section heading.
  ///
  /// In en, this message translates to:
  /// **'Today’s prayers'**
  String get heartTodaysPrayers;

  /// The heart (PLAN.md §46). Section heading for another day: day = weekday name.
  ///
  /// In en, this message translates to:
  /// **'{day}’s prayers'**
  String heartDayPrayers(String day);

  /// The heart (PLAN.md §46). Button: show yesterday's prayers to correct them.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get heartYesterday;

  /// The heart (PLAN.md §46). Button and option: today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get heartToday;

  /// The heart (PLAN.md §46). Before Fajr, under the night's prayers.
  ///
  /// In en, this message translates to:
  /// **'Fajr begins at {time}'**
  String heartFajrBegins(String time);

  /// The heart (PLAN.md §46). Row title.
  ///
  /// In en, this message translates to:
  /// **'Quran'**
  String get heartQuran;

  /// The heart (PLAN.md §46). Quran row value.
  ///
  /// In en, this message translates to:
  /// **'{read} of {target} pages'**
  String heartPages(int read, int target);

  /// The heart (PLAN.md §46). Quran row value on a Taraweeh night.
  ///
  /// In en, this message translates to:
  /// **'Taraweeh'**
  String get heartTaraweeh;

  /// The heart (PLAN.md §46). Row title.
  ///
  /// In en, this message translates to:
  /// **'Remembrance'**
  String get heartRemembrance;

  /// The heart (PLAN.md §46). Remembrance row: the morning adhkar.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get heartMorning;

  /// The heart (PLAN.md §46). Remembrance row: the evening adhkar.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get heartEvening;

  /// The heart (PLAN.md §46). Section heading.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get heartLast30;

  /// The heart (PLAN.md §46). Under the strip on the first day.
  ///
  /// In en, this message translates to:
  /// **'Your days will gather here.'**
  String get heartStripFirst;

  /// The heart (PLAN.md §46). Row and sheet title.
  ///
  /// In en, this message translates to:
  /// **'Excused from prayer'**
  String get heartExcused;

  /// The heart (PLAN.md §46). Panel in place of the prayers.
  ///
  /// In en, this message translates to:
  /// **'Excused from prayer · today'**
  String get heartExcusedToday;

  /// The heart (PLAN.md §46). Panel in place of the prayers.
  ///
  /// In en, this message translates to:
  /// **'Excused from prayer · until you end it'**
  String get heartExcusedDays;

  /// The heart (PLAN.md §46). Excused panel.
  ///
  /// In en, this message translates to:
  /// **'Your light is held steady.'**
  String get heartHeld;

  /// The heart (PLAN.md §46). Excused panel button.
  ///
  /// In en, this message translates to:
  /// **'Resume prayers'**
  String get heartResume;

  /// The heart (PLAN.md §46). Excused sheet body.
  ///
  /// In en, this message translates to:
  /// **'Your light stays steady while you’re excused. No reason is asked.'**
  String get heartExcusedBody;

  /// The heart (PLAN.md §46). Excused sheet option.
  ///
  /// In en, this message translates to:
  /// **'Several days, until I end it'**
  String get heartExcusedSeveral;

  /// The heart (PLAN.md §46). Excused sheet button.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get heartDone;

  /// The heart (PLAN.md §46). Signal row without a place.
  ///
  /// In en, this message translates to:
  /// **'Set your location to see prayer times'**
  String get heartNoPlace;

  /// The heart (PLAN.md §46). Under the prayers without a place.
  ///
  /// In en, this message translates to:
  /// **'Without prayer times, any prayer can be noted.'**
  String get heartNoPlaceCaption;

  /// The heart (PLAN.md §46). One-time introduction title.
  ///
  /// In en, this message translates to:
  /// **'A gentle light for your day'**
  String get heartIntroTitle;

  /// The heart (PLAN.md §46). One-time introduction body.
  ///
  /// In en, this message translates to:
  /// **'This heart reflects your day of worship. It brightens as you note your prayers, your Quran and your remembrance, and rests on quieter days. It’s private, and its light never goes out.'**
  String get heartIntroBody;

  /// The heart (PLAN.md §46). Introduction button.
  ///
  /// In en, this message translates to:
  /// **'Begin'**
  String get heartBegin;

  /// The heart (PLAN.md §46). Introduction button: turns the Settings switch off.
  ///
  /// In en, this message translates to:
  /// **'Hide it'**
  String get heartHide;

  /// The heart (PLAN.md §46). Introduction caption.
  ///
  /// In en, this message translates to:
  /// **'You can hide it anytime in Settings.'**
  String get heartIntroNote;

  /// The heart (PLAN.md §46). Settings switch.
  ///
  /// In en, this message translates to:
  /// **'Show the heart'**
  String get heartSetting;

  /// The heart (PLAN.md §46). Settings switch detail.
  ///
  /// In en, this message translates to:
  /// **'In More, with prayer checks on Prayer times'**
  String get heartSettingDetail;

  /// The heart (PLAN.md §46). Screen reader: the card in More.
  ///
  /// In en, this message translates to:
  /// **'Today’s light: {state}. Noted: {list}.'**
  String semHeartCard(String state, String list);

  /// The heart (PLAN.md §46). Screen reader: the card while excused.
  ///
  /// In en, this message translates to:
  /// **'Today’s light: {state}.'**
  String semHeartCardExcused(String state);

  /// The heart (PLAN.md §46). Screen reader: nothing noted today.
  ///
  /// In en, this message translates to:
  /// **'nothing yet'**
  String get semHeartNone;

  /// The heart (PLAN.md §46). Screen reader: the big heart.
  ///
  /// In en, this message translates to:
  /// **'Today’s light: {state}. {sentence}'**
  String semHeart(String state, String sentence);

  /// The heart (PLAN.md §46). Screen reader: a prayer check.
  ///
  /// In en, this message translates to:
  /// **'{prayer}, noted'**
  String semPrayerNoted(String prayer);

  /// The heart (PLAN.md §46). Screen reader: a prayer check.
  ///
  /// In en, this message translates to:
  /// **'{prayer}, not noted'**
  String semPrayerNotNoted(String prayer);

  /// The heart (PLAN.md §46). Screen reader: a prayer check.
  ///
  /// In en, this message translates to:
  /// **'{prayer}, not yet time'**
  String semPrayerNotYet(String prayer);

  /// The heart (PLAN.md §46). Screen reader tap hint ("double tap to …").
  ///
  /// In en, this message translates to:
  /// **'note'**
  String get semHintNote;

  /// The heart (PLAN.md §46). Screen reader tap hint ("double tap to …").
  ///
  /// In en, this message translates to:
  /// **'undo'**
  String get semHintUndo;

  /// The heart (PLAN.md §46). Screen reader announcement when the state changes.
  ///
  /// In en, this message translates to:
  /// **'The light is now {state}.'**
  String semHeartAnnounce(String state);

  /// The heart (PLAN.md §46). Screen reader: the strip.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days, each day\'s light at its end. Today: {state}.'**
  String semHeartStrip(String state);

  /// The heart (PLAN.md §47.2). Caption above the calendar.
  ///
  /// In en, this message translates to:
  /// **'Each day\'s light at its end'**
  String get heartCalendarCaption;

  /// The heart (PLAN.md §47.2). The line under the calendar: prayers noted that day.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 prayer} other{{count} prayers}}'**
  String heartDayPrayerCount(int count);

  /// The heart (PLAN.md §47.2). The line under the calendar.
  ///
  /// In en, this message translates to:
  /// **'morning adhkar'**
  String get heartDayAdhkarMorning;

  /// The heart (PLAN.md §47.2). The line under the calendar.
  ///
  /// In en, this message translates to:
  /// **'evening adhkar'**
  String get heartDayAdhkarEvening;

  /// The heart (PLAN.md §47.2). The line under the calendar.
  ///
  /// In en, this message translates to:
  /// **'morning and evening adhkar'**
  String get heartDayAdhkarBoth;

  /// The heart (PLAN.md §47.2). The line under the calendar: other adhkar only.
  ///
  /// In en, this message translates to:
  /// **'adhkar'**
  String get heartDayAdhkarOther;

  /// The heart (PLAN.md §47.2). The line under the calendar: a quiet day. Never a reproach.
  ///
  /// In en, this message translates to:
  /// **'nothing noted'**
  String get heartDayNothing;

  /// Settings → About: the app's version (e.g. 1.0.0). Tapped seven times, it shows the developer settings (sideload build).
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get aboutVersion;

  /// Settings → About: opens an email to the developer.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get aboutFeedback;

  /// No description provided for @aboutFeedbackDetail.
  ///
  /// In en, this message translates to:
  /// **'A question, a mistake, an idea: write to the developer'**
  String get aboutFeedbackDetail;

  /// Shown when the phone has no email app; the address was copied.
  ///
  /// In en, this message translates to:
  /// **'No email app on this phone. The address is copied: {email}'**
  String aboutFeedbackNoApp(String email);

  /// Settings → About: a page with the sources of the texts and data.
  ///
  /// In en, this message translates to:
  /// **'Sources and credits'**
  String get aboutCredits;

  /// No description provided for @aboutCreditsDetail.
  ///
  /// In en, this message translates to:
  /// **'Where the Quran text, translations, adhkar and data come from'**
  String get aboutCreditsDetail;

  /// Snackbar after the seventh tap on the version.
  ///
  /// In en, this message translates to:
  /// **'Developer settings shown'**
  String get developerShown;

  /// No description provided for @developerHide.
  ///
  /// In en, this message translates to:
  /// **'Hide developer settings'**
  String get developerHide;

  /// Privacy policy, Contact section: what happens to an email sent to the developer.
  ///
  /// In en, this message translates to:
  /// **'If you write to this address, your message is used only to answer you.'**
  String get privacyContact;

  /// Title of the progress screen when it has more than the reading chart (PLAN.md §53.8).
  ///
  /// In en, this message translates to:
  /// **'Your progress'**
  String get progressTitle;

  /// Progress screen tab (PLAN.md §53.8): each day's prayers, Quran and adhkar together.
  ///
  /// In en, this message translates to:
  /// **'Consistency'**
  String get chartConsistency;

  /// Progress screen tab (PLAN.md §53.8): pages read each day.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get chartReading;

  /// Progress screen tab (PLAN.md §53.8): prayers noted each day.
  ///
  /// In en, this message translates to:
  /// **'Prayers'**
  String get chartPrayers;

  /// Progress screen (PLAN.md §53.8): under the Consistency tab.
  ///
  /// In en, this message translates to:
  /// **'Each day’s prayers, Quran and adhkar, counted as the heart counts them'**
  String get chartConsistencyCaption;

  /// Progress screen (PLAN.md §53.8): under the Prayers tab. Never a judgement: a prayer not noted is only not noted.
  ///
  /// In en, this message translates to:
  /// **'The prayers you noted each day'**
  String get chartPrayersCaption;

  /// Progress screen (PLAN.md §53.8): for the screen reader's chart label.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{nothing noted} =1{1 day with something noted} other{{count} days with something noted}}'**
  String daysWithDeeds(int count);

  /// Screen reader label of the Consistency chart (PLAN.md §53.8).
  ///
  /// In en, this message translates to:
  /// **'Consistency chart, the last {weeks} weeks: {days}.'**
  String semConsistencyGrid(int weeks, String days);

  /// Screen reader label of the Prayers chart (PLAN.md §53.8): prayers = a count of prayers noted, as heartDayPrayerCount.
  ///
  /// In en, this message translates to:
  /// **'Prayers chart, the last {weeks} weeks: {prayers}.'**
  String semPrayersGrid(int weeks, String prayers);
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['ar', 'en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError('AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
