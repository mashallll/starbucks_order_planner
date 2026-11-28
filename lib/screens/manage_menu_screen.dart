
import 'package:material_ui/material_ui.dart';

import '../database/app_database.dart';
import '../models/menu_item.dart';

// Starbucks theme colours
const Color menuGreen = Color(0xFF006241);
const Color menuDarkGreen = Color(0xFF1E3932);
const Color menuCream = Color(0xFFF7F5EF);
const Color menuMint = Color(0xFFD4E9E2);

// Available menu categories
const List<String> menuCategories = [
  'Hot Coffee',
  'Cold Drinks',
  'Tea',
  'Bakery',
  'Food',
];

class ManageMenuScreen extends StatefulWidget {
  const ManageMenuScreen({super.key});

  @override
  State<ManageMenuScreen> createState() =>
      _ManageMenuScreenState();
}

class _ManageMenuScreenState extends State<ManageMenuScreen> {
  late Future<List<MenuItem>> menuFuture;

  @override
  void initState() {
    super.initState();
    loadMenu();
  }

  // Read menu items from SQLite
  void loadMenu() {
    menuFuture = AppDatabase.instance.getAllMenuItems();
  }

  // Refresh the menu after a database change
  void refreshMenu() {
    setState(() {
      loadMenu();
    });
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

  // Open the Add or Edit dialog
  Future<void> openItemDialog({MenuItem? item}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => MenuItemDialog(item: item),
    );

    if (!mounted || saved != true) return;

    refreshMenu();

    showMessage(
      item == null
          ? 'Menu item added successfully!'
          : 'Menu item updated successfully!',
    );
  }

  // Confirm before deleting a menu item
  Future<void> deleteItem(MenuItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Menu Item?'),
        content: Text(
          'Are you sure you want to delete "${item.name}"?',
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

    if (confirmed != true || item.id == null) return;

    try {
      await AppDatabase.instance.deleteMenuItem(item.id!);

      if (!mounted) return;

      refreshMenu();
      showMessage('Menu item deleted successfully!');
    } catch (error) {
      showMessage('Unable to delete this menu item.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: menuCream,

      appBar: AppBar(
        title: const Text('Manage Menu'),
        backgroundColor: menuCream,
        foregroundColor: menuDarkGreen,
        actions: [
          IconButton(
            tooltip: 'Refresh menu',
            onPressed: refreshMenu,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      // Add a new menu item
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openItemDialog(),
        backgroundColor: menuGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Item'),
      ),

      body: FutureBuilder<List<MenuItem>>(
        future: menuFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: menuGreen,
              ),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load menu items.'),
            );
          }

          final items = snapshot.data ?? [];

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              16, 16, 16, 90,
            ),
            children: [
              // Screen introduction
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: menuDarkGreen,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.restaurant_menu,
                      color: Colors.white,
                      size: 32,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Manage Starbucks Menu',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Add new items, update prices, '
                          'or remove existing items.',
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // Menu item count
              Row(
                mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Menu Items',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: menuDarkGreen,
                    ),
                  ),
                  Text(
                    '${items.length} items',
                    style: const TextStyle(
                      color: menuGreen,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              if (items.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'No menu items found. Add your first item!',
                    ),
                  ),
                ),

              // Display editable menu items
              ...items.map(
                    (item) => Card(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    contentPadding:
                    const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    leading: const CircleAvatar(
                      backgroundColor: menuMint,
                      child: Icon(
                        Icons.local_cafe,
                        color: menuGreen,
                      ),
                    ),
                    title: Text(
                      item.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      '${item.category}\n${item.formattedPrice}',
                    ),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Edit this item
                        IconButton(
                          tooltip: 'Edit ${item.name}',
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: menuGreen,
                          ),
                          onPressed: () =>
                              openItemDialog(item: item),
                        ),

                        // Delete this item
                        IconButton(
                          tooltip: 'Delete ${item.name}',
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
                          onPressed: () => deleteItem(item),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// Dialog used for both creating and editing menu items
class MenuItemDialog extends StatefulWidget {
  final MenuItem? item;

  const MenuItemDialog({
    super.key,
    this.item,
  });

  @override
  State<MenuItemDialog> createState() =>
      _MenuItemDialogState();
}

class _MenuItemDialogState extends State<MenuItemDialog> {
  late TextEditingController nameController;
  late TextEditingController priceController;

  late String selectedCategory;

  bool isSaving = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(
      text: widget.item?.name ?? '',
    );

    priceController = TextEditingController(
      text: widget.item == null
          ? ''
          : (widget.item!.priceCents / 100)
          .toStringAsFixed(2),
    );

    selectedCategory =
        widget.item?.category ?? menuCategories.first;
  }

  @override
  void dispose() {
    nameController.dispose();
    priceController.dispose();
    super.dispose();
  }

  // Convert a valid dollar input into cents
  int? parsePrice(String input) {
    final value = input.trim();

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

  // Validate and save the menu item
  Future<void> saveItem() async {
    if (isSaving) return;

    final name = nameController.text.trim();
    final priceCents = parsePrice(priceController.text);

    if (name.isEmpty || priceCents == null) {
      setState(() {
        errorMessage =
        'Enter an item name and a valid price.';
      });
      return;
    }

    setState(() {
      isSaving = true;
      errorMessage = null;
    });

    try {
      final item = MenuItem(
        id: widget.item?.id,
        name: name,
        category: selectedCategory,
        priceCents: priceCents,
      );

      if (widget.item == null) {
        await AppDatabase.instance.addMenuItem(item);
      } else {
        await AppDatabase.instance.updateMenuItem(item);
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage =
        'Unable to save. The name may already exist.';
        isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.item == null
            ? 'Add Menu Item'
            : 'Edit Menu Item',
      ),

      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Item name
            TextField(
              controller: nameController,
              enabled: !isSaving,
              decoration: const InputDecoration(
                labelText: 'Item Name',
                hintText: 'Example: Vanilla Latte',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 16),

            // Item category
            const Text(
              'Category',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: menuCategories.map((category) {
                return ChoiceChip(
                  label: Text(category),
                  selected: selectedCategory == category,
                  selectedColor: menuMint,
                  onSelected: isSaving
                      ? null
                      : (selected) {
                    if (selected) {
                      setState(() {
                        selectedCategory = category;
                      });
                    }
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 16),

            // Item price
            TextField(
              controller: priceController,
              enabled: !isSaving,
              keyboardType:
              const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Price (\$)',
                hintText: 'Example: 5.95',
                border: OutlineInputBorder(),
              ),
            ),

            // Validation or database feedback
            if (errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                errorMessage!,
                style: const TextStyle(
                  color: Colors.red,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),

      actions: [
        TextButton(
          onPressed: isSaving
              ? null
              : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),

        FilledButton(
          onPressed: isSaving ? null : saveItem,
          style: FilledButton.styleFrom(
            backgroundColor: menuGreen,
            foregroundColor: Colors.white,
          ),
          child: Text(
            isSaving ? 'Saving...' : 'Save Item',
          ),
        ),
      ],
    );
  }
}
