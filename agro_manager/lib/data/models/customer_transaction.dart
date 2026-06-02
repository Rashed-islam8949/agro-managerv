class CustomerTransaction {
  final int? id;
  final int customerId;
  final String type; // 'SALE', 'PAYMENT'
  final double amount;
  final String date; // ISO-8601 string
  final int? referenceId; // sale_id or payment log id
  final String? description;

  CustomerTransaction({
    this.id,
    required this.customerId,
    required this.type,
    required this.amount,
    required this.date,
    this.referenceId,
    this.description,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customer_id': customerId,
      'type': type,
      'amount': amount,
      'date': date,
      'reference_id': referenceId,
      'description': description,
    };
  }

  factory CustomerTransaction.fromMap(Map<String, dynamic> map) {
    return CustomerTransaction(
      id: map['id'],
      customerId: map['customer_id'],
      type: map['type'],
      amount: (map['amount'] as num).toDouble(),
      date: map['date'],
      referenceId: map['reference_id'],
      description: map['description'],
    );
  }
}
