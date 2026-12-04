import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_ios_smoke/main.dart';

void main() {
  testWidgets('shows the iOS smoke test screen at launch', (tester) async {
    await tester.pumpWidget(const MainApp());

    expect(find.text('Flutter iOS Smoke Test'), findsOneWidget);
  });
}
