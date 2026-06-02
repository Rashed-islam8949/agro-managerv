class PurchaseItem {
  final int? id;
  final int purchaseId;
  final int productId;
  final double quantity;
  final double buyPrice;

  PurchaseItem({
    this.id,
    required this.purchaseId,
    required this.productId,
    required this.quantity,
    required this.buyPrice,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'purchase_id': purchaseId,
      'product_id': productId,
      'quantity': quantity,
      'buy_price': buyPrice,
    };
  }

  factory PurchaseItem.fromMap(Map<String, dynamic> map) {
    return PurchaseItem(
      id: map['id'],
      purchaseId: map['purchase_id'],
      productId: map['product_id'],
      quantity: (map['quantity'] as num).toDouble(),
      buyPrice: (map['buy_price'] as num).toDouble(),
    );
  }
}
