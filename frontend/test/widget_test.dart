import 'package:flutter_test/flutter_test.dart';

import 'package:lets_know_ai_app/main.dart';

void main() {
  testWidgets('App starts cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const LetsKnowAiApp());
    expect(find.byType(LetsKnowAiApp), findsOneWidget);
  });
}
