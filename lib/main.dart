
import 'package:flutter/material.dart';

// Starbucks-inspired application colours
const Color starbucksGreen = Color(0xFF006241);
const Color darkGreen = Color(0xFF1E3932);
const Color cream = Color(0xFFF7F5EF);
const Color mintGreen = Color(0xFFD4E9E2);

void main() {
  runApp(const StarbucksApp());
}

// Main application and theme configuration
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
          centerTitle: false,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

// Home screen displaying the app overview and menu preview
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Starbucks Planner',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: const Icon(
          Icons.local_cafe,
          color: starbucksGreen,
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

          // Static menu preview; database integration comes next
          const Text(
            'Menu Preview',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: darkGreen,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Sample items and prices',
            style: TextStyle(color: Colors.black54),
          ),

          const SizedBox(height: 12),

          const MenuPreviewItem(
            name: 'Caffè Latte',
            price: '\$5.25',
            icon: Icons.local_cafe,
          ),

          const MenuPreviewItem(
            name: 'Iced Matcha Latte',
            price: '\$6.25',
            icon: Icons.emoji_food_beverage,
          ),

          const MenuPreviewItem(
            name: 'Butter Croissant',
            price: '\$3.75',
            icon: Icons.bakery_dining,
          ),
        ],
      ),
    );
  }
}

// Card explaining a main application feature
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
          child: Icon(icon, color: starbucksGreen),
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

// Displays a sample menu item and its price
class MenuPreviewItem extends StatelessWidget {
  final String name;
  final String price;
  final IconData icon;

  const MenuPreviewItem({
    super.key,
    required this.name,
    required this.price,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          icon,
          color: starbucksGreen,
          size: 30,
        ),
        title: Text(
          name,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: Text(
          price,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: starbucksGreen,
          ),
        ),
      ),
    );
  }
}
