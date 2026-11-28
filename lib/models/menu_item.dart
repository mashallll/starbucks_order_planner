
class MenuItem {
  final int? id;
  final String name;
  final String category;
  final int priceCents;

  // Represents one food or drink item
  const MenuItem({
    this.id,
    required this.name,
    required this.category,
    required this.priceCents,
  });

  // Convert a menu item into a SQLite record
  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'category': category,
      'price_cents': priceCents,
    };
  }

  // Convert a SQLite record into a MenuItem object
  factory MenuItem.fromMap(Map<String, Object?> map) {
    return MenuItem(
      id: map['id'] as int,
      name: map['name'] as String,
      category: map['category'] as String,
      priceCents: map['price_cents'] as int,
    );
  }

  // Format the price for display
  String get formattedPrice {
    return '\$${(priceCents / 100).toStringAsFixed(2)}';
  }
}
