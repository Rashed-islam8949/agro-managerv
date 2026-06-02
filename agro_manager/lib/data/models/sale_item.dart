class SaleItem {
  final int? id;
  final int saleId;
  final int productId;
  final double quantity;
  final double buyPrice;
  final double salePrice;
  final double profit;

  SaleItem({
    this.id,
    required this.saleId,
    required this.productId,
    required this.quantity,
    required this.buyPrice,
    required this.salePrice,
    required this.profit,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sale_id': saleId,
      'product_id': productId,
      'quantity': quantity,
      'buy_price': buyPrice,
      'sale_price': salePrice,
      'profit': profit,
    };
  }

  factory SaleItem.fromMap(Map<String, dynamic> map) {
    return SaleItem(
      id: map['id'],
      saleId: map['sale_id'],
      productId: map['product_id'],
      quantity: (map['quantity'] as num).toDouble(),
      buyPrice: (map['buy_price'] as num).toDouble(),
      salePrice: (map['sale_price'] as num).toDouble(),
      profit: (map['profit'] as num).toDouble(),
    );
  }
}
