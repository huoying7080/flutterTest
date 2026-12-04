import 'dart:convert';

import 'package:crypto/crypto.dart';

final class HeadscaleSettings {
  const HeadscaleSettings._(this.controlUrl, this.hostname);

  final Uri controlUrl;
  final String hostname;

  static final _hostnamePattern = RegExp(
    r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$',
  );

  static Uri parseControlUrl(String input) {
    final uri = Uri.tryParse(input.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.authority.contains('@') ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != '/') ||
        uri.port < 1 ||
        uri.port > 65535) {
      throw const FormatException('请输入有效的 HTTPS 服务地址，不含路径、查询或凭据。');
    }
    return Uri(scheme: 'https', host: uri.host, port: uri.port);
  }

  static String parseHostname(String input) {
    final name = input.trim().toLowerCase();
    if (!_hostnamePattern.hasMatch(name)) {
      throw const FormatException('节点名须为 1–63 个字母、数字或连字符，不能以连字符开头或结尾。');
    }
    return name;
  }

  factory HeadscaleSettings.parse({
    required String serverUrl,
    required String hostname,
  }) =>
      HeadscaleSettings._(parseControlUrl(serverUrl), parseHostname(hostname));

  // A different server or node name must never load another profile's keys.
  String get profileId =>
      sha256.convert(utf8.encode('$controlUrl\n$hostname')).toString();
}
