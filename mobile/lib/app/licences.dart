import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Settings → About → Licences is Flutter's licence page: the packages'
/// licences come by themselves; these are the fonts, data and model the app
/// carries, whose licences ask for their text to travel with them.
const bundledLicences = [
  (['Amiri Quran'], 'assets/fonts/OFL.txt'),
  (['Amiri'], 'assets/fonts/OFL-Amiri.txt'),
  (['Newsreader'], 'assets/fonts/OFL-Newsreader.txt'),
  (['IBM Plex Sans'], 'assets/fonts/OFL-IBMPlexSans.txt'),
  (['IBM Plex Sans Arabic'], 'assets/fonts/OFL-IBMPlexSansArabic.txt'),
  (['Tanzil Quran text'], 'assets/quran/NOTICE.txt'),
  (['GeoNames'], 'assets/places/NOTICE.txt'),
  (['Tarteel whisper-base-ar-quran'], 'assets/licenses/APACHE-2.0.txt'),
];

/// Adds [bundledLicences] to the licence page (read only when it opens).
void registerLicences([AssetBundle? bundle]) {
  LicenseRegistry.addLicense(() async* {
    final assets = bundle ?? rootBundle;
    for (final (packages, path) in bundledLicences) {
      yield LicenseEntryWithLineBreaks(packages, await assets.loadString(path));
    }
  });
}
