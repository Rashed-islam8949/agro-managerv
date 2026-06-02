class Purchase {
  final int? id;
  final int supplierId;
  final String purchaseDate; // ISO-8601 string
  final double totalAmount;
  final double paidAmount;
  final double dueAmount;

  Purchase({
    this.id,
    required this.supplierId,
    required this.purchaseDate,
    required this.totalAmount,
    required this.paidAmount,
    required this.dueAmount,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'supplier_id': supplierId,
      'purchase_date': purchaseDate,
      'total_amount': totalAmount,
      'paid_amount': paidAmount,
      'due_amount': dueAmount,
    };
  }

  factory Purchase.fromMap(Map<String, dynamic> map) {
    return Purchase(
      id: map['id'],
      supplierId: map['supplier_id'],
      purchaseDate: map['purchase_date'],
      totalAmount: (map['total_amount'] as num).toDouble(),
      paidAmount: (map['paid_amount'] as num).toDouble(),
      dueAmount: (map['due_amount'] as num).toDouble(),
    );
  }
}
