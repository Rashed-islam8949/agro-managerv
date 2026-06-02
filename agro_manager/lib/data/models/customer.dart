class Customer {
  final int? id;
  final String name;
  final String phone;
  final String? address;
  final double dueBalance;

  Customer({
    this.id,
    required this.name,
    required this.phone,
    this.address,
    this.dueBalance = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'address': address,
      'due_balance': dueBalance,
    };
  }

  factory Customer.fromMap(Map<String, dynamic> map) {
    return Customer(
      id: map['id'],
      name: map['name'],
      phone: map['phone'],
      address: map['address'],
      dueBalance: (map['due_balance'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Customer copyWith({
    int? id,
    String? name,
    String? phone,
    String? address,
    double? dueBalance,
  }) {
    return Customer(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      dueBalance: dueBalance ?? this.dueBalance,
    );
  }
}
