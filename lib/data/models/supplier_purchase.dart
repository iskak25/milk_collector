class SupplierPurchase {
  const SupplierPurchase({
    this.id,
    required this.supplierId,
    required this.amount,
    required this.date,
    this.description = '',
  });

  final int? id;
  final int supplierId;
  final double amount;
  final DateTime date;
  final String description;

  SupplierPurchase copyWith({
    int? id,
    int? supplierId,
    double? amount,
    DateTime? date,
    String? description,
  }) {
    return SupplierPurchase(
      id: id ?? this.id,
      supplierId: supplierId ?? this.supplierId,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      description: description ?? this.description,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'supplier_id': supplierId,
        'amount': amount,
        'date': _dateKey(date),
        'description': description,
      };

  static String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  factory SupplierPurchase.fromMap(Map<String, Object?> map) {
    return SupplierPurchase(
      id: map['id'] as int?,
      supplierId: map['supplier_id'] as int,
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
      description: map['description'] as String? ?? '',
    );
  }
}
