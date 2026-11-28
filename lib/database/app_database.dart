
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/menu_item.dart';
import '../models/order_plan.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static const String databaseName = 'starbucks_planner.db';

  static const String menuTable = 'menu_items';
  static const String orderTable = 'order_plans';
  static const String orderItemsTable = 'order_plan_items';

  Future<Database>? _databaseFuture;

  // Open a shared SQLite database connection
  Future<Database> get database {
    return _databaseFuture ??= _openDatabase();
  }

  // Create or upgrade the database
  Future<Database> _openDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, databaseName);

    return openDatabase(
      path,
      version: 2,

      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },

      onCreate: (db, version) async {
        await _createMenuTable(db);
        await _seedMenuItems(db);
        await _createOrderTables(db);
      },

      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createOrderTables(db);
        }
      },
    );
  }

  // Create the original menu table
  Future<void> _createMenuTable(Database db) async {
    await db.execute('''
      CREATE TABLE $menuTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE COLLATE NOCASE,
        category TEXT NOT NULL,
        price_cents INTEGER NOT NULL
          CHECK (price_cents >= 0)
      )
    ''');
  }

  // Create the order plans and selected items tables
  Future<void> _createOrderTables(Database db) async {
    await db.execute('''
      CREATE TABLE $orderTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        plan_date TEXT NOT NULL UNIQUE,
        budget_cents INTEGER NOT NULL
          CHECK (budget_cents > 0),
        total_cents INTEGER NOT NULL
          CHECK (
            total_cents >= 0 AND
            total_cents <= budget_cents
          ),
        created_utc TEXT NOT NULL
          DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    await db.execute('''
      CREATE TABLE $orderItemsTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        plan_id INTEGER NOT NULL,
        menu_item_id INTEGER,
        item_name TEXT NOT NULL,
        item_price_cents INTEGER NOT NULL
          CHECK (item_price_cents >= 0),
        FOREIGN KEY (plan_id)
          REFERENCES $orderTable(id)
          ON DELETE CASCADE
      )
    ''');
  }

  // Seed the original 20 Starbucks menu items
  Future<void> _seedMenuItems(Database db) async {
    const items = <MenuItem>[
      MenuItem(
        name: 'Caffè Latte',
        category: 'Hot Coffee',
        priceCents: 525,
      ),
      MenuItem(
        name: 'Cappuccino',
        category: 'Hot Coffee',
        priceCents: 495,
      ),
      MenuItem(
        name: 'Caramel Macchiato',
        category: 'Hot Coffee',
        priceCents: 625,
      ),
      MenuItem(
        name: 'Caffè Americano',
        category: 'Hot Coffee',
        priceCents: 395,
      ),
      MenuItem(
        name: 'White Chocolate Mocha',
        category: 'Hot Coffee',
        priceCents: 645,
      ),
      MenuItem(
        name: 'Iced Caffè Latte',
        category: 'Cold Drinks',
        priceCents: 545,
      ),
      MenuItem(
        name: 'Iced Caramel Macchiato',
        category: 'Cold Drinks',
        priceCents: 645,
      ),
      MenuItem(
        name: 'Vanilla Sweet Cream Cold Brew',
        category: 'Cold Drinks',
        priceCents: 575,
      ),
      MenuItem(
        name: 'Caramel Frappuccino',
        category: 'Cold Drinks',
        priceCents: 695,
      ),
      MenuItem(
        name: 'Strawberry Açaí Refresher',
        category: 'Cold Drinks',
        priceCents: 595,
      ),
      MenuItem(
        name: 'Iced Matcha Latte',
        category: 'Tea',
        priceCents: 625,
      ),
      MenuItem(
        name: 'Matcha Latte',
        category: 'Tea',
        priceCents: 595,
      ),
      MenuItem(
        name: 'Chai Tea Latte',
        category: 'Tea',
        priceCents: 565,
      ),
      MenuItem(
        name: 'Iced Chai Tea Latte',
        category: 'Tea',
        priceCents: 595,
      ),
      MenuItem(
        name: 'Butter Croissant',
        category: 'Bakery',
        priceCents: 375,
      ),
      MenuItem(
        name: 'Chocolate Croissant',
        category: 'Bakery',
        priceCents: 425,
      ),
      MenuItem(
        name: 'Blueberry Muffin',
        category: 'Bakery',
        priceCents: 395,
      ),
      MenuItem(
        name: 'Bacon Gouda Sandwich',
        category: 'Food',
        priceCents: 675,
      ),
      MenuItem(
        name: 'Spinach Feta Wrap',
        category: 'Food',
        priceCents: 625,
      ),
      MenuItem(
        name: 'Turkey Pesto Sandwich',
        category: 'Food',
        priceCents: 795,
      ),
    ];

    final batch = db.batch();

    for (final item in items) {
      batch.insert(menuTable, item.toMap());
    }

    await batch.commit(noResult: true);
  }

  // Retrieve all menu items
  Future<List<MenuItem>> getAllMenuItems() async {
    final db = await database;

    final records = await db.query(
      menuTable,
      orderBy: 'category ASC, name ASC',
    );

    return records.map(MenuItem.fromMap).toList();
  }

  // Count saved menu items
  Future<int> getMenuItemCount() async {
    final db = await database;

    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM $menuTable',
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  // Save a daily order and its selected items
  Future<int> saveOrderPlan(OrderPlan plan) async {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$')
        .hasMatch(plan.date)) {
      throw ArgumentError('Invalid order date.');
    }

    if (plan.budgetCents <= 0 || plan.items.isEmpty) {
      throw ArgumentError(
        'Enter a budget and select at least one item.',
      );
    }

    final calculatedTotal = plan.items.fold<int>(
      0,
          (sum, item) => sum + item.priceCents,
    );

    if (plan.items.any((item) => item.priceCents < 0) ||
        calculatedTotal != plan.totalCents ||
        calculatedTotal > plan.budgetCents) {
      throw ArgumentError(
        'The order total is invalid or exceeds the budget.',
      );
    }

    final db = await database;

    // Save the complete order in one transaction
    return db.transaction((txn) async {
      final planId = await txn.insert(
        orderTable,
        plan.toMap(),
      );

      for (final item in plan.items) {
        await txn.insert(
          orderItemsTable,
          item.toMap(planId),
        );
      }

      return planId;
    });
  }

  // Retrieve a saved plan for one date
  Future<OrderPlan?> getOrderPlanByDate(
      String date,
      ) async {
    final db = await database;

    final records = await db.query(
      orderTable,
      where: 'plan_date = ?',
      whereArgs: [date],
      limit: 1,
    );

    if (records.isEmpty) {
      return null;
    }

    return _loadOrderPlan(db, records.first);
  }

  // Retrieve plans ordered by date descending
  Future<List<OrderPlan>> getAllOrderPlans() async {
    final db = await database;

    final records = await db.query(
      orderTable,
      orderBy: 'plan_date DESC',
    );

    final plans = <OrderPlan>[];

    for (final record in records) {
      plans.add(await _loadOrderPlan(db, record));
    }

    return plans;
  }

  // Load an order together with its saved items
  Future<OrderPlan> _loadOrderPlan(
      Database db,
      Map<String, Object?> record,
      ) async {
    final planId = record['id'] as int;

    final itemRecords = await db.query(
      orderItemsTable,
      where: 'plan_id = ?',
      whereArgs: [planId],
      orderBy: 'id ASC',
    );

    final items = itemRecords
        .map(OrderPlanItem.fromMap)
        .toList();

    return OrderPlan.fromMap(
      record,
      items: items,
    );
  }


  // Validate menu item details
  void _validateMenuItem(MenuItem item) {
    if (item.name.trim().isEmpty ||
        item.category.trim().isEmpty ||
        item.priceCents < 0) {
      throw ArgumentError(
        'Enter a valid name, category, and price.',
      );
    }
  }

  // CREATE: Add a new menu item
  Future<int> addMenuItem(MenuItem item) async {
    _validateMenuItem(item);

    final db = await database;

    return db.insert(
      menuTable,
      {
        'name': item.name.trim(),
        'category': item.category.trim(),
        'price_cents': item.priceCents,
      },
    );
  }

  // UPDATE: Edit an existing menu item
  Future<int> updateMenuItem(MenuItem item) async {
    if (item.id == null) {
      throw ArgumentError('Menu item ID is required.');
    }

    _validateMenuItem(item);

    final db = await database;

    return db.update(
      menuTable,
      {
        'name': item.name.trim(),
        'category': item.category.trim(),
        'price_cents': item.priceCents,
      },
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  // DELETE: Remove a menu item
  Future<int> deleteMenuItem(int id) async {
    final db = await database;

    return db.delete(
      menuTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Validate a saved order before updating it
  void _validateOrderUpdate(OrderPlan plan) {
    if (plan.id == null) {
      throw ArgumentError('Order plan ID is required.');
    }

    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$')
        .hasMatch(plan.date)) {
      throw ArgumentError('Invalid order date.');
    }

    if (plan.budgetCents <= 0 || plan.items.isEmpty) {
      throw ArgumentError(
        'Enter a budget and select at least one item.',
      );
    }

    final calculatedTotal = plan.items.fold<int>(
      0,
          (sum, item) => sum + item.priceCents,
    );

    if (plan.items.any((item) => item.priceCents < 0) ||
        calculatedTotal != plan.totalCents ||
        calculatedTotal > plan.budgetCents) {
      throw ArgumentError(
        'Order total must not exceed the budget.',
      );
    }
  }

  // UPDATE: Edit a saved plan and its selected items
  Future<void> updateOrderPlan(OrderPlan plan) async {
    _validateOrderUpdate(plan);

    final db = await database;

    await db.transaction((txn) async {
      // Update the date, budget, and total
      final updatedRows = await txn.update(
        orderTable,
        {
          'plan_date': plan.date,
          'budget_cents': plan.budgetCents,
          'total_cents': plan.totalCents,
        },
        where: 'id = ?',
        whereArgs: [plan.id],
      );

      if (updatedRows == 0) {
        throw StateError('Order plan not found.');
      }

      // Remove the old selected items
      await txn.delete(
        orderItemsTable,
        where: 'plan_id = ?',
        whereArgs: [plan.id],
      );

      // Insert the updated selected items
      for (final item in plan.items) {
        await txn.insert(
          orderItemsTable,
          item.toMap(plan.id!),
        );
      }
    });
  }

  // DELETE: Remove a saved order plan
  Future<int> deleteOrderPlan(int id) async {
    final db = await database;

    // Related order items are deleted automatically
    // through the ON DELETE CASCADE constraint
    return db.delete(
      orderTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }


}
