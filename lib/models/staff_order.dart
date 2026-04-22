import 'daily_menu.dart';
import 'meal.dart';
import 'shop_section.dart';

class StaffOrder {
  const StaffOrder({
    required this.id,
    required this.userId,
    required this.menuId,
    required this.menuItemId,
    required this.date,
    required this.ulamQuantity,
    required this.riceQuantity,
    required this.paymentMethod,
    required this.notes,
    required this.status,
    required this.createdAt,
    this.meal,
    this.menu,
  });

  final String id;
  final String userId;
  final String menuId;
  final String menuItemId;
  final DateTime date;
  final int ulamQuantity;
  final int riceQuantity;
  final String paymentMethod;
  final String notes;
  final String status;
  final DateTime createdAt;
  final Meal? meal;
  final DailyMenu? menu;

  double get total => (meal?.price ?? 0) * ulamQuantity;

  factory StaffOrder.fromMap(Map<String, dynamic> map) {
    return StaffOrder(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      menuId: map['menu_id'] as String,
      menuItemId: map['menu_item_id'] as String,
      date: DateTime.parse(map['date'] as String),
      ulamQuantity: map['ulam_quantity'] as int? ?? 1,
      riceQuantity: map['rice_quantity'] as int? ?? 1,
      paymentMethod: map['payment_method'] as String? ?? 'cash',
      notes: map['notes'] as String? ?? '',
      status: map['status'] as String? ?? 'pending',
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
      meal: map['menu_items'] is Map<String, dynamic>
          ? Meal.fromMap(
              map['menu_items'] as Map<String, dynamic>,
              shop: ShopSection.dailyMenu,
            )
          : null,
      menu: map['daily_menus'] is Map<String, dynamic>
          ? DailyMenu.fromMap(<String, dynamic>{
              ...map['daily_menus'] as Map<String, dynamic>,
              'menu_items': const <dynamic>[],
            })
          : null,
    );
  }
}
