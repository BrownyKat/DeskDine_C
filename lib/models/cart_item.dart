import 'meal.dart';
import 'shop_section.dart';

enum RiceOption { none, single, double }

extension RiceOptionPresentation on RiceOption {
  String get label {
    switch (this) {
      case RiceOption.none:
        return 'No Rice';
      case RiceOption.single:
        return 'Single Rice';
      case RiceOption.double:
        return 'Double Rice';
    }
  }

  double get price {
    switch (this) {
      case RiceOption.none:
        return 0;
      case RiceOption.single:
        return 20;
      case RiceOption.double:
        return 35;
    }
  }
}

enum DrinkOption { none, water, soda, juice }

extension DrinkOptionPresentation on DrinkOption {
  String get label {
    switch (this) {
      case DrinkOption.none:
        return 'No Drink';
      case DrinkOption.water:
        return 'Water';
      case DrinkOption.soda:
        return 'Soda';
      case DrinkOption.juice:
        return 'Juice';
    }
  }

  double get price {
    switch (this) {
      case DrinkOption.none:
        return 0;
      case DrinkOption.water:
        return 15;
      case DrinkOption.soda:
        return 35;
      case DrinkOption.juice:
        return 45;
    }
  }
}

enum ExtraOption { friedEgg, extraServing, spicySauce }

extension ExtraOptionPresentation on ExtraOption {
  String get label {
    switch (this) {
      case ExtraOption.friedEgg:
        return 'Add Egg';
      case ExtraOption.extraServing:
        return 'Extra Serving';
      case ExtraOption.spicySauce:
        return 'Spicy Sauce';
    }
  }

  double get price {
    switch (this) {
      case ExtraOption.friedEgg:
        return 18;
      case ExtraOption.extraServing:
        return 45;
      case ExtraOption.spicySauce:
        return 12;
    }
  }
}

class CartItem {
  const CartItem({
    required this.id,
    required this.meal,
    this.quantity = 1,
    this.riceOption = RiceOption.none,
    this.drinkOption = DrinkOption.none,
    this.extras = const <ExtraOption>[],
    this.notes = '',
  });

  final String id;
  final Meal meal;
  final int quantity;
  final RiceOption riceOption;
  final DrinkOption drinkOption;
  final List<ExtraOption> extras;
  final String notes;

  bool get isDailyMenuItem => meal.shop == ShopSection.dailyMenu;
  bool get isCafeItem => meal.shop == ShopSection.makerspaceCafe;

  double get unitPrice =>
      meal.price +
      riceOption.price +
      drinkOption.price +
      extras.fold<double>(0, (sum, extra) => sum + extra.price);

  double get total => unitPrice * quantity;

  String get summary {
    final parts = <String>[
      if (riceOption != RiceOption.none) riceOption.label,
      if (drinkOption != DrinkOption.none) drinkOption.label,
      ...extras.map((extra) => extra.label),
    ];
    if (notes.trim().isNotEmpty) {
      parts.add('Note: ${notes.trim()}');
    }
    return parts.isEmpty ? 'No customizations' : parts.join(' | ');
  }

  CartItem copyWith({
    String? id,
    Meal? meal,
    int? quantity,
    RiceOption? riceOption,
    DrinkOption? drinkOption,
    List<ExtraOption>? extras,
    String? notes,
  }) {
    return CartItem(
      id: id ?? this.id,
      meal: meal ?? this.meal,
      quantity: quantity ?? this.quantity,
      riceOption: riceOption ?? this.riceOption,
      drinkOption: drinkOption ?? this.drinkOption,
      extras: extras ?? this.extras,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'meal': meal.toMap(),
      'quantity': quantity,
      'rice_option': riceOption.name,
      'drink_option': drinkOption.name,
      'extras': extras.map((extra) => extra.name).toList(growable: false),
      'notes': notes,
    };
  }

  factory CartItem.fromMap(Map<String, dynamic> map) {
    final mealMap = map['meal'] as Map<String, dynamic>;
    return CartItem(
      id: map['id'] as String,
      meal: Meal.fromMap(
        mealMap,
        shop: ShopSection.values.firstWhere(
          (value) => value.name == mealMap['shop'],
          orElse: () => ShopSection.dailyMenu,
        ),
      ),
      quantity: map['quantity'] as int? ?? 1,
      riceOption: RiceOption.values.firstWhere(
        (value) => value.name == map['rice_option'],
        orElse: () => RiceOption.none,
      ),
      drinkOption: DrinkOption.values.firstWhere(
        (value) => value.name == map['drink_option'],
        orElse: () => DrinkOption.none,
      ),
      extras: (map['extras'] as List<dynamic>? ?? const <dynamic>[])
          .map(
            (value) => ExtraOption.values.firstWhere(
              (extra) => extra.name == value,
              orElse: () => ExtraOption.spicySauce,
            ),
          )
          .toList(growable: false),
      notes: map['notes'] as String? ?? '',
    );
  }
}
