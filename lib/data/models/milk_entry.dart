class MilkEntry {
  const MilkEntry({
    this.id,
    required this.supplierId,
    required this.liters,
    required this.date,
    this.comment = '',
  });

  final int? id;
  final int supplierId;
  final double liters;
  final DateTime date;
  final String comment;

  MilkEntry copyWith({
    int? id,
    int? supplierId,
    double? liters,
    DateTime? date,
    String? comment,
  }) {
    return MilkEntry(
      id: id ?? this.id,
      supplierId: supplierId ?? this.supplierId,
      liters: liters ?? this.liters,
      date: date ?? this.date,
      comment: comment ?? this.comment,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'supplier_id': supplierId,
        'liters': liters,
        'date': date.toIso8601String().split('T').first,
        'comment': comment,
      };

  factory MilkEntry.fromMap(Map<String, Object?> map) {
    final dateStr = map['date'] as String;
    return MilkEntry(
      id: map['id'] as int?,
      supplierId: map['supplier_id'] as int,
      liters: (map['liters'] as num).toDouble(),
      date: DateTime.parse(dateStr),
      comment: map['comment'] as String? ?? '',
    );
  }
}
