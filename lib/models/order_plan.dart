
import 'menu_item.dart';

// Represents a saved daily order plan
class OrderPlan {
  final int? id;
  final String date;
  final int budgetCents;
  final int totalCents;
  final List<OrderPlanItem> items;

  const OrderPlan({
    this.id,
    required this.date,
    required this.budgetCents,
    required this.totalCents,
    required this.items,
  });

  // Convert the plan into a SQLite record
  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'plan_date': date,
      'budget_cents': budgetCents,
      'total_cents': totalCents,
    };
  }

  // Create an OrderPlan from a database record
  factory OrderPlan.fromMap(
      Map<String, Object?> map, {
        List<OrderPlanItem> items = const [],
      }) {
    return OrderPlan(
      id: map['id'] as int,
      date: map['plan_date'] as String,
      budgetCents: map['budget_cents'] as int,
      totalCents: map['total_cents'] as int,
      items: items,
    );
  }

  String get formattedTotal =>
      '\$${(totalCents / 100).toStringAsFixed(2)}';

  String get formattedBudget =>
      '\$${(budgetCents / 100).toStringAsFixed(2)}';
}

// Represents one item belonging to an order plan
class OrderPlanItem {
  final int? id;
  final int? planId;
  final int? menuItemId;
  final String name;
  final int priceCents;

  const OrderPlanItem({
    this.id,
    this.planId,
    this.menuItemId,
    required this.name,
    required this.priceCents,
  });

  // Create an order item from a selected menu item
  factory OrderPlanItem.fromMenuItem(MenuItem item) {
    return OrderPlanItem(
      menuItemId: item.id,
      name: item.name,
      priceCents: item.priceCents,
    );
  }

  // Convert an order item into a SQLite record
  Map<String, Object?> toMap(int orderPlanId) {
    return {
      'plan_id': orderPlanId,
      'menu_item_id': menuItemId,
      'item_name': name,
      'item_price_cents': priceCents,
    };
  }

  // Convert a SQLite record into an order item
  factory OrderPlanItem.fromMap(
      Map<String, Object?> map,
      ) {
    return OrderPlanItem(
      id: map['id'] as int,
      planId: map['plan_id'] as int,
      menuItemId: map['menu_item_id'] as int?,
      name: map['item_name'] as String,
      priceCents: map['item_price_cents'] as int,
    );
  }

  String get formattedPrice =>
      '\$${(priceCents / 100).toStringAsFixed(2)}';
}
