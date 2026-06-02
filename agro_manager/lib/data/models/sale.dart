class Sale {
  final int? id;
  final int? customerId;
  final String saleDate; // ISO-8601 string
  final double totalAmount;
  final double discount;
  final double grandTotal;
  final double paidAmount;
  final double dueAmount;
  final double profit;

  Sale({
    this.id,
    this.customerId,
    required this.saleDate,
    required this.totalAmount,
    required this.discount,
    required this.grandTotal,
    required this.paidAmount,
    required this.dueAmount,
    required this.profit,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customer_id': customerId,
      'sale_date': saleDate,
      'total_amount': totalAmount,
      'discount': discount,
      'grand_total': grandTotal,
      'paid_amount': paidAmount,
      'due_amount': dueAmount,
      'profit': profit,
    };
  }

  factory Sale.fromMap(Map<String, dynamic> map) {
    return Sale(
      id: map['id'],
      customerId: map['customer_id'],
      saleDate: map['sale_date'],
      totalAmount: (map['total_amount'] as num).toDouble(),
      discount: (map['discount'] as num?)?.toDouble() ?? 0.0,
      grandTotal: (map['grand_total'] as num).toDouble(),
      paidAmount: (map['paid_amount'] as num).toDouble(),
      dueAmount: (map['due_amount'] as num).toDouble(),
      profit: (map['profit'] as num).toDouble(),
    );
  }
}
