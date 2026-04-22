import 'cart_item.dart';

class SubmittedOrder {
  const SubmittedOrder({
    required this.id,
    required this.submittedAt,
    required this.items,
    required this.total,
    required this.paymentMethod,
  });

  final String id;
  final DateTime submittedAt;
  final List<CartItem> items;
  final double total;
  final String paymentMethod;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'submitted_at': submittedAt.toIso8601String(),
      'items': items.map((item) => item.toMap()).toList(growable: false),
      'total': total,
      'payment_method': paymentMethod,
    };
  }

  factory SubmittedOrder.fromMap(Map<String, dynamic> map) {
    return SubmittedOrder(
      id: map['id'] as String,
      submittedAt: DateTime.parse(map['submitted_at'] as String),
      items: (map['items'] as List<dynamic>? ?? const <dynamic>[])
          .map((item) => CartItem.fromMap(item as Map<String, dynamic>))
          .toList(growable: false),
      total: (map['total'] as num?)?.toDouble() ?? 0,
      paymentMethod: map['payment_method'] as String? ?? 'Cash',
    );
  }
}
