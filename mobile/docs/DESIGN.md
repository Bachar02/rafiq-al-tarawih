# Rafiq mobile — design

> A Quran reader, opened every day where you stopped reading. During
> Taraweeh, one tap follows the imam live in the same text.

## 1. Scope

**Two experiences, one app** (product decision, PLAN.md §18):
- **The reader (home):** the whole Quran as one continuous text, opened at the personal reading position; Go to
  (surahs, juz, the 604 Madinah-mushaf pages, bookmarks), search (references, pages, juz, surah names, Arabic
  text), bookmarks, notes, a khatm planner, text size, light/dark/system, English, French and Arabic.
- **Taraweeh mode (the signature):** one tap from the reader; the app listens to the imam and marks the ayah
  being recited, with honest uncertainty, corrections and a surah lock.

| In | Not in (by decision, not by omission) |
|---|---|
| Reading, navigation, search, bookmarks, notes, a khatm plan, two independent positions | Accounts, sync, streaks |
| Adhkar and dhikr reminders; prayer times and the adhan, computed on the phone (PLAN.md §25, §26) | A server for prayer times, background location |
| Taraweeh mode, Ḥafṣ only | Other riwāyāt (Qālūn, Warsh) |
| A page *number* for every ayah (page starts) | A facsimile of the printed page (the text flows) |
| Recognition on the phone, offline (PLAN.md §27); the development server as an option | Recording or sending the recitation |

**Recognition runs on the phone** (§4.3): the speech model is bundled, and nothing is recorded or
sent. The development server (`/ws/listen`, `server/src/rafiq_server/listen.py`) stays available
behind the same interface (Settings → Developer). The reader needs nothing but the phone.

## 2. Experience

### 2.1 Principles
1. **The Quran first.** The text is the screen; chrome stays small. The reader opens straight on the
   text, where the user stopped.
2. **One tap to follow.** No setup on the hot path: the reader's Taraweeh button starts listening (after a
   one-time introduction).
3. **Never confidently wrong.** Show nothing rather than a wrong ayah. Uncertainty is
   visible (hollow marker, dimmed number, dashed rule, alternatives), never hidden.
4. **Readable in a dark mosque, at arm's length.** Large Arabic, Taraweeh mode dark by default,
   high contrast, the screen kept awake while listening.
5. **Two positions, never mixed.** The personal reading position is what the user read; the last
   Taraweeh position is where the imam got to. Neither ever writes the other.

### 2.2 Screens

```
┌ Read ─ Surahs ─ Bookmarks ─ (Taraweeh) ─ More ┐   a labelled bar at the bottom of every screen
Read       the Quran (scroll or pages), the place in the bar; the surah name ▾ opens Surahs
Surahs     surahs (filter by name or number), juz, the 604 pages; a choice opens Read there
Bookmarks  Bookmarks | Notes: the khatm card · continue reading · where Taraweeh ended · bookmarks;
           or the notes, newest edit first
Taraweeh   a button, not a tab: the full-screen mode, listening at once (one tap)
More       Khatm planner, Settings, and what is coming (shown, visibly not yet working)
```
`lib/app/home_shell.dart`. The reader stays alive under the other tabs (its place and scroll
survive); the other tabs are rebuilt on each visit so their lists open at the current place. Back
from any tab returns to Read; back from Read leaves the app. Other tabs open places in the reader
through `readerRequestsProvider` (`lib/app/navigation.dart`), never by reaching into its state.

**The way back.** A jump into the reader from somewhere else (a note, a bookmark, the Surahs tab,
a search result, the khatm planner's Continue) says where it came from. The reader then shows a
pill at the foot of the text ("Back to notes", "Back to search", …), and the phone's back button
does the same thing instead of leaving the app. Going back lands where the user was: the Notes
view rather than Bookmarks, the list scrolled where it was, the search with its query and results,
or the khatm planner over the tab it was opened from. If the user only looked (still on the page
the jump landed on), the reading position returns to where it was before; if they read on, the new
place is kept. The way back ends when the user takes it, makes another jump, or leaves the Read
tab. There is one level: a new jump replaces the previous way back.

**Read:**
```
┌───────────────────────────────┐
│ البقرة Al-Baqarah ▾     📖  🔍 │  name ▾ → Surahs · layout · search
│ Juz 1 · Page 21 · Today 4/20  │  where; today's pages (khatm target, or the goal)
│        … ayahs, full ink …  ▌ │  the scrubber: shows while the text moves;
│ ─────── Juz 2 · Page 22 ───── │   drag it, a bubble names page · surah · juz
│ ▮ ayah with a bookmark ribbon │  and a note icon under it when noted
└───────────────────────────────┘
```
- **Tap an ayah:** its sheet: Bookmark / Remove bookmark, Add a note / Edit note, Share, Copy; then Listen, Translation and
  Tafsir, disabled under "Coming soon". The ayah is marked with the `mark` wash while its sheet is open,
  and for two seconds after a jump from search, Surahs or Bookmarks.
- **Press and hold an ayah:** bookmark it (or remove its bookmark) at once, with a light haptic tick
  and Undo. Bookmarked ayahs carry a small ribbon in the margin (in pages, before the ayah).
- **The scrubber:** a handle on the trailing edge, in pages (1..604) so it means the same in both
  layouts. Hidden until the text moves; a page per step while dragged; screen readers get it as a
  slider (ten pages a step).

**Bookmarks:** a segmented control, **Bookmarks | Notes**.
- *Bookmarks:* the khatm card when a plan runs ("72 of 604 pages", today's target, days left; it opens
  the planner), *Continue reading* (the reading position), *Where Taraweeh ended*, then the bookmarks
  with their opening words, place and date. Sort: newest first or Quran order (remembered).
- *Notes:* each note's reference, place, date and first two lines, in the direction the note is
  written. Tap to read there; the trailing button edits it.
- Swipe (or the remove button) deletes, with Undo that restores the item with its own dates; a removal
  that cannot be saved stays in the list and says so.

**More:** Khatm planner, Settings; *Coming soon*: recitation audio, translations, tafsir, Taraweeh
without a computer. Shown where they will live, disabled and labelled "Soon".

**Khatm planner** (More, or the Bookmarks card). One active plan at a time.
- *Start:* finish in 15, 30 ("a juz a day") or 60 days, or by a picked date; start where the reader is
  (page N) or from page 1. A line previews the pace ("About 21 pages a day · ends Dec 3, 2026").
- *Running:* "72 of 604 pages read" with a bar, "Today: 10 of 21 pages", "27 days left · ends Nov 30,
  2026" (or "Past the planned end · 40 pages left"). *Continue khatm (page N)* opens the first unread
  page, reading on from the start page and wrapping round; *Change end date*; *Stop this khatm*, after
  a confirmation. Finished khatms are listed quietly ("Completed Oct 10, 2026 · in 29 days").
- *Today's target adapts:* what was left this morning ÷ the days left (at least one), rounded up.
  Reading ahead lowers tomorrow's target, falling behind raises it, and today's reading never shrinks
  today's target.
- *What counts:* the reading the user counted (*What counts as reading*, below), the same pages as the
  daily goal: one definition of reading. A page counts the first time it is read during the plan;
  reading it again adds nothing, and reading from before the plan began is not part of it. The plan
  keeps the day each page was first read, so a year-long plan does not depend on the reading log.
- *The page map:* under the plan, 30 juz tiles, filled as their pages are read (a bar for a part,
  solid ink when complete). A tile opens its pages, juz by juz as a printed mushaf lists them (juz 3:
  pages 42–61). Each page is a toggle, with *Mark all read* and *Mark all unread*. Marking a page read
  stamps it today. This is where a mistake is fixed, or reading from a paper mushaf is added; it changes
  the khatm only, never the daily log.
- While a plan runs, its target replaces the daily goal in the reader bar. The last page completes the
  plan: the reader says "Khatm complete · in 29 days" once, and the plan moves to the finished list.

**Notes:** one per ayah, from the ayah sheet. The sheet has the reference with *Save* beside it (pinned,
so it stays in view above the keyboard), a field (up to 2,000 characters), and *Delete note* when one
exists; saving an emptied note deletes it. The sheet
saves the note itself and closes only once it is kept: if the save fails, the text stays in the field
and the sheet says so. The field and every list show a note in the direction it is written
(`Bidi.detectRtlDirectionality`): Arabic right to left, French or English left to right, whatever the
interface language. Noted ayahs carry a small note icon in the margin under the bookmark ribbon (in
pages, before the ayah); screen readers hear ", note".

**Two layouts** (Settings → Reading → Layout, and a toggle in the bar on screens 360 dp and wider):
- *Scroll:* the whole Quran as one text (`QuranView`, §2.2b).
- *Pages:* the 604 Madinah-mushaf pages, one per screen, turned like a mushaf (the next page comes
  from the left, in every interface language). Each page holds exactly Tanzil's ayahs for it, flowing
  inline per surah with surah openings where they fall, a running head (surah, juz) and the page number
  in Arabic-Indic digits. The text flows, so a long page scrolls within itself: it is never presented as
  a facsimile. Same taps, sheets, marks and text size as Scroll. Both open at the same reading position
  (in Pages, the page's first ayah).

**Share** (from the ayah sheet): a preview of an image card (the ayah in Amiri Quran, its reference, the
wordmark, in the current theme), then *Share as an image* (rendered from the card at 3×, 1080 px wide)
or *Share as text*.

**What counts as reading** (`features/reader/page_dwell.dart`, `reading_session.dart`), for the daily
goal and the khatm alike, in two steps:
1. *Time on the page.* A page is proposed once it has stayed in view long enough to read it: 0.15 s for
   each word on it, at least 4 s (a full page about 20 s, Al-Fatiha's page about 4 s). Time runs only
   while the reader is in view (the app in the foreground, the Read tab shown, no screen or sheet over
   it) and goes to the page at the top of the text; two visits add up. Flinging or scrubbing past pages
   counts nothing, however far it goes; a jump counts only if the reader then stays and reads.
2. *The user's review.* Proposed pages wait, saved (`reading_pending.v1`), until a session is over: the
   next time the app opens, or when it comes back after 3 minutes or more away. Then a sheet asks
   *Count this reading?* with the pages by day, each a toggle, all on. *Count N pages* counts the ticked
   ones (into the daily log and the khatm) and sets the rest aside; *Don't count these* sets them all
   aside; *Not now* (or dismissing) keeps them waiting. The planner shows "3 pages waiting to be counted
   · Review" meanwhile. If counting cannot be saved, the pages keep waiting and the snackbar says so.
Waiting pages already show in "Today", so the bar moves while reading; the review makes them final.

**Daily reading goal** (Settings → Reading: off, 5, 10, 20, 40 pages). With a goal, the bar's second line ends with
"Today 12/20" (just "12/20" on narrow phones) and a 2 px ink line runs under the bar. No streaks, no
badges. The Pages tab of Go to says where the reader is in the whole Quran ("Page 42 of 604 · 6%").

**Go to:** four tabs, each list opened at the current place; rows of a kind share one height
(measured once from a prototype row) so a 604-row list opens exactly at the current page.
Bookmarks: where Taraweeh ended first, then bookmarks newest first; removing one can be undone.

**Search:** one field. `2:255` (Arabic-Indic digits too), `page 50`, `juz 30`, a bare number (surah,
juz, page), surah names in any language the app knows, Arabic words: matched after the engine's own
`normalize`, so tashkeel, hamza seats and alef forms do not matter. Results in mushaf order, at most
200 shown with the full count.

**Taraweeh mode:** Rubric brand book §6a.
```
┌───────────────────────────────┐
│ ← رفيق                  🔓  ⚙ │  back to reading · wordmark · hint (before following)
│                               │   or surah lock (while following) · settings
│ AYAH                   الضحى  │  position header: numeral (Newsreader) opposite
│ 3        Ad-Duha · 93 · Juz 30│   the surah (Amiri) and its meta line
│ ◆ Following the imam          │  status line: the only place state is put in words
│                               │
│        بِسْمِ ٱللَّهِ ...          │  the same QuranView, live tones: recited ·
│   وَٱلضُّحَىٰ ۝١                 │   current · coming by luminance; cinnabar margin
│ ┃ مَا وَدَّعَكَ ... ۝٣             │   rule + marker on the current ayah
│   ( ◆ Back to the imam · 93:3 )│  only after scrolling/browsing away
│ [notice, when something needs you]
│ Tonight: Juz 7 ×              │  hint chip until the imam is found
│ ▁▂▃ Hearing sound             │  mic level: neutral, never cinnabar
│ (        Stop following      )│  the one control, a full-width pill
└───────────────────────────────┘
```
- **Entering** starts listening at once. The first time only, an introduction sheet says what the mode
  does, that it works on the phone without internet, that it follows Ḥafṣ only, and how to
  correct it; *Not now* leaves following off.
- **Last night:** if a session ended within 36 hours, the juz of the ayah after where it ended is applied
  as a soft hint (PLAN.md §9: a wrong hint costs almost nothing), shown as a chip with
  "Last night ended at …" and removable.
- **Leaving** (back button or gesture) stops following and saves the last Taraweeh position: the imam's
  main position (`anchor`), never Al-Fatiha at a rakʿah. It is also saved a few seconds after each
  change and when the app goes to the background.

**States** (one vocabulary for the status line, the marker and the header; brand book §7).
Precedence, highest first: error → paused → lost → uncertain → No new match yet → Little
sound → Al-Fatiha → Following. Every state differs in marker shape *and* words.

| Source | Status line | Marker | Header |
|---|---|---|---|
| idle | Ready to follow / Not following | — / hollow | — / last position |
| connecting | Connecting… | hollow if a position is held | |
| listening, no position | Listening for the imam | — | — |
| `tracking`, confirmed < 10 s ago | Following the imam | filled | ayah in `ink` |
| ayah 1:x inside another surah | Al-Fatiha | filled | imam's surah and last ayah kept |
| app-inferred: sound, no confirmed update ≥ 10 s | No new match yet | hollow | stays `ink` |
| app-inferred: mic below the quiet level ≥ 10 s | Little sound | hollow | stays `ink` |
| `uncertain` on evidence (rivals, an unconfirmed far jump, a tie) | Not sure | hollow | LAST SURE, dimmed, number held |
| a miss (`evidence: false`: audio that matched no Quran) | the last state with evidence stands | | |
| `lost` | Not matching the Quran | hollow | LAST SURE, dimmed, number held |
| reconnecting (server build) | Reconnecting… | hollow | kept |
| paused / error | (the Notice speaks) | — | kept |
| `pending` | nothing: unconfirmed guesses are never shown | | |

A miss is no news, not doubt: a breath's first word, "āmīn" or a takbīr matches nothing,
and the engine says so (`TrackState.evidence`), so the screen keeps its last verdict
(`ListenState.trackStatus`). Misses confirm nothing either: after 10 s of them, No new match
yet. Four in a row are `lost`.

The 10-second windows and the quiet level (`quietLevel`, `inferredStateAfter` in
`listen_state.dart`) are uncalibrated starting values.

**Notices** (lapis `signal`, icon + words + one action, above the control): microphone
permission, microphone stopped, recognition server unreachable (server build only),
recognition stopped, following paused, and transient engine warnings.

**Sheets:** Tonight's starting point (None / Surah / Juz), Stay on this surah, and
*The imam is here* (tap an ayah). Max 70% of the screen.

**Settings:** grouped rows. Reading (Quran text size with a live 93:3 preview, appearance:
system/light/dark, language: system/English/Français/العربية), Taraweeh (dark during Taraweeh, keep
screen on), Recitation (Ḥafṣ ʿan ʿĀṣim; Qālūn and Warsh not supported), Developer (diagnostics,
*Recognise on a computer*, the on-device benchmark), Recognition server (only while that switch is on:
address, *Test connection*), About.

**Diagnostics (opt-in):** a live transcript feed under the Quran column, for field testing (English only).

### 2.2b The Quran text: `QuranView`
- **One text for both modes.** `lib/features/quran_view/`: the 114 surah headers (Arabic name, meta,
  basmala except 1 and 9) and 6,236 ayahs as one lazily built list. Only what is on screen (plus a small
  cache) exists, so the cost of a frame does not depend on the surah's length (PLAN.md §18, R2).
- **Jumps are exact.** The list is anchored at an item with the two-sliver "center" technique; a jump is a
  re-anchor, constant time, no extent estimation. A jump to a surah opens at its header; to an ayah with a
  division mark, at the mark; otherwise 8 px above the ayah so high marks are never clipped.
- **Positions are measured in scroll space** (the offset that reveals an item minus the current offset),
  never from paint positions, which are a frame stale when a drag ends.
- **No needless rebuilds.** The item delegates are rebuilt only when what the items show changes (text
  size, tones, the marked ayah); a parent rebuild (the Taraweeh screen's 80 ms mic-level updates) rebuilds
  no ayah. Reading tone skips the tone crossfade machinery entirely.
- **Division marks:** a hairline with "Juz 2 · Page 22", "¼ Hizb 1" or "Page 3" before the ayah that
  starts it (Tanzil's page and hizb-quarter starts, PLAN.md §18 R1). Starts only: the text flows.
- **Display text:** at display time only, a no-break space joins each ayah to its end marker and replaces
  the space before each standalone pause mark (`core/text/quran_display.dart`); `quran.json` is never
  changed.
- **Taraweeh follow-scroll:** only when the followed ayah leaves 25–60% of the height; it returns to
  ~38%. A far move (not built) is a cut, not a long scroll. Scrolling by hand detaches following until the
  ayah is back in view or *Back to the imam* is tapped. The followed ayah is the imam's position in the
  surah the controller shows, so an unsure guess or a lock elsewhere never pulls the text.
- **No flicker:** the controller changes surah only on a *confident* result, a user correction, or
  browsing, and not for Al-Fatiha at each rakʿah. An unsure guess never replaces the text or the number.
- **User control:** tap any ayah, then *The imam is here* (the tracker continues from it) or
  *Stay on this surah* (recognition searches only that surah and the next, Al-Fatiha excepted, and the lock
  moves on when the imam is confidently heard in the next one; Undo in the snackbar).
- **Display names:** curated English and French surah names (`assets/data/surah-names.json`, checked row
  by row against `quran.json` at startup); in Arabic, each surah's own name, never shown twice.

### 2.3 Visual language — Rubric
Tokens live in `lib/app/theme.dart` (from the Phase 3 handoff `tokens.json`).
- **Colour:** everything is ink on a dark page (`ground` #100E0C; light theme on paper #F2ECE0).
  **Cinnabar (`rubric`) has one meaning: the imam's current position** — the position marker, the
  current ayah's margin rule and end marker, the Return-to-imam marker. Never errors, the
  microphone, buttons or decoration. Needs-your-action states use lapis (`signal`) with an icon
  and words. Elevation by lightness only; no shadows, no cards around ayahs.
  **Nur (`nur`, a lamp gold: #E6C07B dark, #94621A light) has one meaning too: the heart's light**
  (PLAN.md §46): the heart's inner light and halo, a noted prayer, a completed Quran or dhikr mark.
  Never text, never a button, never anywhere else; its glyph colour is `onNur`.
- **Themes:** the reader follows the phone (system by default; a theme an earlier version saved is
  kept). Taraweeh mode is dark whatever the reader uses, unless *Dark during Taraweeh* is off: a theme
  scoped to its route, carried into screens opened from it, so the reader underneath never changes.
- **Type:** Amiri Quran for Quran text only; Amiri (Arabic) and Newsreader (Latin) for titles and
  the ayah numeral; IBM Plex Sans + IBM Plex Sans Arabic for the interface (Amiri as a last
  fallback for transliteration letters such as ʿ). The Quran text scales 0.85–1.6 with its own
  setting, line height 2.2, justified only when column width ÷ font size ≥ 11.5.
- **The reader's mark:** `mark`, a quiet wash behind one ayah (an open sheet's ayah, a search or bookmark
  just opened). A background only; never the imam's position, which stays cinnabar.
- **Launch:** the Android launch window and the Android 12+ splash show the page colour and the Rafiq
  mark in the theme's ink, day or night; the app icon stays dark in both. (iOS still launches dark.)
- **Accessibility:** tap targets meet 48 dp (Android) and 44 dp (iOS) and every one has a label;
  settings rows are announced as one item with their switch; every main screen lays out at 200% system
  text (checked by `test/accessibility_test.dart`, with text contrast, in both themes).
- **Three languages:** English, French and Arabic, right to left for Arabic (`lib/l10n/`, gen-l10n). Quran
  text is always Arabic and always right to left. Overlines are Latin capitals with letter-spacing; in
  Arabic they have neither (`RubricText.overlineFor`). Interface Arabic falls to IBM Plex Sans Arabic.
- **Motion:** quiet and short. Ayah change: rule and colours crossfade (320 ms); follow-scroll
  600 ms; marker fill 160 ms. Nothing pulses or loops. Reduced motion: scrolls jump.
  **The one exception** (the owner's ask, PLAN.md §47.5): on the heart's screen only, a heart that shines
  (light ≥ 0.7, fully from 0.9) beats slowly (1.00 → 1.025 → 1.00 → 1.015 → 1.00 over 1.2 s, every 4 s)
  and three motes of `nur` turn round its halo once in 9 s. It stops off screen, in the background and
  with reduced motion (a still, fuller halo instead); the More card stays still. Kill switch:
  `--dart-define=HEART_MOTION=false`. Tests and goldens draw it still, at 270 ms into a beat.

## 3. Behavior rules
- **Listening keeps the screen awake** (wakelock). Released on stop.
- **App goes to background:** stop capture and close the session (Android and iOS will
  not keep the mic anyway). On return, show "Paused" with one-tap resume.
- **Network drop while listening:** keep the mic running, reconnect with backoff
  (0.5 s → 8 s, unlimited while the user is listening), keep only the newest 2 s of
  audio. The last ayah stays on screen, marked as reconnecting.
- **Mic denied:** explain why the mic is needed and how to allow it, and offer *Try again*.
- **Speech model cannot start** (memory, storage): say so in plain words and offer *Try again*; a build made without the model says so and points to Settings → Developer.
- **The phone falls behind:** old audio is dropped and a short notice says how much; the screen follows the imam *now*.
- **Server unreachable at start** (development server only): say so and link to server settings.

## 4. Architecture

### 4.1 Layers
```
lib/
  app/        shell (app.dart), routes, theme, providers, shared components
  core/       framework-free logic: models, protocol codec, PCM, backoff, normalize, prayer times
    engine/   the recognition engine in Dart: index, matcher, tracker, VAD, segmenter, listener
  data/       Quran (+ juz/page/hizb lookups), settings, reading store, surah names
  l10n/       ARB strings and the generated localizations
  services/   platform adapters: microphone, on-device and WebSocket recognition, wakelock,
              notifications, location
  features/
    quran_view/  the shared Quran text (BookIndex, QuranView, headers and marks)
    reader/      home: reading position, reading progress, bookmarks, ayah sheet
    bookmarks/   the Bookmarks tab (Bookmarks | Notes)
    khatm/       KhatmController and the planner screen
    notes/       NotesController and the note sheet
    navigate/    Go to         search/   QuranSearch (pure Dart) and its screen
    listen/      Taraweeh mode: ListenController (unchanged), its screen, last Taraweeh position
    settings/
```
Dependencies point downward only. `features` never touches `record` or WebSockets directly; it talks
to the interfaces in §4.2. Everything below `features` is unit-tested without Flutter widgets.

**Persistence** (`data/reading_store.dart`): the reading position, the last Taraweeh position,
bookmarks, notes (`notes.v1`), the reading log (`reading_log.v1`, 400 days, for a year chart later) and
the khatm book (`khatm.v1`: the active plan with each page's first day, grouped by day, and the finished
khatms) are versioned JSON records. A record that cannot be read, whole or in part, is copied aside
(`<key>.unreadable.<time>`) before any write can replace it, and its readable parts are kept; a failed
write is reported, never thrown. Bookmarks, notes and khatm start / change / stop are saved before they
are shown; pages read are saved a moment later and when the app leaves the foreground, and a failed
save stays pending. Preferences stay in `SettingsStore`, which keeps any value
an earlier version stored (a theme saved as dark stays dark).

### 4.2 Seams (the scalability story)
| Interface | Implementation | Later |
|---|---|---|
| `AudioSource`: 16 kHz mono float32 frames + level | `MicAudioSource` (`record` package) | file playback for demos |
| `RecognitionEngine`: audio in, `RecognitionEvent`s out | `OnDeviceRecognitionEngine` (the default), `ServerRecognitionEngine` (development) | a faster model behind the same loader |
| `ReadingStore`: positions, bookmarks, notes, reading log, khatm | `PrefsReadingStore` (shared_preferences) | SQLite, if notes outgrow it |
| `Quran` | bundled `assets/quran/quran.json` | |

`ListenController` (a Riverpod `Notifier`) is a state machine over those
interfaces. Tests drive it with fakes.

### 4.3 Recognition on the phone
The default engine runs everything on the phone, offline (PLAN.md §27):
```
mic (UI isolate) ─► 250 ms frames ─► recognition isolate:
    Segmenter (energy VAD) ─► Whisper (sherpa-onnx, 2 threads) ─► Tracker ─► events back
```
- **The engine in Dart** (`lib/core/engine/`) is a port of the Python engine (`engine/src/rafiq/`):
  normalize, index, matcher, tracker, VAD, segmenter, listener. Golden files generated from the
  Python engine (`tools/golden/make_golden.py`: real recorded speech-model output, simulated noisy
  recitation, synthetic audio) must be reproduced exactly; CI checks they are current.
- **One isolate does all the work**, so the reader never stutters. If transcription falls behind,
  the worker merges the waiting audio and transcribes only *now*; past 15 s the oldest is dropped.
- **Partials adapt to the phone:** live previews only while transcription costs under half the
  audio's length (a running average); otherwise finals only, so a slow phone stays current.
- **The model** is bundled in the app (`assets/models/`, 55 MB, not in git:
  `tools/whisper_export/install_model.py`) and copied once to the app's storage, where sherpa-onnx
  opens it by path. A new model version replaces the old copy.

### 4.4 Wire protocol (development server)
Unchanged server protocol (see `listen.py`): binary float32 LE PCM frames at 16 kHz, and
JSON `ready / partial / heard / warning / done / error`. The client batches audio into
~250 ms frames, tolerates unknown message types and fields (forward compatible), and
treats `error` as fatal and `warning` as informational.

### 4.5 Tech choices
| Concern | Choice | Why |
|---|---|---|
| UI | Flutter (3.47, Dart 3.13) | one codebase for Android and iOS |
| State | flutter_riverpod | testable, no codegen, explicit dependencies |
| Mic | record (PCM16 stream at 16 kHz) | native resampling, Android and iOS |
| Speech | sherpa-onnx (Whisper, int8 ONNX) | runs the Quran Whisper on Android and iOS, Flutter bindings |
| Socket | web_socket_channel | development server; wrapped behind `RecognitionEngine` |
| Storage | shared_preferences | settings, positions, bookmarks, notes, khatm (versioned JSON) |
| Strings | flutter_localizations + gen-l10n (intl) | the official stack; generated code committed |
| Screen awake | wakelock_plus | maintained, both platforms |

## 5. Quality bar
- **Unit tests:** protocol codec, PCM, backoff, the Quran and its divisions (binary search against a
  linear scan of every verse), the reading store (unreadable records are kept), the khatm arithmetic
  (adaptive target, overdue, wrap-around, re-reading, a 365-day plan), notes, search, settings,
  `BookIndex` round-trips for all 6,350 items, translations complete in every language.
- **Controller tests:** the full session state machine with fake audio and a fake engine.
- **Engine parity:** the Dart engine reproduces the Python engine's golden files exactly (matcher,
  tracker over 1,500+ steps of real speech-model output, segmenter).
- **Engine integration tests:** `OnDeviceRecognitionEngine` through a real isolate with a scripted
  model (controls, falling behind, failures, cancel); `ServerRecognitionEngine` against a real
  local WebSocket server.
- **On a phone:** `integration_test/ondevice_test.dart` replays real recitations in real time
  through the bundled model and scores them like `eval/audio_bench.py`.
- **Widget tests:** the reader (restore after restart, background save, failed saves, bookmarks, notes,
  copy, search, Go to), the khatm planner (start, continue, change end, stop, the bar and the card,
  completion), the Notes view, Taraweeh mode in every state (auto-start, the introduction once, leaving, both
  positions, last night's hint), `QuranView` (virtualization, jumps, follow, detach), Arabic RTL and
  French, small phones at large text in every language.
- **Golden screenshots** with the real fonts, rendered on Linux (`tool/goldens.sh`): reader, Taraweeh,
  search, Go to, settings, the introduction, the khatm planner, the note sheet, Notes, Arabic and French.
- **Accessibility** (`test/accessibility_test.dart`): Flutter's tap-target, label and contrast
  guidelines on every main screen in both themes, and every screen at 200% system text.
- **Performance:** the R2 budgets on a real phone (`integration_test/`, `tool/perf_report.py`).
- **CI:** `dart format`, `flutter analyze` (strict lints), `flutter test`, and a check that the bundled
  Quran asset matches the data pipeline output.
- **Manual end to end:** emulator with the host microphone, against the real backend.
