import 'dart:async';

import 'package:flutter_ios_smoke/headscale/connection_controller.dart';
import 'package:flutter_ios_smoke/headscale/headscale_client.dart';
import 'package:flutter_ios_smoke/headscale/headscale_settings.dart';
import 'package:flutter_test/flutter_test.dart';

final settings = HeadscaleSettings.parse(
  serverUrl: 'https://headscale.example.test',
  hostname: 'iphone',
);

void main() {
  test(
    'prevents duplicate connection and supports reconnect without a key',
    () async {
      final gate = Completer<List<String>>();
      final first = TestSession(gate.future);
      final second = TestSession(Future.value(['100.64.0.7']));
      final keys = <String?>[];
      final controller = ConnectionController(
        createSession: (_, {authKey}) async {
          keys.add(authKey);
          return keys.length == 1 ? first : second;
        },
      );
      addTearDown(controller.dispose);

      final pending = controller.connect(settings, authKey: 'test-key');
      expect(controller.phase, ConnectionPhase.connecting);
      await controller.connect(settings, authKey: 'unused-test-key');
      expect(keys, ['test-key']);
      gate.complete(['100.64.0.7']);
      await pending;

      expect(first.timeout, const Duration(seconds: 60));
      expect(controller.phase, ConnectionPhase.connected);
      expect(controller.addresses, ['100.64.0.7']);
      await controller.disconnect();
      expect(first.closed, isTrue);
      expect(controller.phase, ConnectionPhase.disconnected);
      expect(controller.addresses, isEmpty);

      await controller.connect(settings);
      expect(keys, ['test-key', null]);
      expect(controller.phase, ConnectionPhase.connected);
      await controller.disconnect();
    },
  );

  for (final failure in [
    HeadscaleFailure.authenticationRequired,
    HeadscaleFailure.timedOut,
  ]) {
    test('closes the session and allows retry after $failure', () async {
      final node = TestSession(null, failure: failure);
      final controller = ConnectionController(
        createSession: (_, {authKey}) async => node,
      );
      addTearDown(controller.dispose);
      await controller.connect(settings);
      expect(node.closed, isTrue);
      expect(controller.phase, ConnectionPhase.failed);
      expect(controller.failure, failure);
      expect(controller.addresses, isEmpty);
      expect(controller.canConnect, isTrue);
    });
  }

  test('never exposes the raw adapter exception', () async {
    final controller = ConnectionController(
      createSession: (_, {authKey}) async {
        throw StateError('server echoed a private key');
      },
    );
    addTearDown(controller.dispose);
    await controller.connect(settings);
    expect(controller.failure, HeadscaleFailure.connectionFailed);
  });

  test('closes a session that finishes starting after disposal', () async {
    final gate = Completer<List<String>>();
    final node = TestSession(gate.future);
    final controller = ConnectionController(
      createSession: (_, {authKey}) async => node,
    );
    final pending = controller.connect(settings);
    await Future<void>.delayed(Duration.zero);
    controller.dispose();
    gate.complete(['100.64.0.7']);
    await pending;
    expect(node.closed, isTrue);
  });
}

class TestSession implements HeadscaleSession {
  TestSession(this.result, {this.failure});

  final Future<List<String>>? result;
  final HeadscaleFailure? failure;
  bool closed = false;
  Duration? timeout;

  @override
  Future<List<String>> start({required Duration timeout}) async {
    this.timeout = timeout;
    if (failure case final failure?) throw failure;
    return result!;
  }

  @override
  Future<void> close() async => closed = true;
}
