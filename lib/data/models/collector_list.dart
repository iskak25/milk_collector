class CollectorList {
  const CollectorList({
    this.id,
    required this.name,
    this.sortOrder = 0,
  });

  final int? id;
  final String name;
  final int sortOrder;

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'sort_order': sortOrder,
      };

  factory CollectorList.fromMap(Map<String, Object?> map) {
    return CollectorList(
      id: map['id'] as int?,
      name: map['name'] as String,
      sortOrder: map['sort_order'] as int? ?? 0,
    );
  }
}
