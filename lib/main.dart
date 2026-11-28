
import 'package:material_ui/material_ui.dart';

import 'database/app_database.dart';
import 'models/menu_item.dart';
import 'screens/order_planner_screen.dart';
import 'screens/saved_orders_screen.dart';
import 'screens/manage_menu_screen.dart';

// Starbucks theme colours
const Color starbucksGreen = Color(0xFF006241);
const Color darkGreen = Color(0xFF1E3932);
const Color cream = Color(0xFFF7F5EF);
const Color mintGreen = Color(0xFFD4E9E2);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StarbucksApp());
}

// Configure the application theme
class StarbucksApp extends StatelessWidget {
  const StarbucksApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Starbucks Order Planner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: cream,
        colorScheme: ColorScheme.fromSeed(
          seedColor: starbucksGreen,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: cream,
          foregroundColor: darkGreen,
          elevation: 0,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

// Display the Home screen and SQLite menu
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<MenuItem>> menuItemsFuture;

  @override
  void initState() {
    super.initState();
    menuItemsFuture = AppDatabase.instance.getAllMenuItems();
  }

  // Reload menu items from SQLite
  void refreshMenu() {
    setState(() {
      menuItemsFuture = AppDatabase.instance.getAllMenuItems();
    });
  }

  // Open the daily Order Planner
  void openOrderPlanner() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const OrderPlannerScreen(),
      ),
    );
  }

  // Open Saved Orders and date search
  void openSavedOrders() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SavedOrdersScreen(),
      ),
    );
  }

  // Open menu management and refresh on return
  Future<void> openManageMenu() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ManageMenuScreen(),
      ),
    );

    if (!mounted) return;

    refreshMenu();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const Icon(
          Icons.local_cafe,
          color: starbucksGreen,
        ),
        title: const Text(
          'Starbucks Planner',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Welcome banner
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: darkGreen,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.coffee,
                  color: Colors.white,
                  size: 38,
                ),
                SizedBox(height: 16),
                Text(
                  'Your coffee, your budget.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'Plan your favourite Starbucks orders '
                      'while staying within your daily budget.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Open the Order Planner
          SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton.icon(
              onPressed: openOrderPlanner,
              icon: const Icon(Icons.add_shopping_cart),
              label: const Text(
                'Plan My Order',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: starbucksGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Open Saved Orders
          SizedBox(
            width: double.infinity,
            height: 54,
            child: OutlinedButton.icon(
              onPressed: openSavedOrders,
              icon: const Icon(Icons.receipt_long),
              label: const Text(
                'View Saved Orders',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: starbucksGreen,
                backgroundColor: Colors.white,
                side: const BorderSide(
                  color: starbucksGreen,
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Open Manage Menu
          SizedBox(
            width: double.infinity,
            height: 54,
            child: OutlinedButton.icon(
              onPressed: openManageMenu,
              icon: const Icon(Icons.edit_note),
              label: const Text(
                'Manage Menu',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: starbucksGreen,
                backgroundColor: Colors.white,
                side: const BorderSide(
                  color: starbucksGreen,
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),

          const SizedBox(height: 26),

          // Application overview
          const Text(
            'How It Works',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: darkGreen,
            ),
          ),

          const SizedBox(height: 12),

          const FeatureCard(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Set Your Budget',
            description: 'Choose your daily spending limit.',
          ),

          const FeatureCard(
            icon: Icons.restaurant_menu,
            title: 'Choose Your Items',
            description: 'Build an order within your budget.',
          ),

          const FeatureCard(
            icon: Icons.calendar_month,
            title: 'Save Your Plans',
            description: 'View your orders by date.',
          ),

          const SizedBox(height: 26),

          // Display menu items stored in SQLite
          FutureBuilder<List<MenuItem>>(
            future: menuItemsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(
                      color: starbucksGreen,
                    ),
                  ),
                );
              }

              if (snapshot.hasError) {
                return Column(
                  children: [
                    const Text(
                      'Unable to load menu items.',
                      style: TextStyle(color: Colors.red),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                    TextButton(
                      onPressed: refreshMenu,
                      child: const Text('Try Again'),
                    ),
                  ],
                );
              }

              final items = snapshot.data ?? [];

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Menu heading and item count
                  Row(
                    mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Starbucks Menu',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: darkGreen,
                        ),
                      ),
                      Text(
                        '${items.length} items',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: starbucksGreen,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  const Text(
                    'Menu items loaded from SQLite',
                    style: TextStyle(
                      color: Colors.black54,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Display each menu item
                  if (items.isEmpty)
                    const Text('No menu items available.')
                  else
                    ...items.map(
                          (item) => MenuPreviewItem(item: item),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

// Display an application feature
class FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const FeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          backgroundColor: mintGreen,
          child: Icon(
            icon,
            color: starbucksGreen,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: darkGreen,
          ),
        ),
        subtitle: Text(description),
      ),
    );
  }
}

// Display a menu item retrieved from SQLite
class MenuPreviewItem extends StatelessWidget {
  final MenuItem item;

  const MenuPreviewItem({
    super.key,
    required this.item,
  });

  // Choose an icon based on the menu category
  IconData get categoryIcon {
    switch (item.category) {
      case 'Hot Coffee':
        return Icons.local_cafe;
      case 'Cold Drinks':
        return Icons.local_drink;
      case 'Tea':
        return Icons.emoji_food_beverage;
      case 'Bakery':
        return Icons.bakery_dining;
      case 'Food':
        return Icons.lunch_dining;
      default:
        return Icons.restaurant;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 6,
        ),
        leading: CircleAvatar(
          backgroundColor: mintGreen,
          child: Icon(
            categoryIcon,
            color: starbucksGreen,
          ),
        ),
        title: Text(
          item.name,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: darkGreen,
          ),
        ),
        subtitle: Text(
          item.category,
          style: const TextStyle(fontSize: 12),
        ),
        trailing: Text(
          item.formattedPrice,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: starbucksGreen,
            fontSize: 15,
          ),
        ),
      ),
    );
  }
}
