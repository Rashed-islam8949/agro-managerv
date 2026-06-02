class ShopProfile {
  final int? id;
  final String shopName;
  final String? logoPath;
  final String ownerName;
  final String mobile;
  final String? whatsapp;
  final String address;
  final String businessType;
  final String currency;

  ShopProfile({
    this.id,
    required this.shopName,
    this.logoPath,
    required this.ownerName,
    required this.mobile,
    this.whatsapp,
    required this.address,
    required this.businessType,
    required this.currency,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'shop_name': shopName,
      'logo_path': logoPath,
      'owner_name': ownerName,
      'mobile': mobile,
      'whatsapp': whatsapp,
      'address': address,
      'business_type': businessType,
      'currency': currency,
    };
  }

  factory ShopProfile.fromMap(Map<String, dynamic> map) {
    return ShopProfile(
      id: map['id'],
      shopName: map['shop_name'],
      logoPath: map['logo_path'],
      ownerName: map['owner_name'],
      mobile: map['mobile'],
      whatsapp: map['whatsapp'],
      address: map['address'],
      businessType: map['business_type'],
      currency: map['currency'] ?? '৳',
    );
  }

  ShopProfile copyWith({
    int? id,
    String? shopName,
    String? logoPath,
    String? ownerName,
    String? mobile,
    String? whatsapp,
    String? address,
    String? businessType,
    String? currency,
  }) {
    return ShopProfile(
      id: id ?? this.id,
      shopName: shopName ?? this.shopName,
      logoPath: logoPath ?? this.logoPath,
      ownerName: ownerName ?? this.ownerName,
      mobile: mobile ?? this.mobile,
      whatsapp: whatsapp ?? this.whatsapp,
      address: address ?? this.address,
      businessType: businessType ?? this.businessType,
      currency: currency ?? this.currency,
    );
  }
}
