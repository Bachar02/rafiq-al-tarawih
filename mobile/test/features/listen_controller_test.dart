import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/core/recognition/models.dart';
import 'package:rafiq/features/listen/display_status.dart';
import 'package:rafiq/features/listen/listen_controller.dart';
import 'package:rafiq/features/listen/listen_state.dart';

import '../support/fakes.dart';

void main() {
  late Harness h;
  late ProviderContainer container;
  ListenController controller() => container.read(listenControllerProvider.notifier);
  ListenState state() => container.read(listenControllerProvider);

  setUp(() async {
    h = await Harness.create(prefs: {'server_address': '192.168.1.9:8765'});
    container = h.container();
  });
  tearDown(() => container.dispose());

  test('start: connecting, then listening once the engine is ready', () async {
    await controller().start();
    expect(state().phase, SessionPhase.connecting);
    expect(h.addresses, ['192.168.1.9:8765']);
    expect(h.engine.started, isTrue);
    expect(h.audio.capturing, isTrue);
    expect(h.awake.enabled, isTrue);

    h.engine.emit(const EngineReady(device: 'cuda'));
    expect(state().phase, SessionPhase.listening);
    expect(state().device, 'cuda');
  });

  test('audio flows to the engine and drives the level meter', () async {
    await controller().start();
    h.audio.push(Float32List.fromList(List.filled(1600, 0.5)));
    await pumpEventQueue();
    expect(h.engine.samples, 1600);
    expect(state().level, closeTo(0.5, 1e-6));
  });

  test('partials preview, finals commit to the transcript', () async {
    await controller().start();
    h.engine.emit(const EngineReady());
    h.engine.emit(heard(at(93, 2), isFinal: false, text: 'والضحى'));
    expect(state().track.position, pos(93, 2));
    expect(state().livePartial?.text, 'والضحى');
    expect(state().transcript, isEmpty);
    expect(state().detectedAfter, isNotNull);

    h.engine.emit(heard(at(93, 2), text: 'والضحى والليل'));
    expect(state().livePartial, isNull);
    expect(state().transcript.single.text, 'والضحى والليل');
  });

  test('denied microphone: clear error, nothing else started', () async {
    h.audio.permission = false;
    await controller().start();
    expect(state().phase, SessionPhase.failed);
    expect(state().error, ListenError.micPermission);
    expect(h.engines, isEmpty);
    expect(h.awake.enabled, isFalse);
  });

  test('no model yet (or none in this build): the microphone is never turned on', () async {
    for (final kind in [FailureKind.modelNotReady, FailureKind.missingModel]) {
      h.engineFailsOnStart = EngineFailure('no model', kind: kind);
      await controller().start();
      expect(state().phase, SessionPhase.failed, reason: '$kind');
      expect(h.audio.starts, 0, reason: '$kind: not even for a moment');
      expect(h.audio.capturing, isFalse);
    }
    h.engineFailsOnStart = null;
    await controller().start();
    expect(h.audio.capturing, isTrue, reason: 'with its model, the session listens');
  });

  test('unreachable server: error, mic released, late events ignored', () async {
    await controller().start();
    final engine = h.engine;
    engine.emit(const EngineFailure('Cannot reach', kind: FailureKind.unreachable));
    await pumpEventQueue();
    expect(state().phase, SessionPhase.failed);
    expect(state().error, ListenError.unreachable);
    expect(h.audio.capturing, isFalse);
    expect(engine.cancelled && engine.disposed, isTrue);
    expect(h.awake.enabled, isFalse);
  });

  test('reconnecting keeps the last position; ready resumes', () async {
    await controller().start();
    h.engine.emit(const EngineReady());
    h.engine.emit(heard(at(7, 29)));
    h.engine.emit(const EngineReconnecting(attempt: 2, delay: Duration(seconds: 1)));
    expect(state().phase, SessionPhase.reconnecting);
    expect(state().reconnectAttempt, 2);
    expect(state().track.position, pos(7, 29));
    expect(h.audio.capturing, isTrue); // the mic keeps running

    h.engine.emit(const EngineReady());
    expect(state().phase, SessionPhase.listening);
  });

  test('stop finishes gracefully and keeps the last position on screen', () async {
    await controller().start();
    h.engine.emit(const EngineReady());
    h.engine.emit(heard(at(55, 13)));
    final engine = h.engine;
    await controller().stop();
    expect(engine.finished, isTrue);
    expect(state().phase, SessionPhase.idle);
    expect(state().track.position, pos(55, 13));
    expect(h.audio.capturing, isFalse);
    expect(h.awake.enabled, isFalse);
  });

  test('pause (app backgrounded) cancels at once', () async {
    await controller().start();
    final engine = h.engine;
    await controller().pause();
    expect(state().phase, SessionPhase.paused);
    expect(engine.cancelled, isTrue);
    expect(engine.finished, isFalse);
    expect(engine.disposed, isTrue);
    expect(h.audio.capturing, isFalse);
  });

  test('a hint change restarts the session with the hint', () async {
    await controller().setHint(const JuzHint(30));
    expect(h.engines, isEmpty); // not listening: just remembered
    await controller().start();
    expect(h.engine.startedWith, const JuzHint(30));

    await controller().setHint(const SurahHint(78));
    expect(h.engines, hasLength(2));
    expect(h.engines.first.disposed, isTrue);
    expect(h.engine.startedWith, const SurahHint(78));
    expect(state().phase, SessionPhase.connecting);
  });

  test('a broken microphone mid-session is reported', () async {
    await controller().start();
    h.audio.breakMic();
    await pumpEventQueue();
    expect(state().phase, SessionPhase.failed);
    expect(state().error, ListenError.microphone);
  });

  test('a failed mic start is reported', () async {
    h.audio.failOnStart = true;
    await controller().start();
    expect(state().error, ListenError.microphone);
  });

  test('server warnings are shown', () async {
    await controller().start();
    h.engine.emit(const EngineWarning('fell behind: skipped 2.0 s of audio'));
    expect(state().warning, contains('skipped'));
  });

  test('start twice does not open two sessions', () async {
    await controller().start();
    await controller().start();
    expect(h.engines, hasLength(1));
  });

  test('screen stays dimmable when the user turned keep-awake off', () async {
    h = await Harness.create(prefs: {'keep_screen_on': false});
    container.dispose();
    container = h.container();
    await controller().start();
    expect(h.awake.enabled, isFalse);
  });

  group('user control', () {
    test('a lock is sent with every session and kept across restarts', () async {
      controller().lockTo(const SurahHint(55));
      await controller().start();
      expect(h.engine.locks, [const SurahRange(55, 56)], reason: 'the surah and the one after it');
      expect(state().lock, const SurahHint(55));
      await controller().stop();
      await controller().start();
      expect(h.engine.locks, [const SurahRange(55, 56)]); // the new engine got it too
      controller().unlock();
      expect(h.engine.locks.last, isNull);
      expect(state().lock, isNull);
    });

    group('a surah lock follows the imam into the next surah', () {
      setUp(() async {
        await controller().start();
        h.engine.emit(const EngineReady());
        controller().lockTo(const SurahHint(2));
      });

      test('Al-Baqarah, then Aal-Imran: the window moves on with the imam', () {
        expect(h.engine.locks.last, const SurahRange(2, 3));
        h.engine.emit(heard(at(2, 286)));
        expect(state().lock, const SurahHint(2));
        h.engine.emit(heard(at(3, 2)));
        expect(state().lock, const SurahHint(3));
        expect(h.engine.locks.last, const SurahRange(3, 4));
        expect(state().readerSurah, 3);
      });

      test('only committed, confident evidence of the recited ayah moves it', () {
        h.engine.emit(heard(at(3, 2), isFinal: false)); // a preview
        h.engine.emit(heard(at(3, 2, status: TrackStatus.uncertain))); // unsure
        h.engine.emit(heard(TrackState(status: TrackStatus.uncertain, position: pos(2, 280), pending: pos(3, 2))));
        h.engine.emit(heard(at(3, 2, status: TrackStatus.uncertain, confidence: 0, evidence: false))); // a miss
        h.engine.emit(heard(at(2, 286, upcoming: pos(3, 1)))); // the next ayah predicted, not heard
        expect(state().lock, const SurahHint(2));
        expect(h.engine.locks, [const SurahRange(2, 3)]);
      });

      test('it never moves back, nor further than the next surah', () {
        h.engine.emit(heard(at(3, 2)));
        h.engine.emit(heard(at(2, 286))); // back over the boundary: the lock stays on
        expect(state().lock, const SurahHint(3));
        h.engine.emit(heard(at(5, 3))); // far ahead (outside the window)
        expect(state().lock, const SurahHint(3));
        expect(h.engine.locks, [const SurahRange(2, 3), const SurahRange(3, 4)]);
      });

      test('"the imam is here" in another surah moves the lock there', () {
        controller().setPosition(pos(4, 10));
        expect(state().lock, const SurahHint(4));
        expect(h.engine.locks.last, const SurahRange(4, 5));
        expect(h.engine.positions.last, pos(4, 10).verseId);
        controller().setPosition(pos(1, 4)); // Al-Fatiha: allowed anyway, the lock stays
        controller().setPosition(pos(4, 12)); // the locked surah: stays
        expect(state().lock, const SurahHint(4));
        expect(h.engine.locks.length, 2);
      });

      test('Undo restores the lock before; unlock searches everywhere', () {
        final previous = controller().lockTo(const SurahHint(18));
        expect(previous, const SurahHint(2));
        controller().restoreLock(previous);
        expect(state().lock, const SurahHint(2));
        expect(h.engine.locks.last, const SurahRange(2, 3));
        controller().restoreLock(null);
        expect(state().lock, isNull);
        expect(h.engine.locks.last, isNull);
        h.engine.emit(heard(at(3, 2)));
        expect(state().lock, isNull, reason: 'no lock: nothing to follow');
      });
    });

    test('a juz lock is sent as it is and does not follow', () async {
      await controller().start();
      h.engine.emit(const EngineReady());
      controller().lockTo(const JuzHint(30));
      expect(h.engine.locks.last, const JuzHint(30));
      h.engine.emit(heard(at(3, 2)));
      expect(state().lock, const JuzHint(30));
    });

    test('"the imam is here" shows at once and reaches the engine', () async {
      await controller().start();
      controller().setPosition(pos(7, 29));
      expect(h.engine.positions, [pos(7, 29).verseId]);
      expect(state().track.position, pos(7, 29));
      expect(state().track.status, TrackStatus.tracking);
      expect(state().readerSurah, 7);
    });

    test('the reader only changes surah on a confident result', () async {
      await controller().start();
      h.engine.emit(const EngineReady());
      h.engine.emit(heard(at(93, 3)));
      expect(state().readerSurah, 93);
      h.engine.emit(heard(at(2, 255, status: TrackStatus.uncertain)));
      expect(state().readerSurah, 93); // unsure: stay
      h.engine.emit(heard(at(2, 255)));
      expect(state().readerSurah, 2); // confident: move
    });

    test('browsing pauses following until the user asks for it', () async {
      await controller().start();
      h.engine.emit(const EngineReady());
      h.engine.emit(heard(at(93, 3)));
      controller().browse(36);
      h.engine.emit(heard(at(93, 4)));
      expect(state().readerSurah, 36);
      expect(state().browsing, isTrue);
      controller().followImam();
      expect(state().readerSurah, 93);
      expect(state().browsing, isFalse);
    });

    test('a position acknowledgement (no text) is not added to the transcript', () async {
      await controller().start();
      h.engine.emit(heard(at(93, 3), text: ''));
      expect(state().transcript, isEmpty);
    });
  });

  group('display state', () {
    test("Al-Fatiha at each rakʿah keeps the imam's surah and last ayah", () async {
      await controller().start();
      h.engine.emit(const EngineReady());
      h.engine.emit(heard(at(93, 5)));
      h.engine.emit(heard(at(1, 3)));
      expect(state().inFatihaExcursion, isTrue);
      expect(state().displayed, pos(93, 5));
      expect(state().readerSurah, 93); // no jump to surah 1
      h.engine.emit(heard(at(93, 6)));
      expect(state().inFatihaExcursion, isFalse);
      expect(state().displayed, pos(93, 6));
    });

    test('a session that opens with Al-Fatiha shows Al-Fatiha', () async {
      await controller().start();
      h.engine.emit(const EngineReady());
      h.engine.emit(heard(at(1, 2)));
      expect(state().inFatihaExcursion, isFalse);
      expect(state().displayed, pos(1, 2));
      expect(state().readerSurah, 1);
    });

    test('"the imam is here" on Al-Fatiha shows exactly that', () async {
      await controller().start();
      h.engine.emit(const EngineReady());
      h.engine.emit(heard(at(93, 5)));
      controller().setPosition(pos(1, 4));
      expect(state().displayed, pos(1, 4));
      expect(state().readerSurah, 1);
    });

    test('while unsure, the number on screen stays the last sure one', () async {
      await controller().start();
      h.engine.emit(const EngineReady());
      h.engine.emit(heard(at(93, 3)));
      h.engine.emit(heard(at(2, 255, status: TrackStatus.lost)));
      expect(state().displayed, pos(93, 3));
      h.engine.emit(heard(at(2, 255)));
      expect(state().displayed, pos(2, 255)); // confirmed: now it moves
    });

    test('confirmation and sound are time-stamped', () async {
      await controller().start();
      h.engine.emit(const EngineReady());
      expect(state().confirmedAt, isNull);
      h.engine.emit(heard(at(93, 3, status: TrackStatus.uncertain)));
      expect(state().confirmedAt, isNull); // unsure is not a confirmation
      h.engine.emit(heard(at(93, 3)));
      expect(state().confirmedAt, isNotNull);

      h.audio.push(Float32List.fromList(List.filled(1600, 0.001)));
      await pumpEventQueue();
      expect(state().lastSoundAt, isNull); // below the quiet threshold
      await Future<void>.delayed(const Duration(milliseconds: 90)); // level updates are rate-limited
      h.audio.push(Float32List.fromList(List.filled(1600, 0.4)));
      await pumpEventQueue();
      expect(state().lastSoundAt, isNotNull);
    });

    test('a miss (no evidence) keeps Following; genuine doubt still shows', () async {
      await controller().start();
      h.engine.emit(const EngineReady());
      h.engine.emit(heard(at(93, 3)));
      final confirmedAt = state().confirmedAt;
      DisplayStatus now() => DisplayStatus.of(state(), DateTime.now());
      expect(now(), DisplayStatus.following);

      // A breath's first word, previewed, then a final that matched nothing.
      final miss = at(93, 3, status: TrackStatus.uncertain, confidence: 0, evidence: false);
      h.engine.emit(heard(miss, isFinal: false, text: 'الم'));
      expect(now(), DisplayStatus.following);
      h.engine.emit(heard(miss, text: 'آمين'));
      expect(now(), DisplayStatus.following);
      expect(state().track.status, TrackStatus.uncertain, reason: 'the engine verdict is kept as it came');
      expect(state().confirmedAt, confirmedAt, reason: 'a miss confirms nothing');
      expect(state().displayed, pos(93, 3));

      // Evidence for a far rival: doubt, and a following miss keeps it.
      h.engine.emit(heard(TrackState(
        status: TrackStatus.uncertain,
        position: pos(93, 3),
        confidence: 0.2,
        pending: pos(2, 255),
      )));
      expect(now(), DisplayStatus.notSure);
      h.engine.emit(heard(miss));
      expect(now(), DisplayStatus.notSure);

      // "The imam is here" is evidence too.
      controller().setPosition(pos(93, 4));
      h.engine.emit(heard(at(93, 4, status: TrackStatus.uncertain, confidence: 0, evidence: false)));
      expect(now(), DisplayStatus.following);
    });

    test('a new session keeps the held position but not its freshness', () async {
      await controller().start();
      h.engine.emit(const EngineReady());
      h.engine.emit(heard(at(93, 3)));
      await controller().stop();
      await controller().start();
      expect(state().displayed, pos(93, 3));
      expect(state().confirmedAt, isNull);
    });
  });

  group('repeated words (ListenState.place)', () {
    Future<void> listening() async {
      await controller().start();
      h.engine.emit(const EngineReady());
    }

    final kahf = tie([(18, 89), (18, 92)]);
    final threeSurahs = tie([(3, 50), (26, 108), (26, 110), (43, 63)]);

    test('the tie reaches the place; the reader opens on a trusted surah, no ayah marked', () async {
      await listening();
      h.engine.emit(heard(kahf));
      expect(state().place, InSurah(18, [pos(18, 89), pos(18, 92)], null));
      expect(state().readerSurah, 18);
      expect(state().displayed, isNull);
      expect(state().lastSure, isNull);
      expect(state().anchor, isNull, reason: 'never a Taraweeh position');
    });

    test('across surahs at cold start: the reader stays closed', () async {
      await listening();
      h.engine.emit(heard(threeSurahs));
      expect(state().place, isA<AcrossSurahs>());
      expect(state().readerSurah, isNull);
    });

    test('a held position is never moved: the surah is only a possibility', () async {
      await listening();
      h.engine.emit(heard(at(93, 3)));
      h.engine.emit(heard(tie([(55, 13), (55, 16)], position: pos(93, 3))));
      expect(state().place, InSurah(55, [pos(55, 13), pos(55, 16)], pos(93, 3)));
      expect(state().readerSurah, 93);
      expect(state().displayed, pos(93, 3));
    });

    test('a tie-opened reader follows another trusted surah, then the first position', () async {
      await listening();
      h.engine.emit(heard(kahf));
      h.engine.emit(heard(threeSurahs)); // weaker: the open surah stays
      expect(state().readerSurah, 18);
      h.engine.emit(heard(tie([(55, 13), (55, 16)])));
      expect(state().readerSurah, 55);
      // The first position, even unsure, opens its own surah.
      h.engine.emit(heard(at(93, 3, status: TrackStatus.uncertain, confidence: 0.4)));
      expect(state().readerSurah, 93);
      expect(state().readerOnTie, isFalse);
    });

    test('a surah the user opened is never moved by a tie', () async {
      await listening();
      controller().browse(2);
      h.engine.emit(heard(kahf));
      expect(state().readerSurah, 2);
      expect(state().place, isA<InSurah>(), reason: 'the choice is still offered');
    });

    test('a miss holds the tie; lost lets it go', () async {
      await listening();
      h.engine.emit(heard(kahf));
      h.engine.emit(heard(tie([(18, 89), (18, 92)], evidence: false, status: TrackStatus.idle)));
      expect(state().place, isA<InSurah>());
      h.engine.emit(heard(tie([(18, 89), (18, 92)], evidence: false, status: TrackStatus.lost)));
      expect(state().place, const Unplaced());
    });

    test('"the imam is here" on a copy: placed there, the tie cleared, the engine told', () async {
      await listening();
      h.engine.emit(heard(kahf));
      controller().setPosition(pos(18, 92));
      expect(state().place, Placed(pos(18, 92)));
      expect(state().track.tied, isEmpty);
      expect(h.engine.positions, [pos(18, 92).verseId]);
      expect(state().readerSurah, 18);
      expect(state().readerOnTie, isFalse);
    });

    test('choosing a surah locks it, narrowing at once; Undo brings the choices back', () async {
      await listening();
      h.engine.emit(heard(threeSurahs));
      final previous = controller().lockTo(const SurahHint(26));
      expect(h.engine.locks.last, const SurahRange(26, 27));
      expect(state().place, InSurah(26, [pos(26, 108), pos(26, 110)], null));
      expect(state().readerSurah, 26);
      expect(state().displayed, isNull, reason: 'a lock is not a position');

      controller().restoreLock(previous);
      expect(h.engine.locks.last, isNull);
      expect(state().place, isA<AcrossSurahs>());
    });

    test('a tie from the last session is not shown in the next', () async {
      await listening();
      h.engine.emit(heard(kahf));
      await controller().stop();
      expect(state().place, const Unplaced(), reason: 'not listening');
      await controller().start();
      expect(state().track.tied, isEmpty);
      h.engine.emit(const EngineReady());
      expect(state().place, const Unplaced());
    });

    test('a preview never changes the held position, whatever it ties', () async {
      await listening();
      h.engine.emit(heard(at(93, 3)));
      h.engine.emit(heard(tie([(3, 50), (43, 63)], position: pos(93, 3)), isFinal: false));
      expect(state().displayed, pos(93, 3));
      expect(state().lastSure, pos(93, 3));
      expect(state().readerSurah, 93);
    });
  });
}
