import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_ios_smoke/headscale/headscale_client.dart';
import 'package:flutter_ios_smoke/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('opens on the Headscale connection form', (tester) async {
    await tester.pumpWidget(const MainApp());

    expect(find.text('连接 Headscale'), findsOneWidget);
    expect(find.text('Headscale 地址'), findsOneWidget);
    expect(find.text('连接'), findsOneWidget);
  });

  testWidgets(
    'validates the URL, clears the key and displays the connected IP',
    (tester) async {
      final keys = <String?>[];
      final sessions = <_Session>[];
      await tester.pumpWidget(
        MainApp(
          createSession: (settings, {authKey}) async {
            expect(
              settings.controlUrl,
              Uri.parse('https://headscale.example.test'),
            );
            keys.add(authKey);
            final session = _Session();
            sessions.add(session);
            return session;
          },
        ),
      );

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, 'http://headscale.example.test');
      await tester.tap(find.text('连接'));
      await tester.pumpAndSettle();
      expect(keys, isEmpty);
      expect(find.textContaining('请输入有效的 HTTPS'), findsOneWidget);

      await tester.enterText(fields.first, 'https://headscale.example.test');
      final secretField = fields.at(2);
      await tester.enterText(secretField, 'test-key');
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).at(2))
            .obscureText,
        isTrue,
      );
      await tester.tap(find.text('连接'));
      await tester.pumpAndSettle();
      expect(keys, ['test-key']);
      expect(find.text('已连接'), findsOneWidget);
      expect(find.text('Tailnet IP：100.64.0.7'), findsOneWidget);
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).at(2))
            .controller
            .text,
        isEmpty,
      );

      await tester.tap(find.text('断开'));
      await tester.pumpAndSettle();
      expect(sessions.single.closed, isTrue);
      expect(find.text('未连接'), findsOneWidget);
      expect(find.text('Tailnet IP：100.64.0.7'), findsNothing);

      await tester.tap(find.text('连接'));
      await tester.pumpAndSettle();
      expect(keys, ['test-key', null]);
      await tester.tap(find.text('断开'));
      await tester.pumpAndSettle();
    },
  );
}

class _Session implements HeadscaleSession {
  bool closed = false;

  @override
  Future<List<String>> start({required Duration timeout}) async => [
    '100.64.0.7',
  ];

  @override
  Future<void> close() async => closed = true;
}
