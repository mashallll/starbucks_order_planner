
import 'package:flutter_test/flutter_test.dart';
import 'package:starbucks_order_planner/main.dart';

void main() {
  // Verify that the Starbucks Home screen loads correctly
  testWidgets('Starbucks Home screen displays correctly',
          (WidgetTester tester) async {

        await tester.pumpWidget(const StarbucksApp());

        // Check the app title and welcome banner
        expect(find.text('Starbucks Planner'), findsOneWidget);
        expect(find.text('Your coffee, your budget.'), findsOneWidget);

        // Verify the main features are displayed
        expect(find.text('Set Your Budget'), findsOneWidget);
        expect(find.text('Choose Your Items'), findsOneWidget);
      });
}
