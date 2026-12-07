# The heart · design spec (Rubric)

A private reflection of the user's day of worship. It has no name: the heart is the label. This spec matches `heart-prototype.html` exactly. Every value in the prototype comes from the formulas below.

Units: **dp** for layout. **vb** means heart viewBox units (0–100). To convert, `dp = vb × size / 100` (at 56 dp, 1 vb = 0.56 dp; at 160 dp, 1 vb = 1.6 dp).

---

## 0. Recommendations

| Decision | Recommendation | Reason |
|---|---|---|
| Colour option | **B: one warm "nur" lamp colour, used only for this light** | With ink only (A), "more light" has to mean more ink in the light theme, so the heart gets darker as it brightens, which reads as staining. Nur brightens in both themes and stays well away from cinnabar. |
| Heart shape | **Geometric heart: two overlapping circles (r 20) joined by two tangent lines to one point, with a half-scale inner contour** | It is built from circles and straight lines only, so it looks restrained and slightly architectural rather than like an emoji. The inner contour gives the "lamp within" without any decoration. |

---

## 1. The heart

### 1.1 Geometry

```
viewBox = "0 0 100 100"     (draw with overflow visible: the halo reaches beyond the box)
HEART   = "M50 88 L17.5 53.77 A20 20 0 1 1 50 31.28 A20 20 0 1 1 82.5 53.77 Z"
```

How it is built (so the path can be checked or rebuilt in Flutter):
- Left lobe: circle centre (32, 40), r 20. Right lobe: circle centre (68, 40), r 20. The lobes overlap, so the top notch sits at (50, 31.28).
- The point is at (50, 88). The sides are tangent lines from the point to each circle, touching at (17.50, 53.77) and (82.50, 53.77).
- Light centre (gradient and halo centre): **(50, 56)**.
- Inner contour: the same path with `translate(50 58) scale(0.5) translate(-50 -58)`.

Flutter: `parseSvgPathData(HEART)` (package `path_drawing`), or build it with `moveTo`/`lineTo`/`arcToPoint(radius: Radius.circular(20), largeArc: true, clockwise: true)`. Scale the canvas by `size / 100`.

### 1.2 Layers (back to front)

| # | Layer | Drawing |
|---|---|---|
| 1 | **Halo** | Circle at (50, 56), radius `haloRadius`, radial gradient of `lamp`: stop 0 → `haloOpacity`, stop 0.55 → `haloOpacity × 0.4`, stop 1 → 0. |
| 2 | Body | HEART filled with `surfaceRaised`. |
| 3 | **Inner light** | HEART filled with a radial gradient of `lamp`, centred at (50, 56), radius `coreRadius` (user space): stop 0 → `coreOpacity`, stop 0.45 → `coreOpacity × 0.55`, stop 1 → 0. |
| 4 | **Veil** | Clipped to HEART. A group at opacity `veilOpacity`, fill `inkRecited`, Gaussian blur with σ = `veilBlur` (vb). Three ellipses: (36−d, 46−d) rx 22 ry 14 · (64+d, 58−d/2) rx 20 ry 13 · (50, 72+d) rx 16 ry 10, where d = `veilDrift`. The cloud parts outward as it thins. |
| 5 | Inner contour | Inner HEART, stroke `lamp` at `innerOpacity`, **1 dp** (non-scaling), round joins. |
| 6 | Outline | HEART, stroke `ink` at `outlineOpacity`, **1.5 dp** (non-scaling), round joins. This keeps the form readable at every value. |

Flutter notes: for the veil, use `canvas.clipPath(heart)` and then `Paint()..maskFilter = MaskFilter.blur(BlurStyle.normal, veilBlur × size/100)` (SVG `stdDeviation` equals Flutter's sigma). Use `RadialGradient` shaders for the halo and inner light. Do not scale stroke widths.

### 1.3 Values as functions of the light value L

```
t              = clamp((L − 0.15) / 0.85, 0, 1)
veilOpacity    = 0.60 × (1 − t)^1.3
veilBlur  (vb) = 6 + 8t
veilDrift (vb) = 4t
outlineOpacity = 0.42 + 0.48t
coreOpacity    = 0.12 + 0.88 × t^0.85
coreRadius(vb) = 22 + 20t
haloOpacity    = 0.32 × t^1.6        (+ brighten boost, §2)
haloRadius(vb) = 38 + 18t
innerOpacity   = 0.10 + 0.30t
```

| L | state | t | veil opacity | veil blur σ (vb) | veil drift | outline α | core α | core radius | halo α | halo radius | inner contour α |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 0.15 | resting | 0.000 | 0.600 | 6.00 | 0.00 | 0.420 | 0.120 | 22.00 | 0.000 | 38.00 | 0.100 |
| 0.30 | gentle | 0.176 | 0.466 | 7.41 | 0.71 | 0.505 | 0.321 | 25.53 | 0.020 | 41.18 | 0.153 |
| 0.50 | growing | 0.412 | 0.301 | 9.29 | 1.65 | 0.618 | 0.534 | 30.24 | 0.077 | 45.41 | 0.224 |
| 0.70 | bright | 0.647 | 0.155 | 11.18 | 2.59 | 0.731 | 0.728 | 34.94 | 0.159 | 49.65 | 0.294 |
| 0.90 | radiant | 0.882 | 0.037 | 13.06 | 3.53 | 0.844 | 0.911 | 39.65 | 0.262 | 53.88 | 0.365 |
| 1.00 | radiant | 1.000 | 0.000 | 14.00 | 4.00 | 0.900 | 1.000 | 42.00 | 0.320 | 56.00 | 0.400 |

At 0.15 the inner light is still 0.12, so the light never goes out. Only the halo reaches 0.

States (used for words and screen readers): resting < 0.3 ≤ gentle < 0.5 ≤ growing < 0.7 ≤ bright < 0.9 ≤ radiant.

> **Changed 2026-12-04 (PLAN.md §47.3, the owner's set C):** the five states are now **veiled < 0.3 ≤ clearing < 0.5 ≤ clear < 0.7 ≤ shining < 0.9 ≤ luminous**, at the same thresholds. The words and sentences in §8 are replaced by those in `lib/l10n/app_*.arb` (`heartState*`, `heartSentence*`).

> **Changed 2026-12-07 (PLAN.md §52.3, the owner):** luminous is the heart's fullest look. `t = clamp((L − 0.15) / 0.75, 0, 1)`, so the values of the L = 1.00 row are reached at 0.90 and held above it; at 0.30, 0.50 and 0.70, t is now 0.200, 0.467 and 0.733. The motion's strength already reached 1 at 0.90; the calendar's dot is at full strength from luminous.

### 1.4 Sizes

| Place | Heart box | Halo overflow |
|---|---|---|
| More card | 56 × 56 dp | Clipped by the card (the card's 16 dp padding covers it) |
| Heart screen | 160 × 160 dp, 24 dp margin above and below | Unclipped |
| Intro sheet | 96 × 96 dp, 16 above, 32 below, fixed size (no flex shrink) | Unclipped |

---

## 2. Colour

### 2.1 New token: `nur` (option B, recommended)

| Token | Dark | Light | Use |
|---|---|---|---|
| `nur` | **#E6C07B** | **#94621A** | ONLY the heart's light, checked prayer points and controls, completed Quran/dhikr marks. Never text, never anywhere else. |
| `onNur` | #100E0C (ground) | #FFFFFF | Check glyph on a nur fill |

Contrast (WCAG 2.x, computed):

| Pair | Dark | Light | Needed |
|---|---|---|---|
| nur vs ground | 11.18 | 4.44 | 3.0 (non-text) |
| nur vs surface | 10.66 | 4.76 | 3.0 |
| onNur glyph on nur | 11.18 | 5.22 | 3.0 |
| inkSecondary vs surface (hollow ring, captions) | 6.05 | 5.84 | 4.5 |
| inkRecited vs surface (unstarted marks) | 3.11 | 3.41 | 3.0 (non-text) |

Distance from cinnabar: nur hue is about 38° (gold) and cinnabar is about 12° (red-orange), so they cannot be confused. Nur is never paired with red.

`lamp` in the layers above = `nur` (B) or `ink` (A). `onLamp` = `onNur` (B) or `ground` (A).

### 2.2 Existing tokens used

| Token | Dark | Light | Where |
|---|---|---|---|
| ground | #100E0C | #F2ECE0 | page, sheet scrim (at 0.72) |
| surface | #17140F | #F8F4EC | cards |
| surfaceRaised | #1E1A15 | #FFFFFF | heart body, sheets, card pressed state |
| hairline | #2C2721 | #D9D0C0 | dividers, "not yet" points, empty strip cells, sheet grabber |
| ink | #E8E1D2 | #1C1915 | text, heart outline, strip cells, primary pill fill |
| inkSecondary | #9C9384 | #655E53 | sentences under titles, captions, hollow ring, chevrons |
| inkRecited | #6B6358 | #8C8375 | veil, unstarted marks, "not yet" names |
| signal | #93A9D6 | #3D5A99 | the no-location row only (icon + words) |
| cinnabar | — | — | **not used** |

### 2.3 The 30-day strip (ink at rising strength)

| Day's end light | Cell |
|---|---|
| resting (< 0.3) | hairline (a faint cell, never a mark) |
| gentle | ink α 0.42 |
| growing | ink α 0.62 |
| bright | ink α 0.82 |
| radiant | ink α 1.0 |
| before install | no cell (transparent) |

Excused days are drawn like any other day, at the light they held. Nothing marks them.

---

## 3. Type (Rubric styles only)

| Element | Style |
|---|---|
| More title | Newsreader 28/34 (Arabic: Amiri) |
| Intro sheet title | Newsreader 28/34 (Arabic: Amiri), centred |
| Card state word | labelLg 17/24 w500, ink |
| Heart screen sentence | labelLg 17/24 w500, ink, centred, max width 280 dp |
| Section headings ("Today's prayers", "Last 30 days") | overline 12/16 uppercase, letter-spacing 0.08em, inkSecondary (Arabic: no uppercase, no letter-spacing) |
| Prayer names under controls | caption 13/18, inkSecondary (checked: ink; not yet: inkRecited) |
| List row title / value | label 15/22 ink / caption 13/18 inkSecondary |
| Prayer times name and time | labelLg 17/24, weight 400; **next prayer 600** (keep the screen's existing bold if it differs); time uses tabular figures |
| Closing caption | caption 13/18, inkSecondary, centred, max 280 dp |
| Buttons | primary pill labelLg; text buttons label |

Fonts: IBM Plex Sans / IBM Plex Sans Arabic. Numerals: Western digits in all three languages (common in the Maghreb). Switch to Eastern Arabic digits only if the rest of the app does.

---

## 4. Components

### 4.1 More card (above "Your reading")

- Card: surface, radius 12, padding 16, **min-height 88 dp** (it grows with text), width = screen − 2 × 24 gutter, 12 dp gap below it to "Your reading".
- Row: `[heart 56] 16 [column, flex] 16 [chevron 24]`, vertically centred.
- Column: state word (labelLg), 6 dp gap, then the marks row (wraps at large text, row gap 6, column gap 12):
  - **Five prayer points**: 8 dp circles, 6 dp gap. checked = nur fill · passed, unchecked = 1.5 dp inkSecondary ring · not yet = hairline fill · excused = all hairline.
  - **Marks**: book 16 dp, 8 dp gap, beads 16 dp. Colour: nothing yet = inkRecited · partly done = inkSecondary · complete = nur. Quran is complete when pages ≥ target or Taraweeh is noted. Dhikr is complete when morning and evening are both done.
- The whole card is one button (ripple-free, Rubric press: 160 ms to surfaceRaised). Its children are hidden from semantics, and the card carries one label (§7).
- It does not compete with "Your reading": no title, no numbers, a 56 dp heart against a 112 dp ring, and the same surface.

### 4.2 Heart screen

Top to bottom (gutter 24):
1. App bar 64: back button 48 (mirrored in RTL). No visible title; semantic title "Today's light".
2. Hero: 24 top padding, heart 160 (24 above and below), sentence.
3. *(no location only)* signal row, min 48: pin icon 24 + "Set your location…" label, signal colour, 12 gap. It opens location settings.
4. Section head, min 48: overline + text button ("Yesterday" ⇄ "Today", min 48 tall, 12 horizontal padding).
5. **Prayer controls**: 5 buttons, spaced evenly (`spaceBetween`), each min 56 wide: a 48 × 48 target holding a 40 dp disc, 4 dp gap, then the name (caption).
6. Card list (24 above), rows min 56, 16 horizontal padding, 16 gap, hairline dividers:
   - Quran: book 24 · "Quran" / "x of y pages" · chevron → opens the reading screen. Taraweeh noted: value "Taraweeh" + check, and the mark counts as complete.
   - Remembrance: beads 24 · "Remembrance" / "Morning ✓ · Evening" (the done item is in ink with a 16 dp check, the other in inkSecondary) · chevron → opens Adhkar.
7. Section head "Last 30 days"; strip 24 tall, 30 cells with flex 1, 2 dp gap, radius 2, today on the trailing edge; caption line "30 days ago … Today".
8. Card row "Excused from prayer" (calendar icon, inkSecondary) → excused sheet.
9. Closing caption, 32 above.

### 4.3 Prayer control states (heart screen 40 dp disc / Prayer times 24 dp disc)

| State | Visual | Enabled | Tap |
|---|---|---|---|
| checked | lamp fill + check glyph in onLamp (24 / 16 dp) | yes | uncheck: light settles back (320 ms, no boost) |
| passed, unchecked | 1.5 dp inkSecondary ring, empty | yes | check: brighten (600 ms) |
| not yet time | heart screen: 1.5 dp hairline ring, name in inkRecited · Prayer times: 8 dp hairline dot | no (`enabled:false`) | nothing |
| excused | controls replaced by the excused panel | — | — |

Rules: only prayers whose time has started can be checked. With no location, all five can be checked. Undo is a second tap, with no dialog. Before Fajr, the section shows the previous day's five prayers ("Thursday's prayers") with "Fajr begins at 06:13" under them, and the Yesterday button is hidden (those prayers already are yesterday). "Yesterday" switches the five controls to yesterday's prayers for correction. A correction does not play the brighten; the app recomputes the light.

### 4.4 Prayer times row (52 dp)

`[check 48 (pulled −12 into the gutter)] [name … time, flex, tap = adhan sound] [bell 48 (pulled −12)]`
- Sunrise and every non-prayer row keep an empty 48 dp leading slot, so names stay aligned.
- Next prayer: name and time weight 600.
- Two separate targets: the check (checkbox semantics) and the row (opens the adhan sound). The bell keeps its existing behaviour.
- With no location: times show "—", the signal row sits above the list, and all five checks are enabled.
- In RTL everything mirrors: the check is on the right, the bell on the left.

### 4.5 Excused

- Sheet (surfaceRaised, top radius 24, padding 12/24/24, grabber 32 × 4 hairline): title labelLg, body label inkSecondary, radio group (rows 56, 20 dp radio: off = 1.5 ring inkSecondary, on = 6 dp ink ring), primary pill "Done".
- Choices: "Today" (ends at the next Fajr) · "Several days, until I end it".
- Active: the five controls are replaced by a surface card (padding 16, gap 12): "Excused from prayer · today" (labelLg), "Your light is held steady." (label inkSecondary), outlined pill "Resume prayers". The light does not decay while excused. Card points turn hairline. No reason is asked and nothing is stored beyond the date range.

### 4.6 Intro sheet (one time, on by default)

Shown once, the first time More opens after the update. Sheet over a ground scrim at 0.72: grabber, heart 96 at a fixed L 0.62, title, body (label inkSecondary, centred, 12 above, 24 below), primary pill "Begin" (full width, 48 tall, ink fill, ground text, radius 28), text button "Hide it" (sets the Settings switch off), caption "You can hide it anytime in Settings." Dismissing by drag or scrim tap counts as "Begin".

Settings: switch "Show the heart" (default on). When it is off, the card is gone and the Prayer times checks are hidden.

### 4.7 Screen states

| State | Light | Sentence | Prayers | Strip |
|---|---|---|---|---|
| Normal | from the model | the state sentence | today | 30 days |
| Before Fajr | yesterday's end value | the state sentence | "Thursday's prayers" + "Fajr begins at…" | 30 days |
| No location | model | the state sentence | all five checkable + signal row + caption | 30 days |
| First day | 0.15 | first-day sentence | today | only today's cell + "Your days will gather here." |
| Excused | held steady | the state sentence | excused panel | 30 days |
| Welcome back (first open after ≥ 3 days with nothing noted) | model | welcome-back sentence (once, then the state sentence) | today | 30 days |

---

## 5. Motion

Curve everywhere: **cubic(0.2, 0, 0, 1)**. Nothing idles, pulses or loops.

| Event | Animation | Duration |
|---|---|---|
| Prayer checked (heart screen or Prayer times) | **Brighten**: L tweens old → new; at the same time the halo gets `boost = 0.12 × sin(π × p)` (p = linear progress 0→1), so it swells once and returns to its resting value. Then it is still. | **600 ms** |
| Check disc fill / ring | colour and fill change | 320 ms |
| Prayer unchecked (undo / correction) | L tweens back, no boost | 320 ms |
| State word / sentence change | crossfade | 320 ms |
| Press feedback | background → surfaceRaised | 160 ms |
| Sheet in / out | slide from the bottom | 320 ms |
| Light change from other screens (Quran, Adhkar) | applied quietly the next time the card is seen: no brighten | — |

**Reduced motion** (`MediaQuery.disableAnimations` or the app setting): no tween and no boost. The new heart is drawn under the old one and the old one fades out over 320 ms (`AnimatedSwitcher` with `FadeTransition`). Sheets fade instead of sliding. The disc fill is an instant crossfade.

---

## 6. Large text, RTL

- **200% text**: type scales and the layout grows; nothing is truncated. The card grows taller than 88 and the marks row wraps under the state word. On the heart screen, when the text scale is ≥ 1.3 the five prayer controls become a vertical list (rows min 56: disc + name side by side). Screens scroll.
- **RTL (Arabic)**: use `Directionality`. Chevrons and the back arrow mirror. Prayer order runs right to left. The strip's today cell sits on the left (trailing edge). The heart itself is never mirrored (it is symmetrical anyway). Wrap number pairs like "3 / 5" LTR.

---

## 7. Accessibility

- Contrast: see §2.1. Every text pair is ≥ 4.5; every meaningful non-text pair is ≥ 3. State is never shown by colour alone: checked has a glyph, open has a ring, not yet is disabled.
- Targets: all ≥ 48 dp (the card's whole 88 dp; prayer controls 48 × 48 plus the name; rows 52–56).
- Semantics:
  - Card: one button node, label `sr.card` (or `sr.cardExc` when excused). Children excluded.
  - Big heart: an image node, label `sr.heart`. The sentence is excluded (it is inside the label).
  - Prayer controls: `Semantics(checked:, enabled:, label: sr.noted / sr.notNoted / sr.notYet, hint: sr.hintUndo / sr.hintNote)`.
  - Strip: one image node, `sr.strip`. Cells are not focusable.
  - When the state word changes after a check: `SemanticsService.announce(sr.announce)` (polite). Only on a change, not on every check.
  - Bell: button, `sr.alert`.
  - Excused sheet: radio group; the active panel reads as one container.
- Focus order follows reading order. The intro sheet traps focus until it is closed.

---

## 8. Copy (en / fr / ar)

French and Arabic are proposals **for native review**. `{s}` = state word, `{p}` = prayer name, `{list}` = noted prayer names joined with `sr.and`, `{x}/{y}` = pages, `{t}` = time.

Note on the closing caption: "Only God knows the hearts" and «والله أعلم بما في القلوب» are common sayings, not quoted verses. They echo Quranic wording, so check them against your own standard for the no-verses rule.

| key | English | Français (for native review) | العربية (for native review) |
|---|---|---|---|
| state word · resting | Resting | Au repos | في سكون |
| state word · gentle | Gentle | Douce | لطيف |
| state word · growing | Growing | Grandissante | يزداد |
| state word · bright | Bright | Vive | مشرق |
| state word · radiant | Radiant | Rayonnante | متلألئ |
| sentence · resting | The light is resting. It never goes out. | La lumière se repose. Elle ne s’éteint jamais. | النور في سكون، ولا ينطفئ أبدًا. |
| sentence · gentle | A gentle light is gathering. | Une douce lumière se rassemble. | نورٌ لطيف يتجمّع. |
| sentence · growing | The light is growing, little by little. | La lumière grandit, peu à peu. | النور يزداد شيئًا فشيئًا. |
| sentence · bright | The light is bright and clear today. | La lumière est vive et claire aujourd’hui. | النور مشرقٌ صافٍ اليوم. |
| sentence · radiant | The light is radiant. May it stay with you. | La lumière rayonne. Qu’elle reste avec vous. | النور متلألئ، أدامه الله عليك. |
| welcome | Welcome back. The light was only resting. | Bon retour. La lumière ne faisait que se reposer. | أهلًا بعودتك. كان النور في سكونٍ فقط. |
| firstDay | Your light begins here. It grows with what you note. | Votre lumière commence ici. Elle grandit avec ce que vous notez. | من هنا يبدأ نورك، ويزداد بما تسجّله. |
| closing | A reflection of what you noted, nothing more. Only God knows the hearts. | Un reflet de ce que vous avez noté, rien de plus. Dieu seul connaît les cœurs. | هذا انعكاسٌ لما سجّلته فقط، والله أعلم بما في القلوب. |
| todays | Today’s prayers | Prières du jour | صلوات اليوم |
| dayPrayers | Thursday’s prayers | Prières de jeudi | صلوات الخميس |
| yesterday | Yesterday | Hier | أمس |
| today | Today | Aujourd’hui | اليوم |
| fajrBegins | Fajr begins at {t} | Le Fajr commence à {t} | يبدأ الفجر عند {t} |
| quran | Quran | Coran | القرآن |
| pages | {x} of {y} pages | {x} pages sur {y} | {x} من {y} صفحة |
| remem | Remembrance | Dhikr | الأذكار |
| morning | Morning | Matin | الصباح |
| evening | Evening | Soir | المساء |
| last30 | Last 30 days | 30 derniers jours | آخر 30 يومًا |
| ago30 | 30 days ago | Il y a 30 jours | قبل 30 يومًا |
| todayCap | Today | Aujourd’hui | اليوم |
| stripFirst | Your days will gather here. | Vos journées viendront ici. | ستجتمع أيامك هنا. |
| excused | Excused from prayer | Dispense de prière | عذرٌ عن الصلاة |
| excToday | Excused from prayer · today | Dispense de prière · aujourd’hui | عذرٌ عن الصلاة · اليوم |
| excDays | Excused from prayer · until you end it | Dispense de prière · jusqu’à ce que vous l’arrêtiez | عذرٌ عن الصلاة · حتى تُنهيه |
| held | Your light is held steady. | Votre lumière reste stable. | نورك ثابت. |
| resume | Resume prayers | Reprendre les prières | استئناف الصلوات |
| excBody | Your light stays steady while you’re excused. No reason is asked. | Votre lumière reste stable pendant la dispense. Aucune raison n’est demandée. | يبقى نورك ثابتًا خلال العذر. لا يُطلب أي سبب. |
| optToday | Today | Aujourd’hui | اليوم |
| optDays | Several days, until I end it | Plusieurs jours, jusqu’à ce que je l’arrête | عدة أيام، حتى أُنهيه |
| done | Done | Terminé | تم |
| noLoc | Set your location to see prayer times | Définissez votre position pour voir les horaires | حدّد موقعك لعرض مواقيت الصلاة |
| noLocCap | Without prayer times, any prayer can be noted. | Sans horaires, chaque prière peut être notée. | دون مواقيت، يمكن تسجيل أي صلاة. |
| introTitle | A gentle light for your day | Une douce lumière pour votre journée | نورٌ لطيف ليومك |
| introBody | This heart reflects your day of worship. It brightens as you note your prayers, your Quran and your remembrance, and rests on quieter days. It’s private, and its light never goes out. | Ce cœur reflète votre journée d’adoration. Il s’éclaire quand vous notez vos prières, votre Coran et votre dhikr, et se repose les jours plus calmes. Il reste privé, et sa lumière ne s’éteint jamais. | يعكس هذا القلب يوم عبادتك. يشرق كلما سجّلت صلواتك وقراءتك للقرآن وأذكارك، ويسكن في الأيام الأهدأ. إنه خاصٌّ بك، ونوره لا ينطفئ. |
| begin | Begin | Commencer | ابدأ |
| hide | Hide it | Le masquer | إخفاؤه |
| introNote | You can hide it anytime in Settings. | Vous pouvez le masquer à tout moment dans les Réglages. | يمكنك إخفاؤه في أي وقت من الإعدادات. |
| prayer · fajr | Fajr | Fajr | الفجر |
| prayer · sunrise | Sunrise | Chourouq | الشروق |
| prayer · dhuhr | Dhuhr | Dhohr | الظهر |
| prayer · asr | Asr | Asr | العصر |
| prayer · maghrib | Maghrib | Maghrib | المغرب |
| prayer · isha | Isha | Icha | العشاء |
| sr · cardExc | Today’s light: {s}. Opens details. | Lumière du jour : {s}. Ouvre le détail. | نور اليوم: {s}. يفتح التفاصيل. |
| sr · card | Today’s light: {s}. Noted: {list}. Opens details. | Lumière du jour : {s}. Notées : {list}. Ouvre le détail. | نور اليوم: {s}. المسجّل: {list}. يفتح التفاصيل. |
| sr · none | nothing yet | rien pour l’instant | لا شيء بعد |
| sr · heart | Today’s light: {s}. {sent} | Lumière du jour : {s}. {sent} | نور اليوم: {s}. {sent} |
| sr · noted | {p}, noted | {p}, notée | {p}، مُسجّلة |
| sr · notNoted | {p}, not noted | {p}, non notée | {p}، غير مسجّلة |
| sr · notYet | {p}, not yet time | {p}, pas encore l’heure | {p}، لم يحن وقتها |
| sr · hintNote | Double tap to note | Touchez deux fois pour noter | انقر مرتين للتسجيل |
| sr · hintUndo | Double tap to undo | Touchez deux fois pour annuler | انقر مرتين للتراجع |
| sr · announce | The light is now {s}. | La lumière est maintenant {s}. | النور الآن {s}. |
| sr · strip | Last 30 days of light. Today: {s}. | Lumière des 30 derniers jours. Aujourd’hui : {s}. | نور آخر 30 يومًا. اليوم: {s}. |
| sr · back | Back | Retour | رجوع |
| sr · alert | Adhan alert for {p} | Alerte d’adhan pour {p} | تنبيه الأذان لصلاة {p} |
| sr · and |  and  |  et  |  و |

Settings switch: "Show the heart" · « Afficher le cœur » · «إظهار القلب» (for native review).

---

## 9. Prototype note

The prototype adds 0.11 per checked prayer (0.55 / 5) only so the brighten can be shown. The real light value, its quick rise and slow decay, and the 0.15 floor come from your model. The view only draws L.
