import 'dart:async';

import 'package:flutter/services.dart';

/// Where the speech model's asset pack is (PLAN.md §43), as Google Play says.
enum PackStatus {
  unknown,
  notInstalled,
  pending,
  waitingForWifi,

  /// Play does not recognise this install (not from Play).
  requiresConfirmation,
  downloading,
  transferring,
  completed,
  failed,
  canceled,
}

/// The pack's state: its status, progress, why it failed, and where its
/// files are once it is [ready].
class PackState {
  const PackState(this.status, {this.downloaded = 0, this.total = 0, this.error, this.path});

  /// The native channel's map (`ModelPackChannel.kt`): names, not numbers.
  factory PackState.fromMap(Map<Object?, Object?> map) => PackState(
        _statuses[map['status']] ?? PackStatus.unknown,
        downloaded: (map['downloaded'] as num?)?.toInt() ?? 0,
        total: (map['total'] as num?)?.toInt() ?? 0,
        error: map['error'] as String?,
        path: map['path'] as String?,
      );

  static const _statuses = {
    'NOT_INSTALLED': PackStatus.notInstalled,
    'PENDING': PackStatus.pending,
    'WAITING_FOR_WIFI': PackStatus.waitingForWifi,
    'REQUIRES_USER_CONFIRMATION': PackStatus.requiresConfirmation,
    'DOWNLOADING': PackStatus.downloading,
    'TRANSFERRING': PackStatus.transferring,
    'COMPLETED': PackStatus.completed,
    'FAILED': PackStatus.failed,
    'CANCELED': PackStatus.canceled,
  };

  final PackStatus status;
  final int downloaded;
  final int total;

  /// Play's error code by name (`NETWORK_ERROR`, `INSUFFICIENT_STORAGE`...).
  final String? error;

  /// The folder with the pack's files, when [status] is completed.
  final String? path;

  bool get ready => status == PackStatus.completed && path != null;

  /// On its way: nothing to do but wait.
  bool get busy =>
      status == PackStatus.pending || status == PackStatus.downloading || status == PackStatus.transferring;

  /// Nothing is happening: only a fetch starts (or resumes) it.
  bool get stalled =>
      status == PackStatus.notInstalled || status == PackStatus.canceled || status == PackStatus.failed;

  /// 0..1 while the size is known.
  double? get fraction => total > 0 ? (downloaded / total).clamp(0.0, 1.0) : null;

  @override
  bool operator ==(Object other) =>
      other is PackState &&
      other.status == status &&
      other.downloaded == downloaded &&
      other.total == total &&
      other.error == error &&
      other.path == path;

  @override
  int get hashCode => Object.hash(status, downloaded, total, error, path);

  @override
  String toString() => 'PackState($status, $downloaded/$total, error: $error, path: $path)';
}

/// The speech model's asset pack: asked, never assumed (an update
/// invalidates it until Play has patched it).
abstract class ModelPack {
  /// Where it is now.
  Future<PackState> state();

  /// Start the download, or resume a canceled or failed one.
  Future<PackState> fetch();

  /// Waiting for Wi-Fi: Play's own dialog offers mobile data. True if the
  /// user agreed.
  Future<bool> confirmCellular();

  /// Every change Play reports while someone listens.
  Stream<PackState> get changes;

  /// At launch: fast-follow packs come on their own, but a download that was
  /// canceled or failed (or never began: sideloaded for testing) is resumed.
  /// Never throws: the app starts whatever Play says.
  Future<void> resumeIfStalled() async {
    try {
      final now = await state();
      if (now.stalled) await fetch();
    } catch (_) {}
  }
}

/// Google Play's pack, through `ModelPackChannel.kt` (the `play` build).
class PlayModelPack extends ModelPack {
  PlayModelPack({
    MethodChannel channel = const MethodChannel('app.rafiq.rafiq/model_pack'),
    EventChannel events = const EventChannel('app.rafiq.rafiq/model_pack/states'),
  })  : _channel = channel,
        _events = events;

  final MethodChannel _channel;
  final EventChannel _events;

  Future<PackState> _ask(String method) async =>
      PackState.fromMap((await _channel.invokeMethod<Map<Object?, Object?>>(method))!);

  @override
  Future<PackState> state() => _ask('state');

  @override
  Future<PackState> fetch() => _ask('fetch');

  @override
  Future<bool> confirmCellular() async => await _channel.invokeMethod<bool>('confirm') ?? false;

  @override
  Stream<PackState> get changes =>
      _events.receiveBroadcastStream().map((e) => PackState.fromMap(e as Map<Object?, Object?>));
}
