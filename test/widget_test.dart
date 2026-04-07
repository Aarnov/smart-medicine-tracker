import 'package:flutter_test/flutter_test.dart';
import 'package:smart_medicine_tracker/main.dart'; 

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const SmartMedsApp());

    // Verify that our engine is running
    expect(find.text("Engine Ready. Let's Build."), findsOneWidget);
  });
}