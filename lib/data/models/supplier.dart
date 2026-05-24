class Supplier {
  const Supplier({
    this.id,
    required this.fullName,
    this.phone = '',
    this.address = '',
    required this.tariff,
    this.isActive = true,
    this.listId,
  });

  final int? id;
  final String fullName;
  final String phone;
  final String address;
  final double tariff;
  final bool isActive;
  final int? listId;

  Supplier copyWith({
    int? id,
    String? fullName,
    String? phone,
    String? address,
    double? tariff,
    bool? isActive,
    int? listId,
  }) {
    return Supplier(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      tariff: tariff ?? this.tariff,
      isActive: isActive ?? this.isActive,
      listId: listId ?? this.listId,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'full_name': fullName,
        'phone': phone,
        'address': address,
        'tariff': tariff,
        'is_active': isActive ? 1 : 0,
        'list_id': listId,
      };

  factory Supplier.fromMap(Map<String, Object?> map) {
    return Supplier(
      id: map['id'] as int?,
      fullName: map['full_name'] as String,
      phone: map['phone'] as String? ?? '',
      address: map['address'] as String? ?? '',
      tariff: (map['tariff'] as num).toDouble(),
      isActive: (map['is_active'] as int? ?? 1) == 1,
      listId: map['list_id'] as int?,
    );
  }
}
