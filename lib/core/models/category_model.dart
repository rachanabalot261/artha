import 'package:flutter/painting.dart';

/// A category with its picture and its colour in the charts.
class CategoryModel {
  final String name;
  final String icon; // emoji
  final Color color;

  const CategoryModel(this.name, this.icon, this.color);

  static const all = [
    CategoryModel('Food', '🍔', Color(0xFFFF6B8A)),
    CategoryModel('Transport', '🚗', Color(0xFF7C6FCD)),
    CategoryModel('Entertainment', '🎮', Color(0xFFFFB74D)),
    CategoryModel('Shopping', '🛍️', Color(0xFF60B4FF)),
    CategoryModel('Health', '💊', Color(0xFFFF8C69)),
    CategoryModel('Utilities', '💡', Color(0xFF00D4A0)),
    CategoryModel('Education', '📚', Color(0xFFB06FCD)),
    CategoryModel('Rent', '🏠', Color(0xFF4DB6AC)),
    CategoryModel('Subscriptions', '📱', Color(0xFFFFE082)),
    CategoryModel('Income', '💰', Color(0xFF00D4A0)),
    CategoryModel(transfer, '🔄', Color(0xFF8888AA)),
    _other,
  ];

  /// Money moved between the user's own accounts, and paid credit card bills.
  /// The totals leave it out: it is neither income nor spending.
  static const transfer = 'Transfer';

  static const _other = CategoryModel('Other', '📦', Color(0xFF555570));

  static CategoryModel byName(String name) =>
      all.firstWhere((c) => c.name == name, orElse: () => _other);
}
