import 'package:deskdine_customer/app/deskdine_app.dart';
import 'package:deskdine_customer/core/services/customer_local_store.dart';
import 'package:deskdine_customer/core/services/local_session_store.dart';
import 'package:deskdine_customer/data/repositories/deskdine_repository.dart';
import 'package:deskdine_customer/models/cart_item.dart';
import 'package:deskdine_customer/models/customer_profile.dart';
import 'package:deskdine_customer/models/daily_menu.dart';
import 'package:deskdine_customer/models/meal.dart';
import 'package:deskdine_customer/models/shop_section.dart';
import 'package:deskdine_customer/models/submitted_order.dart';
import 'package:deskdine_customer/state/deskdine_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('customer menu appears after successful bootstrap', (
    tester,
  ) async {
    final controller = DeskDineController(
      repository: _FakeRepository(),
      customerStore: _MemoryCustomerStore(),
      sessionStore: _MemorySessionStore(),
    );

    await controller.bootstrap();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: const DeskDineApp(),
      ),
    );

    await tester.pump();

    expect(find.text('DeskDine'), findsWidgets);
    expect(
      find.text('Two storefronts, one warm ordering flow.'),
      findsOneWidget,
    );
    expect(find.text('DAILY MENU + MAKERSPACE CAFE'), findsOneWidget);

    controller.dispose();
    await tester.pump();
  });
}

class _FakeRepository implements DeskDineRepository {
  @override
  Future<DailyMenu?> fetchTodayMenu() async => DailyMenu(
    id: 'menu-1',
    date: DateTime(2026, 4, 21),
    deadline: '23:00:00',
    isActive: true,
    meals: const <Meal>[
      Meal(
        id: 'meal-1',
        name: 'Chicken Adobo',
        description: 'Classic soy-vinegar chicken.',
        price: 135,
        imageUrl: '',
        shop: ShopSection.dailyMenu,
      ),
    ],
  );

  @override
  Future<List<Meal>> fetchCafeMenu() async => const <Meal>[
    Meal(
      id: 'cafe-1',
      name: 'Iced Americano',
      description: 'Cool cafe drink.',
      price: 99,
      imageUrl: '',
      shop: ShopSection.makerspaceCafe,
    ),
  ];

  @override
  Future<int> fetchTodayOrderCount() async => 4;

  @override
  Future<List<SubmittedOrder>> fetchCustomerOrderHistory(String customerId) async =>
      <SubmittedOrder>[];

  @override
  Future<void> initialize() async {}

  @override
  Future<SubmittedOrder> submitCustomerOrder({
    required String customerId,
    required List<CartItem> items,
    required String paymentMethod,
  }) async => SubmittedOrder(
    id: 'order-1',
    submittedAt: DateTime(2026, 4, 21, 12),
    items: items,
    total: items.fold<double>(0, (sum, item) => sum + item.total),
    paymentMethod: paymentMethod,
  );

  @override
  Future<CustomerProfile> upsertCustomerProfile({
    required String name,
    required String email,
    required String phone,
  }) async => CustomerProfile(
    id: 'customer-1',
    name: name,
    email: email,
    phone: phone,
  );

  @override
  Future<void> verifyConnection() async {}
}

class _MemoryCustomerStore implements CustomerLocalStore {
  final Set<String> favoriteMealIds = <String>{};

  @override
  Future<Set<String>> readFavoriteMealIds() async => favoriteMealIds;

  @override
  Future<List<SubmittedOrder>> readOrderHistory() async => <SubmittedOrder>[];

  @override
  Future<void> saveFavoriteMealIds(Set<String> ids) async {}

  @override
  Future<void> saveOrderHistory(List<SubmittedOrder> orders) async {}
}

class _MemorySessionStore implements LocalSessionStore {
  @override
  Future<void> clearProfile() async {}

  @override
  Future<CustomerProfile?> readProfile() async {
    return const CustomerProfile(
      id: 'customer-1',
      name: 'Maria Santos',
      email: 'maria@deskdine.com',
      phone: '09171234567',
    );
  }

  @override
  Future<void> saveProfile(CustomerProfile profile) async {}
}
