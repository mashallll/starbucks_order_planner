
import 'package:material_ui/material_ui.dart';

import '../database/app_database.dart';
import '../models/menu_item.dart';
import '../models/order_plan.dart';

// Starbucks theme colours
const Color editGreen = Color(0xFF006241);
const Color editDarkGreen = Color(0xFF1E3932);
const Color editCream = Color(0xFFF7F5EF);
const Color editMint = Color(0xFFD4E9E2);

class EditOrderScreen extends StatefulWidget {
  final OrderPlan plan;

  const EditOrderScreen({
    super.key,
    required this.plan,
  });

  @override
  State<EditOrderScreen> createState() =>
      _EditOrderScreenState();
}

class _EditOrderScreenState extends State<EditOrderScreen> {
  late TextEditingController budgetController;
  late DateTime selectedDate;
  late Future<List<MenuItem>> menuFuture;

  final Map<int, OrderPlanItem> selectedItems = {};
  final List<OrderPlanItem> unlinkedItems = [];

  bool isSaving = false;

  @override
  void initState() {
    super.initState();

    // Load the existing order details
    selectedDate = DateTime.parse(widget.plan.date);

    budgetController = TextEditingController(
      text: (widget.plan.budgetCents / 100).toStringAsFixed(2),
    );

    // Preserve saved item prices while editing
    for (final item in widget.plan.items) {
      if (item.menuItemId == null) {
        unlinkedItems.add(item);
      } else {
        selectedItems[item.menuItemId!] = item;
      }
    }

    menuFuture = AppDatabase.instance.getAllMenuItems();
  }

  @override
  void dispose() {
    budgetController.dispose();
    super.dispose();
  }

  // Convert dollar input to integer cents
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

  // Calculate the updated order total
  int get totalCents {
    final selectedTotal = selectedItems.values.fold<int>(
      0,
          (sum, item) => sum + item.priceCents,
    );

    final unlinkedTotal = unlinkedItems.fold<int>(
      0,
          (sum, item) => sum + item.priceCents,
    );

    return selectedTotal + unlinkedTotal;
  }

  int get selectedCount =>
      selectedItems.length + unlinkedItems.length;

  // Format a price in dollars
  String formatPrice(int cents) {
    return '\$${(cents / 100).toStringAsFixed(2)}';
  }

  // Format a date for SQLite
  String get formattedDate {
    final year = selectedDate.year;
    final month = selectedDate.month.toString().padLeft(2, '0');
    final day = selectedDate.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  // Show a feedback message
  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  // Select a new order date
  Future<void> pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (!mounted || date == null) return;

    setState(() {
      selectedDate = date;
    });
  }

  // Add or remove a menu item
  void toggleItem(MenuItem item) {
    if (isSaving || item.id == null) return;

    final id = item.id!;

    if (selectedItems.containsKey(id)) {
      setState(() {
        selectedItems.remove(id);
      });
      return;
    }

    final budget = budgetCents;

    if (budget == null || budget <= 0) {
      showMessage('Enter a valid budget first.');
      return;
    }

    if (totalCents + item.priceCents > budget) {
      showMessage('This item exceeds your daily budget.');
      return;
    }

    setState(() {
      selectedItems[id] =
          OrderPlanItem.fromMenuItem(item);
    });
  }

  // Save changes to the existing order
  Future<void> updateOrder() async {
    if (isSaving) return;

    final budget = budgetCents;
    final date = formattedDate;

    if (budget == null || budget <= 0) {
      showMessage('Enter a valid daily budget.');
      return;
    }

    if (selectedCount == 0) {
      showMessage('Select at least one item.');
      return;
    }

    if (totalCents > budget) {
      showMessage(
        'Your order exceeds the daily budget.',
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      // Prevent a date conflict with another plan
      final existing =
      await AppDatabase.instance.getOrderPlanByDate(date);

      if (existing != null &&
          existing.id != widget.plan.id) {
        showMessage(
          'Another order already exists for $date.',
        );
        return;
      }

      // Build the updated order with the same ID
      final updatedPlan = OrderPlan(
        id: widget.plan.id,
        date: date,
        budgetCents: budget,
        totalCents: totalCents,
        items: [
          ...selectedItems.values,
          ...unlinkedItems,
        ],
      );

      // Update the order and its items in SQLite
      await AppDatabase.instance.updateOrderPlan(updatedPlan);

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      showMessage('Unable to update this order.');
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
      backgroundColor: editCream,

      appBar: AppBar(
        title: const Text('Edit Order'),
        backgroundColor: editCream,
        foregroundColor: editDarkGreen,
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Editing screen introduction
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: editDarkGreen,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.edit_note,
                  color: Colors.white,
                  size: 32,
                ),
                SizedBox(height: 10),
                Text(
                  'Update Your Order',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Change the date, budget, or '
                      'selected Starbucks items.',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Edit the saved order date
          Card(
            color: Colors.white,
            child: ListTile(
              leading: const Icon(
                Icons.calendar_month,
                color: editGreen,
              ),
              title: const Text('Order Date'),
              subtitle: Text(formattedDate),
              trailing: const Icon(Icons.edit_calendar),
              onTap: isSaving ? null : pickDate,
            ),
          ),

          const SizedBox(height: 12),

          // Edit the saved budget
          TextField(
            controller: budgetController,
            enabled: !isSaving,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            decoration: InputDecoration(
              labelText: 'Daily Budget',
              prefixText: '\$ ',
              prefixIcon: const Icon(Icons.payments_outlined),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),

          const SizedBox(height: 20),

          const Text(
            'Selected Menu Items',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: editDarkGreen,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Unchanged selections retain their saved prices.',
            style: TextStyle(
              color: Colors.black54,
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 12),

          // Load selectable menu items from SQLite
          FutureBuilder<List<MenuItem>>(
            future: menuFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: editGreen,
                  ),
                );
              }

              if (snapshot.hasError) {
                return const Text(
                  'Unable to load menu items.',
                );
              }

              final items = snapshot.data ?? [];
              final availableIds = items
                  .map((item) => item.id)
                  .whereType<int>()
                  .toSet();

              // Include saved items removed from the menu
              final unavailableItems = selectedItems.entries
                  .where((entry) =>
              !availableIds.contains(entry.key))
                  .toList();

              return Column(
                children: [
                  // Current menu items
                  ...items.map((item) {
                    final selected = selectedItems[item.id];
                    final isSelected = selected != null;

                    return Card(
                      color: Colors.white,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: CheckboxListTile(
                        value: isSelected,
                        activeColor: editGreen,
                        title: Text(item.name),
                        subtitle: Text(
                          '${item.category} • '
                              '${isSelected ? selected.formattedPrice : item.formattedPrice}',
                        ),
                        onChanged: isSaving
                            ? null
                            : (_) => toggleItem(item),
                      ),
                    );
                  }),

                  // Keep historical saved items editable
                  ...unavailableItems.map((entry) {
                    final item = entry.value;

                    return Card(
                      color: Colors.white,
                      child: CheckboxListTile(
                        value: true,
                        activeColor: editGreen,
                        title: Text(item.name),
                        subtitle: Text(
                          'No longer on menu • '
                              '${item.formattedPrice}',
                        ),
                        onChanged: isSaving
                            ? null
                            : (_) {
                          setState(() {
                            selectedItems.remove(entry.key);
                          });
                        },
                      ),
                    );
                  }),

                  // Support historical items with no menu ID
                  ...unlinkedItems.map((item) {
                    return Card(
                      color: Colors.white,
                      child: CheckboxListTile(
                        value: true,
                        activeColor: editGreen,
                        title: Text(item.name),
                        subtitle: Text(
                          'Previously saved • '
                              '${item.formattedPrice}',
                        ),
                        onChanged: isSaving
                            ? null
                            : (_) {
                          setState(() {
                            unlinkedItems.remove(item);
                          });
                        },
                      ),
                    );
                  }),
                ],
              );
            },
          ),

          const SizedBox(height: 20),
        ],
      ),

      // Keep order summary and Update button visible
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.all(16),
          color: editCream,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
                children: [
                  Text('$selectedCount items selected'),
                  Text(
                    'Total: ${formatPrice(totalCents)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: editDarkGreen,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 6),

              Row(
                mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
                children: [
                  Text('Budget: ${formatPrice(budget ?? 0)}'),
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
                  onPressed: isSaving ? null : updateOrder,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(
                    isSaving
                        ? 'Updating...'
                        : 'Update Order Plan',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: editGreen,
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
