
import 'package:material_ui/material_ui.dart';

import '../database/app_database.dart';
import '../models/menu_item.dart';
import '../models/order_plan.dart';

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
  bool isSaving = false;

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

  // Convert the entered budget into integer cents
  int? get budgetCents {
    final value = budgetController.text.trim();

    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(value)) {
      return null;
    }

    final parts = value.split('.');
    final dollars = int.tryParse(parts[0]);

    if (dollars == null) return null;

    final cents = parts.length == 2
        ? int.tryParse(parts[1].padRight(2, '0'))
        : 0;

    if (cents == null) return null;

    return dollars * 100 + cents;
  }

  // Calculate the cost of all selected items
  int get totalCents {
    return selectedItems.values.fold<int>(
      0,
          (total, item) => total + item.priceCents,
    );
  }

  // Display prices in dollars
  String formatPrice(int cents) {
    return '\$${(cents / 100).toStringAsFixed(2)}';
  }

  // Format the date for SQLite
  String get formattedDate {
    final year = selectedDate.year;
    final month = selectedDate.month.toString().padLeft(2, '0');
    final day = selectedDate.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  // Open the date picker
  Future<void> pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date != null && mounted) {
      setState(() {
        selectedDate = date;
      });
    }
  }

  // Show feedback messages
  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  // Clear selections if the budget becomes insufficient
  void onBudgetChanged(String value) {
    final budget = budgetCents;

    if (selectedItems.isNotEmpty &&
        totalCents > (budget ?? 0)) {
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

  // Select or remove an item while respecting the budget
  void toggleItem(MenuItem item) {
    if (isSaving) return;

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

  // Validate and save the complete order to SQLite
  Future<void> saveOrder() async {
    if (isSaving) return;

    final budget = budgetCents;
    final date = formattedDate;
    final total = totalCents;

    if (budget == null || budget <= 0) {
      showMessage('Please enter a valid daily budget.');
      return;
    }

    if (selectedItems.isEmpty) {
      showMessage('Please select at least one menu item.');
      return;
    }

    if (total > budget) {
      showMessage('Your order exceeds the daily budget.');
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      // Check whether a plan already exists for this date
      final existingPlan =
      await AppDatabase.instance.getOrderPlanByDate(date);

      if (!mounted) return;

      if (existingPlan != null) {
        showMessage(
          'An order plan already exists for $date. '
              'Choose another date.',
        );
        return;
      }

      // Convert selected menu items into saved order items
      final orderItems = selectedItems.values
          .map(OrderPlanItem.fromMenuItem)
          .toList();

      final plan = OrderPlan(
        date: date,
        budgetCents: budget,
        totalCents: total,
        items: orderItems,
      );

      // Save the plan and its items in one transaction
      await AppDatabase.instance.saveOrderPlan(plan);

      if (!mounted) return;

      FocusScope.of(context).unfocus();

      showMessage(
        'Order saved successfully for $date!',
      );

    } catch (error, stackTrace) {
      // Print the actual SQLite error for debugging
      debugPrint('SAVE ORDER ERROR: $error');
      debugPrint('STACK TRACE: $stackTrace');

      if (!mounted) return;

      showMessage('Save failed: $error');

    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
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
          // Order planner introduction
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

          // Order date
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
              onTap: isSaving ? null : pickDate,
            ),
          ),

          const SizedBox(height: 12),

          // Daily spending limit
          TextField(
            controller: budgetController,
            enabled: !isSaving,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            decoration: InputDecoration(
              labelText: 'Daily Budget',
              hintText: 'Example: 15.00',
              prefixText: '\$ ',
              prefixIcon: const Icon(Icons.payments_outlined),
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

          // Load menu items from SQLite
          FutureBuilder<List<MenuItem>>(
            future: menuFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(
                      color: plannerGreen,
                    ),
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
                      onChanged: isSaving
                          ? null
                          : (_) => toggleItem(item),
                    ),
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 16),
        ],
      ),

      // Keep the order summary and Save button visible
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: plannerCream,
            border: Border(
              top: BorderSide(color: plannerMint),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${selectedItems.length} items selected',
                    style: const TextStyle(
                      color: plannerDarkGreen,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Total: ${formatPrice(totalCents)}',
                    style: const TextStyle(
                      color: plannerDarkGreen,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 5),

              Row(
                mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Budget: ${formatPrice(budget ?? 0)}',
                  ),
                  Text(
                    'Remaining: '
                        '${formatPrice(remaining < 0 ? 0 : remaining)}',
                  ),
                ],
              ),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: isSaving ? null : saveOrder,
                  icon: isSaving
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    isSaving ? 'Saving...' : 'Save Order Plan',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: plannerGreen,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
