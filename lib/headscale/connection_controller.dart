import 'dart:async';

import 'package:flutter/foundation.dart';

import 'headscale_client.dart';
import 'headscale_settings.dart';

enum ConnectionPhase {
  disconnected,
  connecting,
  connected,
  disconnecting,
  failed,
}

final class ConnectionController extends ChangeNotifier {
  ConnectionController({required this._createSession});

  final HeadscaleSessionFactory _createSession;

  HeadscaleSession? _session;
  var _phase = ConnectionPhase.disconnected;
  var _addresses = const <String>[];
  HeadscaleFailure? _failure;
  var _disposed = false;

  ConnectionPhase get phase => _phase;
  List<String> get addresses => _addresses;
  HeadscaleFailure? get failure => _failure;

  bool get isBusy =>
      _phase == ConnectionPhase.connecting ||
      _phase == ConnectionPhase.disconnecting;
  bool get canConnect => !_disposed && !isBusy && _session == null;
  bool get canDisconnect => !_disposed && !isBusy && _session != null;

  Future<void> connect(HeadscaleSettings settings, {String? authKey}) async {
    if (!canConnect) return;
    _phase = ConnectionPhase.connecting;
    _failure = null;
    notifyListeners();

    try {
      _session = await _createSession(settings, authKey: authKey);
      if (_disposed) return;
      final addresses = await _session!.start(
        timeout: const Duration(seconds: 60),
      );
      if (addresses.isEmpty) throw HeadscaleFailure.connectionFailed;
      _addresses = List.unmodifiable(addresses);
      _phase = ConnectionPhase.connected;
    } catch (error) {
      _addresses = const [];
      _failure = error is HeadscaleFailure
          ? error
          : HeadscaleFailure.connectionFailed;
      try {
        await _closeSession();
      } catch (_) {
        // Keep the handle so a failed close cannot lead to a second active node.
        _failure = HeadscaleFailure.disconnectionFailed;
      }
      _phase = ConnectionPhase.failed;
    } finally {
      await _publishOrClose();
    }
  }

  Future<void> disconnect() async {
    if (!canDisconnect) return;
    _phase = ConnectionPhase.disconnecting;
    _addresses = const [];
    _failure = null;
    notifyListeners();
    try {
      await _closeSession();
      _phase = ConnectionPhase.disconnected;
    } catch (_) {
      _phase = ConnectionPhase.failed;
      _failure = HeadscaleFailure.disconnectionFailed;
    } finally {
      await _publishOrClose();
    }
  }

  Future<void> _closeSession() async {
    await _session?.close();
    _session = null;
  }

  Future<void> _publishOrClose() async {
    if (_disposed) {
      try {
        await _closeSession();
      } catch (_) {
        // Disposal has no UI to report to; never expose native error details.
      }
    } else {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    if (!isBusy) unawaited(_publishOrClose());
    super.dispose();
  }
}
