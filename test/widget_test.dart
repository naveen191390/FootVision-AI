
import 'package:flutter_test/flutter_test.dart';
import 'package:footvision_ai/main.dart';

void main() {
  testWidgets('FootVision AI app loads', (WidgetTester tester) async {
    await tester.pumpWidget(const FootVisionApp());

    expect(find.text('FootVision AI'), findsWidgets);
  });
}
