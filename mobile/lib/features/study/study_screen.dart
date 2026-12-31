import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/components/choice_sheet.dart';
import '../../app/components/quran_text.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/quran.dart';
import '../../data/study_text.dart';
import '../../l10n/l10n.dart';
import 'study_source_sheet.dart';

/// The meaning of one ayah at a time: the ayah, then its translation, then
/// its tafsir (PLAN.md §53.6: one page, no switching), each exactly as
/// published, with the publisher and version under it.
///
/// Opened for the tafsir ([kind]), the first page scrolls to it once both
/// texts are in. Swipe (or use the buttons) to move to the next or previous
/// ayah, across surahs. The reader underneath does not move: this is a study
/// view, not a second reading position.
class StudyScreen extends ConsumerStatefulWidget {
  const StudyScreen({super.key, required this.verseId, this.kind = StudyKind.translation});

  final int verseId;

  /// Which part the user asked for: the tafsir is scrolled to.
  final StudyKind kind;

  @override
  ConsumerState<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends ConsumerState<StudyScreen> {
  late final PageController _pages = PageController(initialPage: widget.verseId - 1);
  late int _verseId = widget.verseId;

  /// The tafsir asked for has been scrolled to (once, on the first page).
  late bool _focused = widget.kind != StudyKind.tafsir;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _step(int delta) {
    final target = (_verseId + delta).clamp(1, Quran.verseCount);
    if (target == _verseId) return;
    _pages.animateToPage(target - 1, duration: RubricMotion.settle, curve: RubricMotion.standard);
  }

  /// Which text to change, the translation or the tafsir, then the list.
  /// Nothing is ticked: both are shown, neither is "the current one".
  Future<void> _chooseText() async {
    final l = context.l10n;
    final kinds = [
      for (final k in StudyKind.values)
        if (ref.read(studySourceProvider(k)) != null) k,
    ];
    final kind = kinds.length == 1
        ? kinds.single
        : await showChoiceSheet<StudyKind?>(
            context,
            title: l.chooseText,
            options: kinds,
            current: null,
            label: (k) => k == StudyKind.translation ? l.translation : l.tafsir,
            detail: (k) => ref.read(studySourceProvider(k!))?.name(l.localeName),
          );
    if (kind != null && mounted) await chooseStudySource(context, ref, kind);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final quran = ref.watch(quranProvider);
    final names = ref.watch(surahNamesProvider);
    final verse = quran.verse(_verseId);
    final any = ref.watch(studySourceProvider(StudyKind.translation)) != null ||
        ref.watch(studySourceProvider(StudyKind.tafsir)) != null;
    return Scaffold(
      appBar: AppBar(
        // The ayah's reference, compact: a title that changes with every
        // swipe, sized like a sheet title so long surah names fit.
        title: Text(
          '${names.of(verse.surah)} ${verse.surah}:${verse.ayah}',
          style: RubricText.sheetTitle.copyWith(color: context.colors.ink),
        ),
        actions: [
          IconButton(
            tooltip: l.chooseText,
            icon: const Icon(Icons.library_books_outlined),
            onPressed: any ? _chooseText : null,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pages,
              itemCount: Quran.verseCount,
              onPageChanged: (i) => setState(() {
                _verseId = i + 1;
                _focused = true;
              }),
              itemBuilder: (context, i) => _StudyPage(
                verse: quran.verse(i + 1),
                focusTafsir: !_focused && i + 1 == widget.verseId,
                onFocused: () => _focused = true,
              ),
            ),
          ),
          _StepBar(
            onPrevious: _verseId > 1 ? () => _step(-1) : null,
            onNext: _verseId < Quran.verseCount ? () => _step(1) : null,
          ),
        ],
      ),
    );
  }
}

/// One ayah, its translation and its tafsir, scrolling as one column.
class _StudyPage extends ConsumerStatefulWidget {
  const _StudyPage({required this.verse, required this.focusTafsir, required this.onFocused});

  final Verse verse;

  /// Scroll to the tafsir once both texts are in, then say so.
  final bool focusTafsir;
  final VoidCallback onFocused;

  @override
  ConsumerState<_StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends ConsumerState<_StudyPage> {
  final _tafsirKey = GlobalKey();
  bool _scrolled = false;

  void _focus(bool ready) {
    if (!widget.focusTafsir || _scrolled || !ready) return;
    _scrolled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _tafsirKey.currentContext;
      if (target == null || !target.mounted) return;
      Scrollable.ensureVisible(target, duration: RubricMotion.settle, curve: RubricMotion.standard);
      widget.onFocused();
    });
  }

  @override
  Widget build(BuildContext context) {
    final scale = ref.watch(settingsProvider.select((s) => s.textScale));
    final c = context.colors;
    final l = context.l10n;
    final verse = widget.verse;
    final parts = [
      for (final kind in StudyKind.values)
        if (ref.watch(studySourceProvider(kind)) case final source?)
          (kind, source, ref.watch(studyTextProvider(source.key))),
    ];
    // Both texts in (or failed): the tafsir's place is final.
    _focus(parts.every((p) => !p.$3.isLoading));
    // A column, not a lazy list: the tafsir must be laid out to be scrolled
    // to, and one ayah's texts are short enough to build at once.
    return SelectionArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(RubricSpace.gutter, RubricSpace.s4, RubricSpace.gutter, RubricSpace.s8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AyahBlock(
              verse: verse,
              tone: AyahTone.reading,
              // Smaller than the reader's column: the meaning is what this
              // view is for, and it should start on the first screen.
              fontSize: 22 * scale,
              justify: false,
            ),
            for (final (kind, source, text) in parts) ...[
              Divider(height: RubricSpace.s8, color: c.hairline),
              Text(
                key: kind == StudyKind.tafsir ? _tafsirKey : null,
                (kind == StudyKind.translation ? l.translation : l.tafsir).toUpperCase(),
                style: RubricText.overlineFor(context).copyWith(color: c.inkSecondary),
              ),
              const SizedBox(height: RubricSpace.s3),
              text.when(
                data: (t) => StudyAyahText(source: source, ayah: t.ayah(verse.id)),
                loading: () => const Padding(
                  padding: EdgeInsets.all(RubricSpace.s8),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, __) => Text(l.textLoadFailed, style: RubricText.label.copyWith(color: c.inkSecondary)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A translation or tafsir of one ayah, its footnotes, and its credit line.
class StudyAyahText extends StatelessWidget {
  const StudyAyahText({super.key, required this.source, required this.ayah});

  final StudySource source;
  final StudyAyah ayah;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final ui = Localizations.localeOf(context).languageCode;
    final arabic = source.language == 'ar';
    final body = arabic
        ? RubricText.labelLgAr.weighted(400).copyWith(fontSize: 18, height: 32 / 18, color: c.ink)
        : RubricText.labelLg.weighted(400).copyWith(height: 27 / 17, color: c.ink);
    final small = (arabic ? RubricText.captionAr : RubricText.caption).copyWith(color: c.inkSecondary);
    final caption = RubricText.caption.copyWith(color: c.inkSecondary);
    final textLocale = Locale(source.language);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (source.language != ui) ...[
          Text(l.inLanguage(textLanguageName(l, source.language)), style: caption),
          const SizedBox(height: RubricSpace.s2),
        ],
        // The text keeps its own direction and language, whatever the
        // interface: an Arabic tafsir reads right to left in English too,
        // and a screen reader pronounces it as Arabic.
        Directionality(
          textDirection: source.direction,
          child: Text(ayah.text.trim(), locale: textLocale, style: body),
        ),
        if (ayah.footnotes.trim().isNotEmpty) ...[
          const SizedBox(height: RubricSpace.s4),
          Semantics(
            header: true,
            child: Text(l.footnotes, style: RubricText.label.weighted(500).copyWith(color: c.inkSecondary)),
          ),
          const SizedBox(height: RubricSpace.s1),
          Directionality(
            textDirection: source.direction,
            child: Text(ayah.footnotes.trim(), locale: textLocale, style: small),
          ),
        ],
        const SizedBox(height: RubricSpace.s6),
        Text(source.name(ui), style: RubricText.label.weighted(500).copyWith(color: c.ink)),
        Text(l.textSourceLine(source.credit(ui), source.version), style: caption),
        if (source.kind == StudyKind.translation) ...[
          const SizedBox(height: RubricSpace.s3),
          Text(l.translationNote, style: caption),
        ],
      ],
    );
  }
}

/// The language a text is written in, named in the interface language.
String textLanguageName(AppLocalizations l, String code) => switch (code) {
      'ar' => l.textLanguageAr,
      'fr' => l.textLanguageFr,
      _ => l.textLanguageEn,
    };

class _StepBar extends StatelessWidget {
  const _StepBar({required this.onPrevious, required this.onNext});

  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.hairline))),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: RubricSpace.s2, vertical: RubricSpace.s1),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // arrow_back / arrow_forward mirror in right-to-left layouts,
              // as the page swipe does.
              Flexible(
                child: TextButton.icon(
                  onPressed: onPrevious,
                  icon: const Icon(Icons.arrow_back, size: 20),
                  label: Text(l.previousAyah, overflow: TextOverflow.ellipsis),
                ),
              ),
              Flexible(
                child: TextButton.icon(
                  onPressed: onNext,
                  // Label first, then the arrow pointing onward.
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.arrow_forward, size: 20),
                  label: Text(l.nextAyah, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
