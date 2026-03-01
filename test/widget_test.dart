import 'package:flutter_test/flutter_test.dart';
import 'package:flash_thought/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const FlashThoughtApp());
    expect(find.text('Flash Thought'), findsOneWidget);
  });
}
