# Plan — Rafiq al-Tarawih

> The imam recites → the phone shows the current Surah:Ayah, live, offline.

## 1. Where we are (review)

**Good:** clear one-feature MVP, engine-first, verified Quran data (31 tests pass), global verse ids make windows and error metrics simple.

**Gaps to fix:**
- No eval data yet, so we can't measure anything. This is the biggest risk.
- Engine is Python, but the app must run **offline on a phone**. We need a plan for that now (see §4).
- No CI.
- Small inconsistency: `.gitignore` says Flutter is Phase 3, the README says Phase 5.

## 2. Tech stack

| Layer | Choice | Why |
|---|---|---|
| Engine (reference) | **Python 3.11**, pytest, ruff | Fast to iterate on |
| Matching | Word index + IDF voting + word-level fuzzy alignment (**rapidfuzz** for edit distance) | Fast (~6 ms), no ML, gives exact spans |
| VAD | **Silero VAD** | Small, accurate, has an ONNX version |
| ASR | **Whisper fine-tuned on Quran** (`tarteel-ai/whisper-base-ar-quran`) | Already knows Quranic Arabic |
| ASR runtime | **faster-whisper** (laptop) → **sherpa-onnx** (phone) | sherpa-onnx runs Whisper + VAD on-device and has Flutter bindings |
| Dev server | **FastAPI** (+ WebSocket for audio in Phase 5) | Serves the playground now, streams phone audio later |
| Playground | One static HTML page, no build step | Try the product in a browser at any stage |
| Mobile | **Flutter**, `record` package for the mic | One codebase for iOS and Android |
| Display text | Tanzil **Uthmani** + KFGQPC Hafs font | The script users expect to see |
| CI | **GitHub Actions**: ruff + pytest + eval on every PR | Catches accuracy regressions |

## 3. How it works

```
mic ─► VAD (cut silence) ─► ASR (2–4 s chunks) ─► normalize text
     ─► match against the Quran index (top-k candidates)
     ─► tracker (picks the most likely position given the previous one)
     ─► UI: Surah:Ayah + highlighted text + confidence
```

- **Normalize:** remove diacritics and tatweel; unify alef forms (أ/إ/آ → ا), ى→ي, ة→ه, and hamza seats. The same function runs on Quran text and on ASR output.
- **Match:** a word n-gram inverted index finds candidate ayahs, then fuzzy alignment scores them. Windows can span ayah boundaries, because the imam crosses them mid-chunk.
- **Track:** an HMM-style beam over verse ids. Transition prior: *stay* or *+1* is very likely, a small jump back (repetition) is likely, and a far jump is rare. Optional seed: "tonight starts at juz N".
- **Confidence:** low confidence → keep showing the last good ayah (dimmed) rather than flickering. When the app recovers, it snaps to the new position.

## 4. On-device strategy (decide now)

Python can't ship inside Flutter. So:
- **Python stays the reference implementation** and is where all experiments happen.
- In Phase 6, port `normalize` + `match` + `track` to **Dart**. It's small, deterministic code with no ML in it.
- **Shared golden test files** (JSON: input → expected output) run against both Python and Dart, so the two can't drift apart.
- The ML parts (VAD + ASR) run through sherpa-onnx, with models exported to ONNX and int8-quantized.

## 5. Phases

| # | Deliverable | Done when |
|---|---|---|
| 0 | Data pipeline ✅ | — |
| 1 ✅ | `normalize` + `match` (text → ayah, no ML) | ≥99% top-1 on clean ayah text, and ≥95% on noisy text fragments (deleted or swapped words) |
| 2 | Eval set + metrics harness | ~10 reciters from EveryAyah, plus ≥2 h of real Taraweeh recordings with ayah timestamps. Harness reports the five metrics below |
| 3 🟡 | ASR baseline (audio → text → ayah), baseline done | Numbers on the eval set; know where it fails |
| 4 🟡 | Tracker (text-level done) | Stability and recovery clearly beat Phase 3 |
| 5 🟡 | Flutter MVP + FastAPI WebSocket (v1 app built) | Works in a real mosque with a laptop nearby |
| 6 | On-device (Dart port + sherpa-onnx) | Fully offline on a mid-range Android phone, latency < 3 s |

## 6. Metrics (from the README)

Ayah accuracy · position error (in ayahs) · wrong jumps per hour · latency · recovery time.
**Phase 6 targets:** ≥90% correct ayah on screen, <1 wrong jump per 20 min, <3 s latency.

## 7. Product decisions (proposed answers)

- **Start point:** automatic detection of surah and ayah is the core feature. The user can optionally name the surah or juz (a soft hint).
- **Pauses / between rak'ahs:** hold the last position. Al-Fatiha (recited every rak'ah) is detected, shown, and then the tracker resumes right after where the last rak'ah ended.
- **Repeats / skips:** handled by the tracker's transition prior.
- **Low confidence:** freeze and dim. Never show a far jump until it's confirmed twice.
- **Can't hear:** show a "listening…" state with a mic-level indicator.

## 8. Risks

- **Mosque acoustics** (echo, loudspeakers, crowd noise). Mitigation: real recordings in the eval set early, plus reverb augmentation.
- **Similar ayahs** (e.g. repeated phrases in Ar-Rahman). Mitigation: the tracker's context does the work here, not the matcher.
- **Audio licensing.** Keep recordings out of git (already gitignored); store only manifests.
- **Phone performance.** Mitigation: whisper-base int8, or fall back to a smaller CTC model.

## 9. Progress (2026-10-28)

**Built:** normalize → matching → tracking, a recitation simulator, a metrics harness, a FastAPI dev server, and the web playground. Also CI with accuracy and detection gates, and 92 tests.

**Detection** (`eval/detection_benchmark.py`): the app opens mid-ayah, anywhere in the Quran, and is told nothing.

| Noise | Found on 1st chunk | Within 3 chunks (~8 s) | First guess wrong |
|---|---|---|---|
| light | 76% | 100% | 0% |
| heavy | 60% | 98% | 0% |

A correct surah or juz hint raises "1st chunk" to about 90% (light) and 80% (heavy). A *wrong* hint costs almost nothing.

**Tracking** (`eval/text_benchmark.py`): 98–99.6% right ayah, ≤0.06 wrong jumps per 100 chunks, including heavy noise with al-Fatiha every rak'ah.

**Findings worth remembering:**
- Tanzil puts the basmala inside ayah 1 of 112 surahs. It's now split out at build time; otherwise it would put 113 copies of the phrase in the index.
- A hypothesis must survive a chunk that doesn't support it. Otherwise one noisy chunk kills the correct position.
- After al-Fatiha, measure the next position from where the imam was before it, never from 1:7.
- Show nothing until the first guess is confident, but don't over-wait. Confirmation during detection must carry real confidence: two copies of the same refrain confirm nothing.
- Truly identical passages (the refrains in Ash-Shu'ara and Ar-Rahman) can't be resolved from text alone, so the app shows the alternatives instead of guessing.

**Next:** Phase 2 (real recordings) and Phase 3 (ASR). Simulated text is kinder than a mosque, so treat these numbers as a floor for catching regressions, not as a promise of real-world accuracy.

## 10. Audio (2026-11-02)

**Built:** `rafiq.asr` (audio → chunks cut at the imam's pauses → Whisper → tracker), a live `/ws/listen` WebSocket, and a 🎤 **Listen** tab (mic or audio file). `eval/audio_check.py` runs real EveryAyah recitations end to end.

**Real audio (Alafasy, app told nothing):**

| Condition | Right ayah | Detected after | Wrong jumps |
|---|---|---|---|
| clean, joined mid-surah | 90–100% | 1–2 chunks | 0 |
| mosque echo (RT60 1.5 s, DRR 0–3 dB) + noise (SNR 15–20) | 91–100% | 1–2 chunks | 0 |
| heavy echo + noise (DRR 0, SNR 15) | 60% | 5 chunks | 0 |

Speech recognition runs at ~0.2× real time on a laptop CPU (about 0.8 s per chunk).

**Findings:**
- Silero VAD treats long tajweed vowels (madd) as "not speech" and cuts mid-word. A loudness VAD with an adaptive noise floor works better for recitation.
- That VAD must also cap its threshold below the loud level. Otherwise listening that starts mid-recitation learns the voice as "noise" and hears nothing.
- The tracker fails safe: with bad audio it waits instead of showing a wrong ayah.

**Biggest lever next:** ASR quality under echo. Options: a larger Quran Whisper (small/turbo), fine-tuning on reverberant audio, or real mosque recordings for the eval set (Phase 2).

## 11. Real-time (2026-11-02)

**Problem:** the screen changed only after the imam *finished* an ayah, so it lagged a whole ayah behind (median 5 s, worst 6.5 s).

**Fixes:**
- **Live partials:** about every 0.5 s mid-breath, the words so far are transcribed and *previewed* by the tracker. Only the final transcript at the pause is committed, so nothing is counted twice.
- **Upcoming ayah:** when an ayah is recited to its end, the screen moves to the next one as soon as the imam pauses. After al-Fatiha, it moves back to where he left off.
- **Catch-up:** if speech recognition falls behind, the server merges the waiting audio and transcribes only *now*. A slow machine updates less often, but it never builds a backlog.
- **Warm-up at load, plus GPU auto-selection** with CPU fallback.

**Measured** with `eval/audio_check.py`, which replays on a real-time clock exactly like the server: median lag from "ayah starts" to "on screen" is **0.1–0.4 s** at full CPU speed, and **~1.1 s** with the laptop on battery (CPU throttled to 1 GHz, ~1.7 s per Whisper call).

**Root limit:** Whisper encodes a fixed 30 s window, so each call costs the same (~0.4 s on CPU) even for 1 s of audio. For the phone (Phase 6), consider a streaming CTC model, whose cost scales with audio length, or a GPU/NPU delegate.

## 12. Robustness (2026-11-02)

**Multi-reciter benchmark:** `eval/audio_bench.py`. 12 reciters (fast Haram imams, slow murattal, melodic, low-bitrate), seeded random passages from anywhere in the Quran (crossing surahs with the basmala), three rooms (clean / mosque / far), always joining late and told nothing. Replays on a real-time clock like the server. Results are saved as JSON and compared against a baseline; `--check` gates accuracy, wrong jumps per hour and detection rate.

**Live-path hardening**, each with a test:
- Malformed or oversized frames and NaN samples are repaired or skipped with a warning, never fatal.
- Transcriber and model-load failures reach the client as errors instead of hanging the session.
- The backlog is capped at 15 s (oldest audio dropped, timestamps stay continuous).
- A 10-minute soak test confirms buffers and timestamps stay bounded.
- Browser: the AudioContext is created inside the click (Chrome would otherwise leave it suspended), mic sessions auto-reconnect with backoff, and mic permission errors are explained.

## 13. Mobile v1 (2026-11-02)

**Built:** `mobile/`, a Flutter app (Android + iOS). Design: `mobile/docs/DESIGN.md`.
- **One screen:** status card (surah, ayah, confidence), the surah text with the current ayah highlighted and auto-followed, a mic button, an optional hint (surah or juz), plus settings with *Test connection*.
- **Recognition sits behind `RecognitionEngine`.** v1 uses the server over `/ws/listen`; Phase 6 swaps in an on-device engine without UI changes.
- **Robustness:**
  - Reconnects forever with backoff, keeping the mic running and only the newest 2 s of audio.
  - Gives a clear "unreachable" error on a wrong address, and waits for the model on first use.
  - Pauses when the app goes to the background; a generation counter prevents ghost events from old sessions.
  - Mic-permission and server errors come with the action that fixes them, and the layout is safe at large font sizes.
- **Quality:** 54 tests (unit, the engine over real sockets, the state machine with fakes, widgets), strict lints, and CI covering format, analyze, test, Android build and Quran-asset sync.

**Toolchain finding:** the mic plugin ships Java 17 bytecode, so the Android build moved to AGP 8.2 / Gradle 8.5 / Kotlin 1.9 and needs JDK 17+.

**Next:** test in a real mosque with a phone and a laptop (Phase 5 exit), then on-device recognition (Phase 6).

## 14. Mobile v1.1: reader and user control (2026-11-03)
- **Quran text:** Uthmani with full tashkeel (Tanzil Uthmani v1.1, verbatim in `data/raw/`, cross-checked against Simple Clean by the build). Matching still uses Simple Clean.
- **Reader:** a mushaf-style page with the current ayah highlighted, recited ayahs dimmed, every ayah tappable, and a surah index.
- **User control:** *Stay on this surah* (`Tracker.lock`, a hard limit with al-Fatiha excepted) and *The imam is here* (`Tracker.set_position`). New `/ws/listen` messages: `lock`, `unlock`, `position`. The engine re-sends the lock after reconnects.

## 15. Going to the Play Store: how it will work

**Today:** the phone records, and a laptop on the same Wi-Fi recognises. That's fine for development, but it can't ship.

**Shipping target: everything on the phone (Phase 6).** The Quran text is already on the phone. The two remaining pieces move there too:
1. **Speech model on-device:** the same Quran-tuned Whisper, exported to ONNX (int8, roughly 60–80 MB), run with sherpa-onnx (it has a Flutter plugin). If mid-range phones are too slow, switch to whisper-tiny or a streaming CTC model.
2. **Tracker in Dart:** normalize, match and track are about 1.5k lines of plain logic. Shared golden test files (input → expected output) are run against both Python and Dart so the two never drift.
3. **No UI change:** this ships as an `OnDeviceRecognitionEngine` behind the existing `RecognitionEngine` interface.

| | On-device (recommended) | Cloud server |
|---|---|---|
| Works in the mosque without internet | ✅ | ❌ needs reliable 4G or Wi-Fi |
| Running cost | none, at any number of users | ~1 CPU core (or a GPU slice) per listener, and Taraweeh puts *every* user online in the same hour |
| Privacy | audio never leaves the phone | recitation audio uploaded |
| Latency | independent of the network | network + server |
| Risk | speed and battery on cheap phones; app size | cost at peak; outages |

So the Play Store build is on-device. The server stays useful for development, the benchmarks, and possibly an optional cloud fallback for very old phones (hosted with `wss://`).

**Play Store checklist (when Phase 6 works):**
- **Build:** release signing (Play App Signing), app bundle, current target API level, and the model delivered with Play Asset Delivery to keep the download small.
- **Security:** remove `usesCleartextTraffic`.
- **Policy:** a privacy policy URL (required for mic apps) and the Data safety form ("audio processed on device, not collected"). The microphone use is explained in-app (done).
- **Attribution:** Tanzil (CC BY 3.0), Amiri Quran (OFL), and the model (Apache 2.0), shown in About (done).
- **Polish:** Arabic UI (localization), crash reporting, then an internal test track, a closed beta with real imams, and public release before Ramadan.

**Order of work:** Dart tracker port with golden parity tests → on-device model, benchmarked on 3 phone tiers → `OnDeviceRecognitionEngine` → store preparation.

## 16. Step 3: on-device feasibility (in progress, 2026-11-03)
- **Model export:** the server's exact model exported for sherpa-onnx (`tools/whisper_export/`, pinned revision, vendored upstream exporter). On the same audio, word accuracy is 97.4% vs 98.6% for the server model.
- **Fix found:** chunks need 2 s of trailing silence (81% → 97% accuracy).
- **Speed:** cost scales with chunk length (no fixed 30 s window), about 0.7 s per typical chunk on 2 laptop threads.
- **Runs on Android:** the app downloads the model from the dev server and transcribes in a background isolate (Settings → Developer → On-device speech benchmark). On the emulator: 96.9% accuracy and 1.5 s per typical chunk, verdict "borderline". **Real phone numbers pending.**
- **Dart port started:** `normalize` is ported and matches the Python engine on 613 golden cases (`tools/golden/`, checked in CI).
- **Known issue:** 160 MB of int8 model, mostly the token embedding. Vocabulary trimming is the planned fix for size and speed.
- **Decision rule:** a typical chunk under 1.5 s on mid-range phones means go on-device. Between 1.5 and 3 s, trim the vocabulary first. Over 3 s, use a smaller model or a cloud fallback.
- **Phone round 1 (Galaxy A32, budget):** 3.6 s per chunk on 2 threads, too slow. Accuracy 96.6% (fine). Whisper-tiny rejected (80% accuracy). The bottleneck is the decoder's full-vocabulary projection.
- **Fix:** trimmed the vocabulary to 660 tokens. Output is identical, the model is 55 MB instead of 160 MB, and it's ~25% faster on the laptop. Phone round 2 is pending.
- **Phone round 2, budget tier (2026-11-04, Galaxy A32 4G SM-A325F, Android 13, 8 cores: 2 fast + 6 efficiency):** `quran-basetrim` int8, sherpa-onnx 1.13.4, the same 22 clips; typical chunks are ≤ 6.5 s, median 3.1 s of speech.

  | Threads, padding | Typical chunk | Word accuracy |
  |---|---|---|
  | 1, 0.5 s | 4.38 s | 95.2% |
  | **2, 0.5 s** | **3.11 s** | 95.2% |
  | 4, 0.5 s | 3.64 s | 95.2% |
  | 2, 2.0 s | 3.61 s | 96.6% |

  - **§16 rule for this tier: over 3 s → smaller model or cloud fallback.** At best the A32 transcribes a chunk in as long as it took to recite (real-time factor ≈ 1.0), so it can never catch up and every ayah would show more than 3 s late. Accuracy is fine.
  - **Two threads is the best setting.** Four threads is slower because the work spills onto the efficiency cores.
  - **The vocabulary trim did not speed up this phone:** round 1 measured 3.6 s and 96.6%, the same as the 2 thread, 2 s padding row here. (Round 1's configuration was not written down; that row is the only one that matches.) The 1.5 s of extra padding costs 0.5 s, so length-proportional work (mostly the encoder) is about 0.33 s per second of audio, and about 1.9 s per chunk is fixed (mostly decoding). The real split must be measured before choosing the next optimization.
  - **Overall go/no-go is pending the mid-range and flagship phones**, as the rule is decided on mid-range.

## 17. Roadmap to a shippable product (planned 2026-11-03)

**Hard deadline:** Ramadan 2027 starts around 8 February 2027 (to confirm by moon sighting). A closed beta must be in real mosques before then, so the release candidate is due **mid-January 2027**. Taraweeh audio only exists during Ramadan; until then, the daily *jahrī* prayers (Maghrib, ʿIshāʾ, Fajr) supply real mosque audio.

**Principles:** the engine stays the moat and is measured, not guessed. One `RecognitionEngine` interface, two builds (server and on-device). Every number that matters is gated in CI. Never claim more than the app does.

### M0 — Secure the base (first session, ~1 day)
- **Rubric design work** (76 files, uncommitted when this was written): review the diff, commit it on a branch, open a PR, merge.
- **Git history:** the latest commit's message ("Phase 0: …") does not describe its content (the model-size change). Reword it before anything is pushed on top. The earlier "switch to Whisper-tiny" commit is no longer in the history; the code uses `quran-basetrim`.
- **Golden screenshot tests with the real fonts:** dark/light, 320 px at text size 1.3, Not sure, Al-Fatiha, settings. Rendering with the real fonts found missing ʿ/Ḥ glyphs and an overflow that the Ahem-font widget tests missed.
- **Flutter upgrade:** 3.19.5 → current stable, *before* the big work (Dart 3.3 lacks features already needed; packages are 2.5 years behind). Then update CI to the same version.

### M1 — On-device go/no-go (week 1)
- Phone round 2 with `quran-basetrim` (55 MB), on three tiers: budget (Galaxy A32), mid-range and flagship. Apply the §16 rule: under 1.5 s per typical chunk → go.
- If still too slow: try a 4-thread setting, CPU affinity, and NNAPI/XNNPACK. Otherwise a smaller distilled Quran model, or a streaming CTC model.
- **Output:** a written decision, with numbers, in this file.

### M2 — On-device engine (weeks 2–5)
- **Dart port** of `match` and `track` (normalize is done) with golden parity tests against Python in CI; the port must never drift.
- **On-device audio path:** a Dart VAD/segmenter (the loudness VAD with an adaptive floor, §10), live partials, and catch-up without backlog (§11), all running in a background isolate.
- **`OnDeviceRecognitionEngine`** behind the existing interface, so the UI does not change. The fake-engine tests run against both engines.
- **Model delivery:** Play Asset Delivery (install-time pack) or a first-run download with checksum, resume and storage checks. The "Preparing the speech model" state from the brand book.
- **Build flavors:** `server` (development) and `ondevice` (store). The on-device flavor drops all server/Wi-Fi copy and settings, and removes `usesCleartextTraffic`.
- **Budgets, measured on the three phones:** latency under 3 s, a battery and thermal budget for a 2-hour session, and memory.

### M3 — Real-world evaluation (starts now, runs in parallel)
- **Recording protocol and consent:** record jahrī prayers in 3+ mosques (different acoustics) with the phone in realistic positions; label ayah timestamps. This is Phase 2's eval set (§5), still missing.
- Replay recordings through **both** engines with `eval/audio_bench.py`, and gate accuracy, wrong jumps per hour and latency in CI (audio stays out of git; manifests only).
- **Calibrate** with the data: the 10 s inferred-state windows, `quietLevel`, and the qunūt false-match risk.

### M4 — Product completeness (weeks 4–8)
- **Localization:** English, French and Arabic via `flutter_localizations` + ARB files, full RTL, and native-speaker review of the handoff copy and the French surah names.
- **First-run onboarding:** microphone rationale, the Ḥafṣ-only statement, and how to place the phone. A privacy policy page.
- **Open Rubric decisions:**
  - an "Open settings" action for a denied mic (`permission_handler` or `app_settings`);
  - Lucide icons;
  - where browsing lives;
  - copy written outside the spec;
  - the coming-ayah colour at low brightness;
  - Flutter justification on sparse lines (55:14).
- **Accessibility pass:** TalkBack/VoiceOver, large text, reduced motion, contrast on real phones.

### M5 — Release engineering (in parallel from week 3)
- **Signing:** a release keystore (out of git, in CI secrets) and Play App Signing. Versioning from tags.
- **CI/CD:** a GitHub Actions pipeline producing a signed app bundle and APKs per tag; upload to the internal track (Fastlane or the Gradle Play Publisher). iOS: TestFlight, which needs a Mac or a macOS CI runner.
- **Observability:** opt-in, privacy-preserving crash reporting (no audio, no transcripts), plus a local session log the user can export for bug reports.
- **Store listing:** Data safety form ("audio processed on device, not collected") and screenshots from the golden renders.

### M6 — Beta and launch
- **Internal track** by mid-December 2026.
- **Closed beta** with imams and regular worshippers by **mid-January 2027**.
- **Fix window**, then public release in the week before Ramadan 2027.
- **During Ramadan:** collect opt-in Taraweeh recordings to improve the next version.

### First session agenda
1. M0: commit the Rubric work, reword the misnamed commit, add golden screenshot tests.
2. M0: upgrade Flutter and dependencies; keep all tests green.
3. M1: run phone round 2 and record the go/no-go decision.

## 18. Product direction: a Quran reader with Taraweeh mode (approved 2026-11-04)

**Decision:** Rafiq becomes a Quran reading app first, and live Taraweeh tracking is its signature mode. The reader is the home screen. Taraweeh mode is a full-screen mode one tap away, built on the same Quran view. Approved choices:
1. **Continuous scrolling through the whole Quran**, kept only if the A32 benchmark passes.
2. **Two independent positions:** personal reading, and the last Taraweeh position.
3. **One tap starts listening**, after first-run onboarding (shown once) and the microphone permission.
4. **System theme by default**, with "Dark during Taraweeh" on.

Hafs only. The engine, server, protocol and Quran text are unchanged.

**Roadmap:** R1 data → R2 `QuranView` spike → R3 reader and app shell → R4 Taraweeh on `QuranView` → R5 navigation, search, bookmarks → R6 polish, localization, docs.

### R1: page and hizb-quarter data (done)
- `quran.json` gains `pages` (604 page starts, Madinah mushaf) and `hizb_quarters` (240). Every existing field is unchanged.
- The build checks that each division is a complete, ordered partition starting at 1:1, and that every juz starts at its first quarter.
- Engine tests pin hand-written anchors from the printed mushaf: juz start pages (including the irregular 121 and 201), Ayat al-Kursi on page 42, al-Kahf on 293, Ya-Sin on 440.
- Dart `Divisions` does binary-search lookups (`juzs`, `pages`, `quarters`), checked against a linear scan of all 6,236 verses.
- Page marks are **starts only**: the text flows, it is not a page facsimile, and the app never claims to be one.

### R2: `QuranView` spike
**Architecture:** one lazily built list of 6,350 items (114 surah headers and 6,236 ayahs).
- **Jumps:** the list is anchored with the two-sliver "center" technique (items after the anchor grow down, items before it grow up). Any jump is an exact re-anchor in constant time, with no extent estimation and no new dependency.
- **Follow-scroll:** ported with the same constants (comfort zone 25–60%, anchor 38%).
- **Measuring positions:** in scroll space, because scroll notifications arrive before layout, and paint positions are a frame stale exactly when a drag ends (a bug the tests caught).
- **No needless rebuilds:** item delegates are rebuilt only when what the items show changes, so the Taraweeh screen's 80 ms mic-level updates rebuild no ayah. A test checks this.
- **Reading tone** skips the tone crossfade machinery, which is cheaper per ayah while scrolling.

**Why continuous rather than per surah:** per-frame scroll cost is the same either way, because only items on screen exist. The thing that matters is virtualization. A per-surah fallback would only remove reading across surah boundaries (a juz crosses them), not cost.

**Host proxy** (`RAFIQ_PERF=1 flutter test test/perf/quran_view_cost_test.dart`): real fonts, a debug-mode laptop, so only the ratios mean anything.

| Text size | Old eager column, Al-Baqarah frame | `QuranView` open | Scroll frame, median / p90 | Jump, median |
|---|---|---|---|---|
| 1.0 | 313 ms | 19 ms | 2.2 / 9.9 ms | 11 ms |
| 1.6 | 250 ms | 11 ms | 1.1 / 5.6 ms | 6 ms |

**Deciding run, pending: the A32.** It needs a phone (the local emulators are 32-bit x86, which Flutter no longer runs).

```
flutter drive --profile -d <A32> --driver=test_driver/perf_driver.dart --target=integration_test/quran_view_perf_test.dart
py tool/perf_report.py --markdown
```

It covers Al-Baqarah flings, juz 30 across surahs, 20 far jumps and Taraweeh follow, each at text size 1.0 and 1.6.

**Budgets:**
- **Scrolling:** frame build and raster p90 ≤ 16 ms, build p99 ≤ 33 ms, ≤ 5% of frames over budget.
- **Jumps:** p90 ≤ 250 ms.

**If scrolling misses the budget**, the levers in order are:
1. Cache shaped paragraphs per ayah and text size.
2. Split long ayahs into line-range items.
3. Lower `cacheExtent`.

The list architecture stays in every case.

### R3: the reader is home (done)
- **`ReaderScreen`:** the shared `QuranView`, opened at the personal reading position.
  - A bar names the surah, juz and page. It is the only widget that rebuilds while scrolling.
  - A floating Taraweeh button steps aside while reading down.
- **Reading position:** the verse at the top of the reader.
  - Saved one second after scrolling stops, and at once when the app leaves the foreground.
  - A failed save stays pending and is retried.
  - Tests restore it after a simulated restart.
- **`ReadingStore`:** the reading position, the last Taraweeh position and bookmarks, as versioned JSON in shared preferences, keyed by verse id.
  - **An unreadable record is never overwritten.** It is first copied to `<key>.unreadable.<time>`.
  - **A failed write is reported, not thrown.**
  - **Bookmarks are saved before they are shown**, so the UI never claims a bookmark it did not keep.
- **Settings:**
  - The theme follows the system by default. A stored theme is kept: v1 saved every field on any change, so its users keep dark.
  - *Dark during Taraweeh* (on) is a theme scoped to the Taraweeh route. Screens opened from Taraweeh mode inherit it.
- **`AppRoutes`:** every screen-to-screen move in one place.

### R4: Taraweeh mode on `QuranView` (done)
- The recognition controller, its states, corrections, lock, Al-Fatiha handling and reconnects are **unchanged**. Every earlier recognition-state test still runs.
- **One tap from the reader starts listening.**
  - A one-time introduction (microphone, Wi-Fi server build, Ḥafṣ only, how to correct) comes first. It is never shown again; *Not now* leaves following off.
- **Leaving the mode stops following and saves the last Taraweeh position.** That is the imam's main position (`anchor`), never Al-Fatiha at a rakʿah. Taraweeh never writes the reading position (tested).
- **The next night**, if the last session was within 36 hours, the juz after where it ended is applied as a soft hint.
  - It is shown as "Last night ended at …" and is removable.
  - The hint chip now stays visible while listening, until the imam is found.
- `QuranColumn` is removed.

### R5: navigation, search, bookmarks (done)
- **Go to:** Surahs (filterable), Juz, Pages (all 604) and Bookmarks.
  - Every list opens at the current place, exactly, at any text size. Rows share one height, measured from a prototype.
  - The Bookmarks tab starts with where Taraweeh ended. Removing a bookmark can be undone.
- **Search:** one field for references (Arabic-Indic digits too), pages, juz, surah names in any language the app knows, and Arabic text.
  - Arabic text goes through the engine's own `normalize`, so tashkeel, hamza seats and alef forms do not matter.
  - Matching is a scan of 6,236 short strings, a few milliseconds, so there is no index and no isolate.
  - Results are in mushaf order, capped at 200, with the full count.
- Taraweeh mode's index is the same navigator.

### R6: polish, languages, documentation (done)
- **English, French and Arabic**, using Flutter's gen-l10n.
  - About 200 messages, with ICU plurals (the full Arabic forms). The generated code is committed and formatted at the project width (`analysis_options.yaml`).
  - `test/l10n/` fails if a language misses a message or a placeholder.
  - An app language setting (System by default) and one `appLocaleProvider` decide the language. Surah names follow it; in Arabic each surah's own name is used and never shown twice.
  - Arabic is right to left throughout; Quran text is always right to left. Arabic overlines have no letter-spacing or capitals.
  - iOS declares its localizations, and Android sets `supportsRtl`.
- **Settings regrouped:** Reading (text size, appearance, language), Taraweeh (dark during Taraweeh, keep screen on), Recitation, Recognition server, Developer, About.
- **New Rubric token:** `mark`, the reader's wash for a chosen ayah. Cinnabar keeps its one meaning.
- **Tests:** 177, plus 22 golden screenshots with the real fonts (including Arabic and French). DESIGN.md is rewritten for the reader-first app.

### Open after R6
1. **The A32 scroll benchmark (R2's deciding run)**, as soon as the phone is connected. It is one command (above).
2. **Native review of the French and Arabic texts.** They are drafts, as M4 already planned.
3. **Not localized yet:**
   - The developer screens (diagnostics, the on-device benchmark).
   - The server-address validation messages and the server's own error text. Both belong to the server build only.
4. **Later, by decision:**
   - A page-by-page mushaf mode (flowing text per Madinah page, never called a facsimile).
   - Copying or sharing an ayah as an image.
   - Recitation audio, translations, a khatm planner, notes.
5. **§17 M4 items closed by this work:**
   - Localization (drafts).
   - First-run onboarding for Taraweeh.
   - Where browsing lives (the reader is home).

## 19. Build 0.2: reader complete (2026-11-05)

Built on `feat/quran-reader`, in five commits, each with tests and goldens.

- **Page view.** The 604 Madinah-mushaf pages, one per screen, turned right to left like a printed mushaf.
  - Each page holds exactly Tanzil's ayahs, flowing per surah, with a running head and the page number.
  - It is never presented as a facsimile: a long page scrolls within itself.
  - It shares the reading position, ayah taps, marks and text size with the scroll view.
  - A Layout setting (Scroll / Pages) is saved; the bar toggle shows on screens 360 dp or wider.
- **Share an ayah**, as an image card (rendered at 3× from its own preview) or as text.
  - A `Sharer` interface over `share_plus`, the standard Flutter share-sheet plugin (the one new dependency).
- **Reading progress and a daily goal.**
  - **What counts:** a page is read when the reader moves forward past it (one or two pages at a time). Jumps never count, and opening the app counts nothing.
  - **Storage:** a 90-day log, versioned like the other records.
  - **Goals:** off, 5, 10, 20 or 40 pages. Today's count and a 2 px line show in the reader bar. No streaks.
  - The Pages tab shows where the reader is in the whole Quran.
- **Launch screen.** On Android it follows day and night with the Rafiq mark; the app icon stays dark.
- **Accessibility pass.** Flutter's tap-target, label and contrast guidelines run on every main screen, in both themes, and every screen is checked at 200% system text. The pass found and fixed:
  - two settings switches that screen readers announced without a name;
  - a surah-row layout error at large text.
- **Also:** the Kotlin compiler cache is no longer tracked.

**Totals:** 205 tests, 26 golden screenshots, and the Android debug build passes.

**Open after 0.2:**
1. **iOS still launches dark.** The storyboard was not changed, because it cannot be verified without a Mac.
2. **Not yet seen on a device:** the splash and the share sheet. The tests cover the share flow with a fake sharer.
3. **The A32 scroll benchmark** (R2) is still pending. It should now also cover the page view.
4. **Native review** of the new French and Arabic strings.
5. **Next build:** 0.3, Taraweeh on the phone (§17 M1–M2), the critical path to the beta.

## 20. Navigation and bookmarks redesign (2026-11-05)

**Why:** after trying 0.2 on the emulator, finding a surah, moving through the Quran and bookmarking were all too hard:
- Navigation hid behind unlabelled icons.
- There was no fast way through 604 pages.
- Bookmarks were invisible in the text and buried in a tab of Go to.

**What changed** (simple patterns, nothing new underneath):
- **A labelled bottom bar: Read · Surahs · Bookmarks · Taraweeh · More.**
  - Taraweeh stays a one-tap button that starts listening, as approved in §18.
  - Settings moved to More.
  - The floating Taraweeh button over the text is gone.
- **Surahs tab:** the surah list (with a filter), juz and pages. Tapping the surah name (now with a ▾) in the reader opens it.
- **Scrubber:** a handle on the edge that flies through the pages, with a bubble naming the page, surah and juz. It works the same in scroll and page view.
- **Bookmarks:**
  - A ribbon in the text marks bookmarked ayahs.
  - Press and hold an ayah to toggle its bookmark at once, with Undo.
  - The Bookmarks tab lists *Continue reading* and *Where Taraweeh ended*, then the bookmarks, sorted newest first or in Quran order (remembered).
  - Swipe to delete, with Undo restoring the original date.
  - A removal that fails to save stays visible and says so.
- **Placeholders**, shown and visibly disabled:
  - In More: recitation audio, translations, tafsir, a khatm planner, notes, Taraweeh without a computer.
  - In the ayah sheet: Listen, Translation and Tafsir.
- **Design rule:** other tabs open places in the reader through `readerRequestsProvider`, never by reaching into its widget state.
- **Accessibility:** a screen reader announced the page view's long-press area as an unlabelled node. It is now hidden from screen readers, who bookmark through each ayah's sheet.

**Totals:** 212 tests, 29 golden screenshots, and the Android debug build passes.

## 21. Build 0.3 plan: khatm planner and notes (agreed 2026-11-05)

**Scope now:** the khatm planner and notes, built to the same standard as 0.2: tests, goldens, three languages, accessibility.

**Later, in this order:**
1. Taraweeh on the phone, once the Galaxy A16 is plugged in for the §16 benchmark.
2. A GitHub-style chart of reading discipline.
3. Translations, tafsir and audio, once licensed sources are confirmed.
4. The Play Console account. The iPhone needs a Mac.

**Dropped:** recording real mosque audio (not permitted).

**Starting state:** branch `feat/quran-reader`, at the end of §20, with history tidied. It is to be pushed and merged into `master` by the owner through a PR. Start 0.3 on a new branch from `master` once that is merged.

**Rules, unchanged:**
- **Simple, robust, scalable.** No feature added just to look bigger.
- **Store rules:** save before showing; an unreadable record is copied aside (`<key>.unreadable.<time>`) before any write; a failed write is reported, never thrown.
- **Same checks as 0.2:** every string in English, French and Arabic (`test/l10n`); every screen passes `test/accessibility_test.dart`; goldens for new screens via `mobile/tool/goldens.sh`.
- **The owner commits and pushes.** No AI attribution in commits, PRs or files.

### 21.1 Data (lib/data/)

**First, `ReadingLog.keepDays`: 90 → 400.** The discipline chart will need a full year of history. It is a one-line change, with a test.

**`khatm.dart`:**
- `KhatmPlan` (immutable):
  - `startedOn` and `endsOn`: local dates, `endsOn` inclusive.
  - `startPage`: where the reading order begins.
  - `pages`: `Map<int page, String dayKey>`, the day each page was *first* read during the plan.
  - Derived values:
    - `remaining = 604 − pages.length`;
    - `readOn(day)` = the pages whose dayKey is that day;
    - `daysLeft(today) = max(1, endsOn − today + 1)`;
    - `overdue(today)`;
    - `todayTarget(today) = ceil((remaining + readOn(today)) / daysLeft)`. Today's reading must not shrink today's target.
    - `nextPage` = the first unread page, scanning from `startPage` and wrapping around.
  - JSON `{"v":1, …}`.
- `KhatmRecord {startedOn, completedOn}` and `KhatmBook {active?, finished: [KhatmRecord]}`.

**`note.dart`:** `Note {verseId, text, createdAt, updatedAt}`.
- One note per ayah.
- Text trimmed, at most 2000 characters; an empty text deletes the note.

**`ReadingStore`:** add `khatm()` / `saveKhatm(KhatmBook)` (key `khatm.v1`) and `notes()` / `saveNotes(List<Note>)` (key `notes.v1`).
- Same validation as bookmarks: verse ids 1..6236, pages 1..604, unknown versions kept aside.
- Update `FailingStore` in `test/features/reader_screen_test.dart`.

### 21.2 Khatm planner

**`features/khatm/khatm_controller.dart`** (`Notifier<KhatmBook>`, uses `clockProvider`):
- `start(endsOn, startPage)`, `changeEnd(endsOn)` and `stop()` save first, then update the state.
- `recordPages(pages)`: adds only pages not already in the plan, stamped with today's key.
  - It is called from `ReadingProgressController.movedTo` for the pages it counts, so the "read past it" rule (§19) is the only definition of reading.
  - Saving is fire-and-forget with a dirty flag, flushed with the reading position on pause, like `ReadingProgressController`.
- **Completion:** when `pages` covers all 604, the plan moves to `finished` (`completedOn` = today) and `active` becomes null.

**`khatm_screen.dart`**, opened from More (it replaces the "Khatm planner — Soon" row) and from the Bookmarks card:
- **No plan:**
  - A one-line explanation.
  - Length choices: 15 days, 30 days ("a juz a day"), 60 days, or a date you pick (`showDatePicker`).
  - Start choices: "where I am reading (page N)" or "from the beginning".
  - A *Start* button.
- **Active plan:**
  - "Page X of 604 read" with a progress bar.
  - "Today: a of b pages".
  - "N days left · ends <date>", the date formatted by `intl` `DateFormat.yMMMd(locale)`.
  - *Continue khatm (page N)*, which calls `readerRequestsProvider.open(pages.start(nextPage))`.
  - *Change end date*.
  - *Stop this khatm*, with a confirmation dialog.
- **Overdue:** "Past the planned end · X pages left", and *Change end date*.
- **Finished khatms:** a quiet list, "Completed <date> · in N days".
- **Completion moment:** the reader shows one calm snackbar ("Khatm complete"). It reacts to `finished` growing, through `ref.listen`.

**Integration:**
- **Reader bar:** when a plan is active, "Today a/b" comes from the plan and supersedes the daily goal. The 2 px line follows it. The daily goal applies only when there is no plan.
- **Bookmarks tab:** when a plan is active, a card at the top with "Khatm · page X of 604 · today a/b". Tapping it opens the khatm screen.

**Tests:**
- Target arithmetic, including: reading ahead lowers tomorrow's target; overdue; wrap-around of `nextPage`; re-reading a page adds nothing.
- Completion moves the plan to `finished`.
- Long plans (365 days) keep every page, independent of the log.
- JSON round-trip, and unreadable records kept aside.
- Widget flows: start, continue, change end, stop, the bar and the card.
- Goldens: the screen with no plan and with an active plan.

### 21.3 Notes

**`features/notes/notes_controller.dart`** (`Notifier<List<Note>>`, newest updated first): `save(verseId, text)`, `delete(verseId)` and `restore(note)` for Undo. Save first, then update the state.

**`note_sheet.dart`:**
- A bottom sheet with the ayah's reference, a multiline `TextField` (autofocus, `maxLength` 2000) and *Save*.
- *Delete* appears when a note already exists.
- The text direction follows the note's content (`Bidi.detectRtlDirectionality` from `intl`), both while editing and when shown.

**Entry point:** the ayah sheet gets *Add a note* / *Edit note*, next to Bookmark, Share and Copy.

**In the text:** `AyahBlock.noted` and `QuranView.notedVerses` show a small note icon in the margin, under the bookmark ribbon. `MushafPageView` shows the same as a `WidgetSpan` before the ayah. The semantics label gains ", note".

**Bookmarks tab:**
- A segmented control: **Bookmarks | Notes**.
- Notes list: reference, place, the note's first two lines and the date. Tap to read there. A trailing edit button opens the sheet. Swipe deletes, with Undo.
- An empty state explains how to add a note.

**More:** remove "Notes — Soon" (the feature now lives in the ayah sheet and Bookmarks).

**Tests:**
- Save, edit, empty text deletes, the 2000-character limit, Undo restores the note with its dates.
- A failed save is reported and nothing changes.
- The icon appears in both layouts.
- RTL and LTR notes.
- Goldens: the note sheet and the Notes list.

### 21.4 Order of work (each step one commit, all checks green)
1. Data models, the store, `keepDays` 400, and unit tests.
2. The khatm controller and its hook into reading progress, with tests.
3. The khatm screen, the reader bar, the Bookmarks card and More, with strings, tests and goldens.
4. The notes controller, the sheet and the ayah-sheet entry, with tests.
5. Note icons in both layouts, the Bookmarks | Notes tabs, strings, tests and goldens.
6. `DESIGN.md`, this section's results, version 0.3.0, a release build, and a check on the emulator.

### 21.5 Results (build 0.3, 2026-11-05)

Built on `feat/khatm-notes` from `master`, in six commits as §21.4 planned, each with all checks green.

- **Data:** `KhatmPlan` / `KhatmBook` (`khatm.v1`, pages grouped by day) and `Note` (`notes.v1`) in the reading store, with the same rules as bookmarks: readable parts kept, the original copied aside, failed writes reported. `ReadingLog.keepDays` is 400.
- **Khatm planner:** as planned in §21.2. One deviation: Start's "from the beginning" has no "Page 1" caption, so the Start button fits on a 360 × 780 screen.
- **Notes:** as planned in §21.3. Two deviations, both from the emulator check:
  - *Save* sits beside the sheet's title, pinned above the field. Below the field, the keyboard hid it.
  - The field starts at three lines, not four.
- **Bookmarks | Notes** is a segmented control at the top of the tab's body, not in the app bar, so it grows with 200% system text.
- **Strings:** 47 new messages in English, French and Arabic (full Arabic plural forms). The "Khatm planner" and "Notes" placeholders are gone from More.
- **Totals:** 279 tests (212 before), 28 golden screenshots (4 new: the planner with and without a plan, the note sheet, Notes; More, Bookmarks and the ayah sheet re-rendered). The release APK builds as 0.3.0+3.
- **Emulator** (Pixel XL API 36, release build, installed over 0.2): the reading position and bookmark from 0.2 were kept. Checked:
  - starting a 30-day plan from page 423;
  - *Continue*, then two page turns giving "Today 2/21" in the bar;
  - the Bookmarks card, still there after two reinstalls;
  - adding a note, its icon in the page view, and the Notes list.
- **Emulator note:** with Docker Desktop running, the emulator hangs at boot (all vCPU threads). Quit Docker (and `wsl --shutdown`) first, and cold boot with `-gpu swiftshader_indirect`.

**Open after 0.3:**
1. Native review of the new French and Arabic strings.
2. Not seen on a phone yet: the date picker in Arabic.

### 21.6 Reading that counts (2026-11-05, after the owner's first try)

**Why:** after trying 0.3 the owner found the tracking too easy to fool. A page counted when the reader moved past it, so scrolling through counted pages nobody read, and there was no way to undo a wrong count.

**What changed** (agreed with the owner: time on the page, then a review; a page map for corrections):
- **Time on the page** (`PageDwell`): a page is proposed once it has stayed in view long enough to read it.
  - That is 0.15 s per word on the page, at least 4 s: about 20 s for a full page.
  - Time runs only while the reader is in view, and goes to the page at the top. Two visits add up.
  - This replaces "moved forward past it" everywhere. Flings and the scrubber count nothing.
- **Review** (`ReadingSessionController`, the *Count this reading?* sheet):
  - Proposed pages wait, saved, until a session is over: the next time the app opens, or after 3 minutes or more away.
  - The sheet lists them by day as toggles. *Count* records the ticked ones in the daily log and the khatm. *Don't count these* sets them aside. *Not now* keeps them waiting.
  - Waiting pages show in "Today" in the meantime.
- **Page map** in the planner: 30 juz tiles; each opens its pages (mushaf juz boundaries) as toggles, with *Mark all read / unread*.
  - For mistakes and paper-mushaf reading.
  - It changes the khatm only, not the daily log.
- **Simpler underneath:** the log and the khatm now take only explicit, saved-first changes. Their delayed saves are gone.
- **Totals:** 297 tests, 30 golden screenshots (new: the review sheet, a juz sheet; the planner re-rendered), accessibility checks on both sheets. There are 15 new strings in three languages, and the daily-goal explanation was reworded.

### 21.7 After 0.3
- **Taraweeh on the phone:** the §16 benchmark on the Galaxy A16, then §17 M2.
- **Reading discipline chart:** a year grid of days shaded by pages read, from `ReadingLog` (now kept 400 days). It goes in the Bookmarks or More area, with a weekly or yearly toggle and no streak pressure.

## 22. Build 0.4: translations and tafsir (2026-11-06)

**Sources (agreed with the owner):** all four come from [QuranEnc.com](https://quranenc.com), are bundled offline, and match our 6236 ayahs surah by surah.

| | English | French | Arabic |
|---|---|---|---|
| Translation | Saheeh International (Noor International Center), 1.1.2 | Muhammad Hamidullah, 1.0.2 | — |
| Tafsir | none licensed: Al-Muyassar, labelled "In Arabic" | Al-Mukhtasar (Tafsir Center for Quranic Studies), 1.0.0 | At-Tafsir Al-Muyassar (King Fahd Complex), 1.0.0 |

**Why QuranEnc:**
- **Tanzil is ruled out:** its translations are for non-commercial use only.
- **QuranEnc's terms** allow republishing as long as:
  - the text is not changed;
  - the publisher, QuranEnc.com and the version are named;
  - each text is kept at QuranEnc's latest version;
  - no inappropriate ads are shown.
- **Commercial use:** the terms say nothing about it. Rafiq is free and has no ads.
- **English tafsir:** QuranEnc has none. Getting the English Mukhtasar needs the Tafsir Center's permission (a request was drafted for the owner).

**Data** (`data/build_texts.py`, `data/texts.json`, `data/README.md`):
- **Sources:** QuranEnc's SQLite databases, kept verbatim in `data/raw/quranenc/` with their SHA-256 pinned.
- **Build:** text and footnotes are copied byte for byte to `mobile/assets/texts/<key>.json`, plus a `catalog.json`.
- **Validation:** every text is checked against `quran-data.xml`. Any mismatch aborts the build.
- **Commands:** `updates` reports a newer QuranEnc version (run it before each release), and `fetch` takes it.
- **CI:** runs `pytest data` and `build_texts.py --check`.

**App:**
- **Study view** (`features/study/`):
  - It opens from the ayah sheet's Translation and Tafsir buttons (now live; Listen stays "coming soon"), or from More → *Translation and tafsir* at the reading position.
  - It shows the ayah, then a Translation | Tafsir switch.
  - The text appears as published, with footnotes, the name, and "credit · version · QuranEnc.com".
  - A translation also carries the note that it conveys the meanings and is not the Quran.
  - Swipe, or tap *Previous ayah* / *Next ayah*, to move across surahs. The reader's position does not move.
  - Each text keeps its own direction and language, so an Arabic tafsir reads right to left in English and a screen reader voices it as Arabic.
- **Choice:** the text in the interface language by default. Otherwise English for translations and Arabic for tafsir. In the Arabic UI, the translation is English.
  - It can be changed from the study view or from Settings → Translation and tafsir. Saved as `translation_key` / `tafsir_key`.
  - A saved key that is no longer bundled falls back to the default.
- **Loading:** texts load on first use, parsed in an isolate, and are kept in memory. A broken file shows a message instead of crashing, and is not retried.
- **Attribution:** every text is listed in Settings → About, and in `assets/texts/NOTICE.txt`.
- **Ayah sheet:** the Translation · Tafsir · Listen row now sits right under the ayah. On the emulator the sheet stops at 70% of the screen, and at the bottom the row was hidden until scrolled. "Listening … coming soon" moved to the foot of the sheet.
- **Theme fix:** screen titles (Newsreader) had no Arabic fallback, so Arabic titles depended on the phone's fonts and showed as empty boxes in renders. They now fall back to IBM Plex Sans Arabic. No existing golden changed.

**Totals:**
- **Tests:** 315 (297 before) and 7 data-pipeline tests.
- **Goldens:** 32 (new: the study view in English, and Al-Muyassar in the Arabic UI; re-rendered: ayah sheet, More, Settings, French Settings).
- **Accessibility:** the study view and source sheet pass in both themes and at 200% text.
- **Strings:** 17 new strings in three languages, and 4 placeholders removed.
- **Size:** about 6.7 MB of JSON before APK compression.
- **Version:** 0.4.0+4.

**Emulator** (Pixel XL API 36, release build installed over 0.3):
- The reading position from 0.3 was kept (page 339).
- Ayah 22:58 → Translation showed Saheeh International with its credit line and the translation note.
- Tafsir showed Al-Muyassar, labelled "In Arabic". It is the largest file (2.5 MB) and opened without a visible wait.
- A swipe moved to 22:59.

**Open after 0.4:**
1. Native review of the new French and Arabic strings, and of the French and Arabic source names and credits.
2. Ask the Tafsir Center for the English Mukhtasar.
3. Optional: a second translation per language (Rowwad in English, Rachid Maach in French), one `texts.json` entry each.

## 23. Build 0.5 plan: the reading chart and a daily reminder (agreed 2026-11-07)

**Goal:** a reason to open Rafiq every day, without pressure. The owner chose:
- **A gentle run:** "5 days in a row" and the best run. There are no flames and no "you lost your streak" message: a missed day is just an empty square, and today does not break the run until it is over.
- **An opt-in daily reminder:** a local notification at a time the user picks. It is skipped on days the user has already read.
- **Placement:** a card at the top of the Bookmarks tab, which opens a full Reading screen.

**What counts:** pages in the daily reading log (confirmed in the review), plus pages waiting for review, the same as "Today" in the reader bar. The khatm page map is for corrections, so it does not count.

**Chart:**
- A grid of days, one column per week, the newest on the inline end. Each day is shaded by pages read: none, 1–4, 5–9, 10–19, or 20+ (a juz).
- The card shows the weeks that fit and the run.
- The Reading screen shows 53 weeks with month names, a tapped day's count, the last 7 days against the goal, the run and best run, days read this year, and pages this month. It also has the reminder setting and the hadith on consistency (al-Bukhari and Muslim).

**Reminder** (`flutter_local_notifications` 22.x, which needs AGP 8.11; v23 needs AGP 9):
- **Schedule:** up to 7 one-time notifications, one per day at the chosen time (default 20:00), starting tomorrow if today is already read. Each says the day's target and where to continue. They are rescheduled whenever the app is shown or hidden, so the text stays true.
- **Stops after 7 days:** a user away for a week is not nagged.
- **Offered once,** after the first counted reading, and in Settings and on the Reading screen.
- **Permission:** Android 13+ asks for notification permission. If it is refused, the reminder stays off and the app says where to turn notifications on.
- **No exact alarms:** they need a Play Store permission meant for alarm-clock apps. Inexact delivery comes within an hour of the time, so the setting says "around". Nothing leaves the phone.

**Same checks as before:** three languages, accessibility in both themes and at 200% text, goldens, and an emulator run of a real notification.

### 23.1 Results (build 0.5, 2026-11-07)

Built on `feat/reading-chart` from `master` (after PR #2).

- **Data:** `ReadingStats` (`lib/data/reading_stats.dart`) computes pages per day (log plus pending, each page once), the current and best run, days this year, and pages this month. Day arithmetic is by calendar, so it is safe across daylight saving.
- **Chart** (`features/progress/`):
  - `ReadingGrid` is a painted grid. Weeks start on the locale's first day. It mirrors in right-to-left layouts, rings today, and labels months on the full screen.
  - Each bar of the last 7 days is its own screen-reader item. The test caught them merging into one.
- **Placement:**
  - The card at the top of Bookmarks opens the Reading screen.
  - The reader bar is not an entry point after all. The whole bar is already one tap target (Surahs), and a separate small "Today" target would fail the 48 dp tap-target test.
- **Goal line:** the daily goal, or "Khatm today: N pages" when a khatm sets the day's target.
- **Reminder:**
  - Built on `flutter_local_notifications` 22.3.3 and `timezone`. Core library desugaring is on, and the manifest has the boot and package-replaced receivers.
  - It uses a monochrome book icon, kept from resource shrinking by `res/raw/keep.xml`.
  - Each reminder is the local wall-clock time converted to an instant, so no time-zone database or plugin is needed.
  - Rescheduled when the app is shown or hidden (`AppLifecycleListener` in the shell). Nothing is touched while the reminder is off.
- **Arabic dates:** they now use the same Western digits as the rest of the Arabic interface (`DateFormat.useNativeDigitsByDefaultFor('ar', false)`). The hadith is not set in italics in Arabic.
- **Tests:**
  - **Count:** 348 (315 before).
  - **Goldens:** 35 (new: the Reading screen in English light and Arabic dark, and the Bookmarks card; re-rendered: Bookmarks and both Settings).
  - **Accessibility:** both themes and 200% text. 200% caught the legend overflowing, and it now wraps.
  - **Test fixes:** one older test had to follow Android's real lifecycle order, which `AppLifecycleListener` asserts.
- **Strings:** 31 new strings in three languages.
- **Emulator** (Pixel XL API 36, release build over 0.4):
  - The card and the screen matched the log.
  - Android 16 asked for notification permission, and the app scheduled 7 alarms.
  - With today unread, a reminder set for 18:54 arrived at 18:54: "Your daily reading — 22 pages today. Continue at Al-Hajj, page 340." Page 340 is the khatm's next unread page.
  - Tapping it opened Rafiq.
  - Alarms more than a few minutes away get Android's one-hour window, hence "around" in the setting.

**Open after 0.5:**
1. Native review of the new French and Arabic strings, including the hadith wording (al-Bukhari and Muslim; Arabic «أحب الأعمال إلى الله أدومها وإن قل»).
2. Reading from a paper mushaf does not reach the chart. A way to add pages read elsewhere could come later.

## 24. The way back from the reader (2026-11-08, from the owner's testing)

The owner tapped a note, landed on its ayah, and had no way back to the notes. The same was true of every jump into the reader: a bookmark, the Surahs tab, a search result, the khatm planner's Continue. The phone's back button left the app.

- **What changed:** a jump into the reader now says where it came from (`ReaderOrigin` in `lib/app/navigation.dart`). While there is a way back, the reader shows a pill at the foot of the text ("Back to notes", "Back to bookmarks", "Back to surahs", "Back to search", "Back to the khatm"), and the phone's back button does the same.
- **Where it lands:** the Notes view (the Bookmarks tab now remembers its view), the list scrolled where it was, the search with its query and results, the khatm planner over the tab it came from.
- **The reading place:** if the user only looked (still on the page the jump landed on), the reading position goes back to where it was. If they read on, the new place is kept.
- **When it ends:** when the user takes it, makes another jump, or leaves the Read tab. One level: a new jump replaces the previous way back.
- **Tests:** 9 widget tests (`test/features/reader_return_test.dart`) and 2 goldens (English light after a note, Arabic dark after a search). 5 new strings in three languages.

## 25. Build 0.6: the adhkar and dhikr reminders (2026-11-09)

The owner asked for adhkar, simple to use, and for an opt-in reminder: a dhikr at the top of the screen every couple of hours, shown for 8 seconds or until tapped, even when the app is closed.

**Collections** (morning and evening were the owner's starting point):
- **Morning** (after Fajr) and **Evening** (after Asr) share one list. The evening says its own words where they differ (أمسينا for أصبحنا), and a few adhkar belong to only one of the two.
- **After prayer**: the istighfar, the tahlil, and the tasbih as three counters (33, 33, 33) and the hundredth.
- **Before sleep**: the three Quls, Ayat al-Kursi, the end of al-Baqarah, and the sleeping adhkar (33, 33, 34).
- **Any time**: 16 short adhkar. These are what the reminders draw on, so a morning dhikr never arrives at night.
- Waking up, entering the mosque and other occasions can come later as further collections.

**Content** (`assets/adhkar/adhkar.json`, `NOTICE.txt` beside it):
- **Arabic:** chosen and worded after Hisn al-Muslim, with full tashkeel and each dhikr's sources (al-Bukhari, Muslim, Abu Dawud…).
- **Counts:** set by hand. The site's JSON has wrong repeat counts (7 recorded as 1, for example).
- **Quran:** never retyped. A dhikr holds references (`2:255`, `112`, `2:285-286`), and the app shows the ayahs from its own Tanzil text, with "Translation and tafsir" one tap away.
- **Meanings:** English and French meanings written for Rafiq. Arabic shows the words alone.
- **Checks:** the file is checked when it loads, for real ayahs, known sources, unique ids and counts of at least 1. A broken file leaves the Adhkar empty and the Quran working.

**Screen** (More → Adhkar, the first row, saying "Now: Evening adhkar" when the hour fits):
- **Home:** the five collections with today's progress ("3 of 22 today", "Done today"), and "Now" on the one this hour suggests. It is a word on a row; the list order never changes.
- **A collection:** one card per dhikr, in order. Tap a card each time it is said: a light tick (haptic), the counter goes down to a check, and the list moves on to the next. "Start again" has an undo.
- **Today's counts:** kept on the phone and started again each day. Losing them is harmless, so an unreadable record simply starts again.
- **Text size:** the Arabic follows the Quran text-size setting.

**Dhikr reminders** (on the Adhkar screen and in Settings, off by default):
- **Every 1, 2, 3 or 4 hours** (default 2), from 8:00 to 22:00, never at night. Scheduled 14 days ahead, so they come with the app closed, and moved on whenever the app is shown or hidden.
- **The pop-up:** a heads-up notification on its own channel ("Dhikr reminders"): high importance, no sound, no vibration, `timeoutAfter` 8 s. A tap opens the Adhkar; a swipe dismisses it. The title is "Remember Allah", then the dhikr, and its meaning (not in Arabic).
- **Collapsed:** the Arabic alone. The emulator showed Android joining the dhikr and its meaning on one line, where Arabic and English mixed read in the wrong order. Expanded, the meaning sits under it.
- **Where it shows:** on a phone, Android puts it at the top of the screen, across the width. An app cannot choose the top-right corner: that would need the "display over other apps" permission, which Play restricts and users distrust.
- **Which dhikr:** random-looking but fixed per hour, so rescheduling only cancels or adds what changed (a hundred or so alarms). Never the same dhikr twice in a row.
- **Taraweeh mode:** keeps them away for 3 hours. Nothing pops up over the imam's ayah.
- **Inexact alarms**, as for the daily reminder: one more than a few minutes away may come up to an hour late, so the setting says "a little". The reading reminder now cancels only its own notifications (ids 0–15); dhikr reminders use ids 1000–1499.

**Tests:**
- **Count:** 401 (357 before): data checks, counting, the evening's words, the Quran references, three languages, scheduling, the quiet spell during Taraweeh, and a tap opening the Adhkar.
- **Goldens:** 4 new (the Adhkar home, the morning on Ayat al-Kursi, after prayer in dark, the evening in Arabic) and 3 re-rendered (More, Settings in English and French). The real fonts showed a pause mark touching the passage label, now spaced.
- **Accessibility:** both themes and 200% text.

**Emulator** (Pixel XL API 36, release build over 0.5):
- Turning it on scheduled 107 dhikr alarms (18:00 to 22:00 today, then 8 a day), and the reading reminder kept its own.
- The clock was moved past the 18:00 window (`cmd alarm set-time`), with the app in the background. The dhikr popped up at the top of the screen, silent ("Remember Allah", then the dhikr). Within 12 seconds it had gone, from the screen and from the shade.
- Tapping one opened the Adhkar.
- Alarms a while away get Android's inexact window (here +33 min to +1 h), as for the daily reminder.

**Open:**
1. Native review of the French and Arabic strings, the English and French meanings, and the Arabic notes.
2. A scholar's look at the selection and the sources.
3. A real phone over a day: the heads-up, the 8 seconds, and how far Android moves inexact alarms.

## 26. Build 0.7: prayer times and the adhan (2026-11-10)

The owner asked for the adhan: based on where the user is, on or off, with sound or vibration.

**Prayer times** (More → Prayer times, the first row, saying "Next: Asr, 2:52 PM" once a place is known):
- **Computed on the phone** with `adhan_dart` (MIT, after Meeus), behind `lib/core/prayer/prayer_times.dart`. Nothing is fetched.
- **The place:** "Use my location" (approximate permission only, read once, never in the background) or a town typed and chosen. A position is kept to two decimals (about a kilometre) and never leaves the phone.
- **The towns:** 64,634 towns of 5,000 people or more with their English, French and Arabic names, and 252 countries (`assets/places/`, 2.2 MB, GeoNames CC BY 4.0, built by `data/build_places.py`). The same list names a position (the nearest town) and serves the search, so no geocoding server is asked.
- **The method** follows the place's country (Tunisia, Algeria, Morocco, Egypt, Umm al-Qura, France UOIF, and 16 others; the Muslim World League elsewhere). The user can choose another, the Hanafi Asr, and move each time by up to 30 minutes to match the mosque.
- **Far north:** above 48° Fajr and Isha take a seventh of the night. Inside the polar circles the package gives nonsense, so the nearest latitude with a sunrise and a sunset stands in.
- **Travelling:** when the app is shown, a place that came from the phone's location follows the phone once it is 25 km away. A chosen town never moves.

**The adhan** (off by default; a switch on the Prayer times screen):
- **Each prayer its own way:** adhan, vibration, silent notification, or off. Tap the prayer's row.
- **Recording:** the whole adhan (2 min 34 s) or its opening takbir (31 s). "Test the adhan" calls it at once on the real channel.
- **How it sounds:** a notification's sound on a channel per tone (`adhan_full`, `adhan_takbir`, `adhan_vibrate`, `adhan_silent`), since Android fixes sound and vibration per channel. It follows the notification volume and is quiet when the phone is on silent. A swipe or a tap stops it. The notification leaves the shade after 30 minutes.
- **On the minute:** exact alarms (`SCHEDULE_EXACT_ALARM`), for the adhan only. This reverses §23's "no exact alarms" for this one feature; the reading and dhikr reminders stay inexact. Android 14+ leaves the permission off until the user allows it: the app explains, opens the setting, and until then each prayer gets a silent notification (a call to prayer an hour late is worse than none) and the screen says so.
- **Scheduled 30 days ahead** (about 150 alarms, ids 2000–2498, the same prayer of the same day keeping its id), moved on whenever the app is shown or hidden. After the last day's Isha a notification asks the user to open Rafiq once.
- **Force-stop:** the plugin's list of pending notifications is its own record, not Android's. A phone that force-stops the app drops the alarms and leaves the record. So the first scheduling of each process sets every adhan again (12 at once, the rest 40 ms apart); later ones only what changed.
- **Taraweeh mode** keeps the adhan silent for 3 hours: the microphone is listening.

**The recording** (`android/app/src/main/res/raw/`, notice in `assets/adhan/NOTICE.txt`, built by `data/build_adhan.py`):
- "Beautiful adhan.ogg" by Adam-synagda, Wikimedia Commons, CC0 1.0 (public domain dedication). Kept byte for byte (SHA-1 pinned); the takbir is its first two phrases, cut in the silence after them without re-encoding.
- Checked by machine, not by ear: twelve phrases in the order of the adhan, by their silences and a rough transcription. **The owner should listen to it before release.**
- Other recordings were set aside: one "public domain" file is a 1985 performance taken from YouTube; a 42-second CC0 file is an iqama.
- **No Fajr adhan** ("as-salatu khayrun mina n-nawm") was found under a public-domain dedication, so Fajr plays the general adhan.

**Emulator** (Pixel XL, Android 16, debug build over 0.6):
- Android asked for the approximate location only. Tunis was found in about 20 seconds, and the times matched the tests.
- With alarms not allowed: 147 inexact alarms, Isha with a 17-minute window, and the notice on the screen. Allowed from the notice: the same 147 became exact (`window=0`).
- **The whole adhan plays.** The test's sound was still playing at 147 s and had ended by 160 s. No 30-second cut on Android 16.
- **On time, asleep:** screen off, deep Doze forced, the clock set 20 s before Isha: the notification was posted 18 ms after the minute.
- **A platform trap, found and fixed.** Android 16 gathers an app's ungrouped notifications into one group, and marks a newcomer silent before it sounds when another is already in the shade. The first adhan with a reading reminder present was mute (`MUTE_REASON_FLAG_SILENT`, read from the event log and Android's source). The adhan now names its own group: with a reading reminder and four adhans in the shade, Fajr sounded at full volume and kept playing.

**Tests:** 478 (401 before).
- The times against the NOAA solar equations, worked out apart from the package (Tunis on two dates, Makkah, Jakarta, Honolulu), the methods, the Hanafi Asr, offsets, the far north and the poles.
- The settings record (round trip, parts a later version wrote, unreadable records set aside), the town list (search in three languages, nearest town, bad rows), scheduling, each alert, the permission refused and taken back, Taraweeh, travelling, the day moving on.
- Accessibility in both themes and at 200% text. 200% found two real faults: the times list opened scrolled after the intro, and a row overflowed.
- 6 new goldens, More re-rendered. 107 new strings in three languages.

**Decisions for the owner:**
1. **Jerusalem** is listed once, in Palestine, and PS is named "Palestine" in English. GeoNames files the city under IL. This is an editorial choice, written in `data/build_places.py` (`COUNTRY_OF`) and `assets/places/NOTICE.txt`, and one line to change.
2. **The recording:** listen to it; replace it if another muezzin is preferred (one file and its SHA-1).
3. **Play:** confirm in the Play Console whether `SCHEDULE_EXACT_ALARM` needs a declaration. Data safety now includes approximate location, used on the device only.

**Open:**
1. A real phone (Galaxy A16): the whole adhan with the screen off, and what Samsung's battery saver does to the alarms.
2. The same Android 16 grouping silences the daily reading reminder when a dhikr is in the shade (seen on the emulator). Giving those two kinds a group is the likely fix; not done here, untested.
3. A Fajr recording. iOS: the default sound only (a 30-second limit, 64 pending notifications), unverified without a Mac.
4. Native review of the new French and Arabic strings and of the method names.
5. Later: a background top-up of the month, a reminder before the prayer, Qibla, adhkar "Now" from the real prayer times.

## 27. Taraweeh on the phone, offline (2026-11-11)

The owner asked for Taraweeh mode to work with no laptop and no internet. It now does: the whole recognition pipeline runs on the phone (§15's shipping target, §17 M2).

**The engine in Dart** (`mobile/lib/core/engine/`): index, matcher, tracker, energy VAD, segmenter and listener, a port of `engine/src/rafiq/` (normalize was ported in §16).
- **Exact parity, checked:** `tools/golden/make_golden.py` now also writes the matcher's results on 190 queries, the tracker's state after every step of 15 scenarios (10 recordings of real speech-model output from `eval/results/transcripts`, 4 simulated noisy streams with al-Fatiha every rakʿah, and one with hint, lock, "the imam is here", preview and reset: over 1,500 steps), and the segmenter's chunks on synthetic audio built from integers. The Dart tests reproduce them all exactly (confidence to the 3 places Python reports). CI checks the files are current.
- **rapidfuzz** was reimplemented (Levenshtein similarity, `fuzz.ratio`, `process.extract`'s order) and checked against it on 1,614 real misheard words and 20,000 word pairs: no difference.
- **One change to the Python tracker:** its "check right where I expect" loop iterated a set, whose order follows hashing. It now uses a fixed order (end, then anchor), which the port reproduces. The engine tests and both benchmark gates are unchanged.

**On the phone** (`OnDeviceRecognitionEngine`, `lib/services/ondevice/`), behind the existing `RecognitionEngine` interface, so the Taraweeh screen did not change:
- **One background isolate** runs segmenter, speech model and tracker; the UI isolate only batches the microphone into 250 ms frames. The reader never waits on recognition.
- **Catch-up, as the server does it (§11, §12):** audio that arrives during a transcription is merged and transcribed as one block, so the next result is about *now*. Past 15 s the oldest is dropped, and a short notice says so in the interface language.
- **Partials adapt to the phone:** live previews only while a transcription costs under half the audio's length (a running average), and at most half the model's time. Otherwise finals only. On the emulator, uncapped previews kept the model busy 95% of the time, which over a Taraweeh means heat and battery.
- **Speech model:** the Quran Whisper `quran-basetrim` (int8, 55 MB, §16), 2 threads, 0.5 s of trailing silence. It is **bundled in the app** (`assets/models/`) and copied once to the app's storage, where sherpa-onnx opens it by path: no download, so it works offline from the first run. A new model version replaces the old copy.
- **Not in git:** the model files are 55 MB. `tools/whisper_export/install_model.py` copies them from `build/whisper_onnx/` and writes a manifest (sizes, SHA-256). A build without them works, and Taraweeh mode says it has no speech model.
- **Failures** are explained, not shown raw: the model could not start (memory or storage: try again), or the build has no model.
- **The development server** stays, behind Settings → Developer → *Recognise on a computer* (off by default). Its address and *Test connection* show only while that is on. The introduction now says Taraweeh mode works on the phone without internet, and "Taraweeh without a computer" left the *Coming soon* list.

**End to end on the emulator** (`integration_test/ondevice_test.dart`): four recitations built by `eval/phone_streams.py` from EveryAyah (three reciters; clean, mosque and the back of a mosque, as in `eval/audio_bench.py`), each joined late, told nothing, played in real time through the bundled model. Scored like the server benchmark: a final is acceptable when the ayah on screen is within one of an ayah heard in it.

| Recording | Right ayah | Found after | Wrong finals | Ayah delay (median) | Model busy |
|---|---|---|---|---|---|
| Alafasy, Ad-Duha 1–11, clean | 100% | 4.9 s | 0 | 0.7 s | 51% |
| Alafasy, al-Fatiha then al-Kahf 1–6, mosque | 91% | 8.2 s | 1 | 2.3 s | 49% |
| Husary, al-Hajj 30–33, mosque | 77% | 2.9 s | 0 | 1.8 s | 42% |
| Sudais, al-Aʿrāf 29–32, back of a mosque | 42% | 30 s | 0 | 3.1 s | 56% |

Before the cap on previews, the same run: 100%, 91%, 81% and 67% right; 0.4 s delay on the clean one; the model busy 71–96% of the time. The far room's score moves most between runs: it takes 30 s to find the imam in both, and the finals before that count as wrong with only 12 in all. No wrong jump on screen in any run but one final in the mosque al-Fatiha stream.

- **First run:** copying the model out of the bundle took 2.4 s, and loading it 4.4 s the first time (1.1–1.2 s after).
- **The emulator is not a phone.** It runs on this laptop's x86 CPU, several times faster than a budget phone's (the Galaxy A32 needed 3.1 s for a typical chunk, §16). On such a phone the engine falls back to finals only, and each ayah shows when the imam pauses after it.

**Tests:** 494 (482 before): the golden parity tests above, the engine through a real isolate with a scripted model (each ayah, partials, lock and "the imam is here" in order, falling behind, the three failures, cancel), the listener's adaptive and capped partials, which engine the app uses, the new notices and the developer switch. Goldens re-rendered for More, the introduction and the hint sheet ("Getting ready…" behind it). Strings: 8 new and 4 reworded in three languages, 3 removed.

**Next, on the owner's phone (Galaxy A16):**
1. `integration_test/ondevice_test.dart` on the phone itself: the real speed, and whether previews stay on.
2. A real Taraweeh-like test: the phone on a table during a jahrī prayer (Maghrib, ʿIshāʾ).
3. A 90-minute session: battery and heat.
4. If it is too slow: a smaller or distilled Quran model behind the same loader (§16's decision rule).
5. Release: the release APK for arm64 phones is 91 MB (the model is 55 MB of it). Play Asset Delivery can move the model to an install-time pack. *(Done in §43, as a fast-follow pack: an install-time pack would not have made the Play download smaller.)*

## 28. Build 0.9: reminders that are seen, and no audio (2026-11-11)

The owner, testing 0.8: the adhkar "disappear quickly" and "appear only in the notification bar"; they should show "in the screen (top right) as a small readable indication" and stay until tapped. The other notifications "are missed most of the times". And the recitation audio is dropped: the app is already over 50 MB.

**Why they were missed** (found in the code, then seen on the emulator):
- **The dhikr removed itself after 8 seconds** (`timeoutAfter`, §25). With the phone in a pocket it was gone before anyone looked.
- **The reading reminder had default importance:** a sound and an icon, never at the top of the screen.
- **Android 16's grouping trap (§26, open item 2):** the reading reminder and the dhikr had no group, so one arriving while another of the app's was in the shade was marked silent.
- **Inexact alarms:** the reading reminder could come up to an hour late.
- **After a force-stop** the dhikr alarms were gone, and the plugin's own record still listed them, so rescheduling changed nothing (the adhan already set everything again per process; the dhikr did not).

**The dhikr card** (`android/.../Dhikr.kt`, the app's own Kotlin; reverses §25's "an app cannot choose the top-right corner"):
- **A small card at the top right of the screen, over any app,** until it is tapped: "Remember Allah" in rubric red, the dhikr in Amiri, its meaning (two lines at most; none in Arabic), a ✕. Rubric's colours, light or dark with the phone. Touches elsewhere go to the app underneath. One at a time: a new dhikr replaces the words.
- **Needs "Appear on top"** (`SYSTEM_ALERT_WINDOW`, "Display over other apps" on a Pixel). Turning dhikr reminders on explains it and opens the setting. Android 11 and later open the list of apps, not Rafiq's page, so the text says to find Rafiq in it. "Use notifications instead" skips it.
- **Without it,** a dhikr is a silent, high-importance notification in a group of its own that stays in the shade until tapped (it opens the Adhkar) or swiped away. Taking the card back later asks for permission to notify, which choosing the card skipped.
- **One alarm at a time:** Dart sends the two weeks of adhkar; Kotlin keeps them and sets only the next alarm, and each one that fires sets the one after it. On the minute when exact alarms are allowed (the adhan asks), else within Android's window. A restart of the phone or an update sets the next again and shows a card that was still waiting. Every process sends the list once, so a force-stop is mended the next time the app opens.
- **Settings** (Adhkar screen and Settings): *On the screen* (allowed or not; opens the setting either way) and *Show one now*.
- What flutter_local_notifications scheduled for the dhikr before (ids 1000–1499) is cancelled once. iOS keeps the plugin path, without the 8 seconds.

**The reading reminder:** a new channel, `reading_reminder`, of high importance (at the top of the screen, with the phone's sound), since Android fixes a channel's importance once created; the old `daily_reading` is deleted. Its own group. On the minute when exact alarms are allowed.

**The audio is gone:** the *Coming soon* group on More (its only row was recitation audio), and the greyed *Listen* button and its line in the ayah sheet. Translation and Tafsir now share the row. 6 strings removed.

**Emulator** (Pixel XL, Android 16, debug build over 0.8):
- *Show one now*: the card at the top right, over the app and over the home screen. A tap closed it (its window gone).
- **The real thing:** the app's process killed, the clock moved to 13:59:45. At 14:00 Android started the app's receiver and the card came up; the 16:00 alarm was set (exact, `window=0`).
- **It stays:** screen off for 40 s, on, unlocked: the card was still there. The process holding it is "important foreground", so Android does not reclaim it.
- **Force-stop:** the alarm survived it on Android 16; opening the app set it again in any case.
- **Without "Appear on top":** at 16:00 nothing showed, because the app was not allowed to notify either (the gap fixed above). Allowed, at 18:00: a notification of importance 4 in group `dhikr`, which stayed; a tap opened the Adhkar.
- **The reading reminder** at 18:10, with that dhikr already in the shade: sound and vibration (`notification_alert` buzz=1 beep=1), importance 4, group `reading`. Before, this is the case Android 16 silenced.

**Tests:** 499 (494 before): turning on with the card, allowed already, notifications instead, the setting refused, neither allowed, the card taken back later, show one now, the close label, and More without the audio. Goldens re-rendered: More and the ayah sheet. Strings: 8 new, 1 reworded, 6 removed, in three languages.

**Open:**
1. **The Galaxy A16:** the card with One UI ("Appear on top"), and whether Samsung's battery saver lets the alarms through with the app closed for a day. If it does not, Settings → Apps → Rafiq → Battery → Unrestricted, and perhaps a hint in the app.
2. **Play:** `SYSTEM_ALERT_WINDOW` is a special permission the user grants; confirm in the Play Console that it needs no declaration, alongside `SCHEDULE_EXACT_ALARM` (§26).
3. Native review of the new French and Arabic strings.

**The adhan recording** (same day, the owner's choice, for every prayer):
- `data/adhan/adhan.mp3` (MP3, 16 kHz mono, 2 min 32 s, twelve phrases), SHA-1 pinned in `data/build_adhan.py`, which now makes both sounds from it: `adhan_full.mp3` (the whole adhan) and `adhan_takbir.mp3` (the four opening takbirs, cut at 26.0 s in the silence after them, with a 0.3 s fade).
- **Louder:** the recording peaked at -9.9 dBFS; both files are raised to -1 dBFS (+8.9 dB). A notification plays at the notification volume, so a quiet file is a quiet adhan.
- **Same names** (`adhan_full`, `adhan_takbir`): Android finds a channel's sound by name, so phones with the app already installed play the new one after the update, with no new channel. The `.ogg` files are gone (two raw resources of one name do not build); the check in CI says so if one comes back.
- **Source:** supplied by the owner; no reciter credit (owner's decision, 4 December 2026). The CC0 credit for the earlier recording left Settings → About and the README.

## 29. Word tracking, phase 1: the WordTracker before any model (2026-11-12)

**The decision behind it** (research, 2026-11-11/12): keep the Quran Whisper for finding the ayah and recovering, and add word-by-word tracking from a small **streaming CTC model** whose letters are *aligned* against the known text, not recognised. Aligning is almost free; Whisper's per-chunk decoder (≈1.9 s fixed on the Galaxy A32, §16) is what is expensive.
- **The model:** our own Zipformer2 CTC (icefall, causal, ~20–25M parameters, letter units), aiming at 22–30 MB int8. It loads through the sherpa-onnx we already ship (`OnlineZipformer2CtcModelConfig` is in 1.13.4; results carry `tokens` and `timestamps`, not probabilities).
- **Not Muno459/zipformer_p-arabic-v2** (the best ready model, 73 MB): its licence forbids paid or ad-supported apps, and the owner wants the core free of that. **NVIDIA's Arabic FastConformer** (CC BY 4.0, EveryAyah in training, ~115M parameters, not streaming) serves as an offline labeller and baseline, not on the phone.
- **Data:** EveryAyah (about 390 h; its card: "Licensing of the individual recordings is not documented") plus CC BY word timings (cpfair/quran-align, QuranLab). Tadabur is non-commercial: excluded. No corpus documents the rights to the recordings themselves, the Whisper model we ship included: get advice before monetising.
- **The benchmark reciters** (`eval/audio_bench.py`, `eval/phone_streams.py`) must be held out of training.

**Phase 1, done:** the word tracker, built and measured on simulated letter streams, independent of any model.
- **`rafiq.words.WordTracker`** (Python reference) and `mobile/lib/core/engine/word_tracker.dart` (port). Anchored by the ayah tracker at a word; then fed letters, one row of an edit-distance alignment per letter against a window of the text (20 words behind, 30 ahead, sliding with the imam). About 100–170 µs a letter in Python; a CTC model emits about 12 a second.
- **What it handles:** silent letters cheap to drop (long vowels, hamzat al-wasl, the lam of al- before a sun letter) and similar sounds cheap to confuse; madd and pauses cost nothing; going back to any earlier word start at a fixed cost (repeats); the basmala as an optional segment; any position in the window found again within a few words.
- **Failing safe:** it stops highlighting when the recent error rate climbs, at once after a burst of bad letters, and once past the end of its window. Anchored in al-Fatiha, the window ends with 1:7 ("amin" is close to 2:1 "الم"). `pause()` after a long silence (rukuʿ, sujud) makes it re-confirm with fresh letters, because bism and al- fit almost anywhere. Lost after 30 unsure letters, for the ayah tracker to anchor it again.
- **Model-independent:** any tokens that normalize to Arabic letters (letters, subwords, words, with diacritics) and no use of time. Confidence is sums and ratios, so Dart reproduces Python exactly.
- **`rafiq.word_sim`:** letter streams with timing and the truth per letter: misheard, dropped (silent ones three times as often) and invented letters, garbled words, repeats of 2–6 words, a whole ayah again, fillers ("amin", takbir, coughs), the basmala aloud half the time, al-Fatiha every few ayahs after 15–40 s of silence. `run` plays the ayah tracker: anchors 4 s late at the word heard 2 s before, at the start, after each far jump, and when lost.

**`eval/word_benchmark.py`** (30 passages; CI runs `--quick --check`, 4 s). Over the letters after the first anchor:

| Scenario | Shown | Exact | Within one word | Wrong (> 2 words off) |
|---|---|---|---|---|
| clean | 97.8% | 98.6% | 99.9% | 0.06% |
| light | 88.5% | 95.5% | 99.5% | 0.37% |
| light + al-Fatiha | 78.8% | 95.6% | 99.4% | 0.39% |
| heavy | 62.9% | 90.8% | 99.0% | 0.49% |
| heavy + al-Fatiha | 55.8% | 91.3% | 98.9% | 0.49% |
| broken (a model that hears little) | 9.1% | 82.2% | 97.0% | 0.63% |

The wrong highlights left are blips of 1–4 letters (0.1–0.4 s) when the imam goes back: his first letters also fit what he would have said next. Tuning chose fewer wrong words over more time shown (`burst_cost` 2.0 over 2.5). Simulated letters are kinder and more regular than a real model's, so these are regression floors, not promises.

**Tests:** 11 Python (`engine/tests/test_words.py`: clean, a late anchor, a repeat, the basmala aloud and not, leaving the text, al-Fatiha's window, a pause, subword tokens, simulated and broken streams). Dart: `test/core/word_tracker_golden_test.dart` replays `test/golden/word_tracker.json` (6 scenarios, about 3,200 calls: idle, tracking, uncertain, lost, the basmala, pauses, re-anchors, window slides), every state exact. 501 Flutter tests (499 before), 119 engine tests (108 before).

**Not yet:** nothing in the app uses it. No model, no UI, no change to `RecognitionEngine` or `TrackState`.

**Next:**
1. **Real streams without our model:** NVIDIA's CTC (offline, laptop) and faster-whisper's word timestamps over `eval/phone_streams.py`, scored against CC BY word timings (quran-align covers Alafasy and Husary). Needs those downloads: ask first.
2. **Training data pipeline and a first Zipformer2-small CTC run** (cloud GPU), with a provenance file for every source.
3. **Go/no-go:** letter error on held-out reciters with mosque augmentation, real-time factor on the A32 and A16 (bench screen), and the word tracker within one word on real streams.
4. **Integration** behind a flag after the Ramadan release candidate: the engine anchors the word tracker from the ayah tracker, calls `pause()` on long silences, and adds the word to what the screen shows.

## 30. Word tracking, phase 2: the word tracker on real Whisper output (2026-11-12)

**What was measured:** the word tracker (§29) fed with what Rafiq's Quran Whisper **actually produced**, not simulated letters. No model was run and nothing was downloaded: `eval/word_replay.py` replays the 40 recordings already in `eval/results/transcripts` (12 reciters × clean, mosque and far rooms, 60 minutes of recitation, 6,040 partials and 701 finals) through the **existing ayah tracker, unchanged**, and the word tracker anchored from it (`rafiq.word_eval`).
- **Whisper is not a letter stream:** each partial re-transcribes the breath so far and revises itself. The word tracker is snapshotted at each breath's start, every result restores the snapshot and feeds its whole text, and a final commits. `pause()` after a 2.5 s gap between breaths.
- **Anchoring:** after a final, at the ayah tracker's word, when the word tracker is idle or lost or the two disagree by more than one ayah.
- **Two modes:** *partials + finals* (a phone fast enough for previews) and *finals only* (a slow phone, §27). Finals-only reuses the result times recorded with partials running: slightly pessimistic.
- **Truth:** ayah level is **exact** (each stream's timeline). Word level is **approximate**: the recordings have no word timings, so each ayah's time is shared out among its words by letter count.
- **The model:** these recordings are the laptop's **faster-whisper int8** (CTranslate2) build of the same Tarteel model, not FP32 and not the phone's sherpa-onnx int8 export. The device was not recorded; ~0.34 s a call, the same for 1 or 6 s of audio (Whisper's fixed 30 s window), matches the CPU.

**Laptop, faster-whisper int8, 40 runs** (`eval/results/word_replay/laptop_int8.json`):

| | Partials + finals | Finals only |
|---|---|---|
| **Exact, ayah level** | | |
| Highlighted word in the ayah being recited | 96.4% | 76.1% |
| Highlighted word in a wrong ayah (neither that one nor the one before) | **0.00%** | **0.00%** |
| Wrong-ayah stretches per hour | 0 | 0 |
| Ayah tracker's ayah right (for comparison, all recited time) | 79.2% | 81.1% |
| **Approximate, word level** | | |
| Word highlighted (share of recited time) | 64.7% | 65.3% |
| Within one word, when highlighted | 81.9% | 33.6% |
| More than two words off, when highlighted | 4.2% | 48.9% |
| **Useful: highlighted and within one word (all recited time)** | **53.0%** | **21.9%** |
| Aligned: within one word of the audio the result covered | 84.4% | 83.8% |
| Word starts → highlighted (median / p90) | 0.76 / 1.94 s | 3.72 / 6.93 s |
| Recovery to a right highlight (median / p90) | 0.60 / 1.80 s | 4.85 / 7.95 s |
| First right-ayah highlight (median) | 11.0 s | 17.2 s |
| **Speech model, as recorded** | | |
| Transcription per result (median / p90) | 338 / 423 ms | 395 / 464 ms |
| Audio end → result ready (median / p90) | 0.35 / 0.51 s | 0.63 / 0.83 s |

By room (partials + finals): useful 62% clean, 55% mosque, 41% far; never a wrong ayah in any room.

**What it says:**
- **The tracking is right; Whisper's timing is the limit.** Against the audio each result covered, the highlight is within one word 84% of the time in both modes. On screen, the offsets centre half a word *behind*, and the "more than two words off" cases are mostly 3+ words behind: a result is ready 0.35 s after its audio, and partials come every 0.5 s at best. The other ~16% is in part the letter-count interpolation (long madd, silence inside a recording).
- **Never a wrong ayah:** anchored by the ayah tracker, the word tracker did not once highlight a word outside the ayah being recited or the one before it, in any room.
- **Finals only is not usable for word highlighting:** the highlight sits on the last word of the previous breath while the imam recites the next one, for 3.7 s on average. Coverage looks the same, but only 22% of the time is it the right word. On a phone that cannot run partials (the A32, §16), Whisper alone cannot drive word highlighting; at most it can be hidden between pauses.
- **Coverage is capped by detection:** 11 s to the first right ayah (median), out of ~90 s runs, and longer in the far room.

**Phone, sherpa-onnx int8:** **not measured yet**, as no phone was connected. `integration_test/ondevice_test.dart` now also writes each stream's events and timeline into `results.json` (test code only), and `eval/word_replay.py results.json` scores it the same way, reported apart from the laptop. The run reinstalls the app, which wipes its data on the device.

**Limits:** studio EveryAyah audio with simulated rooms, no imam repeats or rakʿah pauses, and the Tarteel Whisper was trained on EveryAyah: optimistic. Word-level numbers rest on interpolated times. The simulated benchmark (§29) is a different measurement and is not mixed in.

**Not changed:** the app, the recognition pipeline, the ayah tracker. Nothing highlights words for users.

**Tests:** 4 new (`engine/tests/test_word_eval.py`: interpolation and the basmala, partials that revise themselves, finals only, the scores on hand-made screens). 123 engine tests.

**Next (each needs the owner's go-ahead):**
1. **The phone run** on the A16 (a spare phone, or after a backup): sherpa int8's own text and timing, and whether partials stay on.
2. **Exact word truth:** the CC BY quran-align timings (small, Alafasy and Husary among them) would replace the interpolation for those reciters.
3. **A streaming CTC model** (§29) is what removes Whisper's 0.35–0.85 s result age and 0.5 s cadence, and what a phone without partials needs.

## 31. Word tracking, phase 3: exact word timings for the evaluation (2026-11-12)

**Why:** §30's word-level numbers rested on word times shared out by letter count. This replaces them with measured times where they exist, to make the evaluation trustworthy before deciding whether a new speech model is needed.

**The data** (the owner approved this one download):
- **quran-align**, Collin Fair, `release-2016-11-24`, https://github.com/cpfair/quran-align. Data **CC BY 4.0**, code MIT.
- One archive, 5,807,871 bytes, SHA-256 `5eeb045d8a7895208c94d2d7ec243567f8f550728835411527c4ffa1e789c9b7`. GitHub publishes no digest for assets that old: the size matched the release API and the hash is pinned in `eval/fetch_quran_align.py`. Each kept file is also checked against the SHA-1 the archive's own README lists.
- **Kept, unchanged, outside git** (`eval/data/`, ignored): the 6 recitations our recordings use, the README, the licence, and `SOURCE.txt` with the attribution. The archive and the other 6 recitations were discarded.
- **Two flaws in the published data:** the Sudais file carries the aligner's crash log on a line before its JSON (only the JSON is read), and Shuraym's 12:76 has no timing (33 deletions).

**Checks, before anything was scored** (`eval/verify_quran_align.py`):
1. **The words they number:** Tanzil Uthmani split on spaces, without its 4,578 pause marks and without the basmala. This fits 99.82–99.92% of ayahs' highest word index in all six files; with the marks counted, 55%. That is `Verse.text_uthmani` without the marks.
2. **Mapping onto our words** (Simple Clean, normalized; monotone, by letters): **6,236 of 6,236 ayahs (100%)** with every group at least half alike (99.60% at least 70%). 76,901 groups, 366 not one-to-one, almost all the vocative: Uthmani يٰٓأَيُّهَا is our يا ايها. The 99% threshold was met.
3. **Against our audio**, the very EveryAyah files the recordings were built from (the local cache, nothing downloaded): the last word ends inside the file, and the first word's start and the last word's end are within 0.25 s and 0.6 s of where speech starts and ends.

| Our files | Timed on | Pass | First word vs speech start (median) | Verdict |
|---|---|---|---|---|
| Alafasy 128 | same | 57/60 | −0.035 s | trusted, 3 ayahs excluded |
| Sudais 192 | same | 6/6 | −0.050 s | trusted |
| Minshawy Murattal 128 | same | 4/4 | +0.035 s | trusted |
| Shuraym 128 | same | 4/4 | +0.010 s | trusted |
| **Husary 128** | **Husary 64** | 10/10 | +0.010 s | **trusted:** the other bitrate is cut the same |
| **Abdul Basit Murattal 192** | **Abdul Basit Murattal 64** | 4/4 | −0.065 s | **trusted** |

The three Alafasy failures are real timing errors in the data: in 55:11 and 55:24 the last word ends 1.7–2 s before its held madd does, and in 78:12 the first word starts 0.6 s early, in silence. **An ayah that fails is excluded from exact scoring.** The check covers each ayah's first and last word only; inside an ayah, word boundaries rest on the author's stated accuracy (mean under 73 ms against another tool).

**Exact against interpolated, on the same recordings, ayahs and moments** (`eval/word_replay.py --truth quran-align`; 22 of the 40 laptop recordings, 32 minutes; laptop faster-whisper int8; `eval/results/word_replay/laptop_int8_exact.json`):

| | P+F exact | P+F interpolated | Finals exact | Finals interpolated |
|---|---|---|---|---|
| Wrong ayah (exact, timeline) | 0.00% | 0.00% | 0.00% | 0.00% |
| Within one word, when highlighted | **85.5%** | 82.4% | **23.0%** | 32.7% |
| More than two words off | **2.2%** | 4.3% | **57.5%** | 48.0% |
| Useful: highlighted and within one word | **54.2%** | 52.2% | **14.4%** | 20.4% |
| Aligned: within one word of the audio covered | **98.8%** | 86.3% | **99.2%** | 83.4% |
| Word start → highlighted (median / p90) | **1.17 / 1.77 s** | 0.84 / 2.26 s | **4.75 / 6.78 s** | 3.88 / 6.93 s |
| Recovery (median / p90) | 0.52 / 1.35 s | 0.62 / 1.85 s | 5.60 / 8.60 s | 5.25 / 9.70 s |

Same files (15 runs) and other bitrate (7 runs) agree: useful 53.9% and 54.5% with partials.

**What the exact truth changed:**
- **The word tracker is more accurate than §30 said.** Against the word at the end of the audio each result covered, it is right 73% of the time, one word behind 24%, ahead 2%; within one word 98.8%. Interpolation had made it look ahead (+1: 26%) and 12 points worse. Its errors are timing, not tracking.
- **Whisper's delay is longer than §30 said:** a word is highlighted 1.17 s after it starts (median), not 0.84 s.
- **Finals only is worse than §30 said:** 14% useful, not 20–22%, and 57% of the highlighted time more than two words off.
- **Unchanged:** never a wrong ayah; partials double what finals alone give.

**Limits:** 32 of 60 minutes have exact word truth (6 of 12 reciters); the rest stay interpolated (§30). Still studio audio with simulated rooms, no imam repeats, and a Whisper trained on EveryAyah. Laptop recordings only: the phone (sherpa int8) is postponed with the A16.

**Tests:** 6 new (`engine/tests/test_word_truth.py`: the words quran-align numbers, the whole mapping and the vocative, a refused mapping, timings shared out and missing, the crash log, both truths scored at the same moments), using only data in the repository. 129 engine tests.

**Not changed:** the app, the recognition pipeline, the ayah tracker.

## 32. Word tracking, phase 4: smarter highlighting from the same results (2026-11-12, not committed)

**Question:** can the display hide stale words, or move ahead between Whisper results, to make word highlighting better without a new model? Evaluation only (`rafiq.word_display`, `eval/word_display_bench.py`): the recorded laptop Whisper output (faster-whisper int8) replayed through the unchanged ayah and word trackers. Every moment is **confirmed** (a result supports it), **predicted** (estimated between results) or **hidden**. A policy sees only the results that have arrived by then. The baseline policy reproduces §31 exactly.
- **Suppression:** hide a confirmed word once its audio is older than 0.5, 0.75, 1, 1.5 or 2 s.
- **Prediction:** pace in letters per second of speech, measured on each finished breath. The highlight walks on from where the imam was when the last result's audio ended, by at most 1–2 words, never into the next ayah, not after a pause (unless the usual pause length is modelled), only after 2–4 breaths of plausible pace, not for 2 results after he goes back, and not past a horizon. 32 variants.
- **Fairness:** chosen on 15 exact-truth runs (Alafasy, Sudais, Minshawy, Shuraym) by useful − 2 × wrong, then reported on held-out reciters: Husary and Abdul Basit (exact, 7 runs) and 18 more runs (interpolated truth, reported apart).

**Partials + finals** (wrong = more than two words off; shares of recited time):

| | Tuning, 15 runs | | | Held-out exact, 7 runs | | |
|---|---|---|---|---|---|---|
| | useful | wrong | latency | useful | wrong | latency |
| Baseline | 53.9% | 2.05% | 1.15 s | 54.5% | 0.36% | 1.34 s |
| Hide > 1 s | 50.1% | 0.70% | 1.12 s | 47.9% | 0.00% | 1.34 s |
| Hide > 1.5 s | 52.4% | 1.06% | 1.15 s | 50.9% | 0.04% | 1.34 s |
| Hide > 2 s | 53.5% | 1.54% | 1.15 s | 52.6% | 0.24% | 1.34 s |
| Predict (1 ahead, pause modelled) | 59.9% | 1.40% | 0.75 s | 55.7% | 0.36% | 1.06 s |
| Predict + hide > 1.5 s | 59.1% | 0.64% | 0.75 s | 52.7% | 0.05% | 1.06 s |

- **Suppression** trades useful time for fewer wrong words, smoothly, with no sharp optimum. At 1.5 s: wrong time −48% (tuning) and −89% (held-out) for 1.5 and 3.6 points of useful time. Wrong stretches per hour 150 → 103 and 37 → 9.
- **Prediction** helps most where Whisper lags most, the fast imams (Shuraym: useful 48.6% → 58.5%, wrong 6.5% → 2.1%, combined), and little or not at all for slow ones with long madd (Husary −4 points combined). Its tuning gain (+6.0 points) shrinks to +1.2 on held-out reciters. The highlight moves back twice as often (1.0 → 2.2 a minute), and a third of the time what is shown is a guess. On the interpolated held-out set it looks worse (useful −2.6), but that truth runs late (§31), which penalises any highlight that moves ahead: inconclusive there.
- **Never a wrong ayah** with any policy.

**Finals only:** the baseline shows a word more than two off 43% of the time. Suppression is essential (at 2 s: 1.5%) but leaves 84–90% of the time hidden and 10% useful; prediction adds 1–2 points. Neither makes word highlighting viable without live previews.

**Verdict:** suppression is one comparison, cuts wrong highlights on every held-out set, and is required if word highlighting is ever shown (1–1.5 s, the exact value depending on how a wrong word is weighed against none). Prediction's out-of-sample gain is small, it doubles backward corrections, and its handling of repeats, rakʿah pauses and al-Fatiha is untested on real audio (these recordings have none). It does not justify its complexity now.

**Limits:** 22 exact runs, 6 reciters, 3–6 runs per reciter (by-reciter and by-room numbers include the tuning runs); studio audio with simulated rooms; laptop model only; finals-only reuses timings recorded with partials running. Results: `eval/results/word_display/laptop_int8.json`. Tests: 5 new (`engine/tests/test_word_display.py`), 134 engine tests.

## 33. Word highlighting in Taraweeh mode, behind a developer flag (2026-11-12, not committed)

**The feature:** Settings → Developer → *Highlight the word (experimental)*, **off by default**. On, Taraweeh mode colours the word being recited in `rubric` (the cinnabar of the margin rule and the end marker), on the scrolling reader. No prediction: the word is the one the speech model last confirmed. The Whisper model, the ayah tracker and every existing behaviour are unchanged.

**How it works:**
- **In the recognition isolate** (`ondevice_engine.dart`): a `WordFollower` (`lib/core/engine/word_follower.dart`) next to the ayah tracker, created **only when the flag is on**. Partials are fed to a copy of the word tracker taken at the breath's start (`WordTracker.copy()`), so a revision replaces rather than adds; finals commit. After a final it anchors from the ayah tracker when idle or lost or more than an ayah apart, `pause()` after a 2.5 s gap, `pause()` when audio is dropped, and it anchors on "the imam is here". If it ever throws, it is switched off for the session and the ayahs carry on. The result travels as `Heard.word` (verse, Simple Clean word index); the server engine sends none.
- **The same as evaluated:** on 5 recordings of real Whisper output (1,000 events), the Dart follower reproduces Python's `replay_words` (§30–31) event for event (golden `word_follow.json`).
- **Uthmani words** (`lib/core/text/word_map.dart`): the reader shows Uthmani, the engine counts Simple Clean words. Port of `map_verse` (§31), equal to Python on **all 6,236 ayahs** (golden `word_map.json`, the 805 not one-to-one), all trusted. Each Uthmani word is one displayed piece (the text cut at its spaces, pause marks kept with their word), checked on every ayah. An untrusted mapping highlights nothing.
- **What is shown** (`lib/features/listen/word_highlight.dart`): a word only if the flag is on, the session is listening, the latest result named a word (one without hides it at once), the ayah engine is sure, the word is in the ayah the screen marks (so nothing during al-Fatiha's excursion or the basmala), the mapping is trusted, and its audio is at most **1.5 s** old (arrival minus transcription time; *Hide the word after* offers 0.75–3 s). A timer hides a stale word even if no result comes again; stopping, pausing or failing clears it.
- **The text does not change:** `AyahBlock` cuts the current ayah into one span per piece, each space kept with its piece, so the characters, font, shaping and line breaks are those of the plain text; only one word's colour differs. Without a word it is built exactly as before.

**Tests:** 29 new, 530 Flutter tests in all (49 screenshot goldens skipped off Linux); 129 engine tests; analyzer, format, golden check, data checks and the text, detection and word gates pass.

**Not verified:**
- On a phone: speed (a copy and a partial's letters per transcript, expected well under 1 ms), whether partials stay on, the highlight in a dim hall, TalkBack, battery. The 1.5 s rests on laptop recordings (§32).
- The screenshot goldens (Docker was not running). The new Developer rows are last in their group; run `mobile/tool/goldens.sh check`.
- The mushaf pages layout has no word highlight (Taraweeh mode uses the scrolling reader).

## 34. A miss is not doubt: the recognition evidence signal (2026-11-13, not committed)

**Why:** after testing on a phone, the owner saw the app hesitate. Replaying the 40 recorded laptop Whisper runs (`eval/results/transcripts`) through the tracker showed why: a chunk that matches no Quran (a breath's first word, "āmīn", a takbīr) returned `uncertain` with confidence 0, and the screen took it as doubt ("Not sure", LAST SURE, the numeral dimmed). Of the uncertain finals that had a position, 147 of 158 were such misses, and 157 of 158 showed the right ayah. Confidence 0 cannot be the signal: an exact tie between rivals (the refrain of Ash-Shuʿarāʾ) also has confidence 0.

**What changed:**
- **The engine says it** (`rafiq.tracking.TrackState.evidence`, the Dart `TrackerState.evidence`): false for a miss, true for every result that matched (and for "the imam is here"). Nothing else in the tracker changed: the 2,196 golden states are identical in every earlier field, and the text, detection and word gates give the same numbers.
- **The wire and the isolate carry it:** `StateOut.evidence` (the server), `TrackState.evidence` (the app; a server that does not send it counts as evidence), and the on-device engine's messages.
- **The screen reads it** (`ListenState.trackStatus`): after a miss, the last verdict with evidence stands. Doubt on evidence (rivals, an unconfirmed far jump, a tie) still shows "Not sure"; four misses in a row are still `lost`; misses confirm nothing, so "No new match yet" still comes after 10 s. `track` keeps the engine's own verdict. Word highlighting (developer setting) still follows the engine's status, as evaluated in §32.

**Effect on the same recordings** (laptop model, studio audio with simulated rooms, after the first detection; the ayah shown is unchanged):

| | "Not sure" on screen | Sure ↔ unsure flips |
|---|---|---|
| Partials + finals, before → after | 42.4% → 6.0% | 21.0 → 3.0 a minute |
| Finals only, before → after | 25.7% → 2.9% | 4.0 → 0.3 a minute |

One final is shown as sure and wrong, before and after alike (Husary, on evidence): a tracker error, not a held miss.

**Tests:** Python 8 new (a miss, silence and one word that fits anywhere; misses until lost; a previewed miss; idle; an exact tie; a far rival; the user's position; the server field). Dart 13 new (the same engine cases, the golden field, the protocol, the on-device engine, the screen's rule, the controller). 547 Flutter tests, 179 Python (data, engine, server); ruff, format, analyze, the three gates, every `--check` and the Android debug build pass. **Not run:** the screenshot goldens (Docker was not running); no widget changed, and the one golden built on `uncertain` uses an evidence-bearing state.

**Not changed:** the candidates, the lock, the Taraweeh position (§35 onward, as agreed).

## 35. Repeated text: an unconfirmed position is decided by its own text (2026-11-13, not committed)

**The fault:** a lone Ar-Rahman refrain at cold start showed 55:13 at confidence 0.865, though the refrain is 31 ayahs. The tracker asks the matcher for 8 candidates; ties go to the earliest copies (55:13…55:30), and those 8 lie within the 80 words the rival test calls "near" (a plausible repeat). No rival, so the margin was the best score itself. Across the Quran, 436 of 9,860 repeated 4–7-word phrases were shown at cold start, every one repeated within a single surah (109:3/109:5, 84:2/84:5, 18:89/18:92, …). Joining on each copy of each of them, the first ayah shown was wrong 31% of the time. The surah was always right; the ayah was not. IDF cannot tell these phrases from unique ones (the distributions overlap); a second ayah scoring as well tells them apart perfectly.

**The rule** (`TrackerConfig.tie_margin` = 0.05, Python and Dart alike): while a position is unconfirmed (cold start, or a far jump awaiting confirmation), another ayah scoring within 0.05 of the best is a rival however close, and confirming needs real confidence (the cold-start rule, now for far jumps too). Nothing changes where the screen already is. No surah is special-cased.

**Results:**
- **Repeated text:** on the 937 joins, no first ayah shown (pending, with the other copies as alternatives) instead of 286 wrong; right by the second chunk 93% (74% before). No repeated verse or phrase is shown at cold start.
- **Unique text:** cold start on 10,190 unique ayahs and windows: 9,233 shown, all right (before: 9,244 shown, 5 wrong; the other 6 no longer shown fit two places exactly, such as 102:3 inside 102:4).
- **Text benchmark:** wrong jumps per 100 steps 0.03 → 0.00 (clean), 0.06 → 0.03 (light, heavy), 0.03 → 0.00 (with rakʿahs); exact 0.945 → 0.944 with rakʿahs, light.
- **Detection benchmark** (300 joins a row): unchanged, 0% first-shown-wrong.
- **The 40 recordings:** every final, accuracy and wrong jump unchanged; per-room medians unchanged. **4 runs detect later** (+0.5, +1.0, +1.0, +3.7 s): their passages start at the earlier of two nearby copies (22:30 and 22:32 open "ذلك ومن يعظم", 7:29 and 7:31 share "عند كل مسجد"), and the old tracker flashed the earliest copy on a preview before the words differed. In the +3.7 s run that guess vanished again at the next final; both trackers confirm 22:30 at the same moment.
- **Remaining:** 8 wrong displays over the 937 joins, all near-duplicates in Ar-Rahman (55:58 like 55:22), not ties.

**Tests:** Python 10 new (an exact tie close by, a misheard word between two copies, a near tie, the refrain, joining on a later copy, every repeated verse, unique ayahs unchanged, a far jump into a refrain, after lost and al-Fatiha, a far jump on distinct words); Dart the same 10; 5 new golden scenarios (32 steps), Python and Dart equal on all 2,228 states. 189 Python and 557 Flutter tests; every gate and check passes.

**For Phase 2:** a tie that stays in one surah means "this surah, ayah undecided": show the surah and wait, never a chip per copy. The state carries a pending verse and at most 3 alternatives; telling "one surah" apart for sure needs the full tied set, a field Phase 2 should add rather than infer from 3.

## 36. A surah lock that follows the imam (2026-11-13, not committed)

**The fault:** *Stay on this surah* locked recognition to that surah alone (`Tracker.lock`, a hard range), and nothing ever moved it. When the imam recited on into the next surah, which a juz-a-night Taraweeh does most nights, every candidate was outside the range: the chunks became misses and the tracker got lost on the last ayah of the locked surah.

**The lock now** (`lib/features/listen/surah_lock.dart`, all in the app; the tracker is unchanged):
- **Covers the surah and the one after it.** The app sends engines a `SurahRange` (114 alone for An-Nas); `ListenState.lock` stays the chosen surah, so the labels and the ayah sheet are as before. A juz lock is sent as it is and does not follow.
- **Moves on** one surah when a committed result (a final, `tracking`, with evidence) places the recited ayah in the next surah. Never on a preview, a miss, an unsure result, a pending far jump or `upcoming` (a prediction), and never back.
- **"The imam is here"** in another surah moves the lock there first (al-Fatiha excepted, as it is always allowed).
- **Undo:** locking shows "Staying on {surah}, then the next surah" with Undo, back to the lock before (or none). The header's lock button still unlocks in one tap.
- **The development server** accepts `{"type": "lock", "surah": 2, "through": 3}`.

**Tests:** 9 against the real tracker (`test/features/surah_lock_tracker_test.dart`): Al-Baqarah into Aal-Imran (the same trajectory as with no lock at all; the old lock stays stuck in Al-Baqarah), three boundaries in a row (112 to 114), al-Fatiha at the boundary, 3:2 against 2:255 (the same opening words, both in the window) on either side of the boundary, a far jump into the next surah, outside the window, "the imam is here" elsewhere and unlocking, and tracking with no lock. 6 in the controller (what moves the window and what does not, never back, correction, Undo, a juz lock), the protocol, the server, and the screen's lock, Undo and unlock. 572 Flutter and 190 Python tests; every gate and check passes. Two strings in three languages (one reworded).

**Not changed:** the recognition engine, the Taraweeh position, the candidate UI.

## 37. The tie report: repeated text, the whole set, and whether to trust it (2026-11-13, not committed)

**Why:** §35 stops the tracker showing one copy of repeated text, but the app needs to know what it is waiting on: "this surah, ayah undecided" (the 31 copies of the Ar-Rahman refrain) is not "nothing reliable". The tracker sees only 8 places (beam and candidates), so the whole set has to come from the matcher, which already rescores up to 40 positions per chunk and kept 8.

**Matcher** (Python and Dart): `match_all` returns every shortlisted match, best first, with its retrieval votes and the votes of the best position the 40-position cap left out (`cut`). `match_tokens(k)` is its first k: on 8,741 queries and 74,330 (query, k) checks, identical to the matcher before. No extra work: every shortlisted position was rescored anyway.

**Tracker** (`TrackState.tied`, `tie_trusted`): while the position is unconfirmed (cold start, far jump) and the best ayah ties another within `tie_margin`, `tied` is every ayah the words fit as well as the best (beam and shortlist), in Quran order. `tie_trusted` needs two things:
- **Complete:** the cap left out no position voted as high as a copy it kept. Counting returned candidates is not enough: يا أيها الذين آمنوا has 89 copies, 39 survive the cap and one non-copy, yet it is cut off.
- **Confident:** its surahs taken as one place pass the cold-start confidence (0.3) against the best rival outside them, with the short-chunk discount. Without this, garbled previews (بلى مربي للقسط for 7:29) offered surahs the imam was not in.

Held through a miss; cleared when a position is accepted or set by the user; never computed where the screen already is. No new threshold. Recognition is unchanged: every benchmark and all 2,228 earlier golden states are identical.

**On the wire:** `StateOut.tied` / `tie_trusted`, the app's `TrackState.tied` / `tieTrusted` (missing or malformed: no tie; never trusted without one), the on-device isolate's messages. The Dart index now takes each surah's first verse (`QuranIndex(..., surahStarts:)`).

**A finding on the way:** Python 3.12 made `sum()` of floats compensated. The matcher pooled retrieval votes with `sum()`, so positions whose votes differ only in the last bit ordered differently at the cap on this machine (3.13) than on CI (3.11) and in Dart. The pooling now adds left to right; the top-k and every golden decision are unchanged, and Python and Dart now agree on the whole shortlist.

**Results:** across all 9,860 repeated 4–7-word phrases, 1,498 single-surah verdicts, none with a copy in another surah; the 937 joins on clustered repeats all get the right surah (902 with 3 copies or fewer, 35 more); no wrong verdict on noisy random joins or the recordings (6 single-surah there). Cost: none measurable (the report runs on 95 of 6,741 steps of the recordings).

**Parity and tests:** `match.json` now holds each query's whole shortlist (195 queries, 165 with a cut) and `tracker.json` the two new fields on every state (22 scenarios, 2,244 states, two new ones for the report); Dart reproduces both. Python 24 new tests (the matcher, the report, the server's wire), Dart 16 new (the report, the whole shortlist's parity, the protocol, the isolate). 214 Python and 588 Flutter tests; every gate and check passes.

**Not done:** the app's place model and the candidate UI (§2 of the Phase 2 proposal); the Taraweeh position.

## 38. Where the imam is: the place model and the candidate choices (2026-11-13, not committed)

**Why:** §37 gives the app the tie report, but the screen still said "Listening for the imam" over 31 copies of the Ar-Rahman refrain, and still showed "could also be 3:12 · 5:4" (right 7 times in 326, §34). The screen should say what it is waiting on, and let the user settle it in one or two taps.

**The place** (`ListenState.place`, `lib/features/listen/place.dart`, pure): one of four.
- `Placed(position)`: the ayah on screen, confirmed or the last sure one held (the screen as before).
- `InSurah(surah, copies, held)`: a trusted tie inside one surah.
- `AcrossSurahs(choices, held)`: a trusted tie across two or three surahs, each with its copies.
- `Unplaced()`: nothing trustworthy.

Rules: only while listening; never on `tracking` (no tie) or `lost` (old news); a miss (also `idle` before any position) holds it, as the engine does. Untrusted, a single copy, more than three surahs: no choice, the held ayah or nothing. A tie containing 1:1 is a basmala, recited before every surah: no choice (alone it is a *trusted* tie with 27:30). Two copies in Al-Fatiha: no choice (never a surah to stay on); one copy is an ordinary choice. A surah lock narrows the tie at once to what the engine now searches (the surah, the next, Al-Fatiha): a subset of a complete tie is complete there. A juz lock was applied by the engine. `held` is `displayed`: during Al-Fatiha, the imam's surah.

**The screen:**
- **Status line** (still the only place state is put into words): new `DisplayStatus.repeated`, "Repeated words", after paused and lost, before uncertain. Caption: "These words repeat in Al-Kahf. Waiting for more words to tell which ayah." or "These words are in more than one surah. Waiting for more words, or choose below.", plus "Holding the last sure ayah." when one is held. Marker hollow when held, none otherwise; numeral and current ayah dim.
- **Header:** at cold start, `InSurah` names the surah over an em dash ("Surah Al-Kahf, ayah not yet known"); no juz, a surah can span two. A held ayah stays as LAST SURE.
- **Choices** (`widgets/place_choices.dart`), quiet outlined pills under the status line's words, never over the text: `InSurah` up to 3 copies: "Ayah 89" per copy; more: "Choose the ayah in the text" (browses the surah at its first copy, then the usual tap). Plus "Stay on Al-Kahf" unless locked there. `AcrossSurahs`: "Aal-Imran · ayah 50" for a surah with one copy, "Stay on Ash-Shu'ara" for one with several (the lock narrows to it at once; Undo restores the choice).
- **Every choice is an existing action:** an ayah opens the ayah sheet (its full text, "The imam is here", confirmed there, one haptic tap), which clears the tie and moves a lock (§36); a surah is the surah lock with its Undo snackbar. No ayah correction has an Undo: the engine cannot be told to forget a position (as before).
- **Reader:** before any position, a trusted surah opens with no ayah marked, so the ayah can be tapped there; another trusted surah replaces it, the first position (even unsure) replaces it, a weaker result never closes it. A surah opened by a position, the user or a lock never moves for a tie. A held ayah is never left.
- **Removed:** the "could also be …" caption (`repeatedText`). Previews still show ties (the tracker reports them on previews too; §37 made garbled ones untrusted).
- A new session drops the last session's tie (`TrackState.withoutTie`).

**Not changed:** the engines, every recognition decision, thresholds, word highlighting, the Taraweeh position (`anchor` moves only on a confident position).

**Tests:** 27 for the place (pure, plus the real tracker: the refrain, Al-Kahf, a phrase in three surahs, untrusted, beyond the cap, the basmala, Al-Fatiha's opening, a garbled preview, a far jump with a miss, a lock), 10 in the controller (the reader, a held ayah, a correction, lock and Undo, stale ties, previews), 5 for the status, 11 on the screen (the sheet confirms, dismissing changes nothing, many copies, the lock, a held ayah, across surahs, nothing offered, French, Arabic right to left, 200% text on 320×568), the accessibility guidelines on the choices in both themes, and 3 goldens (`repeated_in_surah`, `repeated_held`, `ar_repeated_across`). 643 Flutter tests.

**Not verified:** real audio. The tie report runs on 95 of 6,741 recorded steps (§37), and how often a worshipper sees the choices, or taps the right one, is unmeasured. French and Arabic strings await native review.

## 39. Where Taraweeh stopped: a night-by-night ledger (2026-11-13, not committed)

**Why:** the saved Taraweeh position (`taraweeh_position.v1`) was the latest confident ayah outside Al-Fatiha, predictions (`upcoming`) and previews included (§34). Anything recited after Taraweeh overwrote it. On a simulated night through the real tracker (below), it ends on 2:202: the ayah *after* the qunut's quotation of 2:201, never recited. The owner's top priority: remember where Taraweeh stopped, with nothing asked during prayer.

**The ledger** (`lib/data/taraweeh_ledger.dart`, pure and immutable; saved as `taraweeh_progress.v1`):
- **Nights.** A night is the local date 12 hours earlier, so Isha, Taraweeh and qiyam after midnight are one night. 60 kept (two Ramadans).
- **Runs.** Within a night, the ayahs heard one after another: `first`, `last`, `ayahs` (forward steps), and times. The next ayah (+1) extends a run at once. A repeat changes nothing. A skip of 2–3 ayahs is held as `ahead` until the imam is heard at or after it, and dropped if he is heard behind it. This rule comes from the real recordings (below). Anything further starts a new run. 48 runs per night; single ayahs are forgotten first.
- **Al-Fatiha** (verses 1–7, the basmala included) never enters.
- **Where the night stopped** (`judge`):
  - Runs of 3 or more ayahs are *established*. Shorter ones are quotations (qunut, a khatera) and never count.
  - Established runs link in time order into *passages* when the next starts within 40 ayahs after the previous one's end, in the same surah or the next. A skipped surah never links: that is Witr.
  - The passage that **continues the night before** (it starts within 10 before to 40 after that night's end) wins, unless something more than twice its length was heard. Otherwise the longest wins, if it leads every other passage by at least 3 ayahs.
  - Otherwise the night is *weak* or *contradictory*, and the progress of the nights before is kept.
- **Progress:** the latest night that says where it stopped. A night set by hand overrides its runs.
- **Corrections:** "Taraweeh ended here" sets the latest night (or the night it is, with none). The single position of earlier versions is carried over once as a night set by hand (`FixSource.legacy`). The old record is never written or deleted.

**Fed by** the listening session with **committed evidence only:** a final result, `tracking`, with evidence, its `position` (not `upcoming`), and "the imam is here". Previews, doubt, misses and predictions never reach it. It is saved 3 s after a change, at once on leaving the mode or going to the background, and at once for a correction. A failed save is retried at the next flush. An unreadable record is set aside, never overwritten (the store's rule).

**On screen, never during prayer:**
- Bookmarks shows "Where Taraweeh ended" from the ledger. When nights were heard but none was clear: "Not clear from what was heard. Tap an ayah to set it." That opens the last ayah heard.
- The reader's ayah sheet offers "Taraweeh ended here" once Taraweeh has been followed (not on the ayah already set), saved at once, with Undo.
- Tonight's hint is unchanged in kind (the juz after where it stopped, within 36 h), now from the ledger and the app's clock. After nights without Taraweeh there is no hint; the progress stays.

**Validated on real recognition** (`test/features/taraweeh_replay_test.dart`: the 40 laptop-Whisper recordings of §34, every preview and final through the real tracker, listening session and ledger):
- 39/40 recordings save exactly the passage's last ayah. One (Sudais, far room) heard too little and saves nothing. None saves a wrong ayah.
- Before the skip rule, Husary's 22:30–33 saved 22:34: a garbled 3-word chunk ("ما من سحيق") was confirmed at 22:34 for one final.
- Previews alone save nothing, on all 40.
- Two real passages in one night with no night before: nothing is saved. With the night before set, the continuing one is saved.
- A session killed mid-night: the restart reads the same progress.

**Simulated, not real audio** (the Quran's text as perfect recognition through the real tracker, or committed ayahs directly):
- Isha, a khatera quoting 2:183, four rakʿahs of 2:142–176 each with Al-Fatiha, then Witr (87, 109, 112) with qunut quoting 2:201: stopped at 2:176.
- The next night continues to 2:186, with 112–114 after it.
- Also covered: several surahs, repeats, skipped short ayahs, recognition losing the imam for 24 ayahs, a 25-minute break, Witr in juz 30 after 84–85, a quotation 10 ayahs after the end, qiyam after midnight, weak and contradictory nights, a short continuation against a long passage elsewhere, nights skipped, corrections and recovery, the old record carried over, caps, unreadable records.

**Tests:** 31 ledger, 13 session, 5 replay (real), 6 on screen, 3 store; 3 existing tests changed (one ayah alone is no longer a stopping point; the hint uses the app's clock).

**Not changed:** recognition, the tracker and its thresholds, the surah lock, the candidate choices, word highlighting, the reading position.

**Limitations:**
- Witr reciting the surah *right after* the passage (85 then 86) links to it.
- A night of only 1–2 clear ayahs saves nothing.
- A skip pending at the very end of a night stops up to 3 ayahs short.
- The thresholds (3, 40, 10/40) are first values from the rules, not tuned on real nights.
- Not yet checked on a phone or in a real mosque: a whole night's real recognition, with Isha, Witr and qunut, has never been recorded.

## 40. Reminders: back to the khatm's place, and a dhikr that keeps coming (2026-11-14)

The owner's report after using the reminders:
1. Tapping the reading reminder opened the app, not the place to continue the khatm.
2. The dhikr must be in Arabic. In English or French, also show how it is said ("Astaghfirullah").
3. A dhikr must come even after hours without using the phone, and not the same one each time. With a reminder every 2 hours and the phone unused for 3, unlocking it should show a dhikr.

**Where to continue** (`resumeVerse` in `data/khatm.dart`, `resumeVerseProvider`) is one ayah. The reminder's text names it, the reminder's tap opens it (payload `reading`), and the khatm's Continue goes there:
- In a khatm, its next page. Pages read but not yet counted count as read.
- Within that page, the ayah the reader stopped on if it is on that page (the user left mid-page). Otherwise the page's first ayah.
- Without a khatm, the reader's place.
- The tap closes screens opened over the reader. It keeps Taraweeh mode and sheets (the reading review) open, and marks the ayah.

**The dhikr's words:** always the Arabic. Outside Arabic, `translit` in `adhkar.json` (en and fr spellings; other languages fall back to en) goes under it in the card, the notification and the Adhkar screen. The meaning is in the expanded notification. All 16 adhkar the reminders draw from have both spellings (a test checks this). The other collections can add `translit` the same way.

**Delivery is a rule, not a list** (`DhikrPlan`):
- Dart sends every N hours, 8:00 to 22:00, quiet-until (Taraweeh) and the adhkar. Before, it sent two weeks of pre-picked times.
- Android (`Dhikr.kt`) computes each next slot itself in local time. Dhikr no longer stop 14 days after Rafiq was last opened.
- The plan is sent again only when it changes, or once a day. Before, it was sent on every show and hide.

**Random:** a shuffled bag, drawn when the dhikr comes. Every dhikr comes once before any comes again, and never twice in a row. The bag is kept across alarms in prefs (`DhikrDeck` in Dart is the same rule, for iOS and tests). Before, the pick was a fixed hash of the hour, so "Show one now" gave the same dhikr for a whole hour.

**Late alarms and a locked phone:**
- When an alarm fires, the latest slot not yet shown is shown if it is still its turn (before the next slot would have come). An alarm Android held back while the phone slept still brings its dhikr when the phone wakes. One held into the night brings none, and several missed slots bring one dhikr.
- The phone is locked or asleep: the card, and also a notification on the lock screen. The notification stays in the shade if Android ends the process before the unlock. Tapping either one dismisses both.
- Turning reminders on now also asks for notification permission, for the lock screen.
- A restart of the phone shows a missed dhikr the same way, then sets the next alarm.

**Migration:** 0.9's stored list (`schedule`) is dropped. The first time Rafiq opens after the update, it sends the plan.

**Tests:** 712 pass (52 goldens skipped without Docker). New tests: resume (5 unit, 2 in the app), the shuffled bag (3), transliterations (1), sending once a day (1). The dhikr tests were rewritten for the plan. The Kotlin compiles; it has no unit tests.

**Not verified:** on a phone. The owner should check on the Galaxy A16: a dhikr while locked, after 3 h idle, and after a reboot. Samsung may also need Rafiq set to "Unrestricted" battery (Settings → Apps → Rafiq → Battery). Goldens not re-rendered: the screens they cover are unchanged.

**Transliterations** are Rafiq's own drafts, like the meanings: native review wanted.

## 41. Duas by purpose, and a backup the user keeps (2026-11-14)

The owner asked for:
1. A duas section: duas for different purposes.
2. A way to save the data to a file and bring it back, so Rafiq can be deleted (or the phone changed) without losing anything.

**Duas** (More → Duas, `assets/duas/duas.json`, `lib/data/duas.dart`, `lib/features/duas/`):
- 46 duas in 11 purposes: forgiveness and repentance, worry and distress, guidance and the istikhara, knowledge, provision and debt, parents and family, illness and healing, travel, the home, meals and the mosque, loss and grief, and duas from the Quran.
- The 31 from the hadith follow Hisn al-Muslim, each with its collections, in Arabic, with transliteration (en/fr spellings), meaning (en/fr) and notes on when to say them (3 languages).
- The 15 from the Quran are references shown from the app's Quran text, with "Translation and tafsir". Their source is "the Quran".
- Same item format and checks as the adhkar: the parser is now shared (`Dhikr.fromJson`). `DhikrCard` serves both; without `onCount` (a dua) it has no counter and shows "7 times" when a dua is said more than once.
- A new purpose is a JSON block; the file is checked whole (names in 3 languages, ids unique across the file, real ayahs, known sources) and fails the tests if broken.

**Backup** (Settings → Your data, `lib/data/backup.dart`, `lib/features/backup/`):
- Everything Rafiq keeps is in SharedPreferences (settings, bookmarks, notes, reading position and log, khatm, adhkar counts, prayer settings, Taraweeh nights). A backup is all of it, value by value with its type: `{"format": "rafiq-backup", "v": 1, "created", "values": {key: {"t", "v"}}}`, named `rafiq-backup-YYYY-MM-DD.json`.
- Save: what is held in memory is flushed first (reading position, reading session, Taraweeh ledger). On Android the system "Save to" screen lets the user pick Downloads, Drive or a memory card, with no storage permission (`BackupFiles.kt`, Storage Access Framework). Elsewhere, the share sheet.
- Restore (Android): the system "Open" screen, then the whole file is checked before anything is touched (not a backup, a wrong value type, a newer version: said so, nothing changed). A sheet says the backup's date and that everything on this phone is replaced. Then `AppScope.reopen` closes every provider (their last saves are made first), makes the stored data exactly the backup's, and opens the app again from it. The reminders, dhikr and adhan are scheduled again by force from what was restored.
- Files over 20 MB are refused.

**Tests:** 740 pass (52 goldens skipped without Docker). New: duas data (12), duas screens (5), backup data (6), save and restore in the app (5). Kotlin compiles.

**Not verified:** on a phone (the Save to and Open screens), goldens: the More screen gained a row (`more.png` needs `mobile/tool/goldens.sh update`), and the Settings screenshots may show the new group.

**For native review:** the duas' meanings, transliterations and notes, like the adhkar's.

## 42. Encouragement, reminders by day, the day planner, size and battery (planned 2026-11-28)

The owner asked for: a day planner around the prayer times; encouraging notes; notifications that depend on the day (Al-Kahf on Friday); random reminders; compliments for consistency; a celebration and a count of completed khatms; a smaller app; less battery.

**The owner's decisions:**
1. Random reminders use neutral wording ("An ayah for you today", "A moment for reflection"). A notification is never presented as a divine sign.
2. Encouraging notifications: at most 2–3 a day, each kind with its own setting.
3. Planned khatms and Taraweeh khatms are counted separately, and the screen says which is which.
4. The speech model may move to an on-demand Play asset pack, on condition that sideloaded builds keep a working fallback.
5. The day planner is wanted; reliability first, even if that means after the Ramadan release.
6. Every ayah, hadith and dua in a reminder or a celebration has a verified reference. No religious quotation is written for the app: ayahs are shown from the app's Quran text (Tanzil) and their meaning from the bundled QuranEnc translations, unchanged; anything else waits for a source the owner approves.
7. Size and battery: a baseline first, then a measured before and after for each change. No change without a measured gain and the regression tests.

**The shared foundations** (each feature is a client, none has its own scheduler):
- **F1. One notification planner.** Each feature proposes notifications (`NotificationSource`); one policy applies the daily cap, quiet hours, the space around an adhan and Taraweeh, removes duplicates, gives ids from one registry, and keeps the total of pending alarms under budget (Samsung allows about 500 per app; the adhan alone can hold about 240). Only the adhan (and a task the user timed exactly) uses exact alarms.
- **F2. The day calendar** (`lib/core/calendar/`): Hijri date (Umm al-Qura, with a ±1–2 day adjustment) and a `DayContext` (weekday, Hijri date, prayer times, Jumuah, Ramadan, the last ten nights).
- **F3. Milestones from the data.** What was reached is a pure function of the reading log and the khatm book (later the Taraweeh ledger); only the ids already celebrated are stored. Nothing to drift, and a restored backup is right at once.
- **F4. Content catalogs** (`assets/nudges/`): text in 3 languages and the reference of every quotation, checked by tests like the duas.

**Phases:** A (khatm celebration and count, streak compliments, small measured size wins) → B (F1, the three existing syncs moved onto it, dhikr alarm inexact) → C (F2, notes by day, encouraging notes, F4) → D (random reflections, from the native dhikr shuffle-bag) → E (the day planner). Beside them: the model as an asset pack, and a battery baseline on the Galaxy A16 before any battery change.

### 42.1 Phase A checklist

Size baseline (2026-11-28, HEAD 439df64, `flutter build apk --release --split-per-abi --target-platform android-arm64`): **94,412,304 bytes**. Without `--split-per-abi` the APK is 144,550,171 bytes even for one target platform: sherpa-onnx brings its native libraries for every ABI (armeabi-v7a +18 MB, x86_64 +30 MB). Play's AAB delivery splits by ABI anyway; sideloaded builds must use `--split-per-abi`.

- [x] A0. Baselines: the size above; the whole test suite on the untouched HEAD: 740 pass, 52 goldens skipped without Docker.
- [x] A1. `lib/data/milestones.dart`, pure: the milestones reached on a day (a run of counted reading days reaching 3, 7, 14, 30, 60, 100, 365 days, then every year; a khatm completed that day), each with a stable id. Counted reading only: pages still waiting for review are not celebrated (they may never be counted). Unit tests with a fixed clock.
- [x] A2. `CelebrationStore` (`celebrated.v1`): the ids already celebrated, the latest kept. Saved before shown; unreadable means none celebrated (at worst today's milestone is said once more). Part of the backup with no change (every key is).
- [x] A3. One place that shows them: after the reading review has counted pages, and after the page map marks pages. A run: in the "pages counted" snackbar ("5 pages counted · 7 days in a row"). A khatm: a sheet (its number, how long it took, Fatir 35:29–30 from the app's Quran text with the chosen translation unchanged and named, Start a new khatm). It replaces the reader's "Khatm complete" snackbar, which only showed when the last page was counted from the reader. Never in Taraweeh mode (no review happens there).
- [x] A4. The count: "Finished khatms" says how many; the Reading screen lists the khatms read with the planner (only once there is one: no zeros). Taraweeh khatms get their own line once their definition is decided (A8).
- [x] A5. Strings in English, French and Arabic, the l10n tests, the accessibility tests.
- [x] A6. Size, measured one change at a time (arm64, `--split-per-abi`, bytes; each build alone: a `flutter test` run during a build regenerates the plugin registrant with dev plugins and breaks it):

  | Build | APK | Against the one before | What changed inside |
  |---|---|---|---|
  | Baseline, HEAD 439df64 | 94,412,304 | | |
  | M1: Phase A, without `cupertino_icons` | 94,295,834 | −116,470 (−0.12%) | `CupertinoIcons.ttf` gone (115,944 compressed); `libapp.so` unchanged to the byte (Phase A's code fits in the page padding) |
  | M3: M1 + `--split-debug-info` | 92,985,114 | −1,310,720 (−1.39%) | `libapp.so` 9.18 → 7.86 MB; 4.4 MB of symbols kept aside |
  | M2: M1 + `--split-debug-info --obfuscate` | 92,788,506 | −196,608 more than M3 | `libapp.so` |

  **Adopted:** dropping `cupertino_icons`; `--split-debug-info` for every release build (the Dart code behaves the same; only crash stack traces need the symbols, so each release's symbols folder is kept with it, never in git). **Release build:** `flutter build appbundle --release --flavor play --split-debug-info=<kept folder>` for Play, `flutter build apk --release --split-per-abi --flavor sideload --split-debug-info=<kept folder>` for sideloading (the flavors since §43; without `--flavor`, a build is `sideload`). **Total:** −1,427,190 bytes (−1.51%) against the baseline.

  **Not adopted:** `--obfuscate`: 0.2% more, and it renames Dart names (the settings store enum names; Dart keeps those constant, but only a release build on a phone can prove it). Worth it only with a device test, and not for 0.2%. **Deferred:** subsetting Amiri: both files are 491 KB compressed in the APK, so at most a few hundred KB (under 0.5%); it needs `fonttools` (a download: the owner's approval first) and the goldens to check every Arabic block.
- [x] A6b. History is never celebrated (the owner's check before committing). No readable `celebrated.v1` means this version's first launch, a restored backup made before it, or a damaged record: at launch, before any reading can be counted, everything already reached is marked celebrated without a word (`Celebrations.start`, queued before every `take`). Without it, a user updating with an ongoing 40-day run would have been told "40 days in a row" on the first count. Proved by: a 40-day run and yesterday's khatm at the first launch (nothing handed out, both ids recorded), through the app (counting today says only the pages), a take asked during the start, a new user's first 3-day run still said, the next threshold of a run that was history (60 after 30) still said, a record already there left alone, and a restore (the stored values are the backup's exactly, then the start record). Runs that ended and khatms older than a week were already excluded by `milestonesOn`.
- [x] A7. 773 tests pass (53 goldens skipped on Windows; was 766 before A6b), `flutter analyze` clean; goldens in Docker: 56 pass. Re-rendered: `khatm_active.png` (the count in the group label), `more.png` (the Duas row of §41, left over), and a new `khatm_celebration.png`. New tests: milestones and their store (16), the celebration from the review, from the page map, and in Arabic (3, replacing "said once"), the count and the compliments on the Reading screen (5), accessibility in both themes and at 200% (3).
- [ ] A8. **Decided by the owner (2026-11-28):** when the Taraweeh progress reaches the last juz, ask once after the night whether the imam completed the khatm; a confirmed completion is saved permanently (its own record: the ledger keeps only 60 nights) and counted on its own line, apart from the planner's khatms. No count from recognition alone. To build after the Phase A commit has been reviewed.

**Not verified:** on a phone (the sheet over the reader and the Khatm screen; a release build with `--split-debug-info`). **For native review:** the new French and Arabic strings. **Kept by the owner:** Fatir 35:29–30 for the khatm celebration (the text and its meaning come from the app's own files, unchanged).

### 42.2 A8: the Taraweeh khatm, confirmed by the user (2026-11-28)

**Decided by the owner:** ask once after Taraweeh reaches the last juz whether the imam completed the Quran that night; count it only on an explicit yes; keep confirmed completions permanently; show them apart from the planner's khatms; never count from recognition alone.

**Design:**
- **Where each night ended** is the ledger's own judgement (§39), now exposed night by night: `TaraweehLedger.history(quran)`, the reliable nights in order (`progress` is its last). Nothing about recognition changes.
- **The question is a pure function** (`taraweehKhatmQuestion`): from the ledger's history, the confirmed khatms and the clock, which night to ask about, or none. Asked when all hold:
  1. the latest night with a reliable end ended in juz 30 (by its passage, or by "Taraweeh ended here");
  2. that end was reached at most 3 days ago (a later night, or a correction, makes the question about that night instead);
  3. that night is not confirmed;
  4. it is not in the same cycle as a confirmed khatm: once a khatm is confirmed, the nights after it that stay in juz 30 (short surahs, a last night of duas) are not asked about; a night ending outside juz 30 starts a new cycle;
  5. the user did not answer "Not yet" for that night, unless the night's passage moved on after the answer (the user said "Not yet" during a break and went back in).
- **Asked in the app, never during prayer, and no notification:** when Taraweeh mode is closed, and when the app is opened or shown again, after the reading review, only with nothing else on top. A dismissed sheet (back, swipe) records nothing and is asked again the next time the app is opened, not again in the same run. A question waiting is a pure value: when the notification planner exists (F1), surfacing it would be one more source, with no change here.
- **The record** (`taraweeh_khatms.v1`, in the reading store, with its rule: an unreadable record is kept aside, never overwritten): the confirmed khatms (night, where it ended, when confirmed), one per night, kept forever, and the "Not yet" answers of the last 60 nights. Saved before shown; "Yes" can be undone from the snackbar. Part of the backup with no change; a restore opens the app again and the question follows the restored data.
- **Shown apart:** the Reading screen gets "Khatms in Taraweeh" (with the imam, as you confirmed) under "Khatms completed"; the Khatm screen lists them in their own group. Only once there is one.

**Checklist:**
- [x] A8.1 `TaraweehLedger.history`, `progress` from it; tests that `progress` is unchanged.
- [x] A8.2 `lib/data/taraweeh_khatm.dart`: the record, its JSON, and `taraweehKhatmQuestion`; unit tests for every rule above (juz 29 vs 30, weak night, window, cycle, new cycle, Not yet then more heard, duplicate confirmation, clock).
- [x] A8.3 The store (`ReadingStore`), kept aside when unreadable; store tests.
- [x] A8.4 The controller and the sheet; asked from the home shell after the review and after Taraweeh mode closes; never over Taraweeh mode.
- [x] A8.5 The counts on the Reading and Khatm screens; strings in 3 languages; accessibility.
- [x] A8.6 Widget tests: asked after leaving Taraweeh mode, yes / undo / not yet / dismissed / restart / restore, not asked during Taraweeh mode, not asked without juz 30.
- [x] A8.7 Full suite, analyze, goldens in Docker, results here, commit. No phone was connected (`adb devices` empty, checked twice): not run on a device.

**Results:**
- **Tests:** 811 pass (54 goldens skipped on Windows; 773 before A8), `flutter analyze` clean. Goldens in Docker: 57 pass; the only image added is `taraweeh_khatm_question.png`, no existing screenshot changed by a pixel.
- **New tests (38):** the question and the record (22: juz 29 against 30, a weak night, the 3-day window to the minute, a later night, "Taraweeh ended here" as the way to a night the app missed, yes, a second yes for the same night, undo, "Not yet" during a break then the imam goes on, not yet then yes, the "Not yet" cap, a cycle after a confirmed khatm, a new cycle, a confirmation later than any night kept, the round trip, order, unreadable records and parts, the Quran's juz boundary); the store (3, an unreadable record kept aside); in the app (10: asked at launch and counted on its own line apart from the planner's, kept after a restart; undo; not yet; dismissed then asked at the next launch; never over Taraweeh mode, even when the phone wakes during it, then asked when the mode closes; juz 29 asks nothing; the reading review first, then the question; a failed save said and nothing counted; a restored backup with and without the confirmation); accessibility (3: both themes, 200% text).
- **`progress` unchanged:** it is now the last entry of `history`; the 55 ledger, replay, progress and correction tests pass untouched.
- **Found by the tests:** at launch, the question opened before the reading review, which then stood aside (it waits for nothing on top): the review was skipped. The question now waits one frame, so whatever the same moment starts (the review, the reminder offer after a first count) goes first and the question follows it.
- **No notification, by design:** the answer is only needed in the app, and a notification at the end of Taraweeh would sound in the mosque. A waiting question is a pure value (`taraweehKhatmQuestion`), so the notification planner (F1) can surface it later as one more source with no change here.

**Limits:** a night the app never heard (the phone stayed home) is not asked about unless the user sets "Taraweeh ended here" in the last juz within 3 days; a "Not yet" for a night whose passage does not move on afterwards is final for that night (the next night in the last juz asks again).

### 42.3 Phase B: one notification planner (2026-11-28)

**Before:** three syncs (`ReminderSync`, `DhikrSync`, `AdhanSync`), each with its own "has it changed?" memory, its own off-since-start rule, its own Taraweeh quiet (two 3-hour constants), its own error handling. Only the adhan's scheduling was serialised. The id ranges were constants spread over `reminders.dart` and `LocalReminders` (reading 0–15, dhikr 1000–1499, adhan 2000–2499); nothing counted the alarms they add up to. Every new kind of notification (Phase C) would have been a fourth sync.

**Decision: coordinate above the delivery, do not rewrite it.** `LocalReminders` (the plugin calls, the adhan's change-only scheduling and its full re-arm after a force-stop, the reading channel, Android 16's grouping) and `Dhikr.kt` stay as they are: they were checked on the emulator and carry the phone-specific fixes. The ids keep their values, so alarms already pending on a phone carry over an update untouched.

**The shape** (`lib/core/notifications/`, `lib/features/notifications/`):
- **Sources** say what they want, from the app's state and a `PlanContext` (now, Android's exact permission, the Taraweeh quiet): reading (a list), adhan (a list), dhikr (a rule the phone follows). Their content logic is moved, not changed.
- **The planner** (`NotificationPlanner`) owns, once for all: one queue per source (no two schedulings of a kind interleave), the change check and the force after a restore, the off-since-start rule, the Taraweeh quiet (one constant), error isolation (one source failing never stops another), the id registry, and the alarm budget.
- **The id registry:** one table of ranges, checked disjoint by a test; a new kind adds a row.
- **The alarm budget:** each source a share of a total kept well under Samsung's ~500 pending alarms per app; a list over its share keeps its soonest items. Today's sources fit with room (measured in a test), so nothing is cut today.
- **The nudge policy** (pure, for Phase C's encouraging notes and day notes): at most N a day (the owner: 2–3), none in quiet hours, none within 10 minutes of an adhan, none during the Taraweeh quiet. Tested now on test sources; used when the first nudge source arrives.
- **Exact alarms:** the adhan, and the reading reminder (a time the user chose), as before. **The dhikr becomes inexact** (the owner's decision in §42): its native alarm no longer asks for the minute. Its catch-up rule (a late alarm still brings the due dhikr, never a pile) already covers phones without the exact permission.

**Checklist:**
- [x] B1. Registry and budget (pure), with tests: ranges disjoint, today's worst case counted.
- [x] B2. Nudge policy (pure), with tests.
- [x] B3. Sources: reading, adhan, dhikr, moved from the three syncs with their logic unchanged.
- [x] B4. The planner: queue, change check, force, off-since-start, Taraweeh quiet, error isolation; call sites moved; the three syncs removed.
- [x] B5. The dhikr alarm in a 10-minute window (`setWindow`, the owner's choice 2, 2026-11-28). Checked on the emulator (Android 16, release build, exact alarms *denied*): Android's table shows the dhikr at 16:00 with `window=+10m0s0ms` and no exact permission used; with the clock moved to 16:11 the card was on screen (top right, `APPLICATION_OVERLAY`) and the next dhikr armed for 18:00, again `window=+10m`. In Doze it does not wake the phone: the catch-up rule brings the due dhikr when the phone wakes.
- [x] B6. The existing reminder tests pass unchanged in what they check; new planner tests (ordering, isolation, budget, quiet).
- [x] B7. Full suite, analyze, goldens in Docker, emulator (no phone connected), results here, committed.

**Results:**
- **Tests:** 830 pass (54 goldens skipped on Windows; 811 before), `flutter analyze` clean; goldens in Docker 57/57, no image changed. The existing reminder, dhikr and adhan tests pass unchanged in what they check: two lines now call the planner instead of the dhikr sync.
- **New tests (19):** the id table (disjoint; each kind fits its range; the native dhikr notification's id read from `Dhikr.kt` equals the table's), the budget (under 500; today's worst case, 151 adhan alarms and 7 reading, fits; a list over its share keeps its soonest), the nudge policy (night, around an adhan, Taraweeh, per day by priority), the planner (sent once, force, only some, off since start, a rule once a day, a failing source isolated and reported, a slow adhan never holding up the reading reminder, a source's schedulings never interleaving and stale work not sent, one Taraweeh quiet, the budget applied).
- **A refinement over the design:** one queue per source, not one for all. The first adhan scheduling of a process takes seconds on a phone by design (about 150 alarms, spaced); with one queue, turning on the reading reminder right after launch would have waited for it. Kinds have their own ids, so they cannot disturb each other.
- **Size:** 92,985,114 bytes, unchanged to the byte (arm64, `--split-per-abi --split-debug-info`).
- **Emulator (Android 16), release build, Android's own alarm table (`dumpsys alarm`):** through the planner, the reading reminders are exact (`window=0`, 18:10, seven days) and the dhikr rule is armed by the native code. With the inexact change, the dhikr alarm read `window=+1h0m0s0ms` (no exact reason) although exact alarms were allowed: inexact as intended, but Android 16 gives it an hour's window. With "every hour", a dhikr could come at 16:59 and the next at 17:00. That is a change users would see, not known when §42 said "inexact": put back to exact (and checked: `window=0`) until the owner chooses.

**The dhikr's alarm, the options the owner chose from (chosen: 2):**
1. **Exact, as now:** on the minute, one wake-up per dhikr (up to 15 a day at "every hour").
2. **A bounded window** (`setWindow`, about 10 minutes): late by at most ~10 minutes while the phone is in use; in Doze it does not wake the phone, and the due dhikr comes when the screen turns on (the catch-up rule already does that). No exact permission needed.
3. **Inexact** (`setAndAllowWhileIdle`): up to an hour late on Android 16, as measured.

### 42.4 Phase C, part 1: Al-Kahf on Fridays and encouragement (2026-11-28)

- **Notes**, a fourth notification source (`lib/features/notifications/notes_source.dart`), on its own Android channel ("Al-Kahf and encouragement"), ids 3000–3047, inexact, through the planner's nudge policy: **two a day at most**, none from 22:00 to 07:00, none within 10 minutes of a prayer time (where a place is set, adhan on or not), none during the Taraweeh quiet. Settings → More reminders: one switch per kind, **on by default** (the owner's request was for these notes; turning one on asks for permission to notify).
- **Al-Kahf on Friday:** 09:00 each Friday, opening the reader at 18:1; not on a Friday when a page of Al-Kahf was already read (counted or waiting). No hadith quoted.
- **Encouragement:** a run of 3+ days not read yet today → 20:30 ("3 days in a row · A page tonight keeps it going"), only when the daily reminder is off (else it says so already); 3 days after the last reading, once per break, 19:00, with where to continue. Recomputed whenever the app is shown or hidden, so reading withdraws them.
- **Found while testing:** my first test file overwrote `test/features/notes_test.dart` (the 20 tests of ayah notes): caught by comparing per-file counts against the Phase B commit (830 → 825 instead of 845), restored, mine renamed `note_reminders_test.dart`. And my new string key `notes` duplicated the ayah notes' label key (JSON keeps the last silently: Arabic showed "تنبيهات" for the user's notes): renamed, and a new l10n test fails on any duplicated key (checked to fail on a planted duplicate).
- **Tests:** 845 pass (54 goldens skipped on Windows), analyze clean, goldens in Docker 57/57 with `settings.png` and `fr_settings.png` re-rendered (the new group). Not run on a phone; the notes use the plugin path the reading reminder uses, checked on the emulator in §42.3.

### 42.5 Phase C, part 2: the Hijri calendar and notes by the Hijri date (2026-11-29)

- **The calendar** (`lib/core/calendar/hijri.dart`, the owner's choice: calculated, no download): the arithmetic (tabular) Islamic calendar, civil epoch (Friday 16 July 622 Julian), leap years 2, 5, 7, 10, 13, 16, 18, 21, 24, 26, 29 of each 30. A user adjustment of −2..+2 days (Settings → More reminders → Hijri date: the five possible dates for today, the calculated one marked; the user picks the date announced where they live).
- **Checked against two independent calendars built into Windows** (`tool/hijri_reference.ps1` → `test/golden/hijri.json`, the first day of every month of 1318–1500 AH): .NET's `HijriCalendar` (the same arithmetic with the Thursday epoch) agrees on all 2,196 months, exactly one epoch day apart; every day of the range round-trips.
- **Measured against Umm al-Qura** (.NET `UmAlQuraCalendar`), the reason for the adjustment: over 1440–1500 AH (732 months) Umm al-Qura begins a month the same day for 320 (44%), one day earlier for 380 (52%), two days earlier for 20, one day later for 12; Ramadan and Shawwal only: the same day 48%. Every month of 1318–1500 is within ±2 days. The Thursday epoch would match Umm al-Qura slightly more often overall (52%) but the same for Ramadan/Shawwal (48%); the civil epoch was kept: it is the reference arithmetic calendar, and a day later suits the countries that sight the moon themselves (often a day after Saudi Arabia). **Limit:** a fixed adjustment cannot follow the moon month by month; the notes say "by the calculated Hijri date".
- **`DayContext`** (`lib/core/calendar/day_context.dart`, `dayContextProvider`): the weekday, the daytime Hijri date and `tonight` (the Hijri day begins at Maghrib), prayer times where a place is set, `isJumuah`, `isRamadan` (a day of the fast), `isRamadanNight`, `isLastTenNights` (the evening of the 20th to the evening before Eid), `lastTenNightsBeginTonight`. The notes source now plans from it (Al-Kahf and the prayer times unchanged).
- **Two notes**, through the same notes source and nudge policy (still two a day, priority above Al-Kahf and encouragement), each with its own switch, on by default like the others: **Ramadan is near**, 3 days before 1 Ramadan at 10:00, opening the khatm screen ("Expected in 3 days, by the calculated Hijri date. Plan a khatm for the month?", the question left out when a khatm is running); **the last ten nights**, on the day whose evening is the 21st night, 30 minutes after Asr where a place is set, else 16:00, opening the reader. No religious text is quoted. The body says "in 3 days" rather than a formatted date: date symbols for French and Arabic are loaded by the Material localizations, which a notification planned outside a screen must not depend on. Channel renamed "Al-Kahf, Ramadan and encouragement" (same id).
- **Tests:** 871 pass (845 before; 16 calendar and day tests, 10 note tests: lead time, a running khatm, the adjustment both ways and an out-of-range stored value, Jumada gives nothing, 16:00 and Asr + 30 min in Tunis, two a day with Al-Kahf on Friday 5 Feb 2027, each switch, the tap opening the khatm screen, the Settings sheet re-planning the notes). Analyze clean. Goldens in Docker 59/59: two new, `settings_reminders.png` (the group with the new rows) and `ar_hijri_date.png` (the sheet, right to left); no existing image changed.
- **Emulator** (Android 16, release x86_64, clock set to Friday 5 Feb 2027): the planner armed Al-Kahf 09:00 and Ramadan 10:00 (inexact, Android's 1 h window) and Al-Kahf on the 12th; both posted on the renamed channel with the expected text; tapping the Ramadan note opened the khatm planner. **Seen on the way:** two notes in the shade are bundled by Android 16 into its own summary (`Aggregate_AlertingSection`, whatever the app's group key); tapping that collapsed summary opens the app without a payload and clears both. Expanded, each note opens its own place. Same for every kind of reminder since Phase B; not changed here.
- **Product decisions taken (owner to confirm):** the civil epoch as the default; Ramadan note 3 days ahead at 10:00, opening the khatm screen; the last ten nights note after Asr; both on by default; the Hijri date shown and adjusted under More reminders.

### 42.6 Phase D: an ayah for you today (2026-11-29; the list cut by the owner 2026-11-30)

- **The owner's choices (2026-11-29):** a list of passages drafted for the owner to approve (not the whole Quran); "An ayah for you today" and "A moment for reflection" take turns as the title over the same passages; once a day at a random time, in the shade, off by default with its own switch, not counted in the two notes a day; the notification shows the reference and the Arabic (Tanzil), and a tap opens the passage with its meaning (the bundled QuranEnc translation with its footnotes and credit), since QuranEnc's terms forbid any modification, addition or deletion and a third of the passages have footnotes a notification cannot carry.
- **The list** (`assets/nudges/ayahs.json`, references only, `NOTICE.txt`): 153 passages, 225 ayahs, by theme (mercy, nearness, hope, remembrance, gratitude, patience, trust, repentance, duas, the Quran, prayer, character, giving, good deeds, reflection, Allah, knowledge, the Prophet, Ramadan). Each checked against the app's own text: within its surah, none overlapping, no sajda ayah (test), reading as complete (8:2 extended to 8:2–4 and 3:133–134 to 3:133–135 because the translation continues; 16:127 dropped as out of context). Flagged for the owner: 40:60, 11:3, 14:7 end with a warning; 15:97–99 and 20:130 are addressed to the Prophet; 57:22–23 and 67:1–2 end with a dash in the translation. The three Ramadan passages (2:183, 2:185, 97:1–5) are drawn only in Ramadan.
- **Native, like the dhikr** (`android/.../Ayah.kt`): Dart sends a rule (`AyahPlan`); the phone follows it by itself: one alarm at a time (`setWindow`, 10 min, no exact permission), a minute drawn per day from the date and a seed kept on the phone (09:00–21:00), moved past ±10 min of each prayer of the next 30 days, none during the Taraweeh quiet, a passage due within 3 hours of its minute or not at all, the passage from a shuffled bag. The dhikr's bag was extracted into a shared `ShuffleBag` (same keys and algorithm). Re-armed after a restart or an update by the dhikr's receiver. Own channel ("An ayah for you today", default importance), id 3100 in the id table, a share of 1 alarm. A tap sends `ayah:<verse>`; the dhikr's card is hidden only for a dhikr tap now.
- **Tests:** 888 pass (871 before; 16 ayah tests: the list checked, no sajda, the Ramadan passages, a broken file refused, off by default, the plan's titles, hours, Arabic and references in three languages, the prayers kept clear with a place, the next two Ramadans with the adjustment, the Taraweeh quiet, a rule sent once a day, the native tap mapping, the tap opening the study view, an unknown verse ignored, the switch with permission refused, on and off; and the native id read from `Ayah.kt`). Analyze clean; goldens in Docker 59/59 with `settings_reminders.png` and `ar_hijri_date.png` re-rendered (the new row).
- **Emulator** (Android 16, release x86_64): turned on in Settings → `app.rafiq.rafiq.AYAH` armed at 11:26 with a 10-minute window; with the clock past it, posted on the "ayah" channel (title "An ayah for you today", "Al-Baqarah 2:153" beside the app's name, the Arabic in full in the system font, ﴿١٥٣﴾ drawn in Noto's style); the next armed for the next day at another minute; tapping it opened 2:153 with Saheeh International and its credit; after an update both the ayah's and the dhikr's alarms were re-armed. Not run on a phone (none connected); the dhikr's draw after the `ShuffleBag` extraction was not exercised on the device (only re-armed).
- **Was to commit:** once the owner approves or edits the list (the review page: `ayah_review.html`, generated from the app's files).
- **The list cut (the owner, 2026-11-30):** 153 passages were too many and read like random quotations. Kept: **31 passages** on the owner's four themes only — mercy and forgiveness (39:53, 35:2, 4:110, 20:82, 42:25, 11:90, 3:31, 7:23, 23:118), nearness and the answer to dua (2:186, 50:16, 7:55–56, 2:201, 3:8, 20:25–28), hope, guidance and reassurance (94:5–8, 93:3–5, 12:86, 10:62–63, 9:51, 64:11, 33:3, 2:153, 10:57–58, 29:69), remembrance (13:28, 2:152, 33:41–42, 20:14, 87:14–15, 7:205) — and the **three Ramadan passages, apart**, drawn only in Ramadan (2:183, 2:185, 97:1–5). Each read in the Saheeh and Hameedullah translations: removed what is long (2:255, 2:286, 3:190–191, 8:2–4), what ends on a warning (40:60, 11:3, 14:7, 17:82, 57:16), what runs on into the next ayah (15:49, 85:14 end with a comma), what is a narrative or a ruling out of its place (21:87–88, 71:10–12, 3:139, 2:115, 13:11, 89:27–30), and every other theme. Three not in the first list: 42:25, 11:90, 7:205 (7:206, the sajda, is not included). Nothing from Al-Kahf: its Friday note stays separate. A phone's shuffled bag drops the passages no longer offered at the next draw (`ShuffleBag` filters on the list it is given). Tests: the four themes only, 25–35 passages, at most four ayahs each, none from surah 18.

### 42.7 Phase E: My Day, the day planner (2026-11-30)

**The owner's decisions (2026-11-30):** a task has a title, a time (relative to a prayer, or on the clock), a repeat rule and a done status for each day; task reminders are off by default and set task by task; a screen of its own under More, "My Day"; a compact summary of today's tasks on Prayer times; without a place, the tasks tied to a prayer are unavailable and those on the clock keep working. Build it, no further planning document.

**Technical choices (mine, within that freedom):**
- **The data** (`lib/data/day_tasks.dart`, pure): `DayTask` (id, title cut to 80 characters, `PrayerTiming` = one of the five prayers ± up to 180 minutes, or `ClockTiming`; `EveryDay`, `OnWeekdays`, `Once`; `remind`, false by default) and `DayTasks` (the tasks in the order added, and the ids done per day). A time is worked out from that day's prayer times; with no place, a task tied to a prayer has none. Ticks are kept 60 days; a one-day task goes once its day has passed; at most 40 tasks.
- **Stored with the user's data**, not with the preferences: `day_tasks.v1` in the reading store, under its rules (saved before shown, an unreadable record or task kept aside and never written over). Part of the backup with no change (every key is); a restore re-plans the reminders like every source.
- **Reminders: a sixth notification source** (`TaskSource`) through the planner: the next 7 days of the tasks asked to remind, at their minute where Android allows exact alarms (a time the user chose, like the reading reminder), else within Android's window; none for a task done that day, none during the Taraweeh quiet, none for a task tied to a prayer while no place is set. Not a nudge: no daily cap, no quiet hours (the user chose each one). Own channel ("My Day reminders", high importance, own group), ids 3200–3263 in the table, a share of 64 alarms in the budget (400 total, 134 left). Re-planned when a task changes (forced, so the last reminder turned off cancels what an earlier run scheduled), when the place or the prayer settings change, and whenever the app is shown or hidden. A tap opens My Day.
- **Screens:** More → My Day (below Prayer times; its row says "2 of 4 done today"). Today's tasks by time, each with its tick, its time ("15 min after Fajr · 5:38 AM") and a bell when reminded; done is struck through; a task waiting for the prayer times has no tick and says so, under a notice with "Set my place". The other days' tasks below. The editor (a screen, not a sheet: title, around a prayer or at a set time, prayer and minutes with today's time shown, repeat: every day / some days / one day, Remind me, Delete with Undo); "Around a prayer" cannot be chosen without a place (a task already tied to a prayer keeps it). Remind me asks for permission to notify first, and stays off if refused; a notice says when reminders may come late (no exact alarms), with Allow alarms. Prayer times: a "My Day" group under the day's times (and under the way to set a place before one is set): the next task not done, its time and the count, or "All done for today".
- **No religious text** is written for it: the examples in the introduction name practices (a page after Fajr, the evening adhkar), not quotations.

**Tests:** 931 pass (914 after the data commit; 888 before Phase E), 59 goldens skipped on Windows; `flutter analyze` clean; `dart format` check clean. Goldens in Docker 62/62: new `my_day.png`, `my_day_edit.png` (dark), `ar_my_day_no_place.png`; re-rendered `more.png` (the row), `prayer_times.png`, `ar_prayer_times.png`, `prayer_intro.png` (the summary). New tests: the data (14: prayer ± minutes, no place, the three repeat rules, today by time and the untimed last, ticks and their pruning, a deleted task's ticks, a one-day task ahead then gone, an edit keeping place and ticks, titles, the round trip, unreadable tasks dropped and said, the store keeping an unreadable record aside); the reminders (11: off by default, a week at the right times opening My Day, done today, no place, Taraweeh, Arabic, ticked withdrawing today's, the last reminder off cancelling an earlier run's, deleted, a failed save, the place set later); the app (12: added from More, ticked and unticked, the reminder asking permission, some days and none chosen, deleted then undone, a failed save, no place both ways, the Prayer times summary both ways, a reminder tapped, Arabic); accessibility (5: both themes with and without a place, 200% text). The 200% Prayer times test now scrolls back up to "Choose a city" (the summary sits below the notice). The budget test now checks the tasks' share instead of the room left for it.

**Emulator (Android 16, release x86_64, 2026-11-30), through the app's own screens:**
- Without a place: "Around a prayer" could not be chosen; a task at 7:41 PM with Remind me armed exact alarms for today and the next days (`window=0`, `exactAllowReason=permission`); the reading reminder and the ayah's alarm untouched.
- **Delivered at 19:41:00** on the "tasks" channel (importance high, group `tasks`, id 3200), title "Evening walk", text "7:41 PM", with sound and vibration (`notification_alert` buzz 1, beep 1). Tapping it in the shade opened My Day.
- Edited to 7:50 PM: every alarm moved. Ticked: today's 19:50 withdrawn, the next six days kept.
- Tunis set: the summary under the day's times; "Morning adhkar", 15 min after Fajr, reminded: alarms following Fajr day by day (5:57, 5:57, 5:58, 5:59, 6:00…), none for today's (past). Fajr adjusted +2 min: the task's alarms moved +2.
- The emulator crashed during a reboot (the emulator process, exit 139) and was cold-booted: every task alarm was re-armed without opening the app (the plugin's boot receiver).
- **Deep Doze** (forced idle, unplugged, screen off), clock moved to 05:58:40: "Morning adhkar" posted at 05:59:00 exactly, "15 min after Fajr · 5:59 AM", with sound and vibration. Clock, battery and idle state put back.
- **Found and fixed:** in the evening the Prayer times summary said "Next: Morning adhkar · 5:56 AM" for a task whose time had passed (it fell back to the first task not done). Now "Still to do: …" when no task not done is still ahead; "Next: …" only for a time to come. Test added (932 pass).

**Not verified:** on a real phone (Samsung's battery rules, One UI's alarm handling). **For native review:** the new French and Arabic strings.

## 43. The speech model as a Play asset pack (2026-12-01)

**The owner's decisions (§42 decision 4, then 2026-12-01):** Play builds get the model as an asset pack; sideloaded APKs keep a working model with no network. Taraweeh mode never starts without its model; while the pack is not on the phone the app says so, shows the download's progress and offers to retry, and the reader and everything else keep working. Chosen from the options: a **fast-follow** pack (not install-time, which still counts in the Play download; not on-demand, which would leave the first download for the first Taraweeh night, maybe in a mosque without data), **native code** with Google's `com.google.android.play:asset-delivery:2.3.0` (not a pub plugin), **two flavors** for sideloaded builds. Approved downloads: that library (Play build only) and bundletool 1.18.3 (`build/tools/`, not in git).

**How it is built:**
- **Two flavors** (`android/app/build.gradle`): `play` and `sideload`. `sideload` is pubspec.yaml's `default-flavor`, so `flutter run`, the tests, the integration tests and CI's `flutter build apk --debug` are unchanged (checked: CI's command builds `assembleSideloadDebug`). `assets/models/` is a flavor-only asset (`flavors: [sideload]`): bundled in `sideload`, absent from `play`.
- **The pack** (`android/model_pack/`, `com.android.asset-pack`, `deliveryType = "fast-follow"`): its files are not in git; `install_model.py` now copies the model and its manifest to both `assets/models/` and `android/model_pack/src/main/assets/` (`--check` checks both). Only an app bundle carries asset packs; an APK never does.
- **The Play library only in `play`** (`playImplementation`); it brings WorkManager 2.9.1, `play-services-basement`, `play-services-tasks` and `core-common`. The sideload APK has no Play code (checked: no `assetpacks` class in its dex).
- **Native** (`src/play/.../ModelPackChannel.kt`, about 140 lines; a no-op of the same name in `src/sideload`): channel `app.rafiq.rafiq/model_pack` (`state`, `fetch`, `confirm` = Play's own mobile-data dialog) and the event channel `…/states` (every change while listened). Statuses and error codes go to Dart by name. The pack's path is asked afresh each time, never cached (an update invalidates it).
- **Dart** (`lib/services/ondevice/model_pack.dart`, `model_store.dart`): `PlayModelPack` when `appFlavor == 'play'`, else none (`modelPackProvider`). `ModelStore.fromPack` opens the model **where Play put it, with no copy** (55 MB on the phone, not 39 MB inside the APK plus a 55 MB copy as with the bundle); a stalled download (not installed, canceled, failed) is asked for again; anything but complete throws `ModelNotReady` with the pack's state, before the recognition isolate exists, so Taraweeh mode cannot run without its model; a pack without a manifest is `ModelMissing`, a pack whose sizes do not match the manifest is a `FileSystemException` (the "could not start" notice). A copy left by a bundled build is removed. At every launch, a stalled pack is asked for (`resumeIfStalled`, as Google requires for fast-follow packs).
- **On the Taraweeh screen** (`FailureKind`/`ListenError.modelNotReady`), one notice following the pack live: *Downloading the speech model* with a bar and "23 of 55 MB" (the count is not read out: it changes too often for a live region; the bar says how far in steps of 10%), no action; *waiting for Wi-Fi* with *Use mobile data*; *ready* with *Start*; *could not be downloaded* with why (no connection; about 55 MB free needed; not installed from Google Play; otherwise "Google Play could not deliver it") and *Try again*, which asks Play again. 13 strings in English, French and Arabic.

**Sizes** (HEAD 40dadf0 before, 8efdb64 after; release, `--split-debug-info`; the Play download from `bundletool get-size total` for an arm64 phone, English, 420 dpi, Android 14):

| | Before | After | Change |
|---|---|---|---|
| Play download at install (arm64) | 64,213,880 | **25,559,214** | −38,654,666 (−60.2%) |
| Play download with the pack, which follows right after | 64,213,880 | 64,373,999 | +160,119 (the Play library) |
| AAB (all ABIs, with Play's debug symbols) | 157,294,913 | 157,710,373 | +415,460 |
| Sideload APK, arm64 (`--split-per-abi`) | 93,182,350 | 93,182,562 | +212 |
| The model on the phone (Play build) | 38.8 MB in the APK + 54.9 MB copy | 54.9 MB, opened in place | about −39 MB |

The pack itself is 54,911,531 bytes as Play serves it (`asset-slices/model_pack-master.apk`). Measuring tip: an AAB's size depends on its debug-symbol metadata, which Play keeps for crash reports and never sends to phones; a build interrupted by a full disk produced an AAB 43 MB smaller with most symbols missing (rebuilt clean; the numbers above are from the clean build).

**Tests:** 953 pass (932 before), 59 goldens skipped on Windows; `flutter analyze` clean. New: `model_pack_test.dart` (12: the channel's names and sizes, every status busy/stalled/neither, the channel both ways, the launch resume for each status and never throwing, `fromPack` opening in place and removing a bundled copy, asking again when not installed/failed/canceled, waiting without asking again when downloading/transferring/Wi-Fi/pending, no manifest, a file not whole, a channel failure); the engine (`modelNotReady`, and the play build's engine asking Play and refusing to start); the Taraweeh screen (7: progress then ready then Start, the reader and the surah list while downloading, Use mobile data, each failure's words and Try again, Arabic, the launch resume both ways). **Goldens not run** (Docker was not running and the disk had 2 GB free): no golden screen shows the new notice, and a Notice without `showProgress` builds as before.

**On the emulator with `bundletool --local-testing`** (Android 16, x86_64, release `play` AAB, 2026-12-01):
- **First launch without the pack** (the pack moved out of `local_testing/`): the reader opened; the app asked Play at launch (`getPackStates`, `startDownload`); Taraweeh mode did not start and said *The speech model could not be downloaded … Try again*.
- **Download:** the pack put back (re-pushed: moving it through `/sdcard/Download` had left it unreadable to the app, `rw-rw---- shell:shell`, which kept it failing until then), *Try again*: Play's local stand-in copied, extracted and verified it (`Verification of slice model_pack … successful`) in under 0.1 s, too fast for the progress bar to appear on a screenshot (the bar is covered by the widget tests); the notice turned to *The speech model is ready*, *Start* → **Listening for the imam** (sherpa-onnx loaded the model from the pack's path).
- **No network:** airplane mode, cold start, Taraweeh → **Listening for the imam**.
- **An app update** (Google: "Updates are not supported" by local testing; tried anyway): version 10 installed over 9 without uninstalling, still offline. Play's stand-in found two pack versions and invalidated the old one; the launch check asked for it, it was extracted again, and Taraweeh mode started. Close to what Google describes for a real update (packs invalidated, then patched), but not proof of it.
- **Sideload APK** (x86_64, fresh install, in airplane mode from the start): Taraweeh mode → **Listening for the imam** from the bundled model; no Play call in the log.

**Not verified:** a real download from Google Play (needs the owner's Play Console: internal app sharing or the internal testing track): real progress, *waiting for Wi-Fi* and Play's mobile-data dialog, a network failure, and a real update's patching. Recognition quality from the pack was not re-measured: the files are the same (sizes checked against the manifest at every start), only their folder differs. On a phone (Galaxy A16).

**The microphone after the model (the owner's go, 2026-12-01):** starting Taraweeh mode used to open the microphone before the engine knew its model was missing, closing it again at once (the green indicator showed for a moment; already so for a build without a model). `ListenController.start` now waits for the engine's start (the model checked, or the server reached) and opens the microphone only if the session is still alive. Test: no model yet, or none in the build, never opens it (it failed on the old controller: one start); with its model, the session listens. 954 tests pass. Emulator (sideload, release x86_64): Taraweeh mode starts and the level meter moves. Also committed: `dart format` of the two new asset-pack files, which CI's check would have rejected.

**Seen on the emulator, not investigated:** after a cold start, the first tap on the Taraweeh tab was ignored three times out of five (the reader was on screen); the second tap always worked. Maybe the emulator's input right after launch, maybe the app's first frames: to check on the A16.

**Release commands now:** `py tools/whisper_export/install_model.py`, then `flutter build appbundle --release --flavor play --split-debug-info=<kept folder>` (Play) and `flutter build apk --release --split-per-abi --flavor sideload --split-debug-info=<kept folder>` (sideload). Outputs: `build/app/outputs/bundle/playRelease/app-play-release.aab` and `build/app/outputs/flutter-apk/app-arm64-v8a-sideload-release.apk`.

**For native review:** the 13 new French and Arabic strings.


## 44. Smart reminders: fewer, better-timed, gentle (planned 2026-12-01)

The owner asked for a reminder and notification system for the whole app with the quality of thinking behind Duolingo's, adapted to a Quran app: the principles, not a copy. The plan (audit, Duolingo's published ideas mapped and rejected, design, phases, risks, decisions) was published as a page and **approved by the owner on 2026-12-01 with every recommendation** (D1–D16 below).

**Sources used for Duolingo:** "How the Duolingo owl decides what notification to send" (Yancey & Settles, blog, 2020), Duolingo's research page for the KDD 2020 paper "A Sleeping, Recovering Bandit Algorithm for Optimizing Recurring Notifications", "How the streak builds habit" (blog, 2022). What they state: one practice reminder chosen among pre-written wordings; some wordings eligible only sometimes ("sleeping"), each compared only with the others sent to the same kind of learner; novelty wears off, so a wording is not reused too often, spaced by a forgetting curve ("recovering"); the reward is a lesson within 2 hours; ~200 million reminders over 34–35 days. Streak Freeze "hit pause on your streak for a day"; two freezes gave +0.38% daily active learners. The paper's own text could not be extracted (encoded PDF fonts); nothing else from it is relied on.

**Not taken, and why:** guilt, sadness, a mascot's feelings, mock urgency (worship out of fear of a notification is the wrong motive); leagues, leaderboards, XP, friend streaks (comparing worship invites showing off, and needs a server); bought or wagered streak protection; choosing which ayah to show by how often it is opened (passages are not copy: the daily ayah stays a fair shuffle); maximising opens or minutes; anything adaptive near the adhan or in Taraweeh; experiments across users (nothing leaves the phone).

**The audit (HEAD 58ec6d6):** nothing is measured (a tap routes and is forgotten); the reading reminder never varies and gives 7 identical reminders then silence; each kind caps itself, nothing caps the day; ±10 min around an adhan is short (the iqama often comes 10–30 min after it; on Friday the khutbah comes first); the dhikr's slots have no prayer rule; encouragement frames the run as something to lose and one missed day ends it; no way to pause everything; no actions; settings spread over five places. Also found while reading: a reading reminder can fire while the user is reading in the open app (the planner only re-plans when the app is shown or hidden).

**The owner's decisions (2026-12-01, all as recommended):**
1. **D1** The app's own notes: "Balanced" by default, one a day at most, for new and existing users ("Only what I set" 0, "More" 2).
2. **D2** Prayer windows: nothing from 10 min before to 30 min after each adhan; Friday Dhuhr 15 min before to 75 min after. For notes, learned times, "Later", the dhikr and the ayah. Times the user set (a task, the reading reminder's time) are never moved.
3. **D3** Reading reminder back-off: days 1, 2, 3, 5, 7 after the app was last opened, a last gentle word on day 9, then nothing until the app is opened, which resumes everything.
4. **D4** Runs: one rest day in any seven keeps the run (shown as such); a pause keeps it too.
5. **D5** Pause: 1 day, 3 days, a week, or until turned back on; the adhan kept unless unticked; no reason asked.
6. **D6** Actions: tasks Done + Later (30 min); reading reminder Later (1 h) + Not today; none on notes or the ayah.
7. **D7** Built on the plugin's actions: a background handler that writes only an inbox; outcomes inferred when the app opens; Ayah.kt and Dhikr.kt report their own events.
8. **D8** Learned reading time: offered once after 14 days of data, never switched on silently.
9. **D9** Wordings: drafted in 3 languages, approved by the owner on a review page before they ship; the choice learns slowly.
10. **D10** Success is the act within 2 hours (read, Al-Kahf opened, task done), not the tap.
11. **D11** Any reading today ends the day's reading reminder and reading notes (as now).
12. **D12** My Day: the last 7 days at its top; no weekly notification.
13. **D13** "What Rafiq has learned" visible in the notification settings, with Forget.
14. **D14** The daily ayah stays outside the daily budget; an in-app question if unopened for 14 days, at most once in 60.
15. **D15** The dhikr: no adaptive change beyond D2's windows; measured only.
16. **D16** P0–P3 before the Ramadan RC (mid-January); P4–P5 after Ramadan if time is short.

**The design:**
- **Three classes.** *Fixed*: the adhan only, never moved, delayed, merged, counted or reworded. *Set by the user*: reading reminder, tasks, dhikr rhythm, daily ayah (their time kept; actions; varied wording; only the reading reminder backs off; dhikr and ayah move out of prayer windows). *The app's own notes*: every rule, including the daily budget.
- **The stations, in order:** settings and pause → Taraweeh quiet → prayer windows → the day's reading done → back-off → daily budget (2 h apart; Al-Kahf outside it, §44.3) → learned time → wording → alarm budget (+8 for "Later", ids 3300–3307).
- **Stored, in the reading store under its rules (so in the backup):** `notify_log.v1` (what was delivered, what came of it, the plan still ahead, the dhikr's daily counts) and `reading_times.v1` (when reading sessions started). Everything learned is computed from them when planning, never stored: nothing drifts, a restored backup is right at once, Forget deletes two records.
- **No background work is added:** learning runs when the app is shown or hidden, as planning does.

**Phases:** P0 measure (no visible change) → P1 policy and the Notifications screen → P2 actions and the week view → P3 back-off and gentle runs → P4 learned time → P5 wordings. Each: full suite, accessibility, analyze, `dart format` check, goldens in Docker, emulator (Docker quit first), results here, commits as the owner with no attribution.

### 44.1 P0: measure what happens (2026-12-01)

**What it is for:** every later phase learns from it (when the user reads, what came of each notification). Nothing the user sees changes.

**Design:**
- **Reading sessions** (`reading_times.v1`): when a page is first proposed after 30 minutes without one, the minute is recorded, with the prayer before it and the minutes since (where a place is set) and whether it was a day of Ramadan. Last 90 sessions, and the last 30 of Ramadan kept apart.
- **What was delivered:** each scheduled reminder of the reading, notes and tasks kinds carries a topic (`reading`, `kahf`, `ramadan`, `lastTen`, `run`, `back`, `task:<id>`); its payload carries a tag (`#topic@yyyymmddHHMM`), stripped before routing. The planner keeps what it sent still ahead (the outbox, saved). Whenever it plans, and when a tap arrives, what was due by now moves from the outbox to the log as delivered. The adhan is not logged (fixed class; 150 a month).
- **What came of it:** a tap (tag matched), "followed" (the act within 2 hours: a reading session started; for Al-Kahf a session with a page of Al-Kahf that day; for a task, its tick that day), and whether it was still in the shade when resolved. "Gone without a tap" is never read as a refusal (a reboot clears the shade).
- **Native:** Ayah.kt records each passage posted and dismissed (a delete intent); the dhikr records each shown and each card closed. Kept in the app's own Android preferences until the app takes them (`takeEvents`).
- **Kept:** 90 days, 600 entries at most; the dhikr as daily counts. Under the reading store's rules: an unreadable record is set aside, never overwritten.
- **Seen:** Settings → Developer → Notification log (the last 30 days by kind, and the latest entries).

**Built (commits 3fca41d, 7ca5d57):**
- `lib/data/notify_log.dart`, `lib/data/reading_times.dart`: the two records, pure, with their JSON; `PrefsReadingStore` keys `notify_log.v1` and `reading_times.v1`, set aside when unreadable like every record.
- `Reminder.topic` and `Reminder.tag`; `LocalReminders` adds `#<tag>` to the payload of reading, note and task notifications; `payloadRoute` strips it before the home shell routes. The adhan's reminders have no topic: their payloads and their change-only scheduling are byte-for-byte as before.
- `lib/features/notifications/notify_journal.dart`: `NotifyLogController` (one queue for every change; `sent` after each scheduling, `refresh` at the start of every planning, `tapped` from the home shell) and `ReadingTimesController` (fed by `ReadingSessionController` when a page is proposed). A failed save is retried with the next change; a failure of the log never stops a scheduling.
- Native: `NotifyEvents.kt` (at most 300 waiting, taken and cleared by `takeEvents`); Ayah.kt records each passage posted and, through a delete intent to `DhikrReceiver`, each swiped away; Dhikr.kt records each scheduled dhikr shown (not "Show one now") and each card closed.
- Settings → Developer → Notification log: by kind over 30 days (delivered, opened, followed, left in the shade), the dhikr's counts, the reading sessions, the latest 30 entries. 18 strings in English, French and Arabic.

**Tests:** 990 pass (954 before), 59 goldens skipped on Windows; `flutter analyze` clean; `dart format` check clean; the Kotlin compiles (`assembleSideloadDebug`, then a release x86_64 build). New: the records (19: keys, the outbox, a reading reminder withdrawn before its time never logged, nothing logged twice, taps known and unknown, the ayah's tap and swipe, actions, outcomes settled once after 2 hours with the shade, the dhikr's days, 90 days / 600 entries, the round trips, unreadable parts, Ramadan sessions kept apart, the store setting aside); through the planner and the app (17: tagged reminders and the outbox, delivered after their time, the adhan untagged and unlogged, notes' and tasks' topics, a tap logged while the reader opens, followed and not followed, a task followed by its tick, the ayah's and the dhikr's events and taps, a failing store, sessions and their 30-minute gap across a restart, after which prayer, Ramadan, reading in the reader, the Developer screen). The restore test now also checks the log holds nothing of the phone's own after a restore.

**Goldens:** none changed by P0 (confirmed in Docker with P1's).

**P0 on the emulator (Android 16, release x86_64, installed over the earlier data, 2026-12-01; the owner's go):**
- The reading reminder delivered at 20:00 sharp (exact). Tapped inside the expanded group: logged *opened*. Tapped on Android 16's bundle of two (no payload, as in §42.5): not logged as opened, but the page read within 2 hours made it *followed*: the reason success is the act (D10).
- A My Day task left unanswered: *no response, left in the shade* once the window passed.
- The daily ayah posted at 14:14 (its slot 14:10, 10-minute window), swiped away: *swiped away* through the new delete intent; tomorrow's armed at once.
- The dhikr card shown and closed: *1 shown, 1 card closed*.
- **Found and fixed on the emulator (ab0347c, 8b8bf79):** Android's list of shown notifications carries no payload, only ids, so "left in the shade" could never match a tag. The log now keeps, per kind, the keys of its last scheduling in id order (`sent`), and the shade's ids are mapped back. And the shade must be read *before* the planner withdraws what is in it (a kind scheduled again cancels its ids, shown ones included): the planner now asks for the shade first, then schedules. A test with a phone that answers later proves the order (it fails on the old one).

### 44.2 P1: the rules and the Notifications screen (2026-12-01)

**Built (7cb328b rules, 833e93e screen, c401500 / 8439e5d goldens, f423712):**
- **Settings** (`AppSettings`): `notifyLevel` (`notify_level`: mine / balanced / more = 0 / 1 / 2 notes a day; Balanced by default, also for existing users, D1), `pausedUntilMs` (`notify_paused_until`, 0 none, year 9999 = until turned back on; out-of-range values ignored), `pauseKeepsAdhan` (`notify_pause_keeps_adhan`, true).
- **Prayer windows (D2)** (`PrayerWindows`): 10 min before to 30 min after each adhan; Friday Dhuhr 15 min before to 75 after. Used by the notes (through `NudgePolicy`), the daily ayah (its native avoid spans), and now the dhikr: `DhikrPlan.avoid`, in Dart (`times`) and in Kotlin (`DhikrPlan.slotsOfDay`), a slot in a window comes at its end, two landing together are one. Times the user set (tasks, the reading reminder's time) are never moved.
- **Daily budget (D1):** `NudgePolicy(perDay: level)`, two notes of a day at least 2 hours apart (higher priority keeps its place). "Only what I set": no notes at all.
- **One message, not two** (*replaced by §44.3: Al-Kahf is now a constant note of its own*): with the reading reminder on, on Friday, when it comes before Maghrib (before 17:00 without a place), the reading reminder itself says "Friday: Surat Al-Kahf" and opens Al-Kahf (topic `kahf`), and the morning note is not sent; after Maghrib the 09:00 note stays (the day of Jumuah ends at Maghrib for many: not merged into an evening reminder). The way back after a break is left to the reading reminder when it is on.
- **Pause (D5):** applied in one place, the planner: lists keep only what comes after the pause, the native rules (dhikr, ayah) are quiet until it ends, the adhan untouched unless the user paused it too.
- **Reading in the open app (D11, the bug found in the audit):** the day's first reading session re-plans the reading reminder and the notes at once (before, a reminder could sound while the user was reading).
- **Settings → Notifications** (`NotificationsScreen`), replacing the three groups in Settings (one row, "Notifications · Balanced" or "Paused"): the three levels as choices with what each means; Pause all reminders (sheet: a day, 3 days, a week, until I turn them back on; Keep the adhan) and, while paused, "Paused until Sat, Dec 5 · 3:22 PM" with Resume; the daily reminder and the dhikr (their existing settings, moved); the adhan and My Day linked where they are set ("No task reminds you" / "2 tasks remind you"); the notes and the ayah (existing); the phone's own notification settings (`openNotificationSettings`, native). 30 strings in English, French and Arabic (Arabic plurals for the task count); the notes' caption now "Within the amount chosen above…".

**Tests:** 1021 pass (990 after P0), 61 goldens skipped on Windows; `flutter analyze` clean; `dart format` check clean; Kotlin compiled (release x86_64). Goldens in Docker: 64 pass; re-rendered `settings.png`, `fr_settings.png` (the Notifications row), `settings_reminders.png`, `ar_hijri_date.png` (now reached through Notifications); new `notifications.png`, `fr_notifications_paused.png`. New: the policy (windows ±, Friday's, the 2-hour gap, level 0), the notes at each level on a busy Friday (Balanced: Ramadan is near wins; More: Ramadan then the run, Al-Kahf an hour before Ramadan left out), the ayah's windows, the rules through the planner (15: a 3-day pause with the adhan kept, the adhan paused too, until turned on then resumed, a pause that ended, a bad stored value; the dhikr out of a window, Friday's Jumuah window, no place; Al-Kahf merged before Maghrib, kept after, the 17:00 rule without a place, its tap opening Al-Kahf; the way back left to the reminder; the first page withdrawing today's reminder; **the adhan's output identical** with every rule on, at "more", paused, at "mine"), the screen (7) and accessibility (both themes: the levels, the sheet, paused; 200% text).

**Emulator (same session):**
- Installed over old data: Settings shows "Notifications · Balanced" (existing user, D1).
- Friday 4 December, Tunis: the reading reminder at 20:00 is after Maghrib, so Al-Kahf kept its own 09:00 note (delivered, inexact window).
- The dhikr every hour: the 15:00 slot moved to 15:14, Asr (14:44) + 30 min; the card came at 15:21 (its 10-minute window).
- Pause for a day (until Sat 15:22): nothing armed before it ends; dhikr back at 16:00 Saturday, the reading reminder at 20:00 Saturday, Saturday's 05:59 task and ayah dropped, next week's Al-Kahf kept. Resume: "Reminders are on again", everything re-armed. (The adhan is not on in the emulator's data: its untouched output is proven by the test above.)
- Found: the Pause card touched the level card above, and the Notifications row the Reading group in Settings: a gap added (goldens show it).

**Not verified:** a real phone (Samsung's alarm handling, One UI's grouping); the Friday merge on the emulator (unit-tested); a reboot after P1 (no boot path changed: the plugin's and Dhikr.kt's receivers re-arm as before). **For native review:** the 48 new French and Arabic strings of P0 and P1.

### 44.3 Al-Kahf, simple and constant (the owner's decision after P1, 2026-12-01)

**Decision (replaces P1's Friday merge):** one notification every Friday at 09:00, delivered whatever else there is: outside the daily budget and the level ("Only what I set" included), never merged into the reading reminder, never left out for a note of higher priority, sent even when Al-Kahf was opened already that day. Still off when its own switch is off, and held back by an explicit pause (the planner's pause applies to every list).

**Built:** `NotesSource` makes Al-Kahf's reminders apart from the nudges and adds them after the policy; the source is on when Al-Kahf is on, whatever the level. Removed: `kahfInReadingReminder` and the reading reminder's Friday branch (it is always "Your daily reading" now), the Kahf candidate's priority, the "opened already" skip. The notes' alarm share 28 → 30 (a fortnight of two notes a day, plus two Fridays). Strings changed in English, French and Arabic: the switch's detail ("Every Friday at 9:00, whatever else is sent"), the group's caption, "Only what I set" (now names Al-Kahf: "No other notes from Rafiq").

**Tests:** 1022 pass; `flutter analyze` and the `dart format` check clean. Rewritten: opened already, still sent; after 9:00 on Friday, from the next; "Only what I set" keeps Al-Kahf and nothing else; off at any level; a busy Friday at each level (Al-Kahf plus what the level allows); the reading reminder at 9:00 on Friday stays itself beside Al-Kahf; the busiest settings still keep Al-Kahf at 9:00; a pause holds it back and the Friday after keeps it. Goldens in Docker: 64 pass, re-rendered `notifications.png`, `fr_notifications_paused.png`, `settings_reminders.png`, `ar_hijri_date.png` (the texts above).

### 44.4 P2: buttons on notifications, and My Day's week (2026-12-01)

**Built (76454f4 buttons, c392d90 week, fb3852a goldens):**
- **The buttons (D6):** a task's notification has Done and Later (30 minutes); the daily reading reminder Later (an hour) and Not today; notes, the ayah and the adhan none. The labels go with the scheduled output (`ScheduledOutput.buttons`), in the interface language.
- **Handled in the background (D7)** (`lib/services/notify_actions.dart`): the plugin's background entry point (`onNotificationAction`, its own isolate, the app running or not) reads the pressed notification's text from the shade, withdraws it, and for Later schedules it again with the same payload (so the same log key), moved past a prayer window computed from the saved prayer settings (D2), not while paused. Then it adds the press to an **inbox**: a preferences file of its own (`rafiq_notify_inbox`), one entry per press. It reads the user's settings and never writes the app's records.
- **Later ids 3300–3307** (`laterIdBase`, 8; `AlarmBudget.later` 8, outside the sources' shares): the same notification pressed again keeps its id (never two), else a free id, else one only shown. Done withdraws the task's Later; Not today any reading Later.
- **The app takes the inbox** at the start of every planning (`NotificationPlanner.takeActions`), and on resume (the shade pulled over the open app): each press goes to the log (`acted`), Done ticks the task on its notification's own day (`markDone`: done stays done, a deleted task is ignored), Not today makes the day quiet for reading (`saidNotToday`: no reading reminder today, no run or way-back word today). Then any Later notification that has become pointless is withdrawn: its task ticked, the day's reading done or said quiet, a pause, Taraweeh.
- **My Day's week (D12):** "This week" at the top: the last seven days, a row per task, a filled dot for done, an empty one for planned and not done, nothing on other days; no colour, no counts, no "missed"; nothing planned before the day a task was added (read from its id). A screen reader hears each row as "Walk. Friday: done. Saturday: planned…". 9 strings in English, French and Arabic.

**Tests:** 1060 pass (1022 before), 61 goldens skipped on Windows; `flutter analyze` and the `dart format` check clean; the release build compiles (x86_64). New: the handler (15: the buttons of each kind, Later for a task and the reading, past a prayer window, pressed again on its Later, delivered twice, paused, Done and its Later, Not today, what is not ours, the ids, the budget, a window ending in another, the inbox's JSON and its file in memory), through the planner and the app (12: scheduled with their buttons, Done on the notification's day and logged, yesterday's, twice and for a deleted task, Not today for the reminder and the words, the next day, Later withdrawn when ticked / read / paused / in Taraweeh / not ours, a press over the open app applied on resume), the week (11: the marks, its days only, before it was added, a tick off its rule, no row, ids; on the screen at the top with no counts, by name for a screen reader, a tick at once, none without tasks, Arabic). Accessibility (both themes, 200% text) now covers the week. Goldens in Docker: 64 pass; re-rendered `my_day.png`, `ar_my_day_no_place.png`.

**P2 on the emulator (Android 16, release x86_64 over the earlier data, 2026-12-01; the owner's go, Docker quit):**
- **Found and fixed:** a press did nothing. The plugin's `ActionBroadcastReceiver` was not declared in the manifest, so Android dropped the broadcast (no test can see this). Declared (`exported=false`).
- A task's notification at 18:16 showed **Done** and **Later**. Later: withdrawn at once; the alarm set for **19:05**, not 18:46, because 18:46 fell in Isha's window (Isha 18:35, window to 19:05): D2 works on a device. At 19:05 (clock moved on) it came back as id 3300, same title and text, with Done and Later.
- **Done with the app's process killed** (`am kill`, the shade kept): the press started a fresh process, the notification went; opening the app showed "Water. Tuesday: done", 1 of 3 done. (Force-stop is no test: Android clears an app's notifications with it.)
- The reading reminder (20:05) showed **Later** and **Not today**. Later: an hour on (21:05, no window then); it came back as id 3300 with both buttons; **Not today** on it withdrew it.
- The log (Developer → Notification log): the reading reminder "opened · Not today", the task "followed · Later" and "followed · Done". The log screen now names the button (1061 tests).
- My Day's week on the device: the tasks added today with an empty dot today only (nothing before they were added).
- Seen, not changed: Android 16 bundles three or more notifications; the buttons are reached by expanding the bundle, then the notification. A forward clock jump of a day confuses the plugin's own rescheduling on a time change (a reminder due within the jump was not shown); jumps of an hour behaved. Not a case real phones meet.

### 44.5 P3: back-off, gentle runs, Welcome back, the ayah's question (2026-12-01)

**Built (4d25e60 runs, 289a4e4 back-off and prompts, goldens after):**
- **Back-off (D3):** planning happens only while the app is open, so the days count from the planning day: the reading reminder on day 0 (if not read and its time is ahead), 1, 2, 3, 5, 7, then a last gentle word on day 9 ("Whenever you are ready" / "Your place is kept: … Rafiq will not remind you again until you open it."), then nothing; opening the app starts it over. At most 7 scheduled (16 ids). It keeps its buttons (Later, Not today).
- **Runs (D4)** (`ReadingStats`): a day without reading keeps the run if no other such day is within the same seven; a day touched by a pause the user asked for is passed over. The length counts the days read; the card says the rest: "10 days in a row · with 1 day of rest". The best run uses the same rule. Milestones keep their run's real first day (`currentRunStart`).
- **Pauses kept** in the notify log (`pauses`, 30 at most, in the backup): recorded when the user pauses, ended early on Resume.
- **No old run celebrated again:** a marker (`celebrated.runs_with_rest`); on the first launch with the new rule every run milestone already reached is marked celebrated silently (a first launch ever marks everything, as before).
- **Encouragement reworded, no loss framing:** "3 days of reading" / "If you have a moment tonight, one page is enough." (was "A page tonight keeps it going."); the switch's detail "Now and then about your days of reading, and a word to come back after a few days".
- **Welcome back:** opened after 3 days or more away (the log's `lastShown`): a snackbar "Welcome back. Your place is kept: {surah}, page {page}." with Continue (opens the place). Never how long it was.
- **The daily ayah's question (D14):** on, delivered for at least 14 days, none of the last 14 days' opened, not asked in 60 days: a sheet "Keep the daily ayah?" (Keep it / Turn it off), after the other prompts, with nothing on top. Counted as asked when shown (a dismissal is an answer).
- 16 strings added or changed in English, French and Arabic.

**Tests:** 1080 pass (1061 before); analyze and format clean. New or rewritten: the runs (one rest day kept, a second within seven, two in a row, rest days seven apart, a pause), milestones with a rest day, the silent migration (once), the log's new parts (round trip, resumed early, unreadable parts, 30 pauses), a pause keeping the card's run, the back-off's days and last word, the ayah question's rule (two weeks, opened, off, 60 days) and its sheet (off, keep, not again), Welcome back (3 days, not 2, not first), the rest on the card; accessibility for the ayah sheet in both themes. Goldens in Docker: 64 pass; re-rendered `reading_chart.png`, `ar_reading_chart.png`, `reading_card.png`, `settings_reminders.png`, `ar_hijri_date.png`.

**Not on the emulator yet** (Docker was needed for the goldens): to check with P4.

### 44.6 P4: the learned reading time, and What Rafiq has learned (2026-12-01)

**Built (e34e7fe rule, 6403a84 offer and screen, goldens after):**
- **Learned, never stored** (`lib/data/learned_time.dart`): from `reading_times.v1`, each day's first session, Ramadan sessions left out. Nothing is said before 14 days since the first and 7 days with reading. Two habits are measured: the clock time, and the minutes after the prayer most days follow (at least 60% of the days, at most 3 hours after it); each by its median and its spread (median absolute deviation). The steadier wins, if its spread is under an hour; else "no usual time". The suggested reminder is 15 minutes before the usual start, rounded down to 5 minutes.
- **Offered once (D8):** with the daily reminder on and a steady habit, a sheet after the other prompts: "You often begin reading around 9:30 PM. Rafiq could remind you a little before, at 9:15 PM…" (or "40 min after Isha… 25 min after Isha instead"): Use this time / Keep 8:00 PM. Marked offered when shown; never switched on without the user's choice; not offered while the reminder is off or without a habit (then still to offer).
- **The reminder at it:** the accepted time is a setting (`reminder_learned`: `clock:<min>` or `prayer:<name>:<min>`, in the backup); a prayer time follows the prayer day by day; a learned time is moved out of a prayer window (D2); without a place, and on Ramadan days, the user's own time is used. The daily reminder's detail says "At your usual time, 9:15 PM, …"; a time picked by hand replaces the learned one.
- **What Rafiq has learned (D13)** (Settings → Notifications): the habit ("Usually around 9:30 PM"), from how many sessions, whether the reminder uses it, Ramadan kept apart (its sessions counted); **Forget** (confirmed) empties `reading_times.v1` and `notify_log.v1`, clears the learned time and lets it be offered again later. Reading, tasks and settings are kept.
- 23 strings in English, French and Arabic.

**Tests:** 1105 pass (1080 before); analyze and format clean. New: the rule (12: enough, clock, rounding, first session of a day, varying, after a prayer, the steadier, a prayer on too few days, too long after it, Ramadan apart, the stored form and bad ones), the app (10: the reminder at a clock or prayer learned time, out of Isha's window, without a place, in Ramadan; the offer, Use, Keep and never again, never with the reminder off or without a habit, a hand-picked time, the screen and Forget, Forget cancelled); accessibility (the offer and the screen in both themes, the screen at 200% text). Goldens in Docker: 64 pass; re-rendered `settings_reminders.png`, `ar_hijri_date.png`.

**Not on the emulator yet** (with P3; Docker was needed for goldens).

### 44.7 P5: wordings, part 1: the choice, and the catalog for review (2026-12-01)

**Built (the commit before this note):**
- `lib/data/wordings.dart`: a wording is an id and when it may be used (morning, evening, a target, a khatm, the back-off's day). `WordingPicker.pick` takes, for each notification in time order, the eligible wording with the best score: its rate of being followed within 2 hours with a strong even prior (as if sent 20 times, half followed: a few days never decide) minus a recency penalty (0.5, halved every 3 days); a wording picked counts as used for the next; ties go to the catalog's order.
- The log keeps each notification's wording (`w` in the plan and the entries) and gives each wording's record (`wordingRecords`).
- The reading reminder picks through it. **Its catalog holds only today's two wordings** (plain, and with the day's target), so nothing the user sees has changed; the last word of the back-off is never varied (`reading.last`).

**For the owner's approval before anything ships (D9):** the drafted catalog, 16 new wordings beside today's (reading reminder 8 in all, 3 each for Al-Kahf, Ramadan is near, the last ten nights, the run and the way back), in English, French and Arabic,, on a review page. No ayah, hadith or dua; nothing about loss, risk, guilt or urgency. Once approved: the strings join the ARB files, the catalogs in `Wordings` and the notes' choice through the same picker.

**Tests:** 1114 pass (1105 before); analyze and format clean. New (9): the prior and the penalty, eligibility, turns between equals, the better followed, not twice in a row, today's reading catalog, the wording from plan to entry and back, an unreadable wording set aside; the back-off's reminders carry their wording ids.

### 44.8 P5: the approved wordings, and P3–P5 on the emulator (2026-12-02)

**The owner's choices:** every reading wording but "No rush"; Al-Kahf without "Al-Kahf, this Friday"; all of Ramadan's, the last ten nights', the run's and the way back's, taking turns; "days with the Quran" less often.

**Built (618a354):** the 14 new wordings in English, French and Arabic; `wording_text.dart` turns an id into words. Reading, Al-Kahf, the run and the way back are picked by `WordingPicker`; "days with the Quran" rests 14 days between uses (`Wording.rest`). Ramadan and the last ten nights come once a year, longer ago than the log's 90 days, so they take turns by the Hijri year; with a khatm planned, Ramadan's keeps its plain wording.

**On the emulator (Android 16, release x86_64):**
- The reading reminder alarms backed off (days 1, 2, 3, 5, 7, 9); Al-Kahf stood on both Fridays at 09:00.
- Delivered: "Your daily reading" on one evening, "A few minutes with the Quran" the next, Al-Kahf on Friday morning.
- **Found and fixed (2f3842b):** "Welcome back" was shown behind the reading review sheet and passed unseen; it now waits until nothing is on top. Confirmed on the device.
- The learned time: offered after evenings of simulated reading ("158 min after Isha… 140 min after Isha instead"), accepted, the alarms followed Isha day by day; Forget emptied the record and the reminder went back to 8:05 PM.
- Not run on the device: the daily ayah's question, a run with a rest day (both covered by tests and goldens).
- **To decide:** a long offset after a prayer ("158 min after Isha") reads oddly; the clock time may be better beyond about 90 minutes.

**Tests:** 1120 pass; analyze and format clean; goldens in Docker 64 pass, none changed.

### 44.9 The learned time long after a prayer: on the clock (2026-12-03)

**The owner's decision (after §44.8):** beyond about 90 minutes after a prayer, the usual time is said and kept on the clock ("around 9:30 PM"), not as "158 min after Isha". The French "le verset du jour" stays as it is.

**Built:**
- **The rule** (`LearnedTime.maxAfterPrayer` = 90): a prayer habit is used only when the usual start is at most 90 minutes after the prayer (it was 3 hours); beyond, the clock habit is the one offered, if steady (spread under an hour), else there is no usual time. A prayer habit at 90 minutes is still said after the prayer (reminder 75 minutes after it).
- **A time already accepted that way** (`prayer:<name>:<min>` whose reading begins more than 90 minutes after the prayer, i.e. a reminder more than 75 minutes after it): moved to the clock when the app is next shown (`settleLearnedReminder`, before the offer): the clock time it has today (prayer time + offset, rounded down to 5 minutes) when the place is known; else the usual time on the clock if one is learned; else kept until one of them is known (without a place the reminder is at the user's own time anyway). The reminder is then rescheduled. Shorter offsets are untouched. It is a setting, so a restored backup is settled the same way.
- No new strings: the clock wordings already exist.

**Tests:** 1129 pass (1120 before); analyze and format clean; goldens in Docker 64 pass, none changed. New: the rule (90 minutes still after the prayer; beyond, the clock even when the prayer is steadier; beyond with an unsteady clock, none; `tooLong` at 75/80; `onClock` rounding and past midnight), the app (offered on the clock; an accepted long offset moved to today's clock time with a place, to the usual time without one; a short offset, or nothing to go by, kept).

## 45. Your reading at a glance: the charts moved, a home-screen widget (planned 2026-12-03)

**Goal:** a reason to come back every day that the user sees without opening a notification: the reading charts where they are found (top of More, the reader bar's "Today"), and a home-screen widget with today's ring, the week, the weeks grid, the khatm, the day's prayer times and, in Ramadan, Taraweeh. Gentle as always: no flames, no red, no loss; nothing is counted from the widget.

**The owner's decisions (2026-12-03):**
1. The charts go to the **top of More**; tapping "Today 2/5" in the reader bar opens the Reading screen (option A).
2. Bookmarks keeps **Continue reading** and **Where Taraweeh ended** (saved places), the bookmarks and the notes; the **khatm moves into More's "Khatm planner" row** (its detail becomes today's progress · the time line).
3. **All three widget sizes at once**, with the **day's prayer times and the place** when a place is known.
4. Ship it in the Ramadan RC **behind a kill switch** if the A16 check passes (the recommendation).
5. **In Ramadan, Taraweeh progress** (juz reached) on the large widget.
6. Delivery in **3 days**. Commits as the owner (Bachar02) only, **no AI trace anywhere**.

### 45.1 Architecture

**One rule above the others: every decision is made in Dart; Android only draws.** The run with rest days, pending pages, khatm targets, Ramadan apart, prayer times (the adhan's own function) live in Dart and are tested there. The widget receives a snapshot and never computes a rule, so the app and the widget can never disagree.

```
ReadingStats / settings / khatm / resume place / prayer timetable / Taraweeh ledger / day context
        │  (pure)
        ▼
GlanceSnapshot.build(...)  ── JSON schema v1 ──►  GlanceBridge (MethodChannel app.rafiq.rafiq/glance)
        ▲                                                │
 GlanceSync (listens, debounces,                         ▼
 skips during Taraweeh mode,               RafiqGlance.kt (AppWidgetProvider): picks today's entry,
 only when a widget is placed,             GlanceRenderer.kt draws ring/bars/grid into a bitmap,
 writes only on change)                    RemoteViews for small/medium/large, one boundary alarm
```

**Dart (`mobile/lib/`):**
- `app/components/charts/`: the visual foundation, shared by the app and (as a spec) the widget:
  - `chart_tokens.dart`: the level thresholds (none, 1–4, 5–9, 10–19, 20+: moved from the grid, one source), the level colours light/dark, the ring stroke, radii, spacing.
  - `progress_ring.dart` (today against the target; animated fill, 300 ms; complete = closed ring + check, no confetti), `week_bars.dart` (extracted from the Reading screen's `_WeekBars`), `reading_grid.dart` (moved from `features/progress/`), `khatm_bar.dart`.
- `features/progress/today_card.dart`: the new card at the top of More: ring + run + week bars + khatm bar; tap → the Reading screen. It replaces `ReadingCard` (removed from Bookmarks). Same composition as the medium widget: one visual language.
- `features/glance/`:
  - `glance_snapshot.dart`: pure, versioned (`v: 1`): `made`, `locale`, `dir` (ltr/rtl), `place` (name or null), and `days`: today and the **next 7 days as if nothing more is read**, each with `date`, `ring {read, target}` (target 0 = no goal: pages only), `run` text, `bars` (7 levels + labels), `grid` (16 weeks of levels), `khatm {read, total}` or null, `taraweeh {juz, of: 30}` only on Ramadan days, `prayers` (5 × `{name, at}` epoch ms, from `prayerTimetable`) or null, every text already in the app's language, and the spoken description. Past the last day the widget shows a neutral "Open Rafiq · your place".
  - `glance_bridge.dart`: interface + MethodChannel implementation (`update(json)`, `placed() → bool`) + a fake for tests.
  - `glance_sync.dart`: a provider listening to the inputs; writes on app hide, after pages are counted, on goal/khatm/place/language change and after a restore; debounced; skipped while Taraweeh mode is open; skipped when no widget is placed; skipped when the JSON is unchanged.
- Taps: payloads `glance:read` (resume place, as the reading reminder), `glance:chart` (Reading screen), `glance:prayer` (Prayer times). Handled in `HomeShell._opened` **before** the notify log: a widget tap is never logged as a notification tap (the wording picker and the back-off stay true). With Taraweeh mode open, a tap only brings the app forward.

**Android (`mobile/android/app/src/main/`):**
- `kotlin/app/rafiq/rafiq/glance/`: `RafiqGlance.kt` (provider: onUpdate, onAppWidgetOptionsChanged, onDisabled cancels the alarm), `GlanceSnapshot.kt` (parse; pick the entry for today's local date; next prayer by the current time), `GlanceRenderer.kt` (Canvas: ring, bars, grid, khatm bar into one bitmap per size; numbers only, no rules), `GlanceClock.kt` (**one non-waking alarm** with a 10-minute window, at the next boundary = min(next prayer, next midnight); re-armed on each update; re-armed at boot by the existing boot path).
- `res/layout/glance_small.xml` (2×2: ring, "3 / 5", run), `glance_medium.xml` (4×2: ring, week bars, run, next prayer, "Continue · Al-Baqarah, p. 42"), `glance_large.xml` (4×3+: adds the grid, the khatm bar, the 5 prayer times with the next marked and the place, Taraweeh in Ramadan). Android 12+: responsive `RemoteViews(Map<SizeF, RemoteViews>)` and `previewLayout`; Android 7–11: size buckets from the options and `previewImage`.
- `res/xml/rafiq_glance_info.xml`; colours in `values/` and `values-night/` (the same tokens as `chart_tokens.dart`); the widget's **name and description in the picker in `values/`, `values-fr/`, `values-ar/`** (the picker uses Android resources, not the ARB files).
- **Kill switch:** `res/values/bools.xml` `glance_enabled`, used as the receiver's `android:enabled`: false removes the widget from the picker, nothing else changes.
- Manifest: the receiver (exported for `APPWIDGET_UPDATE` only), no new permission.

**Drift guards (tests):** a Dart test reads `values/colors.xml` and `values-night/colors.xml` and compares them with `chart_tokens.dart`; JSON fixtures written by the Dart builder (`test/golden/glance/*.json`) are read by a Kotlin JVM unit test (`src/test/`, `GlanceSnapshotTest`: parse, entry for a date, next prayer, past the last day), so schema changes break a test on both sides.

**Budget and rules:** `AlarmBudget.shares` gains `glance: 1` (277 of 400, 124 left); the adhan, its alarms and channels are untouched (the widget only shows times computed by the same function); no sound, no notification; nothing during Taraweeh; no ayah or dua text in the widget; the snapshot is derived (own native prefs file `rafiq_glance`, not in the user's backup, rebuilt after a restore); every string in en/fr/ar.

### 45.2 The look (the foundation the owner asked for)

- Calm, the app's Rubric palette; the accent's 5 levels for days; never red, never a cross for a missed day (an empty cell).
- **Today's ring** is the hero: thick rounded stroke, "3 / 5" large in the middle, "pages today" under it; with no goal: "3 pages today" and no ring track; at zero: an empty ring and "Today" (neutral).
- **The week:** 7 bars, today on the inline end, the goal as a faint line; the run under it ("7 days in a row · with 1 day of rest", the app's own words).
- **The weeks grid:** 16 weeks (large widget) / 53 (Reading screen), same cells, same levels.
- **Khatm bar:** "312 / 604", the time line under it.
- **Prayer row:** five names and times, the next one in the accent; the place in small text; without a place: "Set your place in Rafiq" (tap → Prayer times).
- **Ramadan:** "Taraweeh · juz 12 of 30" bar on the large widget.
- First, the look is fixed **in Flutter** (TodayCard and three widget mocks at the widget sizes, light/dark/Arabic, as goldens) for the owner's approval; the native renderer then reproduces the approved mocks.

### 45.3 Work split (3 days)

The lead (the main conversation) owns the contract, integration, every build and test run, PLAN.md and **all commits** (as Bachar02, no attribution). Sub-agents write code only; they do not commit, push, run `flutter build`, or start the emulator. One build/test at a time (a `flutter test` during a release build breaks the plugin registrant). C: has ~13 GB free: check before every build.

| Day | Lead | Sub-agent A (Dart UI) | Sub-agent B (Android) |
|---|---|---|---|
| 1 a.m. | Schema v1 + fixtures + `chart_tokens.dart`; `glance_snapshot.dart` with its tests | Chart primitives, TodayCard, the move (More top, khatm row, reader bar tap, Bookmarks trimmed), tests updated | Native skeleton against the fixtures: provider, parser, Kotlin unit test, layouts, kill switch |
| 1 p.m. | **Owner checkpoint:** golden PNGs of TodayCard + widget mocks (light/dark/ar). Commit the move and the foundation | Widget mocks as goldens | Renderer (ring, bars, grid, khatm) from tokens |
| 2 | Bridge + sync + taps (`glance:*`), alarm share, restore, Taraweeh guard; tests; integrate B | Accessibility (200% text, both themes), Arabic layout | Prayer row, Taraweeh bar, boundary alarm, responsive sizes, previews, picker strings fr/ar |
| 3 | Emulator (owner quits Docker): add each size, light/dark/Arabic, midnight and prayer turnover (`cmd alarm set-time`), reboot, taps cold/warm, Taraweeh open, kill switch; goldens in Docker; PLAN.md §45 results; arm64 APK for the A16 | Fixes from the emulator | Fixes from the emulator |

**Cut line if late (in this order):** the Taraweeh bar, the large widget's grid polish, Android 7–11 preview images. The kill switch lets the RC ship without the widget; the move to More ships regardless.

### 45.4 Checks before each commit

`dart format -l 120 --output=none --set-exit-if-changed lib test`, `flutter analyze`, all tests (1129 before this section), the Kotlin unit test (`gradlew testPlayDebugUnitTest`), goldens in Docker (`mobile/tool/goldens.sh check`, then `update` only for the screens this section changes: `bookmarks.png`, `more.png`, `reading_card.png`, the Reading screen if extracted bars change pixels, plus the new ones).

**Tests to add:** snapshot (rest day, no goal, khatm target, Ramadan with Taraweeh, no place, the days ahead, past the last day, Arabic/RTL, unchanged JSON not rewritten); sync (only with a widget placed, not during Taraweeh, after a restore, debounced); taps (not logged in the notify log; each opens its place; Taraweeh open); the move (card in More, khatm row detail, reader bar opens Reading, Bookmarks without the card and khatm, Continue reading and Where Taraweeh ended still there); tokens ↔ colors.xml; Kotlin parser; accessibility of TodayCard (both themes, 200%).

**Not regressed (each checked by an existing test or the emulator):** the adhan, the planner and the alarm budget, reading review and counting, runs and milestones, Welcome back, the learned time, backup/restore, Taraweeh mode and its khatm question, "Back to bookmarks/notes".

**Also noted for the release prep:** the manifest does not set `android:allowBackup`, so Android's automatic Google Drive backup is on by default and includes the app's data: decide it consciously for Data safety.

### 45.5 Results, day 1 (2026-12-03)

**Approved by the owner from the goldens** (`test/golden/screens/glance_*.png`, `more_today.png`, `ar_more_today.png`, `bookmarks.png`, `reader_goal_small_phone.png`): the look as rendered, the reader bar's "Today" as its own button at the end of the second line. Levels stay ink at rising strength (cinnabar is the imam's position only); the next prayer is ink and bold; the Arabic fraction is `6/5` without spaces (left to right like the reader bar, no direction marks).

**Committed:** 0cafc20 (the charts to More, the foundation: tokens, primitives, snapshot v1, inputs provider, mocks, fixtures, strings), c9b1736 (the Android widget: parser, renderer as alpha masks tinted by the layouts so dark mode follows the phone, three sizes, idle face, taps, one non-waking alarm, kill switch, picker strings fr/ar, Kotlin test, colours drift test), 5085a0e (bridge, sync, taps apart from the notify log, `glance: 1` in the alarm budget: 277 of 400 assigned).

**Checks:** `dart format` clean, `flutter analyze` clean; 1187 tests pass (+58), 69 goldens skipped on Windows, one timing test (`ondevice_engine_test`: a slow phone falls behind) failed under the full load and passes alone; Kotlin `GlanceSnapshotTest` 7/7; goldens 72/72 in Docker.

**Decisions taken while building:** the widget picks no rule; after the last prayer the medium widget says tomorrow's Fajr and the large row marks none; the meters fill from the inline start (right in Arabic); a provider nobody watches is paused in Riverpod 3, so the app's frame tells `GlanceSync` of changes; the snapshot is sent on show and hide too (not only on change), as of that moment.

**Not yet done:** the emulator pass of §45.3 day 3 (Docker must be quit), the arm64 APK for the A16, Android 7–11 preview image (on the cut line: the idle layout is the preview). The Android sub-agent's launch was refused by the session's permission check; the lead wrote the Android side.

### 45.6 Results, day 2: the emulator pass (2026-12-03)

**Where:** Android 16 (Pixel_XL_API_36, Pixel launcher, 12-hour clock, then the app in Arabic) for the full pass; Android 11 (Pixel_4_XL_API_30, 32-bit x86: an `android-arm` build through its ARM translation) for the size buckets. A sideload release build each time.

| Check | Result |
|---|---|
| Picker | "Your reading · 4 × 2 · Today's pages, your week and the prayer times", the idle face as preview (Android 16); "Your reading 2 × 2" (Android 11) |
| Small 2×2, medium 4×2, large 4×4 | As the mocks: the ring (or, with no goal, the count alone), the run, the week with today at the inline end, the next prayer, Continue; the large adds the title, the place, the 16 weeks, the khatm with its time line, the five prayers with the next one bold, "Set your place in Rafiq" without a place |
| Dark (phone in dark mode, app closed) | Follows at once (the tinted masks and the launcher-resolved colours) |
| Arabic | Right to left: title on the right and place on the left, the week from the right with today at the inline (left) end, the grid mirrored, the prayers from the right, "ص/م" times |
| Sync | The first snapshot when the app shows; after a page is read the widget says "1 page today", the run and the grid follow; a khatm started appears at once |
| Prayer turnover | Clock to 14:43:50: redrawn 4 min after Asr, Maghrib marked, the next alarm at Maghrib + 30 s |
| Midnight | Clock to 23:59:40: at 00:03 Friday's entry (an empty ring, "Today · 21 pages", the week moved by a day, "29 days left", Fajr 5:44 marked) |
| Past the last day | Clock to 11 Dec: the idle face "Open Rafiq · Continue · Al-Baqarah, p. 2", an alarm for the next midnight |
| Reboot | A cold boot (the emulator crashes on `adb reboot`, its own fault): the alarm back at Asr + 30 s, the widget drawn as before |
| Taps, warm | ring, bars, grid, title → Reading; Continue → the reader at the place; prayers → Prayer times |
| Taps, cold (`am kill`) | idle → reader; chart → Reading; prayers → Prayer times (after the fix below) |
| Taraweeh open | chart and prayer taps only bring the app forward; Taraweeh stays |
| Kill switch | `glance_enabled` false: the placed widget is removed, the picker finds nothing for "Rafiq"; true again: back in the picker |
| Android 11 | Small and large size buckets drawn correctly |

**Fixed (found on the emulator):**
1. **A cold tap was lost** (chart → the reader instead of Reading): when Android brings back a task whose process had ended, the widget's intent arrives through `onNewIntent` before Dart listens, and the tap went to no one. Until Dart has taken the launch tap, `MainActivity` now keeps a tap as the launch tap.
2. **The redraw could be an hour late:** `AlarmManager.set()` is inexact with a 1-hour window on Android 16 (shown by `dumpsys alarm`), so "Next: Asr" could stay an hour after Asr and yesterday's ring until 1 a.m. Now `setWindow(RTC, boundary + 30 s, 10 min)`: still one alarm, never waking the phone, no exact-alarm permission.
3. **12-hour times did not fit** the large widget's prayer columns ("5:43 AM12:09", Dhuhr's "PM" cut). The name and time cells now fill their column and shrink to fit (13 → 9 sp, 11 → 8 sp); the Flutter mock's time is in a `FittedBox` likewise (no pixel change at 24 hours).

**Looked at and left as is:** with a khatm on a short 4×4 (292 × 384 dp on this launcher) the weeks grid is drawn smaller and centred, as the approved khatm mock does; showing fewer weeks would not widen it (the height limits the cells). A `force-stop` cancels the widget's taps until its next redraw (Android's rule, not a user's path; `am kill` is the test for "app closed"). The review sheet labels pending pages dated in the future (only after the clock is moved back) "Today", one header each: outside §45, noted for later.

**Checks:** `dart format` clean, `flutter analyze` clean, 1188 tests pass, Kotlin `GlanceSnapshotTest` 7/7, goldens 72/72 in Docker.

**Not yet done:** the arm64 APK for the A16 (C: had under 1 GB free after the goldens); the cut line (the Taraweeh bar on a device, preview images for Android 7–11).

## 46. The heart: a gentle light for the day's worship (planned 2026-12-04)

**Goal:** a private, calm reflection of the day's worship. A heart that starts veiled and grows clearer and brighter as the user notes the five prayers, reads the Quran and says the adhkar, and dims softly on quieter days. No name, no score, no number, no loss: the light never goes out. Ships in the 15 December release, on by default.

**Sources:** the owner's design round (`mobile/docs/heart/heart-spec.md` and `heart-prototype.html`, 2026-12-04): geometry, layers and their formulas, the `nur` colour (option B), components, motion, copy. The owner's answers: no feature name (D1); prayer checks placed by the designer (D4: the heart's screen first, a leading check on Prayer times, nothing on the adhan notification); on by default (D8); release before 15 December (D10).

### 46.1 Product rules

1. **A reflection of what was noted, never a measure of the heart.** The screen says so; no number, percentage, badge or share.
2. **Weights:** salah 55%, Quran 30%, dhikr 15% of a day's score (0–1).
   - Salah: prayers noted of 5. Counted only from the first day the user notes a prayer: not noting is never read as not praying; until then the other two share the weight.
   - Quran: pages that day against the day's target (the khatm's, else the daily goal, else 2), capped at 1; a Taraweeh night counts as a full day.
   - Dhikr: morning 0.4 and evening 0.4 (each by the share of its collection said), any other dhikr 0.2.
3. **The light:** at the end of a day it moves toward that day's score, up by half the gap, down by a fifth; never below 0.15. *(From 1.0.1+12: up by a quarter, down by 15%, §52.2.)* **During the day every deed adds its share** of what a full day adds (`from + ½ × score × (1 − from)`), so the first prayer noted already shows and a full day ends where the day's step puts it; it only brightens (a quieter day shows the next morning). *Found while building:* moving toward the score during the day too left most single checks invisible (one prayer is 11% of a day, below the light). Excused days and the user's notification pauses hold it steady. Computed from the records over the last 90 days, never stored, so a restore is right at once and nothing drifts.
4. **The prayer day runs from Fajr to Fajr** (Isha after midnight is yesterday's). Only a prayer whose time has begun can be noted; without a place, all five. Yesterday can be corrected. A second tap undoes.
5. **Excused** (today, or until ended): no reason asked, only the dates stored; it holds the light. Sensitive data: on the phone and in the user's own backup only (Data safety).
6. **Silent:** no notification, nothing in Taraweeh mode, nothing in the widget (a later phase, owner's approval).

### 46.2 Architecture

```
SalahLog (reading store, salah_log.v1)  ─┐
AdhkarHistory (adhkar store, adhkar_days.v1) ─┤
ReadingLog + pending, khatm, goal        ─┤──► LightModel.compute(...)  (pure, lib/data/light.dart)
TaraweehLedger nights, notify pauses     ─┘          │ LightReading {level, from, state, days[30], firstDay, welcomeBack, radiantRun}
                                                      ▼
                                   heartProvider ──► HeartView (CustomPainter, spec §1) · HeartCard (More) · HeartScreen
                                   salahProvider (save before show) ◄── PrayerCheck (heart screen, Prayer times row)
```

- `lib/data/salah_log.dart`: days → prayers noted; excused spans; 400 days kept; unreadable record kept aside (store rule).
- `lib/data/adhkar.dart`: `AdhkarHistory`, a day's summary (`m`, `e` fractions, `o` other) written with each count; today's counts unchanged.
- `lib/data/light.dart`: the model above, with `HeartLayers.at(L)` (spec §1.3) so the painter has no rule of its own.
- `lib/features/heart/`: `heart_controller.dart` (providers, the prayer day, what may be noted), `heart_view.dart` (painter + brighten), `heart_card.dart`, `heart_screen.dart`, `prayer_check.dart`, `excused_sheet.dart`, `heart_intro.dart`.
- Theme: `RafiqColors.nur` (#E6C07B dark / #94621A light) and `onNur`; DESIGN.md §2.3 gains its one meaning: the heart's light only.
- Settings: `heart_shown` (default on; off hides the card and the Prayer times checks), `heart_intro_seen`. Kill switch: `--dart-define=HEART=false`.
- **Room for the next tier (owner's idea):** `LightReading.radiantRun` (days in a row ending radiant) is computed and tested, unused by the UI: a later "glow" of the interface would read it, behind its own decision (it would need an exception to Rubric's "nothing pulses or loops").

### 46.3 Order of work (lead: build, tests, commits as Bachar02, no AI trace)

1. Tokens, data (salah log, adhkar history), the model with its tests.
2. The heart painter and the card, screen, checks, excused sheet, intro; Prayer times row; Settings switch; strings en/fr/ar.
3. Tests: model (rise, decay, floor, held days, salah untracked, Fajr boundary, welcome back, first day), store round trip and unreadable record, widgets (note/undo, not yet, no place, before Fajr, yesterday, excused, intro once, hidden), accessibility (200%, both themes), goldens (card, screen light/dark/ar, Prayer times with checks, intro).
4. Emulator pass, PLAN §46 results, release build.

**Not regressed:** the adhan, the planner and alarm budget, the reading run and milestones, the TodayCard and the widget, backup/restore, Taraweeh mode.

### 46.4 Results, day 1 (2026-12-04)

**Built:** the records (`salah_log.v1`, `adhkar_days.v1`), the light model, the heart drawn to the spec's six layers, the card at the top of More, the heart's screen (prayers, yesterday, before Fajr, no place, excused, the strip), the leading check on Prayer times, the Settings switch, the one-time introduction, `nur`/`onNur`, 56 strings in en/fr/ar (fr/ar for native review), the kill switch `--dart-define=HEART=false`.

**Decisions taken while building:** during the day each deed adds its share (46.1, rule 3), else most single checks were invisible; the excused choice uses the app's own choice sheet (a tap chooses, as everywhere in Settings) rather than radios and Done; past a day's target the Quran row says "4 pages", not "4 of 2"; the design files moved to `mobile/docs/heart/`. Tests that open a lower row of More now scroll to it (`openMoreRow`): the list is lazy and the heart card pushed those rows past what is built.

**Checks:** `dart format` clean, `flutter analyze` clean, 1225 tests pass (+37), goldens 76/76 in Docker (5 new: `more_heart`, `heart`, `heart_dark`, `ar_heart`, `heart_intro`; re-rendered: `more`, `more_today`, `ar_more_today`, `prayer_times`, `ar_prayer_times`, `prayer_alert`, `settings`, `fr_settings`).

**Not yet:** the owner's approval of the goldens; the emulator pass (the brighten on a device, Arabic, the intro once, a restore); native fr/ar review of the 56 strings; the closing caption's second sentence to be confirmed by the owner.

## 47. The heart's first round of owner feedback, the widget's prayers, the duas (planned 2026-12-04)

**Goal:** fix what the owner found on the phone (APK 0.9.0-heart) and add two asks, inside the 15 December release. Six items, in the order of work below. P0 = must ship; P1 = ships if ready by 11 Dec; P2 = behind its own switch, cut first.

### 47.1 The light must be consistent (P0, bug)

**Found:** checking all five prayers brightened the heart; unchecking them all left it bright.

**Cause:** `SalahLog.firstNoted` comes from the days that have notes (`lib/data/salah_log.dart`). Uncheck every prayer of the first day and it goes back to null. Salah then leaves the score (rule 2: "until the first note, the other two share the weight"), and the score is worked out again from Quran and dhikr alone. With today's pages read, `0.30 / 0.45 = 0.67`, nearly as bright as with the prayers. The model rule was right; deriving it from the records was the mistake.

**Second inconsistency:** the light's "today" is the calendar day (`dateOnly(now)`), but prayers live on the prayer day (Fajr to Fajr). After midnight and before Fajr, Isha is noted on a day the light has already closed (`step`, not `today`). The same tap then moves the heart differently depending on the hour.

**Fix:**
1. Salah counts from a **stored** day, `SalahLog.since`. It is set by the first prayer ever noted and is never cleared by unchecking. It is saved in `salah_log.v1` as an optional field; older records take `firstNoted` when loaded. A backup and restore carry it.
2. The light's "today" is **the prayer day** (`prayerDayOf`) whenever prayer times are known. Quran pages and adhkar stay on their calendar day; only the light's day boundary moves to Fajr. The owner confirms this (decision 2).
3. **Invariants, as property tests over random records** (`test/data/light_test.dart`):
   - noting any deed never lowers the level, and removing it never raises it;
   - note followed by un-note gives exactly the level before;
   - the order of notes doesn't matter;
   - the level stays within [floor, 1];
   - a held day changes nothing.
4. The screen shows why: each row (prayers, Quran, adhkar) already says what it holds. The heart's change follows a tap within the same frame, in both directions (the 320 ms settle on a fall is kept).

### 47.2 The last 30 days, readable (P0)

**Today:** 30 grey bars, unlabeled, where empty days are invisible. The owner could not read it.

**New:** a small calendar, built from the same week logic as `ReadingGrid` (`weekStart`, `gridStart`).
- Five rows of seven days, with weekday initials, the first day of the week by locale, and right-to-left in Arabic.
- Each day is a small dot filled in `nur` by that day's light at its end. Today has a ring. Days before the heart began are faint outlines.
- Tapping a day shows one line under the calendar, for example "Thursday 3 December · 4 prayers · 2 pages · morning adhkar". No score, no red, no cross.
- A one-line caption above it: "Each day's light at its end".
- A screen reader reads one label for the whole calendar; each tapped line is announced.

### 47.3 The state words (P1, owner picks)

The current words are Resting, Gentle, Growing, Bright and Radiant. The owner picks a set (decision 1); en/fr/ar are then written for native review.
- **A, light:** Ember · Kindled · Glowing · Shining · Radiant
- **B, dawn:** Before dawn · First light · Morning light · Daylight · Radiant
- **C, polish (the owner's first words, gentle):** Veiled · Clearing · Clear · Shining · Luminous
- **D:** the owner's own five words.

Rule 1 still holds: the words describe the light, never the person.

### 47.4 The widget's prayer times (P1)

**Today:** only the large widget shows the five prayers. Small and medium show a single "next prayer" text line.

**New:**
- **Medium:** a quiet row under the week bars with the next prayer in weight and accent and its time ("Asr 15:12"), the one after it in secondary ink, and a native countdown ("in 1 h 20") that ticks with no app wake-ups (`Chronometer` countdown, API 24+).
- **Small:** the next prayer's name and time under the ring, in place of the caption.
- **Large:** unchanged.

The look is fixed first in Flutter (`glance_preview`, goldens in light, dark and Arabic) and approved by the owner. Then `GlanceRenderer.kt` / `RafiqGlance.kt` reproduce it. No prayer check on the widget (§46.1 rule 6 stands). Decision 3: which sizes.

### 47.5 The heart moves when it shines (P2, owner's ask, Rubric exception)

- **When:** level ≥ 0.7 (Shining) begins softly; full at ≥ 0.9.
- **The beat:** a slow double beat, scale 1.00 → 1.025 → 1.00 → 1.015 → 1.00 over 1.2 s, about every 4 s. Never at heart rate; it is calm.
- **The light:** two or three soft `nur` motes drift around the halo on a slow sweep (period of about 9 s), and their brightness follows the level.
- **Where:** the heart's screen. The card on More gets only a faint breath of the halo (decision 4). Nothing else in the UI moves; the "UI glows" tier stays the later idea that reads `radiantRun`.
- **Rules:**
  - The motion stops when the route is off screen (TickerMode), when the app is in the background, and when the system asks for reduced motion (then a still, fuller halo).
  - Its own switch, `--dart-define=HEART_MOTION=false`.
  - Goldens freeze it at a fixed phase.
  - DESIGN.md records the one exception to "nothing pulses or loops".
  - Battery and frame cost are measured on the emulator (no jank, under 2 ms a frame).

### 47.6 The duas from the owner's document (P1, blocked on the document)

The owner's document replaces or extends `assets/duas/duas.json` (schema v1: categories, `source` keys, Quran duas as references). The rules:
- the text is copied exactly from the document; nothing is written or completed from memory;
- every hadith dua keeps its source;
- Quran duas stay references to the app's own Quran text;
- meanings and transliterations not in the document are marked as drafts for review;
- `NOTICE.txt` is updated;
- a test checks the asset (ids unique, every source known, every Quran reference valid).

If the document lacks a source or a translation, ask the owner; never fill it in.

### 47.7 Order of work and dates (today is 4 Dec; release before 15 Dec)

| Day | Work |
|---|---|
| 5 Dec | 47.1 the fix, with invariant tests; 47.2 the calendar; goldens |
| 6 Dec | 47.3 words (once picked); 47.6 duas (once the document is in); 47.4 the widget mocks for approval |
| 7 Dec | 47.4 native; 47.5 motion behind its switch; APK for the phone |
| 8–9 Dec | phone and emulator pass, fixes; fr/ar native review of all heart strings |
| 10–14 Dec | release: version 1.0.0, signing, Play listing, privacy policy, Data safety (excused days) |

**Release risk to settle now:** a *new personal* Play developer account must run a closed test with at least 12 testers for 14 days in a row before production. Started on 5 December, that ends around 19 December: after the deadline. Options:
- an organisation account;
- an older account;
- shipping 15 December as a closed test with the signed APK sideloaded for the launch audience, with production following.

Owner decision 5.

### 47.8 Owner decisions needed

1. The state words (47.3: A, B, C or the owner's own).
2. The heart's day runs Fajr to Fajr for the light too (recommended: yes).
3. The widget: medium and small, as in 47.4 (recommended), or only one of them.
4. The heart's motion: the screen only (recommended), or a faint breath on the More card too.
5. The Play account type and how the release happens (47.7).
6. The duas document: replace the current set, or add to it.

**The owner's answers (2026-12-04):**
1. **C:** Veiled · Clearing · Clear · Shining · Luminous.
2. **Yes:** the light's day runs Fajr to Fajr.
3. **Medium and small**, as in 47.4.
4. **The screen only**; the More card stays still.
5. **A personal account, created today.** The 14-day closed test with 12 testers cannot end before 15 December: the release on 15 December is the signed APK sideloaded for the launch audience while the closed test runs; production follows it.
6. **The duas stay as they are for now:** 47.6 is not done in this round.

Order: 47.1 (P0), 47.2 (P0), then 47.3, 47.4 (P1), then 47.5 (P2). The widget mocks and the new screens are shown as goldens for approval before the native widget work.

**Not regressed:** everything listed in §46.3, plus the widget's existing sizes and its refresh budget.

### 47.9 Runs are days in a row, nothing else (the owner, 2026-12-04, during the round)

**The owner's rule:** a day without reading ends a run. No rest days ("8 days in a row", never "· with 1 day of rest"), and, asked, **no pause exception either**: a reminder pause no longer keeps a run. This withdraws §44 D4 and the run part of D5. Today not read yet still does not end the run (the day is not over). The longest run is said plainly on the Reading screen: "Longest: 12 days in a row".

Built: `ReadingStats` (no `currentRest`, no `paused`), `runLabel`, the glance snapshot and its fixtures (Android reads the same JSON), milestones. Celebrations: the runs reached under the new rule are marked once, silently (`celebrated.runs_in_a_row`), so a run that now starts on another day is history, not news.

### 47.10 Results (2026-12-04)

| Item | Commit | What |
|---|---|---|
| plan | `309e36c` | §47 and the owner's answers |
| 47.1 (P0) | `23a87f8` | `SalahLog.since` stored, set by the first note, never cleared; the light's day is the prayer day; night reading shows in that night's light |
| 47.2 (P0) | `d6aae73` | the calendar: five weeks, weekday initials by locale, RTL, a `nur` dot per day by its end light, today ringed, outlines before the heart began, a tapped day in one line |
| 47.3 (P1) | `2aaff51` | set C: Veiled · Clearing · Clear · Shining · Luminous; the sentences follow; states renamed in code (`luminousRun`) |
| 47.4 (P1) | `e75d50d` mocks, `ef8d563` Android | small: the next prayer under the ring; medium: the next (ink, bold) and the one after (ink-secondary); **no countdown** (owner's choice) |
| 47.9 | `66dd191` | runs in a row only, the longest said |
| 47.5 (P2) | `dcdafb9` | the beat and the motes, screen only, `HEART_MOTION` |
| 47.6 | — | not done: the owner keeps the duas as they are for now |

**Decisions taken while building:**
- **47.1, the first day of salah.** The invariants could not hold with "salah counts from its first day": the first prayer noted on a day with Quran read *lowered* the light (0.67 Quran-only became 0.41 with one prayer of five). So on and before `since` a day counts **the better** of with and without the salah; after it, the salah always counts. Every invariant then holds exactly, the first note included. A mutation check (the old rule put back) fails three tests.
- **47.1, night reading.** The light's day ends at Fajr, but pages and adhkar keep their date. Between midnight and Fajr, what was read or said since midnight already shows in that night's light; at Fajr it belongs to the new day (counted there), and the night's day closes without it.
- **47.2.** The day of the month under each dot (dots alone did not say which date was which; the owner approved). The heading stays "Last 30 days" over five weeks (29 to 35 days).
- **47.4.** A `Chronometer` countdown could only tick H:MM:SS each second and runs below zero until the widget is redrawn (up to 10 minutes after the prayer); the owner chose none. One rule on both sides, `upcomingPrayers` (the day's, then the next entry's): after Isha the pair is tomorrow's Fajr then Dhuhr (the first mock repeated Fajr). No new alarm.
- **47.5.** Tests and goldens draw the motion still at 270 ms into a beat (`test/flutter_test_config.dart`, the golden config), so frames settle; `heart_motion_test` lets it run and checks where it stops (below 0.7, the card, a covered route, reduced motion).

**Checks (each commit):** `dart format` clean, `flutter analyze` clean, all tests pass (1237, +12 over §46), Kotlin unit tests pass, goldens 79/79 in Docker (new: `heart_calendar`, `ar_heart_calendar`, `glance_after_isha_dark`; re-rendered: the heart screens, More, the reading chart, the widget boards).

**APK for the phone:** `mobile/build/app/outputs/flutter-apk/app-arm64-v8a-sideload-release.apk` (89.3 MB, version 0.9.0+9 unchanged, sha256 `75fc3e01eaf29e60…`), symbols in `mobile/build/symbols`. Installs over 0.9.0-heart.

**Not yet:**
- The emulator pass: no emulator on this machine today, and C: has under 3 GB free. That leaves the motion's frame cost (< 2 ms a frame), the widget's two new rows on a launcher (light, dark, Arabic, the turn at a prayer and at midnight), the calendar's taps, and the Fajr boundary on a real clock. All are for the phone pass on 8–9 Dec.
- Native fr/ar review: the new words and sentences, the calendar line, "Longest: … in a row".
- `data/adhan/adhan.mp3`: the owner's new recording (3.6 MB, 44.1 kHz stereo, 3 min 33 s) is the app's adhan from 4 December. `data/build_adhan.py` pins it and now leaves out its 8.7 s of leading silence, makes mono 22.05 kHz at 48 kbps, and cuts the takbir in the silence after the second voiced phrase (46.3 s in the source; 37.9 s long). `adhan_full.mp3` 1.23 MB, `adhan_takbir.mp3` 228 KB. **The owner confirms by ear** that the takbir file holds exactly the four takbirs; the recording is the owner's own supply: no reciter credit is needed (owner, 4 December).

## 48. Release prep: the privacy policy (7 December 2026)

- Public page: `docs/privacy/index.html`, published from the repo `Bachar02/rafiq-privacy` (GitHub Pages). The same words are in the app (Settings → About → Privacy policy, `privacy_screen.dart`): change both together.
- The `play` build hides Settings → Developer (and with it the word highlight experiment), always recognises on the phone, and forbids unencrypted traffic. The `sideload` build keeps all of it.
- Console answers: no sign-in, no ads, 13 and over, no data collected or shared, not a government, financial or health app.

## 49. Release prep: the signing key, version 1.0.0 (7 December 2026)

- One release key for every build: `C:\Users\bacha\rafiq-signing\rafiq-release.jks` (alias `rafiq`, RSA 4096, valid to 2056, certificate SHA-256 `1A:C4:97:F1:83:22:73:C7:D0:ED:EC:A5:17:7F:59:3D:69:F7:C2:2B:63:E1:CF:B8:A7:C7:4E:EE:D4:84:C1:14`). The build reads it through `mobile/android/key.properties` (git-ignored; it holds the password). Without that file a release build falls back to the debug key and warns. Backed up outside this PC by the owner: losing the key or its password means no more updates to the sideload APK.
- Google Play: **Play App Signing is Google-managed.** Google holds the app signing key and signs what Play installs; our key is the **upload key**, which Play checks on every bundle we upload. *(Corrected 7 December 2026: the plan here was to give Play our own key as the app signing key; that is not how it was set up.)*
  - A Play install and the sideload APK are signed by different keys, so neither installs over the other. Moving between them takes a backup in the app, an uninstall, the install and a restore.
  - A lost upload key can be replaced through Play's support, so Play updates do not depend on our key's backup. The sideload APK still does: losing our key or its password means no more updates to it.
- Version 1.0.0+10. The arm64 APK from `--split-per-abi` gets versionCode 2010; a phone with it must uninstall it before installing from Play (Play's 10 is lower).
- Builds go in `C:\Users\bacha\rafiq-releases\<version>\`, with their debug symbols, which are needed to read crash stacks from Play:
  - `flutter build appbundle --release --flavor play --split-debug-info=<release folder>\symbols-play`
  - `flutter build apk --release --flavor sideload --split-per-abi --target-platform android-arm64 --split-debug-info=<release folder>\symbols-sideload` (give a Windows path: Git Bash's `/c/...` after `=` loses the symbols)
- The first properly signed build can't install over a debug-signed one: export a backup in the app, uninstall, install, restore.

## 50. Release prep: About, and the developer settings out of sight (7 December 2026)

- Settings → Developer is never in the Play build (`developerBuildProvider`), and in the sideload build only after seven taps on the version under About (`developer_shown`; a "Hide developer settings" row puts it away). While hidden, the stored developer settings are off (`developerToolsProvider`, `diagnosticsShownProvider`, `wordHighlightProvider`): a backup made with them on cannot turn them on in the Play build.
- About: a lead for the whole app; the version (from Android, `app.rafiq.rafiq/about`); Send feedback (the email app, to the address of the privacy policy, subject "Rafiq <version> (Android <n>)"; no email app: the address copied); Privacy policy; Sources and credits (`credits_screen.dart`, the old paragraph, one heading per source); Licences (Flutter's page, plus the OFL texts of the fonts, Tanzil's and GeoNames' notices and Apache 2.0 for the speech model, `lib/app/licences.dart`). *Removed in §52.5.*
- The privacy policy says what an email to the developer is used for (the app, docs/privacy and the rafiq-privacy repo).

## 51. Release prep: the review of the branch, the testers' build (7 December 2026)

- A review of everything since master found, and this round fixed:
  - Excused again inside an open span ("until I end it", then "Today") deleted the earlier excused days; the span now ends the day before (`SalahLog.excusing`).
  - The light's 30-day strip, its window and "Welcome back" counted days in 24-hour blocks: wrong dates after the clocks go forward. Calendar days now.
  - The widget's update on Android: an exception on its thread could crash the app and leave Dart's queue waiting; it is caught and answered.
  - A widget or notification tap could open its screen again when Android brought the app back (configuration change, process ended); a restored activity no longer takes the launch tap.
- Left as they are: a tap from the widget or a notification keeps an open sheet (as the reading reminder always did).
- Open, the owner to decide: the light scores every past day's Quran against today's target (the khatm's or the daily goal), so raising the goal dims past days. A fix keeps each day's target. *Fixed in 1.0.1+12, §52.1.*
- `docs/release/checklist.md`: the phone check before Closed testing.
- Version 1.0.0+11. The testers' builds: the Play bundle (Internal testing first, then Closed testing) and, for people given the app by hand, the sideload APKs for arm64 and 32-bit arm phones.

## 52. The heart in update 1.0.1+12: each day's own target, harder to rise, luminous the most (7 December 2026)

Version 1.0.0+11 is in Google Play Closed testing (12 testers, 14 days). These changes ship to the testers as update 1.0.1+12.

### 52.1 Each day keeps the Quran target it had (the bug left open in §51)

- **Was:** every past day's Quran was scored against today's target (`lightInputsProvider` → `quranTarget`), so raising the goal or starting a khatm dimmed the days before.
- **Now:** a new record, `quran_targets.v1` in the reading store (`lib/data/quran_targets.dart`): each date's target, kept 400 days like the reading log, and `before`. A backup carries it like every stored value.
  - Today's target stays live: the khatm's for today, else the daily goal, else 2. Once today has pages, it is written, and written again whenever it changes, so a day ends with the target it had at its end; once past, it never moves. `quranTargetsProvider` does this, kept alive by the home shell, so it runs whether the heart is shown or not.
  - The first start of 1.0.1 (or a restored backup made before it) fills in past days with pages from the best the app knows. Within the active khatm, the khatm's target that morning (`KhatmPlan.targetOn`, rebuilt from the dates its pages were read). Before it, or without one, the daily goal at that moment. `before` is that goal, for any day still without a target. A past day never falls back to today's target.
  - Limits: a khatm already finished before 1.0.1 left no plan to rebuild from, so its days take the goal. A khatm whose end date was changed rebuilds with the new end.
- Tests: `test/features/heart_targets_test.dart` (goal raised, khatm started, the first start, a backup with and without the record, the record's JSON and set-aside), `light_test` (the day's own target, today's live target, the invariants now with random per-day targets). With the old rule put back, three tests fail.
- Golden `ar_more_today` re-rendered: its fixture reads before a khatm begun on 1 November, and those days now count against the goal, not the khatm's 21 pages a day, so the heart on More is clearer.

### 52.2 Harder to rise, gentler to fall (the owner's decision; nothing says it to the user)

- `LightModel.up` 0.5 → **0.25**, `LightModel.down` 0.2 → **0.15**. The thresholds, the floor (0.15) and the score's weights are unchanged. `LightModel.today` still uses `up`, so a full day during the day ends where the night's step puts it.
- What it gives, from the floor, with full days (five prayers, the day's pages, morning, evening and other dhikr):

  | Day | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
  |---|---|---|---|---|---|---|---|---|
  | Level | 0.363 | 0.522 | 0.641 | 0.731 | 0.798 | 0.849 | 0.887 | 0.915 |
  | State | clearing | **clear** | clear | **shining** | shining | shining | shining | **luminous** |

  Prayers and Quran alone score 0.85, so they never reach luminous. From luminous, one empty day falls to shining (×0.85: 0.765 at least). Three full days at most bring it back: exactly three from day 8's level, two from a level held long near 1.
- Other dhikr still counts as it did: 20% of the dhikr share, part of a full day (the owner, item 4).
- Tests (`light_test`, "the pace"): the eight days' states, prayers and Quran over 89 days, the empty day and the way back (from every luminous level in steps of 0.005), the in-day glow against the step. The old pace's numbers in the earlier tests are rewritten for the new one; the invariants are unchanged and pass.

### 52.3 Luminous is the heart's fullest look

- `HeartLayers.at` maps the floor to 0.9 (was the floor to 1.0) onto the spec's layers. So the spec's fullest values (the L = 1.00 row of heart-spec.md §1.3) are reached at 0.9 and held above it. Below 0.9 the heart is a little clearer than before at the same level: the same ramp, over a shorter span.
- The motion already reached full strength at 0.9 (`HeartMotion.strengthAt`), and the calendar's dot is at full strength for any luminous day (`LightCalendar.alphaOf`). The home-screen widget does not show the light (§46.1, rule 6), so it has nothing to match.
- A note taken while luminous still swells the halo once (the 600 ms brighten), as an acknowledgement; the look it settles to is the same.
- No new words: nothing explains the rules or "a full day".
- `test/features/heart_look_test.dart`: the layers, the motion and the dot are the same at 0.9, 0.93, 0.97, 0.999 and 1; the layers at 0.9 are the spec's fullest; below it the heart still grows.
- Goldens re-rendered: `heart`, `heart_dark`, `ar_heart`, `heart_calendar`, `ar_heart_calendar`, `heart_intro` (its sample heart at a fixed 0.62 is a little clearer), `more_heart`, `more_today`, `ar_more_today`. Before and after, side by side: `C:\Users\bacha\rafiq-releases\1.0.1+12\goldens-before-after\`.

### 52.4 Play App Signing, version 1.0.1+12, the builds

- §49 corrected: Play App Signing is Google-managed; our key is the upload key.
- Version **1.0.1+12**. In `C:\Users\bacha\rafiq-releases\1.0.1+12\`, built with the commands of §49 (Windows paths for `--split-debug-info`), the speech model current (`install_model.py --check`):

  | File | Bytes | SHA-256 (start) | Version code |
  |---|---|---|---|
  | `rafiq-1.0.1-play.aab` | 159,624,965 | `99781203d1371ac8` | 12 |
  | `rafiq-1.0.1-arm64.apk` | 94,437,211 | `5014024c610a54e5` | 2012 |
  | `rafiq-1.0.1-arm32.apk` | 83,725,129 | `d96102556e611441` | 1012 |

  Debug symbols are in `symbols-play` and `symbols-sideload`. The before/after goldens are in `goldens-before-after`.
- Signatures:
  - `apksigner verify --print-certs`: both APKs verify (v2), one signer, certificate SHA-256 `1ac497f1…d484c114`, our key.
  - The bundle: `jarsigner -verify` passes, signed with the same certificate, our upload key.
- **Checks:** `dart format` clean, `flutter analyze` clean, all tests pass (1261, +11), goldens 79/79 in Docker.
- **For the testers:** the bundle goes to the Closed testing track as an update. Testers who installed the sideload APK update it with the new APK (signed with the same key). They cannot move to Play without a backup, an uninstall and a restore (§49).
- **Not yet:** the phone pass of the new pace over several days (it is slow by design: a tester sees clear on the 2nd full day at the earliest). The first start on a phone that has a khatm and older reading: check that the earlier days in the calendar do not change at the update.

### 52.5 No licence page

- The owner's decision: Settings → About no longer has "Licences" (Flutter's licence page); Sources and credits is enough for the user. The row, its two strings (en/fr/ar) and `lib/app/licences.dart` are gone.
- The licence texts still travel inside the app (the OFL texts of the fonts, Tanzil's and GeoNames' notices, Apache 2.0 for the speech model), as those licences ask; `about_test` checks they stay bundled. They are simply not shown.
- The three builds of §52.4 were made again from 61b403b (same version, 1.0.1+12; the table there is the new one), signatures verified again (same certificate). Checks: format and analyze clean, 1261 tests, goldens 79/79 (no golden shows the About group).

## 53. Update 1.0.2 (after the first production release)

1.0.1+12 was sent to production review on 2026-12-28. Everything below goes into the next update.

### 53.1 Sheets clear the navigation bar

- **Found by** a tester (Galaxy S25 FE, three-button navigation; Play Console's "Edge-to-edge may not display for all users" warning says the same): the last row of every bottom sheet sat half under the navigation buttons. From Android 15 an app targeting SDK 35 draws under the bar; `showModalBottomSheet(useSafeArea: true)` keeps only the top, left and right clear.
- **Fix** in one place, `showRubricSheet` (every sheet of the app): the content sits in a `SafeArea` for the bottom only; the sheet's surface still reaches the edge. Where the phone reports no bar (Android 14 and older), nothing moves; with gestures, a thin strip.
- `test/components/sheet_insets_test.dart`: the app's choice sheet with a 48 px bar, its last option above it (fails on the old code); with no bar, as before.

### 53.2 Adhkar: a count complete is felt; a new day shows from zero

- **The owner's idea:** when a dhikr's count is complete (the 33rd, the 100th), the phone vibrates so the user knows without looking. There was already a firmer `HapticFeedback` on the last tap, but Android plays touch feedback through the phone's "touch vibration" setting, very soft or off on many Samsung phones. Now two short pulses of its own (50 ms, 70 ms apart; `Haptics.kt` through `app.rafiq.rafiq/haptics`, the `VIBRATE` permission declared), not muted by that setting; the phone's silent and vibration modes still apply. Each count keeps its light tick. `Haptics` in Dart (`hapticsProvider`), a fake in the tests.
- **A tester's "reset the counters each day":** they were already kept per day, but a screen left open overnight drew yesterday's counts again until the next tap. `AdhkarDayController.rollOver()` when the app is shown again: past midnight, the counts show from zero.
- Tests (`adhkar_test`): 32 ticks and one "done" for a dhikr of 33; left open overnight, back the next day, yesterday's counts gone (fails without the roll-over).

### 53.3 Prayer times in the notification bar (a tester's request)

- **Asked by** a tester: each prayer's time in the notification bar, with a countdown, so as not to search for the times. Off by default: Prayer times → **Notification bar** → "Prayer times in the notification bar" (`PrayerSettings.barOn`, `'bar'` in the record; a record from before reads off). Turning it on asks for permission to notify, as the adhan does.
- **What it shows:** one quiet notification (channel `prayer_bar`, low importance: shade and status bar, never a sound, a pop-up or a badge; `CATEGORY_STATUS`, ongoing). Collapsed: the next prayer, its time, and the time left counting down. Expanded: the same line, then the day's five prayers, the next in bold, those passed in the quieter colour. The place's name beside the app's. Android's own notification text styles, so it follows the light or dark shade; right to left in Arabic (`setLayoutDirection`, as the widget). A tap opens Prayer times (the adhan's route, never logged as a reminder).
- **How it keeps going** (`android/.../PrayerBar.kt`): Dart hands a month of days (`PrayerBarPlan`: each day's five prayers, names and times as the app writes them); Android follows it alone. The countdown is a system `Chronometer`: nothing of ours runs between two prayers. One alarm at a time moves it on at each prayer: on the minute where exact alarms are allowed, else within Android's 10-minute window, and then the notification times out at the prayer rather than count past it. Non-waking alarms: asleep, nobody looks, and the alarm comes as the screen turns on. `PrayerBarReceiver` draws it again after a restart, an app update, the clock set by hand or a new time zone. Past the month it goes away until the app is opened.
- **When Dart sends** (`PrayerBarSync`): when the app is shown or hidden (the month moves on), when the prayer settings or the language change; never the same plan twice in a run; nothing while it has been off since the app started; after a restore, at once. Not touched by a pause of the reminders or Taraweeh mode: it informs, it never calls.
- **Not done here:** the widget keeps no countdown (the owner's choice in §47.4); the notification's countdown is the tester's request.
- Tests: `test/features/prayer_bar_test.dart` (the plan, the setting, the switch, permission refused, when it is sent), `PrayerBarPlanTest.kt` (the plan as Android reads it, the next prayer and its day). The Prayer times screen's scrolled golden shows the new group.

### 53.4 My duas (the owner's idea)

- **Duas → My duas**, above the duas by purpose (now labelled "By purpose"): the user's own duas, written in their own words, in any language, read whenever they want. Nothing of the app's religious text is added: only what the user typed.
- **Write a dua** (the row with +, "In your own words, kept on this phone" while there are none): an optional title (80 characters) and the text (4,000), Save in the bar, disabled while the text is empty. Leaving with changes asks "Discard your changes?" (Keep editing / Discard). The newest first; a dua without a title is listed by its first line.
- **Reading one:** the text large and selectable; in Arabic script, right to left in the adhkar's Arabic type (`hasArabic`). Edit and Delete in the bar; Delete has Undo.
- **Kept** in `my_duas.v1` (`MyDuasStore`, versioned JSON; a record or an entry that cannot be read is copied aside before the next write, the rule of `reading_store.dart`). A backup carries it with every other preference.
- 16 strings (en, fr, ar). Tests: `test/features/my_duas_test.dart` (writing, the list, reading, editing, delete and undo, the discard question, Arabic, the backup, an unreadable record); golden `duas_mine`.

### 53.5 Version 1.0.2+13 (test build)

- Version **1.0.2+13**. A test APK for the owner's phone (arm64, sideload, signed with our key, versionCode 2013): `C:\Users\bacha\rafiq-releases\1.0.2+13-test\`. Not the release: the Play bundle and both APKs are built when the update is ready, after the phone pass.
- **The release (2 January 2027):** built from master at the merge of everything through §53.9, in `C:\Users\bacha\rafiq-releases\1.0.2+13\`: `rafiq-1.0.2-play.aab` (versionCode 13, for the production update on Play), `rafiq-1.0.2-arm64.apk` (2013) and `rafiq-1.0.2-arm32.apk` (1013) for sideloading, each with its symbols folder; all signed with the upload key (SHA-256 `1A:C4:97:…:C1:14`). The store's "What's new" in English, French and Arabic, each under 500 characters, in `whats-new.txt` beside them.
- **Phone pass, still to do:** the prayer times in the notification bar (collapsed and expanded, light and dark, Arabic; the countdown; moving on at a prayer with and without "Alarms & reminders"; after a restart); the vibration when a dhikr is complete, with the phone's touch vibration off; My duas; the sheets with the three-button bar.

### 53.6 Translation and tafsir together (a tester's request)

- **Asked by** a tester: the translation and the tafsir on one page, without switching. The study view had a Translation | Tafsir switch; now one column per ayah: the ayah, **Translation** (the text, its footnotes, its credit and the note that it is not the Quran itself), then **Tafsir** (the text and its credit). Opened from Tafsir, the first page scrolls to the tafsir once both texts are in; from the translation, it starts at the top. Swiping to another ayah starts at its top. The page is a column rather than a lazy list, so the tafsir is laid out to be scrolled to (one ayah's texts are short).
- **Choose the text** (the button in the bar) asks which, the translation or the tafsir (nothing ticked: both are shown), then the list as before; with only one bundled, straight to its list.
- **The ayah sheet** shows the start of the translation under the ayah (two lines on a short phone, three from 800 dp), with its name and a **Tafsir** button: a tap on it opens the study view, Tafsir opens it at the tafsir. It takes the place of the two buttons, so Bookmark, Note and Share stay in view on a 360 × 780 phone (checked on the golden; Copy, last, scrolls). Before the text is in, if it cannot be read, or with no translation, the two buttons as before. Texts shown exactly as published, the preview cut only by the ellipsis.
- No new strings. Tests: `study_test` (the preview, one page with both credits and the order, the scroll to the tafsir on 2:255 and none for the translation, the choice of text, French and Arabic, a slow and a failed text), `accessibility_test` (guidelines, 200% text), `reader_screen_test` (Copy reached by scrolling). Goldens `ayah_sheet`, `study_translation` and `ar_study_tafsir` re-rendered.

### 53.7 Adhkar in the bottom bar (a tester's request, the owner's choice)

- **Asked by** a tester: the adhkar in the bar instead of Surahs, which the reader already opens. The owner chose the smallest change: **Read · Adhkar · Bookmarks · Taraweeh · More** (Taraweeh stays all year).
- **Adhkar** is a tab (`HomeTab.adhkar`): the same screen as before, without a back arrow; a collection opens over it and Back returns to it. More keeps its Adhkar row (with what this time of day calls for); a dhikr reminder still opens the screen as before.
- **Surahs** keeps its tab state but has no place in the bar: the reader's surah title opens it (as before, "Open the index" to a screen reader), the TodayCard and "Back to surahs" still lead to it, and the bar shows Read lit meanwhile (the index is part of reading). Back from it returns to the reader.
- Tests: the bar's labels and order, the tab in one tap and back to it from a collection, Read lit on the index (`adhkar_test`); tests that went through the Surahs button now open the index from the reader's title (`openSurahs`), and More's rows are found in More's list (Adhkar is in both). 17 goldens re-rendered for the bar. Already so before: on a 320 dp phone "Bookmarks" wraps onto two lines under its icon.

### 53.8 Your progress: Consistency, Reading, Prayers (the owner's idea)

- **The owner's request:** charts beyond reading, "reading | salat | consistency", Consistency first, swiped between. The owner chose: the Reading screen, renamed **Your progress**, one year grid with three tabs; with the heart hidden, no Consistency and Reading first.
- **Consistency:** each day shaded by what it held, weighted as the heart weighs it (`DayDeeds.score`: prayers 55%, Quran 30%, adhkar 15%; before the first prayer noted, the better of with and without prayers, as the light counts it). The day's own share, not the light itself, which carries the days before. Nothing noted is an empty square; any deed shows; an excused or paused day is drawn hollow. The line under it is the heart calendar's (`dayLine`: "Tuesday, November 3 · 3 prayers · 6 pages").
- **Prayers:** prayers noted (1–2, 3, 4, all five); excused days hollow, "Excused from prayer" in the legend and the day's line. Shown with the heart, or while prayers were ever noted (the user's own record, kept when the heart is hidden).
- **Reading:** as before. The chosen day stays chosen from chart to chart. The run, the last 7 days, the totals and the reminder follow under the charts. One chart only (heart hidden, no prayer ever noted): no tabs and the old title, "Your reading".
- **Swiping:** the tabs, or a swipe; the grid scrolls back through the year, so a drag past its newest end moves to the next chart and past its oldest end to the one before (`OverscrollNotification`, 32 dp). The tabs are as wide as their labels (whole on a 360 dp phone; they scroll with large text).
- **Shared code:** `ReadingGrid.days` (a level per day and hollow days) beside the reading grid, which is unchanged, as are the TodayCard and the widget. `lib/features/progress/progress_charts.dart`. 9 strings (en, fr, ar).
- Tests: `test/features/progress_charts_test.dart` (the levels, which charts, each chart's day line, excused days, the chosen day kept, screen reader labels, the swipe past the edge, the heart hidden with and without prayers); `progress_test` updated. Goldens `reading_chart` and `ar_reading_chart` (Consistency first), new `progress_prayers`.


### 53.9 My Day in one place; the living heart and its five steps (the owner's requests)

- **My Day** was both a row in More and a block on Prayer times. It is now only in More, where its row says the next task and its time ("Next: Evening walk · 9:30 PM", "Still to do: …", "All done for today"). Prayer times holds the times and the adhan. The Consistency caption is shortened to "Each day's prayers, Quran and adhkar".
- **The five steps** (`heart_steps.dart`): under the heart's sentence, Veiled · Clearing · Clear · Shining · Luminous, one equal segment each; lit softly up to where today started (`LightReading.from`), today's part brighter, a marker at the light; the light's own word in bold. Right to left in Arabic. It only shows: nothing changes the light but what was already there (the owner: keep the heart as built, add this). The heart's label already says the word, so a screen reader is not told twice.
- **The living heart** (`HeartMotion`, `HeartLife`, `Speck` in `heart_view.dart`): on the heart's screen, at every light: the inner light breathes (12 s), the halo breathes (14 s) or, from Shining, swells with the beat, an ember flickers at the centre (clearest while veiled: the light that never goes out), the veil drifts. From Clearing, specks of light rise from it (up to 10 when luminous). From Clear's top, faint rays turn behind it (90 s) and a shine crosses it every 7 s. From Shining it beats as before and its edge lights with each beat. Each layer grows in with the light, the same from luminous up. On paper the glow is the lamp made light enough to glow (`HeartPainter.glowOf`).
- **Where it stops:** the More card and the introduction are unchanged (still, today's look). With reduced motion the screen shows every layer still, with a fuller halo, and no specks. Off screen and in the background the ticker stops (the route's TickerMode). The heart repaints alone (`RepaintBoundary`). Kill switch as before: `--dart-define=HEART_MOTION=false`.
- Tests: `heart_motion_test` (alive at every light, the beat, the edge and halo with it, the rays' turn and the shine's timing, a speck's rise, each layer by light, still on the card, covered or with reduced motion), `heart_look_test` (one look from luminous up, the new layers too), `heart_steps_test` (positions, the bold word, Arabic at twice the text size), `my_day_test` (the row in More, not on Prayer times). Goldens re-rendered: `heart`, `heart_dark`, `ar_heart`; `prayer_times`, `prayer_intro`, `ar_prayer_times`; `reading_chart`, `ar_reading_chart`.
