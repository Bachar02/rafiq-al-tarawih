import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/services/ondevice/model_pack.dart';
import 'package:rafiq/services/ondevice/model_store.dart';

import '../support/fakes.dart';

/// The speech model as a Play asset pack (PLAN.md §43): what the native
/// channel says, the resume at launch, and the model opened where Play put it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PackState', () {
    test('reads the channel\'s names, sizes and path', () {
      final s = PackState.fromMap(const {
        'status': 'DOWNLOADING',
        'error': null,
        'downloaded': 23000000,
        'total': 54902379,
        'path': null,
      });
      expect(s.status, PackStatus.downloading);
      expect(s.busy, isTrue);
      expect(s.ready, isFalse);
      expect(s.fraction, closeTo(0.419, 0.001));
      expect(PackState.fromMap(const {'status': 'COMPLETED', 'path': '/data/pack/assets'}).ready, isTrue);
      expect(PackState.fromMap(const {'status': 'COMPLETED'}).ready, isFalse, reason: 'no path, nothing to open');
      expect(PackState.fromMap(const {'status': 'SOMETHING_NEW'}).status, PackStatus.unknown);
      expect(PackState.fromMap(const {'status': 'FAILED', 'error': 'NETWORK_ERROR'}).error, 'NETWORK_ERROR');
      expect(const PackState(PackStatus.pending).fraction, isNull, reason: 'size not known yet');
    });

    test('every status the channel names is read, and is busy, stalled or neither', () {
      const names = {
        'NOT_INSTALLED': (PackStatus.notInstalled, stalled: true, busy: false),
        'PENDING': (PackStatus.pending, stalled: false, busy: true),
        'WAITING_FOR_WIFI': (PackStatus.waitingForWifi, stalled: false, busy: false),
        'REQUIRES_USER_CONFIRMATION': (PackStatus.requiresConfirmation, stalled: false, busy: false),
        'DOWNLOADING': (PackStatus.downloading, stalled: false, busy: true),
        'TRANSFERRING': (PackStatus.transferring, stalled: false, busy: true),
        'COMPLETED': (PackStatus.completed, stalled: false, busy: false),
        'FAILED': (PackStatus.failed, stalled: true, busy: false),
        'CANCELED': (PackStatus.canceled, stalled: true, busy: false),
        'UNKNOWN': (PackStatus.unknown, stalled: false, busy: false),
      };
      for (final MapEntry(key: name, value: want) in names.entries) {
        final s = PackState.fromMap({'status': name});
        expect(s.status, want.$1, reason: name);
        expect(s.stalled, want.stalled, reason: name);
        expect(s.busy, want.busy, reason: name);
      }
    });
  });

  group('PlayModelPack', () {
    const channel = MethodChannel('test/model_pack');
    const events = EventChannel('test/model_pack/states');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    tearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      messenger.setMockStreamHandler(events, null);
    });

    test('asks the native side, and passes its answers and changes on', () async {
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return switch (call.method) {
          'state' => {'status': 'NOT_INSTALLED', 'error': null, 'downloaded': 0, 'total': 0, 'path': null},
          'fetch' => {'status': 'PENDING', 'error': null, 'downloaded': 0, 'total': 54902379, 'path': null},
          'confirm' => true,
          _ => null,
        };
      });
      messenger.setMockStreamHandler(
        events,
        MockStreamHandler.inline(onListen: (_, sink) {
          sink.success({'status': 'DOWNLOADING', 'downloaded': 1000000, 'total': 54902379});
          sink.success({'status': 'COMPLETED', 'path': '/pack/assets'});
        }),
      );
      final pack = PlayModelPack(channel: channel, events: events);
      expect((await pack.state()).status, PackStatus.notInstalled);
      expect((await pack.fetch()).total, 54902379);
      expect(await pack.confirmCellular(), isTrue);
      expect(calls, ['state', 'fetch', 'confirm']);
      final changes = await pack.changes.take(2).toList();
      expect(changes.map((s) => s.status), [PackStatus.downloading, PackStatus.completed]);
      expect(changes.last.path, '/pack/assets');
    });
  });

  group('resumeIfStalled, at every launch', () {
    test('a pack that is not coming is asked for; one on its way or here is left alone', () async {
      for (final status in PackStatus.values) {
        final pack = FakeModelPack(PackState(status, path: status == PackStatus.completed ? '/p' : null));
        await pack.resumeIfStalled();
        final asked = status == PackStatus.notInstalled || status == PackStatus.failed || status == PackStatus.canceled;
        expect(pack.fetches, asked ? 1 : 0, reason: '$status');
      }
    });

    test('never throws: the app starts whatever Play says', () async {
      final pack = FakeModelPack(const PackState(PackStatus.unknown))..failure = PlatformException(code: 'x');
      await pack.resumeIfStalled();
      expect(pack.fetches, 0);
    });
  });

  group('ModelStore.fromPack', () {
    late Directory tmp;
    late Directory packDir;
    late Directory copies;

    setUp(() {
      tmp = Directory.systemTemp.createTempSync('model_pack_test');
      packDir = Directory('${tmp.path}/pack')..createSync();
      copies = Directory('${tmp.path}/models');
    });
    tearDown(() => tmp.deleteSync(recursive: true));

    /// A model in the pack: each file [sizes] long, and its manifest.
    void writeModel(
        {Map<String, int> sizes = const {'encoder.int8.onnx': 40, 'decoder.int8.onnx': 30, 'tokens.txt': 5}}) {
      for (final e in sizes.entries) {
        File('${packDir.path}/${e.key}').writeAsBytesSync(List.filled(e.value, 7));
      }
      File('${packDir.path}/manifest.json').writeAsStringSync(jsonEncode({
        'model': 'quran-basetrim',
        'version': 1,
        'files': {
          for (final e in sizes.entries) e.key: {'bytes': e.value, 'sha256': '-'}
        },
      }));
    }

    PackState ready() => PackState(PackStatus.completed, path: packDir.path);

    test('a complete pack: the model opened where Play put it, and a bundled copy removed', () async {
      writeModel();
      File('${copies.path}/quran-basetrim-v1/encoder.int8.onnx')
        ..createSync(recursive: true)
        ..writeAsBytesSync(List.filled(40, 1));
      final pack = FakeModelPack(ready());
      final paths = await ModelStore.fromPack(pack, copies: copies);
      expect(paths.name, 'quran-basetrim');
      expect(paths.encoder, '${packDir.path}/encoder.int8.onnx');
      expect(paths.decoder, '${packDir.path}/decoder.int8.onnx');
      expect(paths.tokens, '${packDir.path}/tokens.txt');
      expect(pack.fetches, 0);
      expect(copies.existsSync(), isFalse, reason: 'no second copy of 55 MB');
    });

    test('not on the phone: it is asked for, and the session is refused with where it is', () async {
      final pack = FakeModelPack(const PackState(PackStatus.notInstalled));
      final error =
          await ModelStore.fromPack(pack, copies: copies).then<Object?>((_) => null, onError: (Object e) => e);
      expect(error, isA<ModelNotReady>());
      expect((error! as ModelNotReady).state.status, PackStatus.pending);
      expect(pack.fetches, 1);
    });

    test('a failed or canceled download is asked for again', () async {
      for (final status in [PackStatus.failed, PackStatus.canceled]) {
        final pack = FakeModelPack(PackState(status, error: 'NETWORK_ERROR'),
            afterFetch: const PackState(PackStatus.failed, error: 'NETWORK_ERROR'));
        await expectLater(ModelStore.fromPack(pack, copies: copies), throwsA(isA<ModelNotReady>()));
        expect(pack.fetches, 1, reason: '$status');
      }
    });

    test('on its way, waiting for Wi-Fi, or being updated: refused, without asking again', () async {
      for (final state in const [
        PackState(PackStatus.downloading, downloaded: 10, total: 100),
        PackState(PackStatus.transferring),
        PackState(PackStatus.waitingForWifi),
        PackState(PackStatus.pending),
      ]) {
        final pack = FakeModelPack(state);
        final error =
            await ModelStore.fromPack(pack, copies: copies).then<Object?>((_) => null, onError: (Object e) => e);
        expect((error! as ModelNotReady).state, state);
        expect(pack.fetches, 0, reason: '${state.status}');
      }
    });

    test('a pack without a model (an app bundle built without it) says so', () async {
      await expectLater(ModelStore.fromPack(FakeModelPack(ready()), copies: copies), throwsA(isA<ModelMissing>()));
    });

    test('a pack whose files are not whole is not opened', () async {
      writeModel();
      File('${packDir.path}/decoder.int8.onnx').writeAsBytesSync(List.filled(12, 7));
      await expectLater(
        ModelStore.fromPack(FakeModelPack(ready()), copies: copies),
        throwsA(isA<FileSystemException>()),
      );
    });

    test('a channel that fails is a failure, not a hang', () async {
      final pack = FakeModelPack(ready())..failure = PlatformException(code: 'x');
      await expectLater(ModelStore.fromPack(pack, copies: copies), throwsA(isA<PlatformException>()));
    });
  });
}
