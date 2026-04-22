import 'dart:async';

import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import '../core/services/customer_local_store.dart';
import '../core/services/local_session_store.dart';
import '../data/repositories/deskdine_repository.dart';
import '../models/app_notification.dart';
import '../models/boot_step.dart';
import '../models/cart_item.dart';
import '../models/customer_profile.dart';
import '../models/daily_menu.dart';
import '../models/meal.dart';
import '../models/shop_section.dart';
import '../models/submitted_order.dart';
import 'deskdine_stage.dart';

class DeskDineController extends ChangeNotifier {
  DeskDineController({
    required DeskDineRepository repository,
    required CustomerLocalStore customerStore,
    required LocalSessionStore sessionStore,
  }) : _repository = repository,
       _customerStore = customerStore,
       _sessionStore = sessionStore;

  final DeskDineRepository _repository;
  final CustomerLocalStore _customerStore;
  final LocalSessionStore _sessionStore;

  final List<BootStep> _bootSteps = <BootStep>[
    const BootStep(
      label: 'Loading app environment',
      state: BootStepState.pending,
    ),
    const BootStep(
      label: 'Connecting to Supabase',
      state: BootStepState.pending,
    ),
    const BootStep(
      label: 'Fetching Daily Menu and Makerspace Cafe',
      state: BootStepState.pending,
    ),
    const BootStep(
      label: 'Preparing favorites and customer session',
      state: BootStepState.pending,
    ),
  ];

  Timer? _ticker;

  DeskDineStage _stage = DeskDineStage.booting;
  String? _bootError;
  bool _isRefreshing = false;
  bool _isSubmitting = false;
  int _tabIndex = 0;
  DateTime _now = DateTime.now();

  DailyMenu? _dailyMenu;
  List<Meal> _cafeMeals = <Meal>[];
  ShopSection _selectedShop = ShopSection.dailyMenu;
  List<CartItem> _cartItems = <CartItem>[];
  Set<String> _favoriteMealIds = <String>{};
  List<SubmittedOrder> _orderHistory = <SubmittedOrder>[];
  int _kitchenOrderCount = 0;
  CustomerProfile? _profile;

  DeskDineStage get stage => _stage;
  String? get bootError => _bootError;
  bool get isRefreshing => _isRefreshing;
  bool get isSubmitting => _isSubmitting;
  int get tabIndex => _tabIndex;
  DateTime get now => _now;
  DailyMenu? get dailyMenu => _dailyMenu;
  List<Meal> get cafeMeals => List<Meal>.unmodifiable(_cafeMeals);
  ShopSection get selectedShop => _selectedShop;
  List<CartItem> get cartItems => List<CartItem>.unmodifiable(_cartItems);
  List<SubmittedOrder> get orderHistory =>
      List<SubmittedOrder>.unmodifiable(_orderHistory);
  List<BootStep> get bootSteps => List<BootStep>.unmodifiable(_bootSteps);
  int get kitchenOrderCount => _kitchenOrderCount;
  CustomerProfile? get profile => _profile;

  List<Meal> get dailyMeals =>
      List<Meal>.unmodifiable(_dailyMenu?.meals ?? const <Meal>[]);
  List<Meal> get allMeals =>
      List<Meal>.unmodifiable(<Meal>[...dailyMeals, ..._cafeMeals]);
  List<Meal> get visibleMeals => mealsFor(_selectedShop);
  List<Meal> get favoriteMeals => allMeals
      .where((meal) => _favoriteMealIds.contains(meal.id))
      .toList(growable: false);

  double get cartTotal =>
      _cartItems.fold<double>(0, (sum, item) => sum + item.total);
  int get cartItemCount =>
      _cartItems.fold<int>(0, (sum, item) => sum + item.quantity);
  bool get hasMenu => allMeals.isNotEmpty;
  bool get hasCart => _cartItems.isNotEmpty;

  DateTime? get dailyDeadlineAt => _dailyMenu?.deadlineAt;
  bool get isDailyDeadlinePassed =>
      dailyDeadlineAt != null && _now.isAfter(dailyDeadlineAt!);
  Duration get dailyTimeRemaining =>
      dailyDeadlineAt?.difference(_now) ?? Duration.zero;
  bool get containsExpiredDailyMenuItems =>
      isDailyDeadlinePassed &&
      _cartItems.any((item) => item.meal.shop == ShopSection.dailyMenu);
  String? get cartValidationMessage {
    if (_cartItems.isEmpty) {
      return 'Add items to your cart first.';
    }
    if (containsExpiredDailyMenuItems) {
      return 'Daily Menu items in your cart already passed the kitchen cutoff.';
    }
    return null;
  }

  double get bootProgress {
    final doneCount = _bootSteps
        .where((step) => step.state == BootStepState.done)
        .length;
    final activeWeight =
        _bootSteps.any((step) => step.state == BootStepState.loading) ? 0.5 : 0;
    return (doneCount + activeWeight) / _bootSteps.length;
  }

  List<AppNotification> get notifications {
    final items = <AppNotification>[
      AppNotification(
        id: 'daily-menu-live',
        type: AppNotificationType.menu,
        title: 'Daily Menu is live',
        message:
            '${dailyMeals.length} kitchen item${dailyMeals.length == 1 ? '' : 's'} are posted today.',
        timestamp: _now,
      ),
      AppNotification(
        id: 'makerspace-cafe-live',
        type: AppNotificationType.menu,
        title: 'Makerspace Cafe is live',
        message:
            '${_cafeMeals.length} cafe item${_cafeMeals.length == 1 ? '' : 's'} are ready to browse.',
        timestamp: _now,
      ),
      AppNotification(
        id: 'customer-queue',
        type: AppNotificationType.order,
        title: 'Orders synced today',
        message:
            '$_kitchenOrderCount customer order${_kitchenOrderCount == 1 ? '' : 's'} are already in today\'s database queue.',
        timestamp: _now,
      ),
    ];

    if (dailyDeadlineAt != null &&
        !isDailyDeadlinePassed &&
        dailyTimeRemaining <= const Duration(minutes: 30)) {
      items.insert(
        1,
        AppNotification(
          id: 'deadline-near',
          type: AppNotificationType.deadline,
          title: 'Daily Menu deadline is near',
          message:
              'Kitchen orders close in ${_humanizeDuration(dailyTimeRemaining)}.',
          timestamp: _now,
        ),
      );
    }

    return items;
  }

  List<Meal> mealsFor(ShopSection shop) {
    switch (shop) {
      case ShopSection.dailyMenu:
        return dailyMeals;
      case ShopSection.makerspaceCafe:
        return List<Meal>.unmodifiable(_cafeMeals);
    }
  }

  Future<void> bootstrap() async {
    _bootError = null;
    _stage = DeskDineStage.booting;
    _resetBootSteps();
    _startTicker();
    notifyListeners();

    try {
      await _runBootStep(0, AppConfig.load);
      await _runBootStep(1, () async {
        await _repository.initialize();
        await _repository.verifyConnection();
      });
      final menuBundle = await _runBootStep<(DailyMenu?, List<Meal>, int)>(
        2,
        () async {
          final dailyMenu = await _repository.fetchTodayMenu();
          final cafeMenu = await _repository.fetchCafeMenu();
          final orderCount = await _repository.fetchTodayOrderCount();
          return (dailyMenu, cafeMenu, orderCount);
        },
      );
      _dailyMenu = menuBundle.$1;
      _cafeMeals = menuBundle.$2;
      _kitchenOrderCount = menuBundle.$3;

      final localBundle = await _runBootStep<(Set<String>, CustomerProfile?)>(
        3,
        () async {
          final favorites = await _customerStore.readFavoriteMealIds();
          final profile = await _sessionStore.readProfile();
          return (favorites, profile);
        },
      );
      _favoriteMealIds = localBundle.$1;
      _profile = localBundle.$2;
      _selectBestShop();

      if (_profile != null) {
        await _syncCustomerHistory(_profile!.id);
      }
      _stage = DeskDineStage.ready;
    } catch (_) {
      _bootError =
          'Startup checks failed. Review the failed step and try again.';
    }

    notifyListeners();
  }

  Future<CustomerProfile> resolveCustomerProfile({
    required String name,
    required String email,
    required String phone,
  }) async {
    final normalizedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedPhone = phone.trim();

    if (normalizedName.isEmpty || normalizedEmail.isEmpty) {
      throw ArgumentError('Enter your name and email to continue.');
    }

    final customer = await _repository.upsertCustomerProfile(
      name: normalizedName,
      email: normalizedEmail,
      phone: normalizedPhone,
    );
    _profile = customer;
    await _sessionStore.saveProfile(customer);
    await _syncCustomerHistory(customer.id);
    notifyListeners();
    return customer;
  }

  Future<void> refreshData() async {
    _isRefreshing = true;
    notifyListeners();

    try {
      _dailyMenu = await _repository.fetchTodayMenu();
      _cafeMeals = await _repository.fetchCafeMenu();
      _kitchenOrderCount = await _repository.fetchTodayOrderCount();
      if (_profile case final CustomerProfile activeProfile?) {
        await _syncCustomerHistory(activeProfile.id);
      }
      _selectBestShop();
    } finally {
      _isRefreshing = false;
      notifyListeners();
    }
  }

  void setTabIndex(int index) {
    _tabIndex = index;
    notifyListeners();
  }

  void setSelectedShop(ShopSection shop) {
    _selectedShop = shop;
    notifyListeners();
  }

  bool isFavorite(String mealId) => _favoriteMealIds.contains(mealId);

  Future<void> toggleFavorite(String mealId) async {
    if (_favoriteMealIds.contains(mealId)) {
      _favoriteMealIds.remove(mealId);
    } else {
      _favoriteMealIds.add(mealId);
    }
    await _customerStore.saveFavoriteMealIds(_favoriteMealIds);
    notifyListeners();
  }

  bool canCustomizeMeal(Meal meal) {
    if (meal.shop == ShopSection.dailyMenu) {
      return !isDailyDeadlinePassed;
    }
    return true;
  }

  void addToCart({
    required Meal meal,
    required int quantity,
    required RiceOption riceOption,
    required DrinkOption drinkOption,
    required Set<ExtraOption> extras,
    required String notes,
  }) {
    final item = CartItem(
      id: _localId(),
      meal: meal,
      quantity: quantity.clamp(1, 20),
      riceOption: meal.shop == ShopSection.dailyMenu
          ? riceOption
          : RiceOption.none,
      drinkOption: meal.shop == ShopSection.dailyMenu
          ? drinkOption
          : DrinkOption.none,
      extras: meal.shop == ShopSection.dailyMenu
          ? _normalizeExtras(extras)
          : const <ExtraOption>[],
      notes: notes.trim(),
    );
    _cartItems = <CartItem>[..._cartItems, item];
    notifyListeners();
  }

  void updateCartItem({
    required String itemId,
    required Meal meal,
    required int quantity,
    required RiceOption riceOption,
    required DrinkOption drinkOption,
    required Set<ExtraOption> extras,
    required String notes,
  }) {
    _cartItems = _cartItems
        .map(
          (item) => item.id == itemId
              ? item.copyWith(
                  meal: meal,
                  quantity: quantity.clamp(1, 20),
                  riceOption: meal.shop == ShopSection.dailyMenu
                      ? riceOption
                      : RiceOption.none,
                  drinkOption: meal.shop == ShopSection.dailyMenu
                      ? drinkOption
                      : DrinkOption.none,
                  extras: meal.shop == ShopSection.dailyMenu
                      ? _normalizeExtras(extras)
                      : const <ExtraOption>[],
                  notes: notes.trim(),
                )
              : item,
        )
        .toList(growable: false);
    notifyListeners();
  }

  void removeCartItem(String itemId) {
    _cartItems = _cartItems
        .where((item) => item.id != itemId)
        .toList(growable: false);
    notifyListeners();
  }

  void clearCart() {
    _cartItems = <CartItem>[];
    notifyListeners();
  }

  Future<SubmittedOrder?> submitCart({
    required String paymentMethod,
    required String customerName,
    required String customerEmail,
    String customerPhone = '',
  }) async {
    if (_cartItems.isEmpty || containsExpiredDailyMenuItems) {
      return null;
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      final activeProfile = await resolveCustomerProfile(
        name: customerName,
        email: customerEmail,
        phone: customerPhone,
      );
      final order = await _repository.submitCustomerOrder(
        customerId: activeProfile.id,
        items: _cartItems,
        paymentMethod: _normalizePaymentMethod(paymentMethod),
      );
      _cartItems = <CartItem>[];
      _kitchenOrderCount = await _repository.fetchTodayOrderCount();
      await _syncCustomerHistory(activeProfile.id);
      return order;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<T> _runBootStep<T>(int index, Future<T> Function() action) async {
    _bootSteps[index] = _bootSteps[index].copyWith(
      state: BootStepState.loading,
    );
    notifyListeners();

    try {
      final result = await action();
      _bootSteps[index] = _bootSteps[index].copyWith(state: BootStepState.done);
      notifyListeners();
      return result;
    } catch (error) {
      _bootSteps[index] = _bootSteps[index].copyWith(
        state: BootStepState.error,
        detail: error.toString(),
      );
      rethrow;
    }
  }

  void _resetBootSteps() {
    for (var index = 0; index < _bootSteps.length; index++) {
      _bootSteps[index] = _bootSteps[index].copyWith(
        state: BootStepState.pending,
        detail: null,
      );
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _now = DateTime.now();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _now = DateTime.now();
      notifyListeners();
    });
  }

  void _selectBestShop() {
    if (visibleMeals.isNotEmpty) {
      return;
    }
    if (dailyMeals.isNotEmpty) {
      _selectedShop = ShopSection.dailyMenu;
      return;
    }
    if (_cafeMeals.isNotEmpty) {
      _selectedShop = ShopSection.makerspaceCafe;
      return;
    }
    _selectedShop = ShopSection.dailyMenu;
  }

  Future<void> _syncCustomerHistory(String customerId) async {
    _orderHistory = await _repository.fetchCustomerOrderHistory(customerId);
  }

  List<ExtraOption> _normalizeExtras(Set<ExtraOption> extras) {
    final values = extras.toList()
      ..sort((left, right) => left.index.compareTo(right.index));
    return List<ExtraOption>.unmodifiable(values);
  }

  String _normalizePaymentMethod(String paymentMethod) {
    switch (paymentMethod.trim().toLowerCase()) {
      case 'gcash':
        return 'gcash';
      case 'maya':
        return 'maya';
      default:
        return 'cash';
    }
  }

  String _localId() => DateTime.now().microsecondsSinceEpoch.toString();

  String _humanizeDuration(Duration duration) {
    if (duration.isNegative) {
      return '0m';
    }
    if (duration.inHours >= 1) {
      final hours = duration.inHours;
      final minutes = duration.inMinutes % 60;
      return '${hours}h ${minutes}m';
    }
    return '${duration.inMinutes}m';
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
