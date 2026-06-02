class Product {
  final int? id;
  final String name;
  final String category; // 'Feed', 'Medicine', 'Vaccine', 'Supplement', 'Others'
  final String? brand;
  final double buyPrice;
  final double salePrice;
  final double stock;
  final String unit; // 'kg', 'bag', 'pcs', 'ml', 'packet' etc.
  final String? expiryDate; // ISO-8601 string
  final int? supplierId;
  final double lowStockLimit;

  Product({
    this.id,
    required this.name,
    required this.category,
    this.brand,
    required this.buyPrice,
    required this.salePrice,
    this.stock = 0.0,
    required this.unit,
    this.expiryDate,
    this.supplierId,
    this.lowStockLimit = 5.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'brand': brand,
      'buy_price': buyPrice,
      'sale_price': salePrice,
      'stock': stock,
      'unit': unit,
      'expiry_date': expiryDate,
      'supplier_id': supplierId,
      'low_stock_limit': lowStockLimit,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'],
      name: map['name'],
      category: map['category'],
      brand: map['brand'],
      buyPrice: (map['buy_price'] as num).toDouble(),
      salePrice: (map['sale_price'] as num).toDouble(),
      stock: (map['stock'] as num?)?.toDouble() ?? 0.0,
      unit: map['unit'],
      expiryDate: map['expiry_date'],
      supplierId: map['supplier_id'],
      lowStockLimit: (map['low_stock_limit'] as num?)?.toDouble() ?? 5.0,
    );
  }

  Product copyWith({
    int? id,
    String? name,
    String? category,
    String? brand,
    double? buyPrice,
    double? salePrice,
    double? stock,
    String? unit,
    String? expiryDate,
    int? supplierId,
    double? lowStockLimit,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      brand: brand ?? this.brand,
      buyPrice: buyPrice ?? this.buyPrice,
      salePrice: salePrice ?? this.salePrice,
      stock: stock ?? this.stock,
      unit: unit ?? this.unit,
      expiryDate: expiryDate ?? this.expiryDate,
      supplierId: supplierId ?? this.supplierId,
      lowStockLimit: lowStockLimit ?? this.lowStockLimit,
    );
  }

  bool get isLowStock => stock <= lowStockLimit;
  
  bool get isExpired {
    if (expiryDate == null) return false;
    final exp = DateTime.tryParse(expiryDate!);
    if (exp == null) return false;
    return exp.isBefore(DateTime.now());
  }

  bool get isNearExpiry {
    if (expiryDate == null) return false;
    final exp = DateTime.tryParse(expiryDate!);
    if (exp == null) return false;
    final diff = exp.difference(DateTime.now()).inDays;
    return diff >= 0 && diff <= 30; // Expiring in next 30 days
  }
}
