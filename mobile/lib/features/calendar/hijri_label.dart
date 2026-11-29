import '../../core/calendar/hijri.dart';
import '../../l10n/l10n.dart';

/// The name of Hijri month [month] (1–12) in the interface language.
String hijriMonthName(AppLocalizations l, int month) => switch (month) {
      1 => l.hijriMuharram,
      2 => l.hijriSafar,
      3 => l.hijriRabiAwwal,
      4 => l.hijriRabiThani,
      5 => l.hijriJumadaUla,
      6 => l.hijriJumadaAkhirah,
      7 => l.hijriRajab,
      8 => l.hijriShaban,
      9 => l.hijriRamadan,
      10 => l.hijriShawwal,
      11 => l.hijriDhulQidah,
      _ => l.hijriDhulHijjah,
    };

/// "18 Jumada al-Akhirah 1448 AH", in the interface language.
String hijriLabel(AppLocalizations l, HijriDate date) =>
    l.hijriDateFormat(date.day, hijriMonthName(l, date.month), date.year);
