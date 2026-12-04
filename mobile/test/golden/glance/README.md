# The glance snapshot, schema v1 (PLAN.md §45.1)

What the app hands the home-screen widget. **Every decision is made in Dart**
(`lib/features/glance/glance_snapshot.dart`); Android (`android/app/src/main/kotlin/app/rafiq/rafiq/glance/`)
only picks today's entry, picks the next prayer by the clock, and draws.
Every text is already in the app's language; Android never formats a number,
a date or a sentence, and never computes a rule (no runs, no targets, no
Ramadan, no prayer times).

The `*.json` files here are written by the Dart builder (`test/features/glance_snapshot_test.dart`
checks them; `UPDATE_GLANCE_FIXTURES=1 flutter test test/features/glance_snapshot_test.dart`
rewrites them) and read by the Kotlin JVM test (`android/app/src/test/.../GlanceSnapshotTest.kt`).
A schema change breaks a test on both sides.

## Top level

| key      | type            | meaning |
|----------|-----------------|---------|
| `v`      | int             | `1`. Android shows the idle face for any other value. |
| `made`   | int             | When it was built, epoch ms. Not compared when deciding whether to rewrite. |
| `locale` | string          | `en`, `fr` or `ar`: the app's language. |
| `dir`    | string          | `ltr` or `rtl`. In `rtl` the bars and the grid run right to left (today on the left), as the app's charts. |
| `place`  | string or null  | The prayer times' place, in the app's language. Null: no place set. |
| `text`   | object          | Fixed texts, below. |
| `idle`   | object          | `{title, detail}`: the neutral face shown past the last day (and, from Android's own strings, before any snapshot). |
| `days`   | array of Day    | Today, then the next 7 days **as if nothing more is read**. 8 entries, consecutive local dates. |

`text`:

| key        | example (en)              | where |
|------------|---------------------------|-------|
| `title`    | `Your reading`            | large widget's heading |
| `week`     | `Last 7 days`             | accessibility of the bars |
| `khatm`    | `Khatm`                   | the khatm bar's label |
| `setPlace` | `Set your place in Rafiq` | the prayer row without a place (tap → Prayer times) |

## Day

| key        | type           | meaning |
|------------|----------------|---------|
| `date`     | string         | `yyyy-mm-dd`, the phone's local date. Android shows the entry whose date is today. |
| `ring`     | Ring           | Today's pages against today's target. |
| `run`      | string         | The run, in the app's words: `7 days in a row` (days read in a row only, PLAN.md §47.9), or `Read a page today to start.` |
| `bars`     | Bars           | The last 7 days ending on `date`. |
| `grid`     | Grid           | 16 weeks ending with `date`'s week. |
| `khatm`    | Khatm or null  | The khatm plan in progress; null without one. |
| `taraweeh` | Taraweeh or null | Only on Ramadan days (and the eve of the first night) once Taraweeh has a place this Ramadan. |
| `prayers`  | array or null  | The 5 called prayers of `date` (no sunrise), in order; null without a place. |
| `continue` | string         | `Continue · Al-Baqarah, p. 42` (tap → the reader at that place). |
| `say`      | string         | What a screen reader says for the whole widget. |

**Ring** `{read, target, center, caption, done}`:
- `target` 0 = no goal: no ring and no track are drawn, only `center` (`3`) and `caption` (`pages today`).
- `target` > 0: a hairline track, an ink arc of `min(read / target, 1)` from twelve o'clock, clockwise
  (also in `rtl`: a ring has no inline end). `done` (read ≥ target): a closed ring with a check mark in the middle
  under the numbers. No confetti, no colour change.
- `read` 0: an empty track; `center` is `Today`, `caption` the target (`5 pages`) or empty.

**Bars** `{pages, levels, labels, goal}`: 7 of each, oldest first, `date` last. A bar's height is
`pages / max(goal, max(pages))` of the bar area (a day with reading at least `barMin`, a day without a `barNone`
stub in the hairline colour); its colour is `levels[i]` (0–4, see `chart_tokens.dart`); the goal (0 = none) is a
hairline across the bars. `labels` are the narrow weekday names (`T`, `F`, …), `date`'s drawn in ink, the others
in ink-secondary.

**Grid** `{weeks, levels, today}`: `weeks` columns (16) of 7 days; `levels` holds `weeks × 7` values,
column by column, each column from the week's first day (as the phone's locale starts the week); `-1` for the days
after `date` (not drawn). `today` is the index of `date`'s cell (drawn with an ink outline). Cells: `cell` 12,
`cellGap` 3, radius `cell / 4`, scaled to fit the width.

**Khatm** `{read, total, text, detail}`: a bar of `read / total` (ink on hairline), `text` `312 / 604` beside the
`text.khatm` label, `detail` under it (`12 days left · ends Mon 15 Dec`).

**Taraweeh** `{juz, of, text}`: a bar of `juz / of` like the khatm's, with `text` (`Taraweeh · juz 12 of 30`).

Both meters fill from the inline start: from the right in `rtl`.

**Prayer** `{name, at, time, next}`: `at` epoch ms; `time` as the phone shows times (`05:42` or `5:42 AM`);
`next` the line used when this is the next prayer (`Next: Fajr, 05:42`).

## What Android decides (only this)

1. **The entry:** the day whose `date` equals the phone's local date. None (before the first, after the last, or
   `v` ≠ 1, or unreadable): the idle face (`idle.title`, `idle.detail`; before any snapshot, Android's own
   `glance_open` string).
2. **The next prayer:** the first prayer of the entry with `at` > now; else the first prayer of the next entry (if
   any); else none. On the large widget it is drawn in ink, weight 500, the others in ink-secondary; the medium
   widget shows its `name` and `time` in ink, bold, then **the one after it** (the second prayer still to come,
   counting the next entry's) in ink-secondary; the small widget shows the next one's `name` and `time` under the
   ring in place of the `run` (PLAN.md §47.4). After the entry's last prayer the next is tomorrow's Fajr and the one
   after it tomorrow's Dhuhr; the large widget's row (today's five) marks none. No countdown. Without `prayers`:
   `text.setPlace` on the medium, the `run` on the small (tap → Prayer times), the place line hidden.
3. **When to redraw:** at `min(next prayer's at, next local midnight)`, one non-waking inexact alarm, re-armed at
   each update and after a reboot.

## Sizes

- **small** (2×2): the ring with `center`/`caption`; under it the next prayer, or the `run` without `prayers`.
- **medium** (4×2): the ring, the bars, the `run`, the next prayer and the one after it, `continue`.
- **large** (4×3 and up): `text.title`, the ring, the bars, the grid, the khatm bar, the 5 prayers with the next
  marked and the `place`, the Taraweeh bar when present, `continue`.

## Taps (fixed; Dart receives `glance:<what>`, never logged as a notification tap)

- the ring, the bars, the grid, the khatm bar: `glance:chart` (the Reading screen)
- `continue` and the idle face: `glance:read` (the reader at the resume place)
- the prayer row or `setPlace`: `glance:prayer` (Prayer times)
