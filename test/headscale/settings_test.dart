import 'package:flutter_ios_smoke/headscale/headscale_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizes the server and node name for state directory reuse', () {
    final a = HeadscaleSettings.parse(
      serverUrl: ' https://HEADSCALE.example.test:443/ ',
      hostname: '  My-Phone  ',
    );
    final b = HeadscaleSettings.parse(
      serverUrl: 'https://headscale.example.test',
      hostname: 'my-phone',
    );
    expect(a.controlUrl, Uri.parse('https://headscale.example.test'));
    expect(a.hostname, 'my-phone');
    expect(a.profileId, b.profileId);
  });

  test('does not reuse node state across servers or node names', () {
    HeadscaleSettings settings(String url, String name) =>
        HeadscaleSettings.parse(serverUrl: url, hostname: name);
    final a = settings('https://headscale.example.test', 'iphone');
    final otherPort = settings('https://headscale.example.test:444', 'iphone');
    final otherName = settings('https://headscale.example.test', 'iphone-2');
    expect({
      a.profileId,
      otherPort.profileId,
      otherName.profileId,
    }, hasLength(3));
  });

  for (final url in [
    'http://headscale.example.test',
    'https://',
    'https://secret@headscale.example.test',
    'https://headscale.example.test?key=secret',
    'https://headscale.example.test/#private',
    'https://headscale.example.test/not-a-base-url',
  ]) {
    test('rejects an invalid or credential-bearing server URL: $url', () {
      expect(
        () => HeadscaleSettings.parse(serverUrl: url, hostname: 'iphone'),
        throwsFormatException,
      );
    });
  }

  test('rejects a node name that is not a DNS label', () {
    expect(
      () => HeadscaleSettings.parse(
        serverUrl: 'https://headscale.example.test',
        hostname: '../iphone',
      ),
      throwsFormatException,
    );
  });
}
