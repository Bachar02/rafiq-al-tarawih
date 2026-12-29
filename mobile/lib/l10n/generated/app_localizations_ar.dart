// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'رفيق';

  @override
  String get needsYourAction => 'يتطلب إجراءً منك';

  @override
  String get dismiss => 'إغلاق';

  @override
  String get undo => 'تراجع';

  @override
  String get clear => 'مسح';

  @override
  String get settings => 'الإعدادات';

  @override
  String get statusReady => 'جاهز للمتابعة';

  @override
  String get statusStopped => 'المتابعة متوقفة';

  @override
  String get statusConnecting => 'جارٍ التهيئة…';

  @override
  String get statusListening => 'يستمع إلى الإمام';

  @override
  String get statusFollowing => 'يتابع الإمام';

  @override
  String get statusFatiha => 'الفاتحة';

  @override
  String get statusNoNewMatch => 'لا تطابق جديد بعد';

  @override
  String get statusLittleSound => 'صوت ضعيف';

  @override
  String get statusNotSure => 'غير متأكد';

  @override
  String get statusNotMatching => 'لا يطابق القرآن';

  @override
  String get statusReconnecting => 'جارٍ إعادة الاتصال…';

  @override
  String get statusStopping => 'جارٍ الإيقاف…';

  @override
  String get captionReady => 'ابدأ المتابعة عندما يبدأ الإمام. لا حاجة لأي إعداد.';

  @override
  String get captionStopped => 'يُعرض آخر موضع.';

  @override
  String get captionConnecting => 'جارٍ تحميل نموذج التعرّف. تستغرق المرة الأولى وقتًا أطول قليلًا.';

  @override
  String get captionListening => 'تظهر الآية بعد بضع كلمات.';

  @override
  String get captionNoNewMatch => 'يصل صوت، لكن لم يُطابَق شيء جديد من القرآن منذ أكثر من 10 ثوانٍ.';

  @override
  String get captionLittleSound => 'لم يلتقط الميكروفون إلا القليل منذ أكثر من 10 ثوانٍ.';

  @override
  String captionStillShowing(int ayah) {
    return 'ما زالت الآية $ayah معروضة.';
  }

  @override
  String captionStillShowingConfirmed(int ayah) {
    return 'ما زالت الآية $ayah، آخر آية مؤكدة، معروضة.';
  }

  @override
  String get captionNotSure => 'تبقى آخر آية مؤكدة معروضة.';

  @override
  String get captionNotMatching => 'تبقى آخر آية مؤكدة معروضة. يحدث هذا أثناء الدعاء أو حين لا تكون الكلمات واضحة.';

  @override
  String get captionReconnecting => 'يواصل الميكروفون الاستماع في الأثناء.';

  @override
  String get statusRepeated => 'كلمات متكررة';

  @override
  String captionRepeatedInSurah(String surah) {
    return 'تتكرر هذه الكلمات في سورة $surah. ننتظر كلمات أخرى لمعرفة الآية.';
  }

  @override
  String get captionRepeatedAcross => 'هذه الكلمات موجودة في أكثر من سورة. ننتظر كلمات أخرى، أو اختر أدناه.';

  @override
  String get chooseAyahInText => 'اختر الآية من النص';

  @override
  String semSurahAyahUnknown(String surah) {
    return 'سورة $surah، الآية غير معروفة بعد';
  }

  @override
  String get overlineAyah => 'الآية';

  @override
  String get overlineLastSure => 'آخر موضع مؤكد';

  @override
  String get semNoPosition => 'لا يوجد موضع بعد';

  @override
  String semSurahAyah(String surah, int ayah) {
    return 'سورة $surah، الآية $ayah';
  }

  @override
  String semSurahAyahNotSure(String surah, int ayah) {
    return 'سورة $surah، الآية $ayah، غير متأكد';
  }

  @override
  String get hintOpenSurahList => 'فتح قائمة السور';

  @override
  String get tooltipSurahs => 'السور';

  @override
  String juzNumber(int juz) {
    return 'الجزء $juz';
  }

  @override
  String pageNumber(int page) {
    return 'الصفحة $page';
  }

  @override
  String juzPage(int juz, int page) {
    return 'الجزء $juz · الصفحة $page';
  }

  @override
  String hizbStart(int hizb) {
    return 'الحزب $hizb';
  }

  @override
  String hizbQuarter(int hizb) {
    return 'ربع الحزب $hizb';
  }

  @override
  String hizbHalf(int hizb) {
    return 'نصف الحزب $hizb';
  }

  @override
  String hizbThreeQuarters(int hizb) {
    return 'ثلاثة أرباع الحزب $hizb';
  }

  @override
  String ayahCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count آية',
      many: '$count آية',
      few: '$count آيات',
      two: 'آيتان',
      one: 'آية واحدة',
      zero: 'لا آيات',
    );
    return '$_temp0';
  }

  @override
  String surahHeaderMeta(String name, int number, String ayahs) {
    return '$name · $number · $ayahs';
  }

  @override
  String semSurahHeader(String name, int number) {
    return 'سورة $name، $number';
  }

  @override
  String get tooltipStayOnSurah => 'البقاء في هذه السورة';

  @override
  String tooltipLocked(String scope) {
    return 'مقيّد بـ$scope. المس لإلغاء التقييد.';
  }

  @override
  String get tooltipTonight => 'نقطة بداية الليلة';

  @override
  String get tooltipBackToReading => 'العودة إلى القراءة';

  @override
  String get tooltipRemoveHint => 'إزالة التلميح';

  @override
  String hintTonightSurah(String surah) {
    return 'الليلة: $surah';
  }

  @override
  String hintTonightJuz(int juz) {
    return 'الليلة: الجزء $juz';
  }

  @override
  String lastNightEnded(String place) {
    return 'انتهت صلاة البارحة عند $place.';
  }

  @override
  String get noticePausedTitle => 'المتابعة متوقفة مؤقتًا';

  @override
  String get noticePausedBody => 'انتقل التطبيق إلى الخلفية. يبقى آخر موضع معروضًا.';

  @override
  String get actionResume => 'استئناف';

  @override
  String get actionTryAgain => 'إعادة المحاولة';

  @override
  String get noticeMicPermissionTitle => 'يحتاج رفيق إلى الميكروفون';

  @override
  String get noticeMicPermissionBody =>
      'يستمع إلى تلاوة الإمام ليجد الآية. إن كنت قد رفضت الإذن من قبل، فاسمح به في إعدادات الهاتف: التطبيقات ← رفيق ← الأذونات ← الميكروفون.';

  @override
  String get noticeMicStoppedTitle => 'توقف الميكروفون عن العمل';

  @override
  String get noticeMicStoppedBody =>
      'تعذّر على رفيق استخدام الميكروفون. تأكد من أن تطبيقًا آخر لا يسجّل، ثم أعد المحاولة.';

  @override
  String get noticeUnreachableTitle => 'تعذّر الوصول إلى خادم التعرّف';

  @override
  String get noticeUnreachableBody =>
      'يتعرّف هذا الإصدار على التلاوة عبر حاسوب على شبكة الواي فاي نفسها. تأكد من أنه يعمل ومن صحة العنوان في الإعدادات.';

  @override
  String get actionTestConnection => 'اختبار الاتصال';

  @override
  String get noticeServerStoppedTitle => 'توقف التعرّف';

  @override
  String get emptyListening => 'ضع الهاتف حيث يمكنه سماع الإمام.';

  @override
  String get emptyIdle => 'يستمع رفيق إلى الإمام ويعرض السورة والآية مباشرةً.';

  @override
  String get browseSurahs => 'تصفح السور';

  @override
  String get controlPreparing => 'جارٍ التحضير…';

  @override
  String get controlFinishing => 'جارٍ إنهاء الكلمات الأخيرة…';

  @override
  String get controlStop => 'إيقاف المتابعة';

  @override
  String get controlStart => 'ابدأ المتابعة';

  @override
  String get semStartFollowing => 'ابدأ متابعة الإمام';

  @override
  String get hearingSound => 'يلتقط صوتًا';

  @override
  String get veryLittleSound => 'صوت ضعيف جدًا';

  @override
  String get backToImam => 'العودة إلى الإمام';

  @override
  String backToImamAt(String ref) {
    return 'العودة إلى الإمام · $ref';
  }

  @override
  String ayahSheetTitle(String surah, int ayah) {
    return '$surah · الآية $ayah';
  }

  @override
  String get imamJumpExplanation => 'ينتقل رفيق إلى هذه الآية ويواصل المتابعة منها.';

  @override
  String get startFirstExplanation => 'ابدأ المتابعة أولًا، ثم المس الآية التي يقرؤها الإمام.';

  @override
  String get imamIsHere => 'الإمام هنا';

  @override
  String get unlockAll => 'إلغاء التقييد: البحث في القرآن كله من جديد';

  @override
  String stayOnSurah(String surah) {
    return 'البقاء في $surah';
  }

  @override
  String get stayOnThisSurah => 'البقاء في هذه السورة';

  @override
  String get lockExplanation =>
      'يبحث رفيق في هذه السورة والتي تليها فقط، وينتقل مع الإمام. تبقى الفاتحة معروفة في كل ركعة.';

  @override
  String lockedSnack(String surah) {
    return 'البقاء في $surah ثم السورة التي تليها';
  }

  @override
  String get hintSheetTitle => 'نقطة بداية الليلة';

  @override
  String get hintSheetExplanation => 'اختياري. يجد رفيق الإمام بدونه؛ التلميح يُظهر الآية الأولى أسرع فقط.';

  @override
  String get hintSheetRestarts => 'تغييره يعيد بدء الاستماع.';

  @override
  String get hintNone => 'بدون';

  @override
  String get hintSurah => 'سورة';

  @override
  String get hintJuz => 'جزء';

  @override
  String get hintNoneExplanation => 'بدون تلميح: يبحث رفيق في القرآن كله.';

  @override
  String get searchByNameOrNumber => 'ابحث بالاسم أو الرقم';

  @override
  String get introTitle => 'وضع التراويح';

  @override
  String get introLead => 'يستمع رفيق إلى الإمام ويعرض الآية المتلوّة مباشرةً.';

  @override
  String get introMic => 'لا يُستخدم الميكروفون إلا أثناء المتابعة. وتبقى الشاشة مضاءة.';

  @override
  String get introHafs => 'يتابع التلاوة برواية حفص عن عاصم فقط.';

  @override
  String get introCorrect => 'إن أخطأ، فالمس الآية التي يقرؤها الإمام. وحين لا يكون متأكدًا يقول ذلك بدل التخمين.';

  @override
  String get notNow => 'ليس الآن';

  @override
  String semAyah(int ayah) {
    return 'الآية $ayah';
  }

  @override
  String semAyahImamHere(int ayah) {
    return 'الآية $ayah، الإمام هنا';
  }

  @override
  String get hintMarkImam => 'تحديد موضع الإمام';

  @override
  String get hintAyahActions => 'إجراءات الآية';

  @override
  String get tooltipNavigate => 'السور والأجزاء والعلامات';

  @override
  String get tooltipSearch => 'البحث في القرآن';

  @override
  String semReaderBar(String surah, int ayah, int juz, int page) {
    return '$surah، الآية $ayah. الجزء $juz، الصفحة $page. فتح الفهرس';
  }

  @override
  String get taraweeh => 'التراويح';

  @override
  String get semTaraweehEntry => 'التراويح: متابعة الإمام';

  @override
  String get bookmark => 'إضافة علامة';

  @override
  String get removeBookmark => 'إزالة العلامة';

  @override
  String get copyAyah => 'نسخ الآية';

  @override
  String bookmarked(String ref) {
    return 'أُضيفت علامة: $ref';
  }

  @override
  String get bookmarkFailed => 'تعذّر حفظ العلامة. أعد المحاولة.';

  @override
  String get bookmarkRemoved => 'أُزيلت العلامة';

  @override
  String get bookmarkRemoveFailed => 'تعذّرت إزالة العلامة. أعد المحاولة.';

  @override
  String copied(String ref) {
    return 'نُسخت: $ref';
  }

  @override
  String get goTo => 'انتقال إلى';

  @override
  String get tabSurahs => 'السور';

  @override
  String get tabJuz => 'الأجزاء';

  @override
  String get tabPages => 'الصفحات';

  @override
  String get tabBookmarks => 'العلامات';

  @override
  String fromPlacePage(String place, int page) {
    return 'من $place · الصفحة $page';
  }

  @override
  String fromPlaceJuz(String place, int juz) {
    return 'من $place · الجزء $juz';
  }

  @override
  String get whereTaraweehEnded => 'حيث انتهت التراويح';

  @override
  String get taraweehEndedHere => 'انتهت التراويح هنا';

  @override
  String get taraweehEndUnknown => 'غير واضح مما سُمع. اضغط على آية لتحديده.';

  @override
  String taraweehEndSet(String place) {
    return 'انتهت التراويح عند $place';
  }

  @override
  String get today => 'اليوم';

  @override
  String get yesterday => 'أمس';

  @override
  String daysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'منذ $days يوم',
      many: 'منذ $days يومًا',
      few: 'منذ $days أيام',
      two: 'منذ يومين',
      one: 'منذ يوم',
    );
    return '$_temp0';
  }

  @override
  String get noBookmarks => 'لا توجد علامات بعد. المس آيةً أثناء القراءة لإضافة علامة.';

  @override
  String get searchHint => 'سورة، 2:255، صفحة 50، أو كلمات بالعربية';

  @override
  String searchFirstOf(int shown, int total) {
    return 'أول $shown من $total آية';
  }

  @override
  String searchTooShort(int count) {
    return 'اكتب $count أحرف على الأقل للبحث في النص.';
  }

  @override
  String searchNothing(String query) {
    return 'لا نتائج لـ«$query».';
  }

  @override
  String get searchBy => 'ابحث عن';

  @override
  String get searchHelpSurah => 'سورة: الكهف أو Al-Kahf أو 18';

  @override
  String get searchHelpAyah => 'آية: 2:255';

  @override
  String get searchHelpPlace => 'صفحة أو جزء: صفحة 50، جزء 30';

  @override
  String get searchHelpWords => 'كلمات من القرآن: ٱلْحَمْدُ لِلَّهِ (بالتشكيل أو بدونه)';

  @override
  String surahNumberAyahs(int number, String ayahs) {
    return 'السورة $number · $ayahs';
  }

  @override
  String get groupReading => 'القراءة';

  @override
  String get quranTextSize => 'حجم نص القرآن';

  @override
  String get appearance => 'المظهر';

  @override
  String get appearanceExplanation => 'تتبع القراءة إعداد هاتفك. لوضع التراويح إعداده الخاص أدناه.';

  @override
  String get themeDark => 'داكن';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeSystem => 'النظام';

  @override
  String get language => 'اللغة';

  @override
  String get languageExplanation => 'يُعرض نص القرآن دائمًا كما أُنزل، بالعربية.';

  @override
  String get languageSystem => 'النظام';

  @override
  String get groupTaraweeh => 'التراويح';

  @override
  String get darkDuringTaraweeh => 'داكن أثناء التراويح';

  @override
  String get darkDuringTaraweehDetail => 'يبقى وضع التراويح داكنًا مهما كان مظهر القراءة';

  @override
  String get keepScreenOn => 'إبقاء الشاشة مضاءة أثناء المتابعة';

  @override
  String get keepScreenOnDetail => 'يُنصح به أثناء الصلاة';

  @override
  String get groupRecitation => 'التلاوة';

  @override
  String get riwaya => 'الرواية';

  @override
  String get hafs => 'حفص عن عاصم';

  @override
  String get hafsOnly => 'يتعرّف رفيق على الآيات ويرقّمها برواية حفص فقط. روايتا قالون وورش غير مدعومتين بعد.';

  @override
  String get groupServer => 'خادم التعرّف';

  @override
  String get serverExplanation => 'يتعرّف وضع التراويح حينها على هذا الحاسوب بدل الهاتف. للتطوير فقط.';

  @override
  String get serverAddress => 'عنوان الخادم';

  @override
  String get serverHelp =>
      'شغّل الخادم على الحاسوب بالأمر:  python -m rafiq_server --host 0.0.0.0\nثم أدخل عنوانه على الواي فاي ومنفذه. على محاكي أندرويد استخدم 10.0.2.2:8765.';

  @override
  String get groupDeveloper => 'المطوّر';

  @override
  String get showDiagnostics => 'عرض التشخيص';

  @override
  String get showDiagnosticsDetail => 'ما يسمعه النموذج الصوتي، للاختبار';

  @override
  String get asrBench => 'اختبار التعرّف على الجهاز';

  @override
  String get asrBenchDetail => 'سرعة تعرّف هذا الهاتف على التلاوة. للتطوير: مقاطع الاختبار من الخادم.';

  @override
  String get groupAbout => 'حول التطبيق';

  @override
  String get aboutLead =>
      'رفيق يصحبك في أيامك مع القرآن: تقرؤه، وتتابع الإمام في التراويح، وتحافظ على وردك اليومي، وتؤدي الصلاة في وقتها.';

  @override
  String get privacyPolicy => 'سياسة الخصوصية';

  @override
  String get privacyRowDetail => 'ما يحفظه رفيق وما لا يرسله أبدًا';

  @override
  String get privacyEffective => 'سارية منذ 7 ديسمبر 2026. ينشرها BACHAR BOUGUERRA ZINA.';

  @override
  String get privacyShort =>
      'ليس في رفيق حساب ولا إعلانات ولا تحليلات ولا أدوات تتبّع. لا يجمع المطوّر بياناتك ولا يستلمها ولا يبيعها ولا يشاركها. ما يحتاجه التطبيق يُعالَج ويُحفَظ على هاتفك.';

  @override
  String get privacyMicTitle => 'الميكروفون';

  @override
  String get privacyMic =>
      'في وضع التراويح يستمع رفيق إلى التلاوة ليعرف السورة والآية. يُعالَج الصوت على هاتفك أثناء الاستماع، فلا يُحفَظ ولا يُرسَل إلى أي جهة. لا يُستعمَل الميكروفون إلا بإذنك، ولهذا الغرض وحده.';

  @override
  String get privacyLocationTitle => 'الموقع';

  @override
  String get privacyLocation =>
      'لأوقات الصلاة يمكن لرفيق قراءة الموقع التقريبي لهاتفك، بإذنك فقط. يُستعمَل على الهاتف لمعرفة مدينتك وحساب الأوقات، ويبقى على الهاتف. لا يطلب رفيق موقعك الدقيق ولا يتتبّعه في الخلفية. ويمكنك اختيار مدينتك يدويًا.';

  @override
  String get privacyStoredTitle => 'ما يُحفَظ على هاتفك';

  @override
  String get privacyStored =>
      'إعداداتك، وتقدّمك في القراءة، وعلاماتك، وملاحظاتك، وسجلّ أذكارك وصلواتك (ومنه الأيام التي تسجّلها أيام عذر)، ومدينتك المختارة، وتذكيراتك. حذف التطبيق أو مسح بياناته من إعدادات أندرويد يزيلها من الهاتف.';

  @override
  String get privacyBackupTitle => 'النسخ الاحتياطي والمشاركة التي تبدؤها';

  @override
  String get privacyBackup =>
      'يمكنك تصدير ملف نسخة احتياطية، أو مشاركة آية أو صورة، إلى الوجهة التي تختارها، وتسري هناك سياسة تلك الخدمة. وإذا كان النسخ الاحتياطي في أندرويد مفعّلًا فقد يضمّ أندرويد بيانات التطبيق إلى نسخة حسابك في Google. تتحكّم في ذلك من إعدادات هاتفك، ولا يصل إليها المطوّر.';

  @override
  String get privacyPermissionsTitle => 'الإشعارات والأذونات الأخرى';

  @override
  String get privacyPermissions =>
      'تُستعمَل الإشعارات والمنبّهات والظهور فوق التطبيقات والتشغيل عند الإقلاع لإيصال التذكيرات والأذان الذي تفعّله فقط، ولا تجمع شيئًا.';

  @override
  String get privacyPlayTitle => 'Google Play';

  @override
  String get privacyPlay =>
      'إذا ثبّتَّ رفيق من Google Play فإن Google Play يوصل التطبيق ونموذج التعرّف الصوتي، وفق سياسة الخصوصية لدى Google.';

  @override
  String get privacyChildrenTitle => 'الأطفال';

  @override
  String get privacyChildren => 'رفيق موجَّه لمن بلغوا 13 عامًا فأكثر. ولا يجمع بيانات شخصية عن أحد.';

  @override
  String get privacyContactTitle => 'التواصل';

  @override
  String get privacyOnline => 'هذه السياسة على الإنترنت، وفيها يُنشَر كل تغيير:';

  @override
  String get textSizeSize => 'الحجم';

  @override
  String get textSizeNote => 'تتغير أرقام الآيات والمسافة بين الأسطر مع حجم النص.';

  @override
  String get healthFailed => 'فشل';

  @override
  String healthConnected(int ms, String device) {
    return 'متصل · $ms مللي ثانية · النموذج الصوتي $device';
  }

  @override
  String get healthReadyOnFirstUse => 'جاهز عند أول استخدام';

  @override
  String healthNoAsr(int ms) {
    return 'متصل · $ms مللي ثانية · التعرّف الصوتي غير مثبّت';
  }

  @override
  String get layout => 'طريقة العرض';

  @override
  String get layoutExplanation => 'التمرير: القرآن نصًا متصلًا. الصفحات: صفحات مصحف المدينة الـ604.';

  @override
  String get layoutScroll => 'تمرير';

  @override
  String get layoutPages => 'صفحات';

  @override
  String get tooltipPageView => 'القراءة صفحة صفحة';

  @override
  String get tooltipScrollView => 'القراءة بالتمرير المتصل';

  @override
  String get share => 'مشاركة';

  @override
  String get shareAyah => 'مشاركة الآية';

  @override
  String get shareAsImage => 'مشاركة كصورة';

  @override
  String get shareAsText => 'مشاركة كنص';

  @override
  String get shareFailed => 'تعذّرت المشاركة. أعد المحاولة.';

  @override
  String get dailyGoal => 'هدف القراءة اليومي';

  @override
  String get dailyGoalExplanation =>
      'تُحسب الصفحة إذا بقيت على الشاشة وقتًا يكفي لقراءتها، ثم تؤكّد ذلك بعد القراءة. عشرون صفحة في اليوم جزء كامل: ختمة في شهر.';

  @override
  String get dailyGoalOff => 'بدون';

  @override
  String pagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صفحة',
      many: '$count صفحة',
      few: '$count صفحات',
      two: 'صفحتان',
      one: 'صفحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String todayProgress(int read, int goal) {
    return 'اليوم $read/$goal';
  }

  @override
  String semTodayProgress(int read, int goal) {
    return 'قُرئت اليوم $read من $goal صفحة';
  }

  @override
  String khatmProgress(int page, int total, int percent) {
    return 'الصفحة $page من $total · $percent٪';
  }

  @override
  String get navRead => 'القراءة';

  @override
  String get navSurahs => 'السور';

  @override
  String get navBookmarks => 'العلامات';

  @override
  String get navMore => 'المزيد';

  @override
  String get continueReading => 'متابعة القراءة';

  @override
  String bookmarksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count علامة',
      many: '$count علامة',
      few: '$count علامات',
      two: 'علامتان',
      one: 'علامة واحدة',
      zero: 'العلامات',
    );
    return '$_temp0';
  }

  @override
  String get sortBookmarks => 'ترتيب العلامات';

  @override
  String get sortNewest => 'الأحدث أولًا';

  @override
  String get sortQuranOrder => 'بترتيب المصحف';

  @override
  String get noBookmarksHint => 'لا توجد علامات بعد. أثناء القراءة، اضغط مطوّلًا على آية لإضافة علامة.';

  @override
  String get scrubberLabel => 'التنقل في القرآن';

  @override
  String get tooltipOpenSurahs => 'السور والأجزاء والصفحات';

  @override
  String get translation => 'ترجمة';

  @override
  String get tafsir => 'تفسير';

  @override
  String get khatmPlanner => 'خطة الختمة';

  @override
  String get khatmPlannerDetail => 'خطط لختمة كاملة وتابعها يومًا بيوم';

  @override
  String get khatmExplanation =>
      'اقرأ القرآن كاملًا قبل تاريخ تختاره. يتكيّف ورد اليوم مع قراءتك: إن سبقتَ خفّ ما بعده.';

  @override
  String get khatmFinishIn => 'أتمّها في';

  @override
  String khatmDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يوم',
      many: '$days يومًا',
      few: '$days أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get khatmJuzADay => 'جزء كل يوم';

  @override
  String get khatmPickDate => 'اختر تاريخًا';

  @override
  String get khatmLastDay => 'آخر يوم في الختمة';

  @override
  String get khatmStartAt => 'البداية';

  @override
  String get khatmFromHere => 'من حيث أقرأ';

  @override
  String get khatmFromBeginning => 'من البداية';

  @override
  String khatmPreview(int pages, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: 'نحو $pages صفحة يوميًا',
      many: 'نحو $pages صفحة يوميًا',
      few: 'نحو $pages صفحات يوميًا',
      two: 'نحو صفحتين يوميًا',
      one: 'نحو صفحة واحدة يوميًا',
    );
    return '$_temp0 · تنتهي في $date';
  }

  @override
  String get khatmStart => 'ابدأ الختمة';

  @override
  String khatmPagesRead(int read) {
    return 'قُرئت $read من 604 صفحة';
  }

  @override
  String khatmToday(int read, int target) {
    return 'اليوم: $read من $target صفحة';
  }

  @override
  String khatmDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'بقي $days يوم',
      many: 'بقي $days يومًا',
      few: 'بقيت $days أيام',
      two: 'بقي يومان',
      one: 'اليوم الأخير',
    );
    return '$_temp0';
  }

  @override
  String khatmEnds(String date) {
    return 'تنتهي في $date';
  }

  @override
  String get khatmPastEnd => 'تجاوزتَ تاريخ النهاية';

  @override
  String khatmPagesLeft(int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: 'بقيت $pages صفحة',
      many: 'بقيت $pages صفحة',
      few: 'بقيت $pages صفحات',
      two: 'بقيت صفحتان',
      one: 'بقيت صفحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String khatmContinue(int page) {
    return 'تابع الختمة (الصفحة $page)';
  }

  @override
  String get khatmChangeEnd => 'غيّر تاريخ النهاية';

  @override
  String get khatmStop => 'أوقف هذه الختمة';

  @override
  String get khatmStopTitle => 'إيقاف هذه الختمة؟';

  @override
  String get khatmStopBody => 'ستُنسى الصفحات المقروءة في هذه الخطة. يبقى سجل قراءتك والختمات المكتملة.';

  @override
  String get khatmStopConfirm => 'أوقف';

  @override
  String get khatmSaveFailed => 'تعذّر حفظ خطة الختمة. حاول مجددًا.';

  @override
  String get khatmFinished => 'الختمات المكتملة';

  @override
  String khatmCompletedOn(String date) {
    return 'اكتملت في $date';
  }

  @override
  String khatmInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'في $days يوم',
      many: 'في $days يومًا',
      few: 'في $days أيام',
      two: 'في يومين',
      one: 'في يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get khatmComplete => 'اكتملت الختمة';

  @override
  String get khatmSection => 'الختمة';

  @override
  String khatmCard(int read) {
    return '$read من 604 صفحة';
  }

  @override
  String semKhatmToday(int read, int target) {
    return 'الختمة: قُرئت اليوم $read من $target صفحة';
  }

  @override
  String get addNote => 'أضف ملاحظة';

  @override
  String get editNote => 'عدّل الملاحظة';

  @override
  String noteOn(String reference) {
    return 'ملاحظة على $reference';
  }

  @override
  String get noteHint => 'اكتب ملاحظتك';

  @override
  String get saveNote => 'احفظ';

  @override
  String get deleteNote => 'احذف الملاحظة';

  @override
  String get noteSaved => 'حُفظت الملاحظة';

  @override
  String get noteDeleted => 'حُذفت الملاحظة';

  @override
  String get noteSaveFailed => 'تعذّر حفظ الملاحظة. نصّك ما زال هنا.';

  @override
  String get noteDeleteFailed => 'تعذّر حذف الملاحظة.';

  @override
  String get notes => 'الملاحظات';

  @override
  String get semNote => 'ملاحظة';

  @override
  String notesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملاحظة',
      many: '$count ملاحظة',
      few: '$count ملاحظات',
      two: 'ملاحظتان',
      one: 'ملاحظة واحدة',
      zero: 'الملاحظات',
    );
    return '$_temp0';
  }

  @override
  String get noNotesHint => 'المس آية، ثم «أضف ملاحظة». تظهر ملاحظاتك هنا.';

  @override
  String get reviewTitle => 'هل تُحسب هذه القراءة؟';

  @override
  String get reviewExplanation => 'بقيت هذه الصفحات على الشاشة وقتًا يكفي لقراءتها. ألغِ تحديد ما لم تقرأه.';

  @override
  String reviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'احسب $count صفحة',
      many: 'احسب $count صفحة',
      few: 'احسب $count صفحات',
      two: 'احسب صفحتين',
      one: 'احسب صفحة واحدة',
      zero: 'لا تحسب شيئًا',
    );
    return '$_temp0';
  }

  @override
  String get reviewNotNow => 'ليس الآن';

  @override
  String get reviewDiscard => 'لا تحسبها';

  @override
  String reviewCounted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حُسبت $count صفحة',
      many: 'حُسبت $count صفحة',
      few: 'حُسبت $count صفحات',
      two: 'حُسبت صفحتان',
      one: 'حُسبت صفحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get reviewFailed => 'تعذّر حفظ قراءتك. ما زالت بانتظار التأكيد؛ حاول مجددًا.';

  @override
  String reviewWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صفحة بانتظار الحساب',
      many: '$count صفحة بانتظار الحساب',
      few: '$count صفحات بانتظار الحساب',
      two: 'صفحتان بانتظار الحساب',
      one: 'صفحة واحدة بانتظار الحساب',
    );
    return '$_temp0';
  }

  @override
  String get reviewAction => 'راجِع';

  @override
  String get khatmMap => 'الصفحات المقروءة';

  @override
  String get khatmMapHint => 'المس جزءًا لتحديد صفحاته مقروءة أو غير مقروءة: لتصحيح خطأ، أو لإضافة قراءة من مصحف ورقي.';

  @override
  String semJuzTile(int juz, int read, int total) {
    return 'الجزء $juz، قُرئت $read من $total صفحة';
  }

  @override
  String khatmJuzPages(int first, int last, int read, int total) {
    return 'الصفحات $first–$last · قُرئت $read من $total';
  }

  @override
  String get khatmMarkAllRead => 'حدّد الكل مقروءًا';

  @override
  String get khatmMarkAllUnread => 'حدّد الكل غير مقروء';

  @override
  String get translationAndTafsir => 'الترجمة والتفسير';

  @override
  String get translationAndTafsirDetail => 'معاني كل آية، من ناشرين موثوقين';

  @override
  String get chooseTranslation => 'اختر ترجمة';

  @override
  String get chooseTafsir => 'اختر تفسيرًا';

  @override
  String get chooseTextExplanation => 'يُعرض كل نص كما أصدره ناشره دون تغيير.';

  @override
  String get chooseText => 'اختيار النص';

  @override
  String get textLanguageEn => 'الإنجليزية';

  @override
  String get textLanguageFr => 'الفرنسية';

  @override
  String get textLanguageAr => 'العربية';

  @override
  String inLanguage(String language) {
    return 'باللغة $language';
  }

  @override
  String textSourceLine(String credit, String version) {
    return '$credit · الإصدار $version · QuranEnc.com';
  }

  @override
  String get translationNote => 'الترجمة تنقل معاني القرآن، وليست هي القرآن.';

  @override
  String get footnotes => 'الحواشي';

  @override
  String get previousAyah => 'الآية السابقة';

  @override
  String get nextAyah => 'الآية التالية';

  @override
  String get textLoadFailed => 'تعذّر فتح هذا النص. إعادة تثبيت رفيق تصلح ذلك عادةً.';

  @override
  String get yourReading => 'قراءتك';

  @override
  String readingRun(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم متتالٍ',
      many: '$count يومًا متتاليًا',
      few: '$count أيام متتالية',
      two: 'يومان متتاليان',
      one: 'يوم واحد متتالٍ',
    );
    return '$_temp0';
  }

  @override
  String get readingRunNone => 'اقرأ صفحة اليوم لتبدأ.';

  @override
  String readingBestRun(String days) {
    return 'الأطول: $days على التوالي';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String daysReadThisYear(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم قراءة هذا العام',
      many: '$count يوم قراءة هذا العام',
      few: '$count أيام قراءة هذا العام',
      two: 'يوما قراءة هذا العام',
      one: 'يوم قراءة واحد هذا العام',
      zero: 'لا أيام قراءة هذا العام بعد',
    );
    return '$_temp0';
  }

  @override
  String get pagesThisMonth => 'صفحات هذا الشهر';

  @override
  String get daysThisYear => 'أيام القراءة هذا العام';

  @override
  String dayPages(String day, String pages) {
    return '$day: $pages';
  }

  @override
  String get lastSevenDays => 'آخر 7 أيام';

  @override
  String get chartLess => 'أقل';

  @override
  String get chartMore => 'أكثر';

  @override
  String semReadingGrid(int weeks, String days) {
    return 'مخطط القراءة، آخر $weeks أسبوعًا: $days.';
  }

  @override
  String daysWithReading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم قراءة',
      many: '$count يوم قراءة',
      few: '$count أيام قراءة',
      two: 'يوما قراءة',
      one: 'يوم قراءة واحد',
      zero: 'لا يوم قراءة',
    );
    return '$_temp0';
  }

  @override
  String get consistencyHadith => '«أحبُّ الأعمالِ إلى اللهِ أدومُها وإن قلَّ»';

  @override
  String get consistencyHadithSource => 'متفق عليه';

  @override
  String get dailyReminder => 'تذكير يومي';

  @override
  String dailyReminderDetail(String time) {
    return 'حوالي $time، في الأيام التي لم تقرأ فيها بعد';
  }

  @override
  String get dailyReminderOff => 'إشعار في الأيام التي لم تقرأ فيها بعد';

  @override
  String get reminderTime => 'وقت التذكير';

  @override
  String get reminderOfferTitle => 'تذكير كل يوم؟';

  @override
  String get reminderOfferBody =>
      'يستطيع رفيق أن يذكّرك كل يوم في الوقت الذي تختاره، ولا يذكّرك في الأيام التي قرأت فيها.';

  @override
  String reminderOfferAt(String time) {
    return 'ذكّرني عند $time';
  }

  @override
  String get reminderOtherTime => 'وقت آخر';

  @override
  String reminderSet(String time) {
    return 'ضُبط التذكير عند $time';
  }

  @override
  String get reminderBlocked => 'الإشعارات متوقفة لرفيق. يمكنك تفعيلها من إعدادات الهاتف.';

  @override
  String get reminderChannel => 'تذكير القراءة اليومية';

  @override
  String get reminderTitle => 'وِردك اليومي';

  @override
  String reminderBody(String surah, int page) {
    return 'تابع من $surah، الصفحة $page.';
  }

  @override
  String reminderBodyTarget(String pages, String surah, int page) {
    return '$pages اليوم. تابع من $surah، الصفحة $page.';
  }

  @override
  String goalKhatmToday(String pages) {
    return 'الختمة اليوم: $pages';
  }

  @override
  String get backToNotes => 'العودة إلى الملاحظات';

  @override
  String get backToBookmarks => 'العودة إلى العلامات';

  @override
  String get backToSurahs => 'العودة إلى السور';

  @override
  String get backToKhatm => 'العودة إلى الختمة';

  @override
  String get backToSearch => 'العودة إلى البحث';

  @override
  String get adhkar => 'الأذكار';

  @override
  String get adhkarDetail => 'الصباح والمساء وبعد الصلاة وعند النوم';

  @override
  String adhkarNowDetail(String collection) {
    return 'الآن: $collection';
  }

  @override
  String get adhkarMorning => 'أذكار الصباح';

  @override
  String get adhkarEvening => 'أذكار المساء';

  @override
  String get adhkarPrayer => 'أذكار بعد الصلاة';

  @override
  String get adhkarSleep => 'أذكار النوم';

  @override
  String get adhkarAnytime => 'أذكار في كل وقت';

  @override
  String get adhkarMorningWhen => 'بعد صلاة الفجر';

  @override
  String get adhkarEveningWhen => 'بعد صلاة العصر';

  @override
  String get adhkarPrayerWhen => 'بعد كل صلاة مفروضة';

  @override
  String get adhkarSleepWhen => 'عند النوم';

  @override
  String get adhkarAnytimeWhen => 'أذكار قصيرة لكل وقت';

  @override
  String get adhkarNow => 'الآن';

  @override
  String adhkarProgress(int done, int total) {
    return '$done من $total اليوم';
  }

  @override
  String get adhkarDoneToday => 'أُتمّت اليوم';

  @override
  String get adhkarTapToCount => 'المس الذكر كلما قلته.';

  @override
  String get adhkarStartAgain => 'البدء من جديد';

  @override
  String get adhkarStartedAgain => 'بدأت من جديد';

  @override
  String get adhkarAllDone => 'تمّت. تقبّل الله منك.';

  @override
  String adhkarSources(String first, String second) {
    return '$first و$second';
  }

  @override
  String semDhikrCount(int said, int count) {
    return '$said من $count';
  }

  @override
  String get semDhikrDone => 'تمّ';

  @override
  String get hintDhikrCount => 'العدّ';

  @override
  String get dhikrReminders => 'التذكير بالذكر';

  @override
  String get dhikrRemindersOff => 'ذكر قصير أعلى الشاشة بين حين وآخر، حتى وإن كان رفيق مغلقًا';

  @override
  String dhikrRemindersDetail(String every, String from, String to) {
    return '$every، من $from إلى $to';
  }

  @override
  String dhikrEvery(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'كل $hours ساعة',
      few: 'كل $hours ساعات',
      two: 'كل ساعتين',
      one: 'كل ساعة',
    );
    return '$_temp0';
  }

  @override
  String get dhikrHowOften => 'كم مرة';

  @override
  String get dhikrRemindersSet => 'تم تفعيل التذكير بالذكر';

  @override
  String get dhikrNotificationTitle => 'اذكر الله';

  @override
  String dhikrHowOftenExplanation(String from, String to) {
    return 'ذكر قصير بين $from و$to، في بطاقة صغيرة أعلى يمين الشاشة. تبقى حتى تلمسها. قد يؤخرها أندرويد قليلًا لتوفير البطارية.';
  }

  @override
  String get dhikrOnScreen => 'على الشاشة';

  @override
  String get dhikrOnScreenOn => 'بطاقة صغيرة أعلى يمين الشاشة حتى تلمسها';

  @override
  String get dhikrOnScreenOff => 'غير مسموح: ينتظر كل ذكر في الإشعارات';

  @override
  String get dhikrOnScreenAsk =>
      'يعرض رفيق كل ذكر في بطاقة صغيرة أعلى يمين الشاشة، فوق التطبيقات الأخرى، حتى تلمسها. في الشاشة التالية، ابحث عن رفيق في القائمة واسمح له بالظهور في الأعلى.';

  @override
  String get dhikrUseNotifications => 'استخدام الإشعارات بدلًا من ذلك';

  @override
  String get dhikrShowNow => 'اعرض ذكرًا الآن';

  @override
  String get dhikrTapToClose => 'المس للإغلاق';

  @override
  String get prayerTimes => 'مواقيت الصلاة';

  @override
  String get prayerTimesDetail => 'حيث أنت، مع الأذان';

  @override
  String prayerNext(String prayer, String time) {
    return 'التالية: $prayer، $time';
  }

  @override
  String get prayerFajr => 'الفجر';

  @override
  String get prayerSunrise => 'الشروق';

  @override
  String get prayerDhuhr => 'الظهر';

  @override
  String get prayerAsr => 'العصر';

  @override
  String get prayerMaghrib => 'المغرب';

  @override
  String get prayerIsha => 'العشاء';

  @override
  String get prayerIntroTitle => 'مواقيت الصلاة حيث أنت';

  @override
  String get prayerIntroBody => 'يحسبها رفيق على هاتفك من موضع الشمس. مكانك لا يغادر هاتفك.';

  @override
  String get useMyLocation => 'استخدام موقعي';

  @override
  String get useMyLocationDetail => 'تقريبي، يُقرأ مرة واحدة، ويبقى على هاتفك';

  @override
  String get chooseCity => 'اختيار مدينة';

  @override
  String get prayerNextLabel => 'الصلاة القادمة';

  @override
  String prayerIn(String duration) {
    return 'بعد $duration';
  }

  @override
  String get prayerNow => 'الآن';

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours س $minutes د';
  }

  @override
  String durationHours(int hours) {
    return '$hours س';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes د';
  }

  @override
  String get prayerPlace => 'المكان';

  @override
  String get prayerPlaceLocated => 'من موقعك';

  @override
  String placeAndCountry(String city, String country) {
    return '$city، $country';
  }

  @override
  String get placeTitle => 'مكانك';

  @override
  String get searchCity => 'ابحث عن مدينة';

  @override
  String get placeHelp =>
      'تختلف مواقيت الصلاة باختلاف المكان. استخدم موقعك، أو اكتب اسم مدينتك. في الحالتين يبقى ذلك على هاتفك.';

  @override
  String noCityFound(String query) {
    return 'لا توجد مدينة باسم «$query». جرّب كتابة أخرى، أو مدينة أكبر قريبة.';
  }

  @override
  String get locating => 'جارٍ تحديد موقعك…';

  @override
  String get locationDenied => 'لم يُسمح لرفيق بتحديد الموقع. يمكنك اختيار مدينة بدلًا من ذلك.';

  @override
  String get locationDeniedForever => 'تحديد الموقع متوقف لرفيق. اسمح به من إعدادات الهاتف، أو اختر مدينة.';

  @override
  String get locationServiceOff => 'تحديد الموقع متوقف في هذا الهاتف. فعّله، أو اختر مدينة.';

  @override
  String get locationUnavailable => 'تعذّر تحديد موقعك. حاول بعد قليل، أو اختر مدينة.';

  @override
  String get openSettings => 'فتح الإعدادات';

  @override
  String get prayerNotSaved => 'تعذّر الحفظ. قد تكون ذاكرة الهاتف ممتلئة.';

  @override
  String get prayerUnavailable => 'تعذّر حساب مواقيت الصلاة لهذا المكان.';

  @override
  String get adhan => 'الأذان';

  @override
  String get adhanOffDetail => 'النداء عند كل صلاة، حتى وإن كان رفيق مغلقًا';

  @override
  String get adhanOnDetail => 'المس صلاة في الأعلى لتختار طريقة التنبيه لها';

  @override
  String get adhanSet => 'تم تفعيل الأذان';

  @override
  String get prayerBarGroup => 'شريط الإشعارات';

  @override
  String get prayerBar => 'مواقيت الصلاة في شريط الإشعارات';

  @override
  String get prayerBarDetail => 'صلوات اليوم والوقت المتبقي حتى الصلاة التالية، في متناول يدك دائمًا';

  @override
  String get prayerBarChannel => 'مواقيت الصلاة';

  @override
  String get prayerBarSet => 'مواقيت الصلاة الآن في شريط الإشعارات';

  @override
  String adhanFor(String prayer) {
    return 'أذان $prayer';
  }

  @override
  String get adhanAlertExplanation => 'يتبع الصوت مستوى صوت الإشعارات في الهاتف، ولا يُسمع والهاتف على الوضع الصامت.';

  @override
  String get alertSound => 'أذان';

  @override
  String get alertVibrate => 'اهتزاز';

  @override
  String get alertSilent => 'إشعار صامت';

  @override
  String get alertOff => 'بلا تنبيه';

  @override
  String semAdhanAlert(String alert) {
    return 'الأذان: $alert';
  }

  @override
  String get hintAdhanAlert => 'اختيار طريقة التنبيه';

  @override
  String get adhanSound => 'التسجيل';

  @override
  String get adhanSoundFull => 'الأذان كاملًا';

  @override
  String get adhanSoundTakbir => 'تكبير البداية فقط';

  @override
  String get adhanSoundExplanation =>
      'يستغرق الأذان كاملًا نحو دقيقتين ونصف، وتكبير البداية نصف دقيقة. اسحب الإشعار لإيقافه.';

  @override
  String get adhanTest => 'تجربة الأذان';

  @override
  String get adhanTestDetail => 'يُسمعك إياه الآن كما في وقت الصلاة';

  @override
  String get adhanTestTitle => 'تجربة الأذان';

  @override
  String get adhanTestBody => 'هكذا سيؤذّن رفيق. اسحب للإيقاف.';

  @override
  String get adhanLateTitle => 'قد يتأخر الأذان';

  @override
  String get adhanLateBody =>
      'لا يسمح أندرويد لرفيق بالأذان في دقيقته إلا إذا سُمح له بضبط المنبهات. وإلى ذلك الحين يصل لكل صلاة إشعار صامت قد يتأخر حتى ساعة.';

  @override
  String get adhanAllowAlarms => 'السماح بالمنبهات';

  @override
  String get adhanExactAsk =>
      'خطوة أخيرة: في الشاشة التالية اسمح لرفيق بضبط المنبهات والتذكيرات، ليصل الأذان في دقيقته.';

  @override
  String get continueAction => 'متابعة';

  @override
  String get adhanBlockedTitle => 'الإشعارات متوقفة';

  @override
  String get adhanChannelFull => 'الأذان: كاملًا';

  @override
  String get adhanChannelTakbir => 'الأذان: التكبير فقط';

  @override
  String get adhanChannelVibrate => 'الأذان: اهتزاز';

  @override
  String get adhanChannelSilent => 'الأذان: صامت';

  @override
  String adhanNotificationTitle(String prayer, String time) {
    return '$prayer · $time';
  }

  @override
  String adhanNotificationBody(String place) {
    return 'حان وقت الصلاة · $place';
  }

  @override
  String get adhanRenewTitle => 'افتح رفيق ليستمر الأذان';

  @override
  String get adhanRenewBody => 'يجهّز رفيق الأذان لشهر مقبل. افتحه مرة ليجهّز الشهر التالي.';

  @override
  String get groupCalculation => 'الحساب';

  @override
  String get prayerMethod => 'طريقة الحساب';

  @override
  String get prayerMethodExplanation =>
      'تتبع المساجد جهة بلدها في الفجر والعشاء. يختارها رفيق من مكانك. غيّرها إن كان مسجدك يتبع جهة أخرى.';

  @override
  String methodAutomatic(String method) {
    return 'تلقائي: $method';
  }

  @override
  String get methodMuslimWorldLeague => 'رابطة العالم الإسلامي';

  @override
  String get methodTunisia => 'تونس';

  @override
  String get methodAlgeria => 'الجزائر';

  @override
  String get methodMorocco => 'المغرب';

  @override
  String get methodEgypt => 'مصر';

  @override
  String get methodUmmAlQura => 'أم القرى، مكة المكرمة';

  @override
  String get methodGulf => 'منطقة الخليج';

  @override
  String get methodDubai => 'دبي';

  @override
  String get methodKuwait => 'الكويت';

  @override
  String get methodQatar => 'قطر';

  @override
  String get methodJordan => 'الأردن';

  @override
  String get methodTurkiye => 'تركيا (ديانت)';

  @override
  String get methodFrance => 'فرنسا (UOIF، 12°)';

  @override
  String get methodKarachi => 'كراتشي (باكستان، الهند، بنغلاديش)';

  @override
  String get methodNorthAmerica => 'أمريكا الشمالية (ISNA)';

  @override
  String get methodMoonsighting => 'لجنة رؤية الهلال (Moonsighting)';

  @override
  String get methodSingapore => 'سنغافورة، ماليزيا';

  @override
  String get methodIndonesia => 'إندونيسيا';

  @override
  String get methodRussia => 'روسيا';

  @override
  String get methodPortugal => 'البرتغال';

  @override
  String get methodTehran => 'طهران';

  @override
  String get methodJafari => 'الجعفري';

  @override
  String get asrTime => 'العصر';

  @override
  String get asrExplanation => 'يبدأ العصر حين يصير ظل الشيء مثله، أو مثليه عند الحنفية.';

  @override
  String get asrStandard => 'المالكية والشافعية والحنابلة';

  @override
  String get asrHanafi => 'الحنفية (متأخر)';

  @override
  String get adjustTimes => 'تعديل المواقيت';

  @override
  String get adjustTimesNone => 'كما حُسبت';

  @override
  String adjustTimesSome(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count وقتًا معدَّلًا',
      few: '$count أوقات معدَّلة',
      two: 'وقتان معدَّلان',
      one: 'وقت واحد معدَّل',
    );
    return '$_temp0';
  }

  @override
  String get adjustExplanation => 'أضف دقائق أو أنقصها ليوافق الوقت وقت مسجدك.';

  @override
  String offsetMinutes(String signed) {
    return '$signed د';
  }

  @override
  String semEarlier(String prayer) {
    return '$prayer: أبكر بدقيقة';
  }

  @override
  String semLater(String prayer) {
    return '$prayer: أبعد بدقيقة';
  }

  @override
  String get prayerNote => 'تُحسب على هاتفك. قد يختلف جدول المسجد بدقيقة أو دقيقتين.';

  @override
  String get noticeModelTitle => 'تعذّر تشغيل نموذج التعرّف على التلاوة';

  @override
  String get noticeModelBody =>
      'يتعرّف رفيق على التلاوة على هذا الهاتف، ولم يُحمَّل نموذجه. أغلق التطبيقات الأخرى وحاول مجددًا. وإن تكرّر ذلك فأعد تشغيل الهاتف.';

  @override
  String get noticeModelMissingTitle => 'هذا الإصدار بلا نموذج للتعرّف على التلاوة';

  @override
  String get noticeModelMissingBody =>
      'بُني دونه. ثبّت إصدارًا كاملًا، أو استخدم التعرّف على حاسوب (الإعدادات ← المطوّر).';

  @override
  String get noticeModelDownloadingTitle => 'جارٍ تنزيل نموذج التعرّف على التلاوة';

  @override
  String get noticeModelDownloadingBody =>
      'يجلبه Google Play إلى هذا الهاتف. يمكن بدء وضع التراويح حين يصل، وبقية التطبيق تعمل في الأثناء.';

  @override
  String noticeModelProgress(String done, String total) {
    return '$done من $total ميغابايت';
  }

  @override
  String get noticeModelWifiTitle => 'نموذج التعرّف على التلاوة ينتظر شبكة Wi-Fi';

  @override
  String get noticeModelWifiBody => 'سينزّله Google Play عبر Wi-Fi، ويمكنه أيضًا استخدام بيانات الهاتف الآن.';

  @override
  String get actionUseMobileData => 'استخدام بيانات الهاتف';

  @override
  String get noticeModelReadyTitle => 'نموذج التعرّف على التلاوة جاهز';

  @override
  String get actionStart => 'ابدأ';

  @override
  String get noticeModelFailedTitle => 'تعذّر تنزيل نموذج التعرّف على التلاوة';

  @override
  String get noticeModelFailedNetwork => 'تحقّق من الاتصال بالإنترنت، ثم أعد المحاولة.';

  @override
  String get noticeModelFailedStorage =>
      'يحتاج الهاتف إلى نحو 55 ميغابايت من المساحة الفارغة. أفرغ بعض المساحة، ثم أعد المحاولة.';

  @override
  String get noticeModelFailedNotFromPlay =>
      'لم تُثبَّت هذه النسخة من رفيق من Google Play. ثبّتها من Google Play للحصول على النموذج.';

  @override
  String get noticeModelFailedOther => 'تعذّر على Google Play توفيره. أعد المحاولة بعد قليل.';

  @override
  String warningFellBehind(String seconds) {
    return 'تأخّر الهاتف فتجاوز $seconds ث ليلحق بالإمام.';
  }

  @override
  String get introOffline => 'كل شيء يجري على هذا الهاتف دون إنترنت. لا تُسجَّل التلاوة ولا تُرسَل.';

  @override
  String get useServer => 'التعرّف على حاسوب';

  @override
  String get useServerDetail => 'للتطوير: خادم التعرّف على شبكة Wi-Fi نفسها بدل هذا الهاتف';

  @override
  String get wordHighlight => 'تمييز الكلمة (تجريبي)';

  @override
  String get wordHighlightDetail => 'في وضع التراويح تُميَّز الكلمة المتلوّة ما دام الهاتف متأكدًا منها';

  @override
  String get wordStale => 'إخفاء الكلمة بعد';

  @override
  String wordStaleSeconds(String seconds) {
    return '$seconds ث دون تعرّف جديد';
  }

  @override
  String get duas => 'الأدعية';

  @override
  String get duasDetail => 'للاستغفار والهم والسفر والمرض وغيرها';

  @override
  String duasCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دعاءً',
      few: '$count أدعية',
      two: 'دعاءان',
      one: 'دعاء واحد',
    );
    return '$_temp0';
  }

  @override
  String get duasNone => 'لا أدعية في هذه النسخة من رفيق.';

  @override
  String get myDuas => 'أدعيتي';

  @override
  String get duasByPurpose => 'حسب الحاجة';

  @override
  String get myDuaAdd => 'اكتب دعاءً';

  @override
  String get myDuaAddDetail => 'بكلماتك، ويُحفظ على هذا الهاتف';

  @override
  String get myDuaNew => 'دعاء جديد';

  @override
  String get myDuaEdit => 'تعديل الدعاء';

  @override
  String get myDuaTitleHint => 'العنوان (اختياري)';

  @override
  String get myDuaTextHint => 'اكتب دعاءك';

  @override
  String get myDuaSave => 'حفظ';

  @override
  String get myDuaEditAction => 'تعديل';

  @override
  String get myDuaDelete => 'حذف';

  @override
  String get myDuaDeleted => 'حُذف الدعاء';

  @override
  String get myDuaDiscardTitle => 'تجاهل التعديلات؟';

  @override
  String get myDuaDiscard => 'تجاهل';

  @override
  String get myDuaKeepEditing => 'متابعة الكتابة';

  @override
  String get myDuaNotSaved => 'تعذّر الحفظ على هذا الهاتف. حاول مرة أخرى.';

  @override
  String duaTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مرة',
      few: '$count مرات',
      two: 'مرتين',
      one: 'مرة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get groupData => 'بياناتك';

  @override
  String get backupSave => 'حفظ نسخة احتياطية';

  @override
  String get backupSaveDetail =>
      'العلامات والملاحظات والختمة وسجل القراءة والإعدادات في ملف تحتفظ به: قبل حذف رفيق أو لهاتف جديد';

  @override
  String get backupRestore => 'استعادة نسخة احتياطية';

  @override
  String get backupRestoreDetail => 'من ملف حفظه رفيق';

  @override
  String get backupSaved => 'حُفظت النسخة الاحتياطية';

  @override
  String get backupSaveFailed => 'تعذّر حفظ النسخة الاحتياطية. جرّب مكانًا آخر.';

  @override
  String get backupOpenFailed => 'تعذّرت قراءة هذا الملف.';

  @override
  String get backupNotABackup => 'هذا الملف ليس نسخة احتياطية من رفيق.';

  @override
  String get backupTooNew => 'هذه النسخة من إصدار أحدث من رفيق. حدّث رفيق ثم أعد المحاولة.';

  @override
  String backupRestoreAsk(String date) {
    return 'استعادة نسخة $date؟';
  }

  @override
  String get backupRestoreWarning =>
      'يُستبدل بالنسخة كل ما في رفيق على هذا الهاتف: العلامات والملاحظات والختمة وسجل القراءة والإعدادات.';

  @override
  String get backupRestoreConfirm => 'استعادة';

  @override
  String get backupRestored => 'تمت استعادة النسخة الاحتياطية';

  @override
  String runCelebration(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم متتالٍ. واصل!',
      many: '$count يومًا متتاليًا. واصل!',
      few: '$count أيام متتالية. واصل!',
      two: 'يومان متتاليان. واصل!',
      one: 'يوم واحد متتالٍ. واصل!',
    );
    return '$_temp0';
  }

  @override
  String khatmNumber(int number) {
    return 'ختمتك رقم $number';
  }

  @override
  String get khatmStartAnother => 'ابدأ ختمة أخرى';

  @override
  String khatmFinishedCount(int count) {
    return 'الختمات المكتملة · $count';
  }

  @override
  String get khatmsCompleted => 'الختمات المكتملة';

  @override
  String get khatmsCompletedDetail => 'قراءتك أنت، بخطة الختمة';

  @override
  String get taraweehKhatmAsk => 'هل ختم الإمام القرآن؟';

  @override
  String taraweehKhatmAskBody(String night, String place) {
    return '$night، بلغت التراويح $place. لا تُحسب ختمة التراويح إلا إذا أكّدتها.';
  }

  @override
  String get taraweehKhatmYes => 'نعم، اكتملت الختمة';

  @override
  String get taraweehKhatmNotYet => 'ليس بعد';

  @override
  String get taraweehKhatmSaved => 'حُفظت ختمة التراويح';

  @override
  String get taraweehNightTonight => 'الليلة';

  @override
  String get taraweehNightLast => 'البارحة';

  @override
  String taraweehNightOn(String date) {
    return 'ليلة $date';
  }

  @override
  String get taraweehKhatms => 'ختمات التراويح';

  @override
  String get taraweehKhatmsDetail => 'مع الإمام، كما أكّدتها';

  @override
  String taraweehKhatmsCount(int count) {
    return 'ختمات التراويح · $count';
  }

  @override
  String taraweehKhatmNight(String date) {
    return 'ليلة $date';
  }

  @override
  String get taraweehKhatmSaveFailed => 'تعذّر حفظ إجابتك. حاول مجددًا.';

  @override
  String get notesChannel => 'الكهف ورمضان والتشجيع';

  @override
  String get noteKahfTitle => 'الجمعة: سورة الكهف';

  @override
  String get noteKahfBody => 'المس لفتح سورة الكهف.';

  @override
  String noteRunTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم من القراءة',
      many: '$count يومًا من القراءة',
      few: '$count أيام من القراءة',
      two: 'يومان من القراءة',
      one: 'يوم واحد من القراءة',
    );
    return '$_temp0';
  }

  @override
  String get noteRunBody => 'إن وجدت لحظة هذا المساء، فصفحة واحدة تكفي.';

  @override
  String get noteBackTitle => 'قراءتك بانتظارك';

  @override
  String noteBackBody(String surah, int page) {
    return 'صفحة واحدة تكفي للعودة: $surah، صفحة $page.';
  }

  @override
  String get moreReminders => 'تذكيرات أخرى';

  @override
  String get noteKahfSetting => 'الكهف يوم الجمعة';

  @override
  String get noteKahfDetail => 'كل جمعة في التاسعة صباحًا، مهما كانت التنبيهات الأخرى';

  @override
  String get noteEncouragementSetting => 'تشجيع';

  @override
  String get noteEncouragementDetail => 'أحيانًا عن أيام قراءتك، وكلمة للعودة بعد بضعة أيام';

  @override
  String get notesLimit => 'الكهف كل جمعة، والباقي ضمن القدر المختار أعلاه، لا ليلًا ولا قرب الصلاة.';

  @override
  String get hijriDate => 'التاريخ الهجري';

  @override
  String hijriDateFormat(int day, String month, int year) {
    return '$day $month $year هـ';
  }

  @override
  String get hijriMuharram => 'محرم';

  @override
  String get hijriSafar => 'صفر';

  @override
  String get hijriRabiAwwal => 'ربيع الأول';

  @override
  String get hijriRabiThani => 'ربيع الآخر';

  @override
  String get hijriJumadaUla => 'جمادى الأولى';

  @override
  String get hijriJumadaAkhirah => 'جمادى الآخرة';

  @override
  String get hijriRajab => 'رجب';

  @override
  String get hijriShaban => 'شعبان';

  @override
  String get hijriRamadan => 'رمضان';

  @override
  String get hijriShawwal => 'شوال';

  @override
  String get hijriDhulQidah => 'ذو القعدة';

  @override
  String get hijriDhulHijjah => 'ذو الحجة';

  @override
  String get hijriDateExplanation =>
      'يُحسب على الهاتف، وقد يختلف بيوم أو يومين عن التاريخ المعلن في بلدك. اختر تاريخ اليوم كما أُعلن هناك.';

  @override
  String hijriCalculated(String date) {
    return '$date · بالحساب';
  }

  @override
  String get noteRamadanTitle => 'رمضان على الأبواب';

  @override
  String noteRamadanBody(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يوم',
      many: '$days يومًا',
      few: '$days أيام',
      two: 'يومين',
      one: 'يوم واحد',
    );
    return 'يُتوقع بعد $_temp0، بحسب التاريخ الهجري المحسوب.';
  }

  @override
  String get noteRamadanPlan => 'أتخطط لختمة في الشهر؟';

  @override
  String get noteLastTenTitle => 'العشر الأواخر من رمضان';

  @override
  String get noteLastTenBody => 'تبدأ الليلة، بحسب التاريخ الهجري في الإعدادات.';

  @override
  String get noteRamadanSetting => 'رمضان على الأبواب';

  @override
  String get noteRamadanDetail => 'قبل رمضان بثلاثة أيام، بحسب التاريخ الهجري';

  @override
  String get noteLastTenSetting => 'العشر الأواخر';

  @override
  String get noteLastTenDetail => 'عصر اليوم الذي تسبق ليلته الحادية والعشرين';

  @override
  String get ayahForYouToday => 'آية لك اليوم';

  @override
  String get momentForReflection => 'لحظة تدبّر';

  @override
  String get ayahChannel => 'آية لك اليوم';

  @override
  String get ayahSetting => 'آية لك اليوم';

  @override
  String get ayahDetail => 'مرة في اليوم في وقت عشوائي، آية بالعربية؛ المسها لترى معناها';

  @override
  String get myDay => 'يومي';

  @override
  String get myDayDetail => 'مهامك حول الصلوات';

  @override
  String myDayProgress(int done, int total) {
    return 'أُنجز $done من $total اليوم';
  }

  @override
  String get myDayNothingToday => 'لا شيء مخطط له اليوم';

  @override
  String get myDayAllDone => 'أُنجز كل شيء لليوم';

  @override
  String myDayNext(String title) {
    return 'التالي: $title';
  }

  @override
  String get myDayIntroTitle => 'نظّم يومك حول الصلوات';

  @override
  String get myDayIntroBody =>
      'أضف ما تريد فعله كل يوم: صفحة بعد الفجر، أو أذكار المساء قبل المغرب، أو أمرًا في وقت محدد. علّم كل مهمة عند إنجازها. والتذكير باختيارك، لكل مهمة على حدة.';

  @override
  String get myDayOtherDays => 'أيام أخرى';

  @override
  String get taskAdd => 'إضافة مهمة';

  @override
  String get taskNew => 'مهمة جديدة';

  @override
  String get taskEdit => 'تعديل المهمة';

  @override
  String get taskTitleHint => 'ماذا تريد أن تفعل؟';

  @override
  String get taskSave => 'حفظ';

  @override
  String get taskWhen => 'متى';

  @override
  String get taskAroundPrayer => 'حول صلاة';

  @override
  String get taskAtSetTime => 'في وقت محدد';

  @override
  String get taskPrayer => 'الصلاة';

  @override
  String get taskOffset => 'قبلها أو بعدها';

  @override
  String get taskTime => 'الوقت';

  @override
  String taskTodayAt(String time) {
    return 'اليوم $time';
  }

  @override
  String get taskPrayerNeedsPlace => 'المهام حول الصلاة تحتاج إلى مواقيت الصلاة: حدّد مكانك أولًا.';

  @override
  String get taskSetPlace => 'تحديد مكاني';

  @override
  String get taskNeedsPlaceTitle => 'مواقيت الصلاة مطلوبة';

  @override
  String get taskNeedsPlaceBody => 'المهام حول الصلاة تنتظر تحديد مكانك، بلا تذكير. المهام في وقت محدد تبقى تعمل.';

  @override
  String get taskUnavailable => 'تحتاج إلى مواقيت الصلاة';

  @override
  String get taskRepeat => 'التكرار';

  @override
  String get taskEveryDay => 'كل يوم';

  @override
  String get taskSomeDays => 'في أيام محددة';

  @override
  String get taskOneDay => 'يوم واحد فقط';

  @override
  String get taskDays => 'الأيام';

  @override
  String get taskDay => 'اليوم';

  @override
  String taskOnceOn(String date) {
    return 'مرة واحدة، $date';
  }

  @override
  String get taskRemind => 'ذكّرني';

  @override
  String get taskRemindDetail => 'إشعار في وقتها';

  @override
  String get taskDelete => 'حذف المهمة';

  @override
  String get taskDeleted => 'حُذفت المهمة';

  @override
  String get taskNotSaved => 'تعذّر الحفظ. حاول مرة أخرى.';

  @override
  String taskFull(int max) {
    return 'حتى $max مهمة';
  }

  @override
  String taskAtPrayer(String prayer) {
    return 'عند $prayer';
  }

  @override
  String taskAfterPrayer(int minutes, String prayer) {
    return 'بعد $prayer بـ$minutes د';
  }

  @override
  String taskBeforePrayer(int minutes, String prayer) {
    return 'قبل $prayer بـ$minutes د';
  }

  @override
  String get taskAtPrayerTime => 'عند دخول الوقت';

  @override
  String taskMinutesAfter(int minutes) {
    return 'بعدها بـ$minutes د';
  }

  @override
  String taskMinutesBefore(int minutes) {
    return 'قبلها بـ$minutes د';
  }

  @override
  String get taskChannel => 'تذكيرات يومي';

  @override
  String get taskRemindersLateTitle => 'قد تتأخر التذكيرات';

  @override
  String get taskRemindersLateBody =>
      'لا يسمح أندرويد لرفيق بتذكيرك في الدقيقة نفسها إلا إذا سُمح له بضبط المنبهات. وإلى ذلك الحين قد يتأخر التذكير حتى ساعة.';

  @override
  String get hintEditTask => 'تعديل';

  @override
  String myDayStillToDo(String title) {
    return 'لم يُنجز بعد: $title';
  }

  @override
  String get notifyLog => 'سجلّ التنبيهات';

  @override
  String get notifyLogRowDetail => 'ما آل إليه كل تذكير، محفوظ على هذا الهاتف فقط';

  @override
  String get notifyLogDetail =>
      'ما آل إليه كل تذكير في الأيام الثلاثين الأخيرة: ما ستتعلّم منه التذكيرات. محفوظ على هذا الهاتف فقط.';

  @override
  String get notifyLogEmpty => 'لا شيء بعد.';

  @override
  String get notifyLogLatest => 'الأحدث';

  @override
  String notifyLogCounts(int delivered, int opened, int followed, int shown) {
    return 'وصل $delivered · فُتح $opened · تلاه الفعل $followed · بقي في لوحة الإشعارات $shown';
  }

  @override
  String notifyLogDhikr(int shown, int closed, int opened) {
    return 'ظهر $shown · أُغلقت $closed بطاقة · فُتح $opened';
  }

  @override
  String notifyLogSessions(int count) {
    return 'جلسات القراءة: $count';
  }

  @override
  String get notifyKindReading => 'القراءة اليومية';

  @override
  String get notifyKindNotes => 'التنبيهات';

  @override
  String get notifyKindTasks => 'يومي';

  @override
  String get notifyKindAyah => 'آية لك اليوم';

  @override
  String get notifyKindDhikr => 'الذكر';

  @override
  String get notifyOutcomeFollowed => 'تلاه الفعل';

  @override
  String get notifyOutcomeOpened => 'فُتح';

  @override
  String get notifyOutcomeNone => 'بلا استجابة';

  @override
  String get notifyOutcomeWaiting => 'قيد الانتظار';

  @override
  String get notifyOutcomeDismissed => 'أُزيح';

  @override
  String get notifications => 'الإشعارات';

  @override
  String get notifyPausedShort => 'متوقفة';

  @override
  String get notifyLevelQuestion => 'كم تريد أن يذكّرك رفيق؟';

  @override
  String get notifyLevelMine => 'ما اخترته فقط';

  @override
  String get notifyLevelMineDetail =>
      'الأذان ومهامك والكهف يوم الجمعة والتذكيرات التي فعّلتها. لا تنبيهات أخرى من رفيق.';

  @override
  String get notifyLevelBalanced => 'متوازن';

  @override
  String get notifyLevelBalancedDetail => 'ومعها تنبيه واحد في اليوم على الأكثر من رفيق، لا ليلًا ولا قرب الصلاة.';

  @override
  String get notifyLevelMore => 'أكثر';

  @override
  String get notifyLevelMoreDetail => 'ومعها حتى تنبيهين في اليوم من رفيق، بينهما ساعتان، لا ليلًا ولا قرب الصلاة.';

  @override
  String get pauseAll => 'إيقاف كل التذكيرات مؤقتًا';

  @override
  String get pauseAllDetail => 'ليوم أو بضعة أيام أو حتى تعيد تشغيلها';

  @override
  String get pauseExplanation => 'لا شيء من رفيق حتى ذلك الحين، دون حاجة إلى سبب.';

  @override
  String get pauseDay => 'ليوم واحد';

  @override
  String get pauseThreeDays => 'لثلاثة أيام';

  @override
  String get pauseWeek => 'لأسبوع';

  @override
  String get pauseUntilOn => 'حتى أعيد تشغيلها';

  @override
  String get pauseKeepAdhan => 'إبقاء الأذان';

  @override
  String get pauseKeepAdhanDetail => 'في أوقاته كما ضبطته';

  @override
  String pausedUntil(String when) {
    return 'متوقفة حتى $when';
  }

  @override
  String get pausedIndefinitely => 'متوقفة حتى تعيد تشغيلها';

  @override
  String get pauseAdhanKept => 'الأذان يبقى في أوقاته';

  @override
  String get pauseAdhanToo => 'الأذان متوقف أيضًا';

  @override
  String get resume => 'استئناف';

  @override
  String get remindersResumed => 'عادت التذكيرات';

  @override
  String get remindersPaused => 'التذكيرات متوقفة مؤقتًا';

  @override
  String get notifySetElsewhere => 'تُضبط في مكانها';

  @override
  String get adhanRowDetail => 'تنبيه كل صلاة، في مواقيت الصلاة';

  @override
  String myDayRemindCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة بتذكير',
      many: '$count مهمة بتذكير',
      few: '$count مهام بتذكير',
      two: 'مهمتان بتذكير',
      one: 'مهمة واحدة بتذكير',
      zero: 'لا مهمة بتذكير',
    );
    return '$_temp0';
  }

  @override
  String get phoneNotificationSettings => 'إعدادات إشعارات الهاتف';

  @override
  String get phoneNotificationSettingsDetail => 'الأصوات وقناة كل نوع، في إعدادات أندرويد';

  @override
  String get notifyActionDone => 'تمّ';

  @override
  String get notifyActionLater => 'لاحقًا';

  @override
  String get notifyActionNotToday => 'ليس اليوم';

  @override
  String get myDayWeek => 'هذا الأسبوع';

  @override
  String myDayWeekDone(String day) {
    return '$day: تمّ';
  }

  @override
  String myDayWeekPlanned(String day) {
    return '$day: مقرّر';
  }

  @override
  String get myDayWeekLegend => 'النقطة الممتلئة: تمّ. الفارغة: مقرّر.';

  @override
  String get reminderLastTitle => 'متى شئت';

  @override
  String reminderLastBody(String surah, int page) {
    return 'موضعك محفوظ: $surah، الصفحة $page. لن يذكّرك رفيق مرة أخرى حتى تفتحه.';
  }

  @override
  String welcomeBack(String surah, int page) {
    return 'أهلًا بعودتك. موضعك محفوظ: $surah، الصفحة $page.';
  }

  @override
  String get welcomeBackContinue => 'متابعة';

  @override
  String get ayahAskTitle => 'هل تُبقي آية اليوم؟';

  @override
  String get ayahAskBody =>
      'لم تُفتح منذ أسبوعين، ولا بأس في ذلك. أبقِها إن كنت تحب رؤيتها، أو أوقفها. يمكنك تغيير ذلك لاحقًا من الإعدادات ← الإشعارات.';

  @override
  String get ayahAskKeep => 'إبقاؤها';

  @override
  String get ayahAskOff => 'إيقافها';

  @override
  String get ayahAskOffDone => 'أُوقفت آية اليوم.';

  @override
  String get learnedOfferTitle => 'هل نذكّرك في وقتك المعتاد؟';

  @override
  String learnedOfferClock(String usual, String time) {
    return 'كثيرًا ما تبدأ القراءة نحو $usual. يمكن لرفيق أن يذكّرك قبلها بقليل، في $time، في الأيام التي لم تقرأ فيها بعد.';
  }

  @override
  String learnedOfferPrayer(String usual, String time) {
    return 'كثيرًا ما تبدأ القراءة $usual. يمكن لرفيق أن يذكّرك بدلًا من ذلك $time، في الأيام التي لم تقرأ فيها بعد.';
  }

  @override
  String get learnedOfferYes => 'استعمل هذا الوقت';

  @override
  String learnedOfferNo(String time) {
    return 'أبقِ $time';
  }

  @override
  String get learnedSet => 'سيذكّرك رفيق في وقتك المعتاد.';

  @override
  String reminderLearnedDetail(String time) {
    return 'في وقتك المعتاد، $time، في الأيام التي لم تقرأ فيها بعد';
  }

  @override
  String get learnedTitle => 'ما تعلّمه رفيق';

  @override
  String get learnedRowDetail => 'وقت قراءتك المعتاد. محفوظ على هذا الهاتف فقط';

  @override
  String get learnedIntro => 'لا يتعلّم رفيق إلا من الوقت الذي تبدأ فيه القراءة، على هذا الهاتف. لا يخرج منه شيء.';

  @override
  String get learnedReading => 'وقت قراءتك';

  @override
  String get learnedNotYet => 'ليس بعد: يتعلّم رفيق من نحو أسبوعين من القراءة.';

  @override
  String get learnedUnsteady => 'لا وقت معتاد: أوقات قراءتك تتنوّع، ولا بأس في ذلك.';

  @override
  String learnedHabit(String time) {
    return 'غالبًا نحو $time';
  }

  @override
  String learnedSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'من $count جلسة قراءة',
      many: 'من $count جلسة قراءة',
      few: 'من $count جلسات قراءة',
      two: 'من جلستَي قراءة',
      one: 'من جلسة قراءة واحدة',
      zero: 'لا جلسة قراءة محفوظة',
    );
    return '$_temp0';
  }

  @override
  String get learnedInUse => 'يستعمله تذكيرك';

  @override
  String get learnedRamadan => 'رمضان على حدة';

  @override
  String learnedRamadanCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جلسة من رمضان، لا تُخلط بغيرها',
      many: '$count جلسة من رمضان، لا تُخلط بغيرها',
      few: '$count جلسات من رمضان، لا تُخلط بغيرها',
      two: 'جلستان من رمضان، لا تُخلطان بغيرهما',
      one: 'جلسة واحدة من رمضان، لا تُخلط بغيرها',
      zero: 'أمسياته ليست كالمعتاد: لا يُتعلّم منها شيء',
    );
    return '$_temp0';
  }

  @override
  String get learnedForget => 'انسَ ما تعلّمه رفيق';

  @override
  String get learnedForgetBody => 'تُحذف أوقات قراءتك وما آل إليه كل تذكير. تبقى قراءتك ومهامك وإعداداتك.';

  @override
  String get learnedForgetConfirm => 'انسَ';

  @override
  String get learnedForgotten => 'نُسي ذلك. يبدأ رفيق التعلّم من جديد.';

  @override
  String get wReadingKeptTitle => 'دقائق مع القرآن';

  @override
  String wReadingKeptBody(String surah, int page) {
    return 'موضعك محفوظ: $surah، الصفحة $page.';
  }

  @override
  String get wReadingFewTitle => 'صفحة أو صفحتان';

  @override
  String wReadingFewBody(String surah, int page) {
    return 'تابع من $surah، الصفحة $page. وبضعة أسطر بداية طيبة أيضًا.';
  }

  @override
  String get wReadingEveningTitle => 'قبل أن ينقضي اليوم';

  @override
  String wReadingEveningBody(String surah, int page) {
    return 'صفحة واحدة تكفي: $surah، الصفحة $page.';
  }

  @override
  String get wReadingMorningTitle => 'لبداية اليوم';

  @override
  String wReadingMorningBody(String surah, int page) {
    return '$surah، الصفحة $page، متى وجدت لحظة.';
  }

  @override
  String get wReadingKhatmTitle => 'ختمتك';

  @override
  String wReadingKhatmBody(String surah, String pages, int page) {
    return '$pages اليوم، من $surah، الصفحة $page.';
  }

  @override
  String get wKahfFridayTitle => 'إنه يوم الجمعة';

  @override
  String get wKahfFridayBody => 'سورة الكهف على بُعد لمسة.';

  @override
  String wRamadanPlanTitle(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يوم',
      many: '$days يومًا',
      few: '$days أيام',
      two: 'يومين',
      one: 'يوم واحد',
    );
    return 'رمضان بعد $_temp0';
  }

  @override
  String get wRamadanPlanBody => 'وقت مناسب لتخطيط قراءة الشهر.';

  @override
  String get wRamadanPaceTitle => 'رمضان قادم';

  @override
  String get wRamadanPaceBody => 'خطّط لختمة في الشهر، على مهلك.';

  @override
  String get wLastTenTonightTitle => 'تبدأ العشر الأواخر الليلة';

  @override
  String get wLastTenTonightBody => 'موضعك محفوظ لقراءة الليلة.';

  @override
  String get wLastTenHereTitle => 'الليلة: العشر الأواخر';

  @override
  String get wLastTenHereBody => 'رفيق معك متى أردت القراءة.';

  @override
  String wRunPlaceTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم من القراءة',
      many: '$count يومًا من القراءة',
      few: '$count أيام من القراءة',
      two: 'يومان من القراءة',
      one: 'يوم واحد من القراءة',
    );
    return '$_temp0';
  }

  @override
  String wRunPlaceBody(String surah, int page) {
    return 'موضعك محفوظ: $surah، الصفحة $page.';
  }

  @override
  String wRunWithTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم مع القرآن',
      many: '$count يومًا مع القرآن',
      few: '$count أيام مع القرآن',
      two: 'يومان مع القرآن',
      one: 'يوم واحد مع القرآن',
    );
    return '$_temp0';
  }

  @override
  String get wRunWithBody => 'صفحة هذا المساء، متى ناسبك.';

  @override
  String get wBackKeptTitle => 'موضعك محفوظ';

  @override
  String wBackKeptBody(String surah, int page) {
    return '$surah، الصفحة $page، متى شئت.';
  }

  @override
  String get wBackPickTitle => 'تابع من حيث توقفت';

  @override
  String wBackPickBody(String surah, int page) {
    return '$surah، الصفحة $page. صفحة واحدة بداية حسنة.';
  }

  @override
  String get glanceToday => 'اليوم';

  @override
  String glancePagesToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'صفحة اليوم',
      few: 'صفحات اليوم',
      two: 'صفحتان اليوم',
      one: 'صفحة اليوم',
    );
    return '$_temp0';
  }

  @override
  String glanceFraction(int read, int total) {
    return '$read/$total';
  }

  @override
  String glanceContinue(String surah, int page) {
    return 'تابع · $surah، ص $page';
  }

  @override
  String get glanceOpen => 'افتح رفيق';

  @override
  String get glanceSetPlace => 'حدّد مكانك في رفيق';

  @override
  String glanceTaraweeh(int juz) {
    return 'التراويح · الجزء $juz من 30';
  }

  @override
  String get heartTitle => 'نور اليوم';

  @override
  String get heartStateVeiled => 'محجوب';

  @override
  String get heartStateClearing => 'ينجلي';

  @override
  String get heartStateClear => 'صافٍ';

  @override
  String get heartStateShining => 'ساطع';

  @override
  String get heartStateLuminous => 'منير';

  @override
  String get heartSentenceVeiled => 'النور محجوب، ولا ينطفئ أبدًا.';

  @override
  String get heartSentenceClearing => 'الحجاب ينجلي شيئًا فشيئًا.';

  @override
  String get heartSentenceClear => 'النور صافٍ اليوم.';

  @override
  String get heartSentenceShining => 'النور ساطع اليوم.';

  @override
  String get heartSentenceLuminous => 'النور منير، أدامه الله عليك.';

  @override
  String get heartWelcome => 'أهلًا بعودتك. كان النور في سكونٍ فقط.';

  @override
  String get heartFirstDay => 'من هنا يبدأ نورك، ويزداد بما تسجّله.';

  @override
  String get heartClosing => 'هذا انعكاسٌ لما سجّلته فقط، والله أعلم بما في القلوب.';

  @override
  String get heartTodaysPrayers => 'صلوات اليوم';

  @override
  String heartDayPrayers(String day) {
    return 'صلوات $day';
  }

  @override
  String get heartYesterday => 'أمس';

  @override
  String get heartToday => 'اليوم';

  @override
  String heartFajrBegins(String time) {
    return 'يبدأ الفجر عند $time';
  }

  @override
  String get heartQuran => 'القرآن';

  @override
  String heartPages(int read, int target) {
    return '$read من $target صفحة';
  }

  @override
  String get heartTaraweeh => 'التراويح';

  @override
  String get heartRemembrance => 'الأذكار';

  @override
  String get heartMorning => 'الصباح';

  @override
  String get heartEvening => 'المساء';

  @override
  String get heartLast30 => 'آخر 30 يومًا';

  @override
  String get heartStripFirst => 'ستجتمع أيامك هنا.';

  @override
  String get heartExcused => 'عذرٌ عن الصلاة';

  @override
  String get heartExcusedToday => 'عذرٌ عن الصلاة · اليوم';

  @override
  String get heartExcusedDays => 'عذرٌ عن الصلاة · حتى تُنهيه';

  @override
  String get heartHeld => 'نورك ثابت.';

  @override
  String get heartResume => 'استئناف الصلوات';

  @override
  String get heartExcusedBody => 'يبقى نورك ثابتًا خلال العذر. لا يُطلب أي سبب.';

  @override
  String get heartExcusedSeveral => 'عدة أيام، حتى أُنهيه';

  @override
  String get heartDone => 'تم';

  @override
  String get heartNoPlace => 'حدّد موقعك لعرض مواقيت الصلاة';

  @override
  String get heartNoPlaceCaption => 'دون مواقيت، يمكن تسجيل أي صلاة.';

  @override
  String get heartIntroTitle => 'نورٌ لطيف ليومك';

  @override
  String get heartIntroBody =>
      'يعكس هذا القلب يوم عبادتك. يشرق كلما سجّلت صلواتك وقراءتك للقرآن وأذكارك، ويسكن في الأيام الأهدأ. إنه خاصٌّ بك، ونوره لا ينطفئ.';

  @override
  String get heartBegin => 'ابدأ';

  @override
  String get heartHide => 'إخفاؤه';

  @override
  String get heartIntroNote => 'يمكنك إخفاؤه في أي وقت من الإعدادات.';

  @override
  String get heartSetting => 'إظهار القلب';

  @override
  String get heartSettingDetail => 'في «المزيد»، مع تسجيل الصلوات في المواقيت';

  @override
  String semHeartCard(String state, String list) {
    return 'نور اليوم: $state. المسجّل: $list.';
  }

  @override
  String semHeartCardExcused(String state) {
    return 'نور اليوم: $state.';
  }

  @override
  String get semHeartNone => 'لا شيء بعد';

  @override
  String semHeart(String state, String sentence) {
    return 'نور اليوم: $state. $sentence';
  }

  @override
  String semPrayerNoted(String prayer) {
    return '$prayer، مُسجّلة';
  }

  @override
  String semPrayerNotNoted(String prayer) {
    return '$prayer، غير مسجّلة';
  }

  @override
  String semPrayerNotYet(String prayer) {
    return '$prayer، لم يحن وقتها';
  }

  @override
  String get semHintNote => 'التسجيل';

  @override
  String get semHintUndo => 'التراجع';

  @override
  String semHeartAnnounce(String state) {
    return 'النور الآن $state.';
  }

  @override
  String semHeartStrip(String state) {
    return 'آخر 30 يومًا، نور كل يوم عند نهايته. اليوم: $state.';
  }

  @override
  String get heartCalendarCaption => 'نور كل يوم عند نهايته';

  @override
  String heartDayPrayerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صلاة',
      few: '$count صلوات',
      two: 'صلاتان',
      one: 'صلاة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get heartDayAdhkarMorning => 'أذكار الصباح';

  @override
  String get heartDayAdhkarEvening => 'أذكار المساء';

  @override
  String get heartDayAdhkarBoth => 'أذكار الصباح والمساء';

  @override
  String get heartDayAdhkarOther => 'أذكار';

  @override
  String get heartDayNothing => 'لم يُسجَّل شيء';

  @override
  String get aboutVersion => 'الإصدار';

  @override
  String get aboutFeedback => 'أرسل ملاحظاتك';

  @override
  String get aboutFeedbackDetail => 'سؤال أو خطأ أو فكرة: راسل المطوّر';

  @override
  String aboutFeedbackNoApp(String email) {
    return 'لا يوجد تطبيق بريد على هذا الهاتف. نُسخ العنوان: $email';
  }

  @override
  String get aboutCredits => 'المصادر والشكر';

  @override
  String get aboutCreditsDetail => 'من أين جاء نص القرآن والترجمات والأذكار والبيانات';

  @override
  String get developerShown => 'ظهرت إعدادات المطوّر';

  @override
  String get developerHide => 'إخفاء إعدادات المطوّر';

  @override
  String get privacyContact => 'إذا راسلتَ هذا العنوان، فلا تُستخدم رسالتك إلا للرد عليك.';

  @override
  String get progressTitle => 'تقدّمك';

  @override
  String get chartConsistency => 'المداومة';

  @override
  String get chartReading => 'القراءة';

  @override
  String get chartPrayers => 'الصلاة';

  @override
  String get chartConsistencyCaption => 'صلوات كل يوم وقرآنه وأذكاره، محسوبةً كما يحسبها القلب';

  @override
  String get chartPrayersCaption => 'الصلوات التي سجّلتها كل يوم';

  @override
  String daysWithDeeds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يومًا سُجّل فيها شيء',
      few: '$count أيام سُجّل فيها شيء',
      two: 'يومان سُجّل فيهما شيء',
      one: 'يوم واحد سُجّل فيه شيء',
      zero: 'لا شيء مسجّل',
    );
    return '$_temp0';
  }

  @override
  String semConsistencyGrid(int weeks, String days) {
    return 'مخطط المداومة، آخر $weeks أسبوعًا: $days.';
  }

  @override
  String semPrayersGrid(int weeks, String prayers) {
    return 'مخطط الصلاة، آخر $weeks أسبوعًا: $prayers.';
  }
}
