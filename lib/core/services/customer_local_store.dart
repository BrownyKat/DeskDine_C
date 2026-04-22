import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../models/submitted_order.dart';

abstract class CustomerLocalStore {
  Future<Set<String>> readFavoriteMealIds();
  Future<void> saveFavoriteMealIds(Set<String> ids);
  Future<List<SubmittedOrder>> readOrderHistory();
  Future<void> saveOrderHistory(List<SubmittedOrder> orders);
}

class SharedPreferencesCustomerLocalStore implements CustomerLocalStore {
  static const String _favoriteMealsKey = 'deskdine_favorite_meals';
  static const String _orderHistoryKey = 'deskdine_customer_order_history';

  @override
  Future<Set<String>> readFavoriteMealIds() async {
    final prefs = await SharedPreferences.getInstance();
    final values = prefs.getStringList(_favoriteMealsKey) ?? const <String>[];
    return values.toSet();
  }

  @override
  Future<void> saveFavoriteMealIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoriteMealsKey, ids.toList()..sort());
  }

  @override
  Future<List<SubmittedOrder>> readOrderHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_orderHistoryKey);
    if (raw == null || raw.isEmpty) {
      return <SubmittedOrder>[];
    }

    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((item) => SubmittedOrder.fromMap(item as Map<String, dynamic>))
          .toList(growable: false);
    } catch (_) {
      return <SubmittedOrder>[];
    }
  }

  @override
  Future<void> saveOrderHistory(List<SubmittedOrder> orders) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = orders
        .map((order) => order.toMap())
        .toList(growable: false);
    await prefs.setString(_orderHistoryKey, jsonEncode(payload));
  }
}
