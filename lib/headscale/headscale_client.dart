import 'dart:io';

import 'package:libtailscale/libtailscale.dart';
import 'package:path_provider/path_provider.dart';

import 'headscale_settings.dart';

enum HeadscaleFailure implements Exception {
  authenticationRequired,
  timedOut,
  connectionFailed,
  disconnectionFailed,
}

abstract interface class HeadscaleSession {
  Future<List<String>> start({required Duration timeout});
  Future<void> close();
}

typedef HeadscaleSessionFactory = Future<HeadscaleSession> Function(
  HeadscaleSettings settings, {
  String? authKey,
});

final class LibTailscaleSession implements HeadscaleSession {
  LibTailscaleSession._(this._node);

  final TailscaleNode _node;

  static Future<LibTailscaleSession> create(
    HeadscaleSettings settings, {
    String? authKey,
    Future<Directory> Function() stateRoot = getApplicationSupportDirectory,
  }) async {
    final root = await stateRoot();
    final stateDir = Directory('${root.path}/headscale/${settings.profileId}');
    await stateDir.create(recursive: true);

    return LibTailscaleSession._(
      TailscaleNode(
        TailscaleConfig(
          controlUrl: settings.controlUrl,
          credential: authKey == null
              ? const TailscaleCredential.existingState()
              : TailscaleCredential.authKey(authKey),
          hostname: settings.hostname,
          stateDir: stateDir.path,
        ),
      ),
    );
  }

  @override
  Future<List<String>> start({required Duration timeout}) async {
    try {
      await _node.start();
      await _node.waitUntilRunning(timeout: timeout);
      return _node.addresses.all.map((address) => address.address).toList();
    } on TailscaleAuthRequiredException {
      throw HeadscaleFailure.authenticationRequired;
    } on TailscaleTimeoutException {
      throw HeadscaleFailure.timedOut;
    }
  }

  @override
  Future<void> close() => _node.close();
}
