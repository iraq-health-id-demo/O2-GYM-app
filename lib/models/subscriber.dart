class Subscriber {
  final int? id;
  final String fullName;
  final String phone;
  final String? email;
  final String? notes;
  final String? photoPath;
  final String planName;
  final double price;
  final DateTime startDate;
  final DateTime expiryDate;
  final DateTime createdAt;

  Subscriber({
    this.id,
    required this.fullName,
    required this.phone,
    this.email,
    this.notes,
    this.photoPath,
    required this.planName,
    required this.price,
    required this.startDate,
    required this.expiryDate,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isExpired {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final expDateOnly = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    return expDateOnly.isBefore(todayStart);
  }

  bool get isExpiringSoon {
    if (isExpired) return false;
    final days = daysRemaining;
    return days >= 0 && days <= 5;
  }

  int get daysRemaining {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final expDateOnly = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    return expDateOnly.difference(todayStart).inDays;
  }

  int get daysOverdue {
    if (!isExpired) return 0;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final expDateOnly = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    return todayStart.difference(expDateOnly).inDays;
  }

  Subscriber copyWith({
    int? id,
    String? fullName,
    String? phone,
    String? email,
    String? notes,
    String? photoPath,
    bool clearPhoto = false,
    String? planName,
    double? price,
    DateTime? startDate,
    DateTime? expiryDate,
    DateTime? createdAt,
  }) {
    return Subscriber(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      notes: notes ?? this.notes,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
      planName: planName ?? this.planName,
      price: price ?? this.price,
      startDate: startDate ?? this.startDate,
      expiryDate: expiryDate ?? this.expiryDate,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fullName': fullName,
      'phone': phone,
      'email': email,
      'notes': notes,
      'photoPath': photoPath,
      'planName': planName,
      'price': price,
      'startDate': startDate.toIso8601String(),
      'expiryDate': expiryDate.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Subscriber.fromMap(Map<String, dynamic> map) {
    return Subscriber(
      id: map['id'] as int?,
      fullName: map['fullName'] as String,
      phone: map['phone'] as String,
      email: map['email'] as String?,
      notes: map['notes'] as String?,
      photoPath: map['photoPath'] as String?,
      planName: map['planName'] as String,
      price: (map['price'] as num).toDouble(),
      startDate: DateTime.parse(map['startDate'] as String),
      expiryDate: DateTime.parse(map['expiryDate'] as String),
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
