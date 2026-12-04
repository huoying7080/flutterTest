import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'headscale/connection_controller.dart';
import 'headscale/headscale_client.dart';
import 'headscale/headscale_settings.dart';

void main() => runApp(const MainApp());

class MainApp extends StatelessWidget {
  const MainApp({super.key, this.createSession});

  final HeadscaleSessionFactory? createSession;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Headscale',
    home: _ConnectionPage(
      createSession: createSession ?? LibTailscaleSession.create,
    ),
  );
}

class _ConnectionPage extends StatefulWidget {
  const _ConnectionPage({required this.createSession});

  final HeadscaleSessionFactory createSession;

  @override
  State<_ConnectionPage> createState() => _ConnectionPageState();
}

class _ConnectionPageState extends State<_ConnectionPage> {
  final _form = GlobalKey<FormState>();
  final _url = TextEditingController();
  final _hostname = TextEditingController(text: 'headscale-iphone');
  final _authKey = TextEditingController();
  late final _controller = ConnectionController(
    createSession: widget.createSession,
  );

  @override
  void dispose() {
    _controller.dispose();
    _authKey.dispose();
    _hostname.dispose();
    _url.dispose();
    super.dispose();
  }

  String? _validate(String? value, Object Function(String) parse) {
    try {
      parse(value ?? '');
      return null;
    } on FormatException catch (error) {
      return error.message;
    }
  }

  void _connect() {
    if (!_controller.canConnect || !_form.currentState!.validate()) return;
    final settings = HeadscaleSettings.parse(
      serverUrl: _url.text,
      hostname: _hostname.text,
    );
    final authKey = _authKey.text.trim();
    _authKey.clear();
    FocusScope.of(context).unfocus();
    unawaited(
      _controller.connect(settings, authKey: authKey.isEmpty ? null : authKey),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('连接 Headscale')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, child) => Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('只连接本 App，不改变 iPhone 的系统 VPN。'),
              const SizedBox(height: 20),
              TextFormField(
                controller: _url,
                enabled: _controller.canConnect,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Headscale 地址',
                  hintText: 'https://headscale.example.com',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    _validate(value, HeadscaleSettings.parseControlUrl),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _hostname,
                enabled: _controller.canConnect,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: '节点名称',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    _validate(value, HeadscaleSettings.parseHostname),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _authKey,
                enabled: _controller.canConnect,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(
                  labelText: '预授权密钥（首次连接）',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              if (_controller.canDisconnect ||
                  _controller.phase == ConnectionPhase.disconnecting)
                OutlinedButton(
                  onPressed: _controller.canDisconnect
                      ? _controller.disconnect
                      : null,
                  child: const Text('断开'),
                )
              else
                FilledButton(
                  onPressed: _controller.canConnect ? _connect : null,
                  child: const Text('连接'),
                ),
              const SizedBox(height: 12),
              Semantics(liveRegion: true, child: Text(_status)),
              for (final address in _controller.addresses)
                SelectableText('Tailnet IP：$address'),
            ],
          ),
        ),
      ),
    ),
  );

  String get _status => switch (_controller.phase) {
    ConnectionPhase.disconnected => '未连接',
    ConnectionPhase.connecting => '正在连接…',
    ConnectionPhase.connected => '已连接',
    ConnectionPhase.disconnecting => '正在断开…',
    ConnectionPhase.failed => switch (_controller.failure) {
      HeadscaleFailure.authenticationRequired => '需要重新认证，请输入有效的预授权密钥。',
      HeadscaleFailure.timedOut => '连接超时，请检查服务器地址、网络和预授权密钥。',
      HeadscaleFailure.disconnectionFailed => '未能确认已断开，请重试断开。',
      _ => '连接失败，请检查服务器地址、网络和预授权密钥后重试。',
    },
  };
}
