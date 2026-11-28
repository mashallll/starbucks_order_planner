
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/menu_item.dart';

class AppDatabase {
  AppDatabase._();

  // Single database instance shared across the app
  static final AppDatabase instance = AppDatabase._();

  static const String databaseName = 'starbucks_planner.db';
  static const String menuTable = 'menu_items';

  Future<Database>? _databaseFuture;

  // Open the database when first needed
  Future<Database> get database {
    return _databaseFuture ??= _openDatabase();
  }

  // Create or open the local SQLite database
  Future<Database> _openDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, databaseName);

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await _createMenuTable(db);
        await _seedMenuItems(db);
      },
    );
  }

  // Define the menu items table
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

  // Add 20 initial Starbucks menu items
  Future<void> _seedMenuItems(Database db) async {
    const items = <MenuItem>[
      // Hot coffee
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

      // Cold drinks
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

      // Tea and matcha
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

      // Bakery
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

      // Breakfast and sandwiches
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

    // Insert all starter items in one batch
    final batch = db.batch();

    for (final item in items) {
      batch.insert(menuTable, item.toMap());
    }

    await batch.commit(noResult: true);
  }

  // Retrieve all menu items, sorted by category and name
  Future<List<MenuItem>> getAllMenuItems() async {
    final db = await database;

    final records = await db.query(
      menuTable,
      orderBy: 'category ASC, name ASC',
    );

    return records.map(MenuItem.fromMap).toList();
  }

  // Count the number of menu items
  Future<int> getMenuItemCount() async {
    final db = await database;

    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM $menuTable',
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }
}
