class SwapTransaction {
  final String id;
  final String collectorName;
  final DateTime date;
  final List<String> stickersGiven;
  final List<String> stickersReceived;
  final List<String> stickersPasted;

  SwapTransaction({
    required this.id,
    required this.collectorName,
    required this.date,
    required this.stickersGiven,
    required this.stickersReceived,
    this.stickersPasted = const [],
  });

  SwapTransaction copyWith({
    String? id,
    String? collectorName,
    DateTime? date,
    List<String>? stickersGiven,
    List<String>? stickersReceived,
    List<String>? stickersPasted,
  }) {
    return SwapTransaction(
      id: id ?? this.id,
      collectorName: collectorName ?? this.collectorName,
      date: date ?? this.date,
      stickersGiven: stickersGiven ?? this.stickersGiven,
      stickersReceived: stickersReceived ?? this.stickersReceived,
      stickersPasted: stickersPasted ?? this.stickersPasted,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'collectorName': collectorName,
    'date': date.toIso8601String(),
    'stickersGiven': stickersGiven,
    'stickersReceived': stickersReceived,
    'stickersPasted': stickersPasted,
  };

  factory SwapTransaction.fromJson(Map<String, dynamic> json) => SwapTransaction(
    id: json['id'] as String,
    collectorName: json['collectorName'] as String,
    date: DateTime.parse(json['date'] as String),
    stickersGiven: List<String>.from(json['stickersGiven'] as List),
    stickersReceived: List<String>.from(json['stickersReceived'] as List),
    stickersPasted: List<String>.from(json['stickersPasted'] as List? ?? []),
  );
}
