class StockMovement {
  final int? id;
  final int productId;
  final double quantity;
  final String type; // 'IN_PURCHASE', 'OUT_SALE', 'ADJUSTMENT_IN', 'ADJUSTMENT_OUT'
  final String date; // ISO-8601 string
  final String? description;

  StockMovement({
    this.id,
    required this.productId,
    required this.quantity,
    required this.type,
    required this.date,
    this.description,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'product_id': productId,
      'quantity': quantity,
      'type': type,
      'date': date,
      'description': description,
    };
  }

  factory StockMovement.fromMap(Map<String, dynamic> map) {
    return StockMovement(
      id: map['id'],
      productId: map['product_id'],
      quantity: (map['quantity'] as num).toDouble(),
      type: map['type'],
      date: map['date'],
      description: map['description'],
    );
  }
}
