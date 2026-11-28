
import 'package:material_ui/material_ui.dart';

import '../database/app_database.dart';
import '../models/order_plan.dart';
import 'edit_order_screen.dart';

// Starbucks theme colours
const Color savedGreen = Color(0xFF006241);
const Color savedDarkGreen = Color(0xFF1E3932);
const Color savedCream = Color(0xFFF7F5EF);
const Color savedMint = Color(0xFFD4E9E2);

class SavedOrdersScreen extends StatefulWidget {
  const SavedOrdersScreen({super.key});

  @override
  State<SavedOrdersScreen> createState() =>
      _SavedOrdersScreenState();
}

class _SavedOrdersScreenState extends State<SavedOrdersScreen> {
  late Future<List<OrderPlan>> ordersFuture;

  DateTime selectedDate = DateTime.now();

  OrderPlan? searchedPlan;
  bool hasSearched = false;
  bool isSearching = false;
  String? searchError;

  @override
  void initState() {
    super.initState();
    loadOrders();
  }

  // Load all saved orders from SQLite
  void loadOrders() {
    ordersFuture = AppDatabase.instance.getAllOrderPlans();
  }

  // Format dates for database queries
  String get formattedDate {
    final year = selectedDate.year;
    final month = selectedDate.month.toString().padLeft(2, '0');
    final day = selectedDate.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  // Display feedback to the user
  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  // Select a date to search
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
      searchedPlan = null;
      hasSearched = false;
      searchError = null;
    });
  }

  // Find a saved order by date
  Future<void> searchOrder() async {
    if (isSearching) return;

    final date = formattedDate;

    setState(() {
      isSearching = true;
      hasSearched = false;
      searchError = null;
    });

    try {
      final plan =
      await AppDatabase.instance.getOrderPlanByDate(date);

      if (!mounted) return;

      setState(() {
        searchedPlan = plan;
        hasSearched = true;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        searchedPlan = null;
        hasSearched = true;
        searchError = 'Unable to search saved orders.';
      });
    } finally {
      if (mounted) {
        setState(() {
          isSearching = false;
        });
      }
    }
  }

  // Refresh the order list and current search result
  Future<void> refreshOrders() async {
    setState(() {
      loadOrders();
    });

    if (hasSearched) {
      await searchOrder();
    }
  }

  // Open the Edit Order screen
  Future<void> editOrder(OrderPlan plan) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => EditOrderScreen(plan: plan),
      ),
    );

    if (!mounted || updated != true) return;

    // Reload saved orders after editing
    await refreshOrders();

    if (!mounted) return;

    showMessage('Order updated successfully!');
  }

  // Confirm and delete an existing order
  Future<void> deleteOrder(OrderPlan plan) async {
    if (plan.id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Order?'),
        content: Text(
          'Are you sure you want to delete '
              'the order for ${plan.date}?\n\n'
              'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    try {
      // Remove the selected order from SQLite
      final deletedRows =
      await AppDatabase.instance.deleteOrderPlan(plan.id!);

      if (!mounted) return;

      if (deletedRows == 0) {
        showMessage('Order could not be found.');
        return;
      }

      // Refresh the displayed order history
      await refreshOrders();

      if (!mounted) return;

      showMessage('Order deleted successfully!');
    } catch (error) {
      showMessage('Unable to delete this order.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: savedCream,

      appBar: AppBar(
        title: const Text('Saved Orders'),
        backgroundColor: savedCream,
        foregroundColor: savedDarkGreen,
        actions: [
          IconButton(
            tooltip: 'Refresh orders',
            onPressed: refreshOrders,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Screen introduction
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: savedDarkGreen,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.receipt_long,
                  color: Colors.white,
                  size: 32,
                ),
                SizedBox(height: 10),
                Text(
                  'Your Order History',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Search, edit, or delete your '
                      'saved Starbucks orders.',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          const Text(
            'Find an Order',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: savedDarkGreen,
            ),
          ),

          const SizedBox(height: 10),

          // Date picker for searching
          Card(
            color: Colors.white,
            child: ListTile(
              leading: const Icon(
                Icons.calendar_month,
                color: savedGreen,
              ),
              title: const Text('Select Date'),
              subtitle: Text(formattedDate),
              trailing: const Icon(Icons.edit_calendar),
              onTap: isSearching ? null : pickDate,
            ),
          ),

          const SizedBox(height: 10),

          // Search button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton.icon(
              onPressed: isSearching ? null : searchOrder,
              icon: const Icon(Icons.search),
              label: Text(
                isSearching ? 'Searching...' : 'Find Order',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: savedGreen,
                foregroundColor: Colors.white,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Display the search result
          if (searchError != null)
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  searchError!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            )
          else if (hasSearched && searchedPlan == null)
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    const Icon(
                      Icons.search_off,
                      size: 36,
                      color: savedGreen,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No order plan found for $formattedDate',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: savedDarkGreen,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (searchedPlan != null) ...[
              const Text(
                'Search Result',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: savedDarkGreen,
                ),
              ),
              const SizedBox(height: 8),

              SavedOrderCard(
                plan: searchedPlan!,
                initiallyExpanded: true,
                onEdit: () => editOrder(searchedPlan!),
                onDelete: () => deleteOrder(searchedPlan!),
              ),
            ],

          const SizedBox(height: 26),

          // Display all saved plans
          const Text(
            'All Saved Plans',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: savedDarkGreen,
            ),
          ),

          const SizedBox(height: 4),

          const Text(
            'Newest dates first',
            style: TextStyle(color: Colors.black54),
          ),

          const SizedBox(height: 12),

          FutureBuilder<List<OrderPlan>>(
            future: ordersFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(
                      color: savedGreen,
                    ),
                  ),
                );
              }

              if (snapshot.hasError) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Unable to load saved orders.',
                    ),
                  ),
                );
              }

              final plans = snapshot.data ?? [];

              if (plans.isEmpty) {
                return const Card(
                  color: Colors.white,
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'No saved orders yet. '
                          'Create your first order plan!',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              // Display each saved order with CRUD actions
              return Column(
                children: plans.map((plan) {
                  return SavedOrderCard(
                    plan: plan,
                    onEdit: () => editOrder(plan),
                    onDelete: () => deleteOrder(plan),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

// Display an expandable saved order with Edit/Delete
class SavedOrderCard extends StatelessWidget {
  final OrderPlan plan;
  final bool initiallyExpanded;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const SavedOrderCard({
    super.key,
    required this.plan,
    required this.onEdit,
    required this.onDelete,
    this.initiallyExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),

      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,

        leading: const CircleAvatar(
          backgroundColor: savedMint,
          child: Icon(
            Icons.receipt,
            color: savedGreen,
          ),
        ),

        title: Text(
          plan.date,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: savedDarkGreen,
          ),
        ),

        subtitle: Text(
          '${plan.items.length} items • '
              '${plan.formattedTotal}',
        ),

        children: [
          const Divider(),

          // Display budget and total
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Daily Budget'),
                    Text(plan.formattedBudget),
                  ],
                ),

                const SizedBox(height: 8),

                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Order Total',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      plan.formattedTotal,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: savedGreen,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(),

          // List the saved items
          ...plan.items.map(
                (item) => ListTile(
              dense: true,
              title: Text(item.name),
              trailing: Text(item.formattedPrice),
            ),
          ),

          const Divider(),

          // Edit and Delete buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(
              12, 4, 12, 12,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: savedGreen,
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
