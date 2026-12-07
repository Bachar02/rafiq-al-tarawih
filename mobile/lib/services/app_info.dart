import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Settings → About (PLAN.md §50): the app's version, and an email to the
/// developer, from Android (MainActivity's `about` channel).
class AppInfo {
  const AppInfo();

  static const _native = MethodChannel('app.rafiq.rafiq/about');

  /// The version name (`1.0.0`), or null where there is no Android side.
  Future<String?> version() async {
    try {
      return await _native.invokeMethod<String>('version');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Opens the email app with [to] and [subject] filled in; false if the
  /// phone has none.
  Future<bool> write({required String to, required String subject}) async {
    try {
      return await _native.invokeMethod<bool>('write', {'to': to, 'subject': subject}) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

/// The phone's side of About (tests override it).
final appInfoProvider = Provider<AppInfo>((ref) => const AppInfo());

/// The version name, once Android said it.
final appVersionProvider = FutureProvider<String?>((ref) => ref.watch(appInfoProvider).version());
