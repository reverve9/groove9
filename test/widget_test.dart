import 'package:flutter_test/flutter_test.dart';

import 'package:groove9/app.dart';

void main() {
  testWidgets('App renders', (WidgetTester tester) async {
    await tester.pumpWidget(const Groove9App());
    expect(find.text('Groove9'), findsOneWidget);
  });
}
