enum MovementType {
  compraSobres,
  compraLaminas,
  ventaLaminas,
}

class ExpenseMovement {
  final String id;
  final MovementType type;
  final DateTime date;
  final int quantity;
  final int stickersPerPack;
  final double totalAmount;
  final String note;

  ExpenseMovement({
    required this.id,
    required this.type,
    required this.date,
    required this.quantity,
    required this.stickersPerPack,
    required this.totalAmount,
    required this.note,
  });

  ExpenseMovement copyWith({
    String? id,
    MovementType? type,
    DateTime? date,
    int? quantity,
    int? stickersPerPack,
    double? totalAmount,
    String? note,
  }) {
    return ExpenseMovement(
      id: id ?? this.id,
      type: type ?? this.type,
      date: date ?? this.date,
      quantity: quantity ?? this.quantity,
      stickersPerPack: stickersPerPack ?? this.stickersPerPack,
      totalAmount: totalAmount ?? this.totalAmount,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'date': date.toIso8601String(),
    'quantity': quantity,
    'stickersPerPack': stickersPerPack,
    'totalAmount': totalAmount,
    'note': note,
  };

  factory ExpenseMovement.fromJson(Map<String, dynamic> json) => ExpenseMovement(
    id: json['id'] as String,
    type: MovementType.values.byName(json['type'] as String),
    date: DateTime.parse(json['date'] as String),
    quantity: json['quantity'] as int,
    stickersPerPack: json['stickersPerPack'] as int? ?? 5,
    totalAmount: (json['totalAmount'] as num).toDouble(),
    note: json['note'] as String? ?? '',
  );
}
