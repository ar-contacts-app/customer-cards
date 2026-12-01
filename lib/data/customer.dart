class Customer {
  final int? id;
  final String name;
  final int familySize;
  final String pin;
  final bool cardReceived;
  final bool goodsDelivered;
  final int createdAt;

  const Customer({
    this.id,
    required this.name,
    this.familySize = 1,
    this.pin = '',
    this.cardReceived = false,
    this.goodsDelivered = false,
    required this.createdAt,
  });

  Customer copyWith({
    String? name,
    int? familySize,
    String? pin,
    bool? cardReceived,
    bool? goodsDelivered,
  }) =>
      Customer(
        id: id,
        name: name ?? this.name,
        familySize: familySize ?? this.familySize,
        pin: pin ?? this.pin,
        cardReceived: cardReceived ?? this.cardReceived,
        goodsDelivered: goodsDelivered ?? this.goodsDelivered,
        createdAt: createdAt,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'family_size': familySize,
        'pin': pin,
        'card_received': cardReceived ? 1 : 0,
        'goods_delivered': goodsDelivered ? 1 : 0,
        'created_at': createdAt,
      };

  factory Customer.fromMap(Map<String, Object?> m) => Customer(
        id: m['id'] as int?,
        name: (m['name'] as String?) ?? '',
        familySize: (m['family_size'] as int?) ?? 1,
        pin: (m['pin'] as String?) ?? '',
        cardReceived: (m['card_received'] as int?) == 1,
        goodsDelivered: (m['goods_delivered'] as int?) == 1,
        createdAt: (m['created_at'] as int?) ?? 0,
      );
}
