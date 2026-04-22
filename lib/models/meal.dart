import 'shop_section.dart';

class Meal {
  const Meal({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.shop,
  });

  final String id;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final ShopSection shop;

  factory Meal.fromMap(Map<String, dynamic> map, {required ShopSection shop}) {
    return Meal(
      id: map['id'] as String,
      name: map['name'] as String? ?? 'Meal',
      description: map['description'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0,
      imageUrl: map['image_url'] as String? ?? '',
      shop: shop,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'image_url': imageUrl,
      'shop': shop.name,
    };
  }
}
