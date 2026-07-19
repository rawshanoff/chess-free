import 'package:flutter_test/flutter_test.dart';
import 'package:chess_free/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ChessFreeApp());
    expect(find.text('Chess Free'), findsOneWidget);
  });
}
