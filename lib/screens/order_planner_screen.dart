
import 'package:material_ui/material_ui.dart';

import '../database/app_database.dart';
import '../models/menu_item.dart';

// Starbucks theme colours
const Color plannerGreen = Color(0xFF006241);
const Color plannerDarkGreen = Color(0xFF1E3932);
const Color plannerCream = Color(0xFFF7F5EF);
const Color plannerMint = Color(0xFFD4E9E2);

class OrderPlannerScreen extends StatefulWidget {
  const OrderPlannerScreen({super.key});

  @override
  State<OrderPlannerScreen> createState() =>
      _OrderPlannerScreenState();
}

class _OrderPlannerScreenState extends State<OrderPlannerScreen> {
  final TextEditingController budgetController =
  TextEditingController();

  final Map<int, MenuItem> selectedItems = {};

  late Future<List<MenuItem>> menuFuture;
  DateTime selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    menuFuture = AppDatabase.instance.getAllMenuItems();
  }

  @override
  void dispose() {
    budgetController.dispose();
    super.dispose();
  }

  // Convert a dollar amount to integer cents
  int? get budgetCents {
    final value = budgetController.text.trim();

    if (!RegExp(r'^\d+(\.\d{0,2})?$').hasMatch(value)) {
      return null;
    }

    final parts = value.split('.');
    final dollars = int.parse(parts[0]);

    final cents = parts.length == 2
        ? int.parse(parts[1].padRight(2, '0'))
        : 0;

    return dollars * 100 + cents;
  }

  // Calculate the total price of selected items
  int get totalCents {
    return selectedItems.values.fold(
      0,
          (total, item) => total + item.priceCents,
    );
  }

  // Format cents as a dollar amount
  String formatPrice(int cents) {
    return '\$${(cents / 100).toStringAsFixed(2)}';
  }

  // Format the selected order date
  String get formattedDate {
    final year = selectedDate.year;
    final month = selectedDate.month.toString().padLeft(2, '0');
    final day = selectedDate.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  // Show the Android date picker
  Future<void> pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date != null) {
      setState(() {
        selectedDate = date;
      });
    }
  }

  // Display feedback at the bottom of the screen
  void showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  // Keep selected items within the daily budget
  void onBudgetChanged(String value) {
    final currentBudget = budgetCents;

    if (selectedItems.isNotEmpty &&
        totalCents > (currentBudget ?? 0)) {
      setState(() {
        selectedItems.clear();
      });

      showMessage(
        'Selections cleared because the budget was reduced.',
      );
    } else {
      setState(() {});
    }
  }

  // Add or remove an item without exceeding the budget
  void toggleItem(MenuItem item) {
    final id = item.id;

    if (id == null) return;

    if (selectedItems.containsKey(id)) {
      setState(() {
        selectedItems.remove(id);
      });
      return;
    }

    final budget = budgetCents;

    if (budget == null || budget <= 0) {
      showMessage('Enter a valid daily budget first.');
      return;
    }

    if (totalCents + item.priceCents > budget) {
      showMessage(
        'Budget exceeded! This item would put '
            'your order over ${formatPrice(budget)}.',
      );
      return;
    }

    setState(() {
      selectedItems[id] = item;
    });
  }

  @override
  Widget build(BuildContext context) {
    final budget = budgetCents;
    final remaining = (budget ?? 0) - totalCents;

    return Scaffold(
      backgroundColor: plannerCream,
      appBar: AppBar(
        title: const Text('Plan Your Order'),
        backgroundColor: plannerCream,
        foregroundColor: plannerDarkGreen,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Daily order introduction
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: plannerDarkGreen,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.account_balance_wallet,
                  color: Colors.white,
                  size: 30,
                ),
                SizedBox(height: 8),
                Text(
                  'Build Your Daily Order',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Choose a date, set your budget, '
                      'and select your favourite items.',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Date selection
          Card(
            color: Colors.white,
            child: ListTile(
              leading: const Icon(
                Icons.calendar_month,
                color: plannerGreen,
              ),
              title: const Text('Order Date'),
              subtitle: Text(formattedDate),
              trailing: const Icon(Icons.edit_calendar),
              onTap: pickDate,
            ),
          ),

          const SizedBox(height: 12),

          // Daily spending limit
          TextField(
            controller: budgetController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            decoration: InputDecoration(
              labelText: 'Daily Budget',
              hintText: 'Example: 15.00',
              prefixText: '\$ ',
              prefixIcon: const Icon(
                Icons.payments_outlined,
              ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onChanged: onBudgetChanged,
          ),

          const SizedBox(height: 18),

          const Text(
            'Choose Your Items',
            style: TextStyle(
              color: plannerDarkGreen,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          // Load selectable items directly from SQLite
          FutureBuilder<List<MenuItem>>(
            future: menuFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              if (snapshot.hasError) {
                return const Text(
                  'Unable to load menu items.',
                );
              }

              final items = snapshot.data ?? [];

              if (items.isEmpty) {
                return const Text('No menu items available.');
              }

              return Column(
                children: items.map((item) {
                  final selected =
                  selectedItems.containsKey(item.id);

                  return Card(
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 8),
                    child: CheckboxListTile(
                      value: selected,
                      activeColor: plannerGreen,
                      title: Text(
                        item.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${item.category} • ${item.formattedPrice}',
                      ),
                      secondary: const CircleAvatar(
                        backgroundColor: plannerMint,
                        child: Icon(
                          Icons.local_cafe,
                          color: plannerGreen,
                        ),
                      ),
                      onChanged: (_) => toggleItem(item),
                    ),
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 16),

          // Running total and remaining budget
          Card(
            color: plannerMint,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Selected Items: ${selectedItems.length}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Order Total: ${formatPrice(totalCents)}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: plannerDarkGreen,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Remaining Budget: '
                        '${formatPrice(remaining < 0 ? 0 : remaining)}',
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Order saving will be implemented in Step 5
          const Text(
            'Next feature: Save your order plan to SQLite.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.black54,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
