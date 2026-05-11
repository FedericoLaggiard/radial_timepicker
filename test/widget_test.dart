import 'package:flutter_test/flutter_test.dart';

import 'package:calendar_picker/main.dart';

void main() {
  testWidgets('Renders time arc picker', (WidgetTester tester) async {
    await tester.pumpWidget(const App());
    expect(find.textContaining('Nuovo'), findsOneWidget);
    expect(find.text('Tocca una fascia libera'), findsOneWidget);
  });
}
