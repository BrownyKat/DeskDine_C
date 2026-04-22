import 'dart:collection';
import 'dart:convert';

import 'package:supabase/supabase.dart';

import '../../core/config/app_config.dart';
import '../../models/cart_item.dart';
import '../../models/customer_profile.dart';
import '../../models/daily_menu.dart';
import '../../models/meal.dart';
import '../../models/shop_section.dart';
import '../../models/submitted_order.dart';

abstract class DeskDineRepository {
  Future<void> initialize();
  Future<void> verifyConnection();
  Future<int> fetchTodayOrderCount();
  Future<DailyMenu?> fetchTodayMenu();
  Future<List<Meal>> fetchCafeMenu();
  Future<CustomerProfile> upsertCustomerProfile({
    required String name,
    required String email,
    required String phone,
  });
  Future<List<SubmittedOrder>> fetchCustomerOrderHistory(String customerId);
  Future<SubmittedOrder> submitCustomerOrder({
    required String customerId,
    required List<CartItem> items,
    required String paymentMethod,
  });
}

class SupabaseDeskDineRepository implements DeskDineRepository {
  static const String _orderMetadataPrefix = 'DDMETA:';
  static const String _cafeMirrorMarker = '__DESKDINE_CAFE_MIRROR__:';

  bool _initialized = false;
  SupabaseClient? _supabaseClient;

  SupabaseClient get _client {
    final client = _supabaseClient;
    if (client == null) {
      throw StateError('Supabase client accessed before initialization.');
    }
    return client;
  }

  @override
  Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    final config = await AppConfig.load();

    _supabaseClient = SupabaseClient(
      config.supabaseUrl,
      config.supabaseAnonKey,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );

    _initialized = true;
  }

  @override
  Future<void> verifyConnection() async {
    await _client.from('daily_menus').select('id').limit(1);
    await _client.from('menu_items').select('id').limit(1);
    await _client.from('cafe_menu_items').select('id').limit(1);
    await _client.from('users').select('id').limit(1);
    await _client.from('orders').select('id').limit(1);
  }

  @override
  Future<DailyMenu?> fetchTodayMenu() async {
    final dateString = _asDate(DateTime.now());
    final data = await _client
        .from('daily_menus')
        .select('id, date, deadline, is_active, menu_items(*)')
        .eq('date', dateString)
        .eq('is_active', true)
        .maybeSingle();

    if (data == null) {
      return null;
    }

    final menuItems =
        (data['menu_items'] as List<dynamic>? ?? const <dynamic>[])
            .where((item) {
              final row = item as Map<String, dynamic>;
              final description = row['description'] as String? ?? '';
              return !description.startsWith(_cafeMirrorMarker);
            })
            .toList(growable: false);

    return DailyMenu.fromMap(<String, dynamic>{
      ...data,
      'menu_items': menuItems,
    });
  }

  @override
  Future<List<Meal>> fetchCafeMenu() async {
    final rows = await _client
        .from('cafe_menu_items')
        .select('*')
        .eq('is_available', true)
        .order('created_at');

    return rows
        .map((row) => Meal.fromMap(row, shop: ShopSection.makerspaceCafe))
        .toList(growable: false);
  }

  @override
  Future<int> fetchTodayOrderCount() async {
    final rows = await _client
        .from('orders')
        .select('id, notes')
        .eq('date', _asDate(DateTime.now()))
        .order('created_at', ascending: false);

    final batchIds = <String>{};
    for (final row in rows) {
      final orderRow = row as Map<String, dynamic>;
      batchIds.add(_extractBatchId(orderRow));
    }
    return batchIds.length;
  }

  @override
  Future<CustomerProfile> upsertCustomerProfile({
    required String name,
    required String email,
    required String phone,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedName = name.trim();
    final normalizedPhone = phone.trim();

    final existing = await _client
        .from('users')
        .select('id, name, email, department, role')
        .eq('email', normalizedEmail)
        .limit(1)
        .maybeSingle();

    if (existing != null) {
      final storedName = (existing['name'] as String? ?? '').trim();
      if (storedName != normalizedName && normalizedName.isNotEmpty) {
        await _client
            .from('users')
            .update(<String, dynamic>{'name': normalizedName})
            .eq('id', existing['id'] as String);
      }

      return CustomerProfile(
        id: existing['id'] as String,
        name: normalizedName.isEmpty
            ? (existing['name'] as String? ?? 'DeskDine Customer')
            : normalizedName,
        email: existing['email'] as String? ?? normalizedEmail,
        phone: normalizedPhone,
      );
    }

    final inserted = await _client
        .from('users')
        .insert(<String, dynamic>{
          'name': normalizedName,
          'email': normalizedEmail,
          'password_hash': '',
          'role': 'staff',
          'department': 'CUSTOMER',
        })
        .select('id, name, email, department, role')
        .single();

    return CustomerProfile(
      id: inserted['id'] as String,
      name: inserted['name'] as String? ?? normalizedName,
      email: inserted['email'] as String? ?? normalizedEmail,
      phone: normalizedPhone,
    );
  }

  @override
  Future<List<SubmittedOrder>> fetchCustomerOrderHistory(
    String customerId,
  ) async {
    final rows = await _client
        .from('orders')
        .select(
          'id, user_id, menu_id, menu_item_id, date, notes, status, created_at, menu_items(*)',
        )
        .eq('user_id', customerId)
        .order('created_at', ascending: false)
        .limit(60);

    return _groupSubmittedOrders(rows);
  }

  @override
  Future<SubmittedOrder> submitCustomerOrder({
    required String customerId,
    required List<CartItem> items,
    required String paymentMethod,
  }) async {
    final today = _asDate(DateTime.now());
    final batchId = _newBatchId();
    final todayMenu = await _fetchTodayMenuRow();

    if (todayMenu == null) {
      throw StateError('No active Daily Menu is available for today.');
    }

    final todayMenuId = todayMenu['id'] as String;
    final orderRows = <Map<String, dynamic>>[];
    for (final item in items) {
      final menuItemId = item.isDailyMenuItem
          ? item.meal.id
          : await _ensureCafeMirrorMenuItem(menuId: todayMenuId, item: item);

      orderRows.add(<String, dynamic>{
        'user_id': customerId,
        'menu_id': todayMenuId,
        'menu_item_id': menuItemId,
        'date': today,
        'notes': _buildOrderNotes(
          item: item,
          batchId: batchId,
          paymentMethod: paymentMethod,
        ),
      });
    }

    final insertedRows = await _client
        .from('orders')
        .insert(orderRows)
        .select(
          'id, user_id, menu_id, menu_item_id, date, notes, status, created_at, menu_items(*)',
        );

    final submittedOrders = _groupSubmittedOrders(insertedRows);
    return submittedOrders.firstWhere(
      (order) => order.id == batchId,
      orElse: () => SubmittedOrder(
        id: batchId,
        submittedAt: DateTime.now(),
        items: items,
        total: items.fold<double>(0, (sum, item) => sum + item.total),
        paymentMethod: _displayPaymentMethod(paymentMethod),
      ),
    );
  }

  Future<Map<String, dynamic>?> _fetchTodayMenuRow() async {
    return _client
        .from('daily_menus')
        .select('id, date, deadline, is_active, menu_items(*)')
        .eq('date', _asDate(DateTime.now()))
        .eq('is_active', true)
        .maybeSingle();
  }

  List<SubmittedOrder> _groupSubmittedOrders(dynamic rows) {
    final grouped = LinkedHashMap<String, List<_SerializedOrderRow>>();

    for (final row in rows as List<dynamic>) {
      final orderRow = row as Map<String, dynamic>;
      final serialized = _serializedOrderRowFromMap(orderRow);
      grouped.putIfAbsent(serialized.batchId, () => <_SerializedOrderRow>[]);
      grouped[serialized.batchId]!.add(serialized);
    }

    return grouped.values
        .map((group) {
          final first = group.first;
          final items = group
              .map((entry) => entry.item)
              .toList(growable: false);
          return SubmittedOrder(
            id: first.batchId,
            submittedAt: first.submittedAt,
            items: items,
            total: items.fold<double>(0, (sum, item) => sum + item.total),
            paymentMethod: first.paymentMethod,
          );
        })
        .toList(growable: false);
  }

  _SerializedOrderRow _serializedOrderRowFromMap(Map<String, dynamic> row) {
    final rawNotes = row['notes'] as String? ?? '';
    final metadata = _parseOrderMetadata(rawNotes);
    final batchId =
        (metadata?['batch_id'] as String?)?.trim().isNotEmpty == true
        ? (metadata!['batch_id'] as String).trim()
        : row['id'] as String;

    return _SerializedOrderRow(
      batchId: batchId,
      submittedAt:
          DateTime.tryParse(row['created_at'] as String? ?? '') ??
          DateTime.tryParse(row['date'] as String? ?? '') ??
          DateTime.now(),
      paymentMethod: _displayPaymentMethod(
        metadata?['payment_method'] as String? ?? 'cash',
      ),
      item: metadata == null
          ? _cartItemFromLegacyOrderRow(row)
          : _cartItemFromMetadata(
              orderId: row['id'] as String,
              metadata: metadata,
              rawNotes: rawNotes,
            ),
    );
  }

  CartItem _cartItemFromMetadata({
    required String orderId,
    required Map<String, dynamic> metadata,
    required String rawNotes,
  }) {
    final mealMap = metadata['meal'] is Map
        ? Map<String, dynamic>.from(metadata['meal'] as Map)
        : <String, dynamic>{};

    mealMap.putIfAbsent('id', () => orderId);
    mealMap.putIfAbsent('name', () => 'Menu Item');
    mealMap.putIfAbsent('description', () => '');
    mealMap.putIfAbsent('price', () => 0);
    mealMap.putIfAbsent('image_url', () => '');

    final shop = ShopSection.values.firstWhere(
      (value) =>
          value.name ==
          ((mealMap['shop'] ?? metadata['shop']) as String? ?? '').trim(),
      orElse: () => ShopSection.dailyMenu,
    );

    mealMap['shop'] = shop.name;

    final extras = (metadata['extras'] as List<dynamic>? ?? const <dynamic>[])
        .map(
          (value) => ExtraOption.values.firstWhere(
            (extra) => extra.name == value,
            orElse: () => ExtraOption.spicySauce,
          ),
        )
        .toList(growable: false);

    return CartItem(
      id: orderId,
      meal: Meal.fromMap(mealMap, shop: shop),
      quantity: (metadata['quantity'] as num?)?.toInt() ?? 1,
      riceOption: RiceOption.values.firstWhere(
        (option) => option.name == metadata['rice_option'],
        orElse: () => RiceOption.none,
      ),
      drinkOption: DrinkOption.values.firstWhere(
        (option) => option.name == metadata['drink_option'],
        orElse: () => DrinkOption.none,
      ),
      extras: extras,
      notes: (metadata['user_notes'] as String?)?.trim().isNotEmpty == true
          ? (metadata['user_notes'] as String).trim()
          : _stripOrderMetadata(rawNotes),
    );
  }

  CartItem _cartItemFromLegacyOrderRow(Map<String, dynamic> row) {
    final mealRow = row['menu_items'] is Map
        ? Map<String, dynamic>.from(row['menu_items'] as Map)
        : <String, dynamic>{};

    final meal = Meal.fromMap(<String, dynamic>{
      'id': mealRow['id'] ?? row['menu_item_id'] ?? row['id'],
      'name': mealRow['name'] ?? 'Menu Item',
      'description': mealRow['description'] ?? '',
      'price': mealRow['price'] ?? 0,
      'image_url': mealRow['image_url'] ?? '',
    }, shop: ShopSection.dailyMenu);

    return CartItem(
      id: row['id'] as String,
      meal: meal,
      quantity: 1,
      riceOption: RiceOption.none,
      drinkOption: DrinkOption.none,
      extras: const <ExtraOption>[],
      notes: _stripOrderMetadata(row['notes'] as String? ?? ''),
    );
  }

  Future<String> _ensureCafeMirrorMenuItem({
    required String menuId,
    required CartItem item,
  }) async {
    final mirrorDescription = '$_cafeMirrorMarker${item.meal.id}';
    final existing = await _client
        .from('menu_items')
        .select('id')
        .eq('menu_id', menuId)
        .eq('description', mirrorDescription)
        .limit(1)
        .maybeSingle();

    if (existing != null) {
      return existing['id'] as String;
    }

    final inserted = await _client
        .from('menu_items')
        .insert(<String, dynamic>{
          'menu_id': menuId,
          'name': item.meal.name,
          'description': mirrorDescription,
          'price': item.meal.price,
          'image_url': item.meal.imageUrl,
        })
        .select('id')
        .single();

    return inserted['id'] as String;
  }

  String _buildOrderNotes({
    required CartItem item,
    required String batchId,
    required String paymentMethod,
  }) {
    final noteParts = <String>[
      'DeskDine ${item.meal.shop.label}',
      '${item.quantity}x ${item.meal.name}',
      if (item.riceOption != RiceOption.none) 'Rice: ${item.riceOption.label}',
      if (item.drinkOption != DrinkOption.none)
        'Drink: ${item.drinkOption.label}',
      ...item.extras.map((extra) => 'Extra: ${extra.label}'),
      if (item.notes.trim().isNotEmpty) 'Customer note: ${item.notes.trim()}',
    ];

    final metadata = jsonEncode(<String, dynamic>{
      'batch_id': batchId,
      'shop': item.meal.shop.name,
      'meal': item.meal.toMap(),
      'quantity': item.quantity,
      'rice_option': item.riceOption.name,
      'drink_option': item.drinkOption.name,
      'payment_method': paymentMethod,
      'extras': item.extras.map((extra) => extra.name).toList(growable: false),
      'user_notes': item.notes.trim(),
    });

    return '${noteParts.join(' | ')}\n$_orderMetadataPrefix$metadata';
  }

  Map<String, dynamic>? _parseOrderMetadata(String rawNotes) {
    final markerIndex = rawNotes.indexOf(_orderMetadataPrefix);
    if (markerIndex < 0) {
      return null;
    }

    final payload = rawNotes
        .substring(markerIndex + _orderMetadataPrefix.length)
        .trim();
    if (payload.isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(payload);
      return decoded is Map<String, dynamic>
          ? decoded
          : decoded is Map
          ? Map<String, dynamic>.from(decoded)
          : null;
    } catch (_) {
      return null;
    }
  }

  String _stripOrderMetadata(String rawNotes) {
    final markerIndex = rawNotes.indexOf(_orderMetadataPrefix);
    if (markerIndex < 0) {
      return rawNotes.trim();
    }
    return rawNotes.substring(0, markerIndex).trim();
  }

  String _extractBatchId(Map<String, dynamic> row) {
    final metadata = _parseOrderMetadata(row['notes'] as String? ?? '');
    final batchId = (metadata?['batch_id'] as String?)?.trim();
    if (batchId != null && batchId.isNotEmpty) {
      return batchId;
    }
    return row['id'] as String;
  }

  String _newBatchId() => 'dd-${DateTime.now().microsecondsSinceEpoch}';

  String _displayPaymentMethod(String paymentMethod) {
    switch (paymentMethod.trim().toLowerCase()) {
      case 'gcash':
        return 'GCash';
      case 'maya':
        return 'Maya';
      default:
        return 'Cash';
    }
  }

  String _asDate(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }
}

class _SerializedOrderRow {
  const _SerializedOrderRow({
    required this.batchId,
    required this.submittedAt,
    required this.paymentMethod,
    required this.item,
  });

  final String batchId;
  final DateTime submittedAt;
  final String paymentMethod;
  final CartItem item;
}
