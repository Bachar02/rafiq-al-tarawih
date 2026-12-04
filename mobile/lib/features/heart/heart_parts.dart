/// The heart's small parts (PLAN.md §46; `heart-spec.md` §4): the prayer
/// check, the Quran and dhikr marks, the words for the light.
library;

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/prayer/prayer_times.dart';
import '../../data/light.dart';
import '../../l10n/l10n.dart';
import '../prayer/prayer_controller.dart' show prayerName;

String lightStateWord(AppLocalizations l, LightState s) => switch (s) {
      LightState.veiled => l.heartStateVeiled,
      LightState.clearing => l.heartStateClearing,
      LightState.clear => l.heartStateClear,
      LightState.shining => l.heartStateShining,
      LightState.luminous => l.heartStateLuminous,
    };

/// The sentence under the heart: welcome back and the first day come before
/// the state's own.
String lightSentence(AppLocalizations l, LightReading r) {
  if (r.firstDay) return l.heartFirstDay;
  if (r.welcomeBack) return l.heartWelcome;
  return switch (r.state) {
    LightState.veiled => l.heartSentenceVeiled,
    LightState.clearing => l.heartSentenceClearing,
    LightState.clear => l.heartSentenceClear,
    LightState.shining => l.heartSentenceShining,
    LightState.luminous => l.heartSentenceLuminous,
  };
}

/// How far a Quran or dhikr mark is.
enum MarkState { none, partly, done }

/// A prayer's check, as a disc: noted (nur with a check), open (a ring),
/// not yet time (a faint ring, or a dot on Prayer times). Always a 48 dp
/// target; the disc is [disc] wide.
class PrayerCheck extends StatelessWidget {
  const PrayerCheck({
    super.key,
    required this.prayer,
    required this.noted,
    required this.enabled,
    required this.onChanged,
    this.disc = 40,
    this.dotWhenDisabled = false,
  });

  final Prayer prayer;
  final bool noted;
  final bool enabled;
  final ValueChanged<bool>? onChanged;
  final double disc;

  /// Prayer times draws a time not yet come as an 8 dp dot.
  final bool dotWhenDisabled;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final name = prayerName(l, prayer);
    final reduced = RubricMotion.reduced(context);
    final Widget face;
    if (!enabled && !noted && dotWhenDisabled) {
      face = Container(width: 8, height: 8, decoration: BoxDecoration(color: c.hairline, shape: BoxShape.circle));
    } else {
      face = AnimatedContainer(
        duration: reduced ? Duration.zero : HeartParts.fill,
        curve: RubricMotion.standard,
        width: disc,
        height: disc,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: noted ? c.nur : Colors.transparent,
          border: noted ? null : Border.all(color: enabled ? c.inkSecondary : c.hairline, width: 1.5),
        ),
        child: noted ? Center(child: HeartMark.check(color: c.onNur, size: disc >= 40 ? 24 : 16)) : null,
      );
    }
    return Semantics(
      checked: noted,
      enabled: enabled,
      label: noted
          ? l.semPrayerNoted(name)
          : enabled
              ? l.semPrayerNotNoted(name)
              : l.semPrayerNotYet(name),
      onTapHint: enabled ? (noted ? l.semHintUndo : l.semHintNote) : null,
      excludeSemantics: true,
      child: InkResponse(
        onTap: enabled && onChanged != null ? () => onChanged!(!noted) : null,
        radius: 24,
        highlightColor: Colors.transparent,
        splashColor: c.surfaceRaised,
        child: SizedBox.square(dimension: 48, child: Center(child: face)),
      ),
    );
  }
}

abstract final class HeartParts {
  /// A disc's fill or ring changing.
  static const fill = Duration(milliseconds: 320);

  static Color markColor(RafiqColors c, MarkState s) => switch (s) {
        MarkState.none => c.inkRecited,
        MarkState.partly => c.inkSecondary,
        MarkState.done => c.nur,
      };
}

/// The Quran mark (an open book) and the dhikr mark (beads), as drawn in
/// the design: 24-unit strokes, scaled to [size].
class HeartMark extends StatelessWidget {
  const HeartMark.book({super.key, required this.color, this.size = 24}) : _glyph = _Glyph.book;
  const HeartMark.beads({super.key, required this.color, this.size = 24}) : _glyph = _Glyph.beads;
  const HeartMark.check({super.key, required this.color, this.size = 16}) : _glyph = _Glyph.check;

  final _Glyph _glyph;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(size: Size.square(size), painter: _GlyphPainter(_glyph, color)),
      );
}

enum _Glyph { book, beads, check }

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.glyph, this.color);

  final _Glyph glyph;
  final Color color;

  static const strokeWidth = 1.75;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 24;
    canvas.scale(s);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = glyph == _Glyph.check ? 2 : strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    switch (glyph) {
      case _Glyph.book:
        canvas.drawPath(
          Path()
            ..moveTo(3.5, 5.5)
            ..cubicTo(6.3, 4.3, 9.1, 4.3, 12, 6)
            ..cubicTo(14.9, 4.3, 17.7, 4.3, 20.5, 5.5)
            ..lineTo(20.5, 19)
            ..cubicTo(17.7, 17.8, 14.9, 17.8, 12, 19.5)
            ..cubicTo(9.1, 17.8, 6.3, 17.8, 3.5, 19)
            ..close()
            ..moveTo(12, 6)
            ..lineTo(12, 19.5),
          paint,
        );
      case _Glyph.beads:
        for (final (x, y) in [(5.0, 9.0), (8.5, 15.0), (15.5, 15.0), (19.0, 9.0), (12.0, 6.0)]) {
          canvas.drawCircle(Offset(x, y), 2, paint);
        }
      case _Glyph.check:
        canvas.drawPath(
          Path()
            ..moveTo(5.5, 12.5)
            ..lineTo(9.5, 16.5)
            ..lineTo(18.5, 7.5),
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.glyph != glyph || old.color != color;
}
