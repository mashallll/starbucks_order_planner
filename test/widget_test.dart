
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:starbucks_order_planner/main.dart';

void main() {
  // Initialize SQLite for Flutter widget tests
  TestWidgetsFlutterBinding.ensureInitialized();

  sqfliteFfiInit();

  // Use SQLite without a background isolate during tests
  databaseFactory = databaseFactoryFfiNoIsolate;

  // Verify the Starbucks Home screen
  testWidgets(
    'Starbucks Home screen displays correctly',
        (WidgetTester tester) async {
      // Launch the application
      await tester.pumpWidget(const StarbucksApp());

      // Allow the SQLite menu to finish loading
      await tester.pumpAndSettle();

      // Verify the application title
      expect(
        find.text('Starbucks Planner'),
        findsOneWidget,
      );

      // Verify the welcome banner
      expect(
        find.text('Your coffee, your budget.'),
        findsOneWidget,
      );

      // Verify the Order Planner navigation button
      expect(
        find.text('Plan My Order'),
        findsOneWidget,
      );
    },
  );
}
