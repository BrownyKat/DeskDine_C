import 'meal.dart';
import 'shop_section.dart';

class DailyMenu {
  const DailyMenu({
    required this.id,
    required this.date,
    required this.deadline,
    required this.isActive,
    required this.meals,
  });

  final String id;
  final DateTime date;
  final String deadline;
  final bool isActive;
  final List<Meal> meals;

  DateTime get deadlineAt =>
      DateTime.parse('${date.toIso8601String().split('T').first}T$deadline');

  factory DailyMenu.fromMap(Map<String, dynamic> map) {
    final mealRows = map['menu_items'] as List<dynamic>? ?? <dynamic>[];
    return DailyMenu(
      id: map['id'] as String,
      date: DateTime.parse(map['date'] as String),
      deadline: map['deadline'] as String? ?? '11:00:00',
      isActive: map['is_active'] as bool? ?? true,
      meals: mealRows
          .map(
            (item) => Meal.fromMap(
              item as Map<String, dynamic>,
              shop: ShopSection.dailyMenu,
            ),
          )
          .toList(growable: false),
    );
  }
}
