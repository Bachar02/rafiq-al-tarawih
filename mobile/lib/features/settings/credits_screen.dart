import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/study_text.dart';
import '../../l10n/l10n.dart';

/// Settings → About → Sources and credits: where every text and every piece
/// of data comes from, as their licences ask. In English, the way their
/// authors publish them (not translated).
class CreditsScreen extends ConsumerWidget {
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final texts = ref.watch(studyCatalogProvider).sources;
    final entries = [...credits, if (texts.isNotEmpty) textCredit(texts)];
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.aboutCredits)),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(RubricSpace.s4),
          children: [
            for (final (title, body) in entries) ...[
              Padding(
                padding: const EdgeInsets.only(top: RubricSpace.s4, bottom: RubricSpace.s1),
                child: Semantics(
                  header: true,
                  child: Text(title, style: text.titleMedium, textDirection: TextDirection.ltr),
                ),
              ),
              Text(body, style: text.bodyMedium, textDirection: TextDirection.ltr),
            ],
          ],
        ),
      ),
    );
  }
}

/// The sources, each with its licence.
const credits = [
  ('Quran text', 'Tanzil Project (tanzil.net), Uthmani and Simple Clean v1.1, CC BY 3.0.'),
  (
    'Adhkar',
    'Chosen and worded after Hisn al-Muslim by Sa’id ibn Ali ibn Wahf al-Qahtani, with their hadith sources; '
        'English and French meanings written for Rafiq.'
  ),
  (
    'Duas',
    'The hadith duas after Hisn al-Muslim, with their sources, and duas from the Quran; '
        'English and French meanings and transliterations written for Rafiq.'
  ),
  ('Prayer times', 'Computed on the phone with adhan_dart (MIT), after Jean Meeus, Astronomical Algorithms.'),
  ('Towns and countries', 'GeoNames (geonames.org), CC BY 4.0.'),
  (
    'Speech recognition',
    'Tarteel whisper-base-ar-quran, Apache 2.0; run on the phone by sherpa-onnx (k2-fsa), Apache 2.0.'
  ),
  ('Fonts', 'Amiri Quran, Amiri, Newsreader, IBM Plex Sans and IBM Plex Sans Arabic, SIL Open Font License 1.1.'),
];

/// QuranEnc's terms: name the publisher, QuranEnc.com and the version.
(String, String) textCredit(List<StudySource> texts) => (
      'Translations and tafsir',
      'Unchanged, from QuranEnc.com (Encyclopedia of the Noble Quran): '
          '${[for (final t in texts) '${t.name('en')} (${t.credit('en')}), version ${t.version}'].join('; ')}.',
    );
