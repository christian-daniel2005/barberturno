class PromotionModel {
  final String id;
  final String code;
  final double discountPercentage;
  final DateTime validUntil;
  final bool isActive;

  PromotionModel({
    required this.id,
    required this.code,
    required this.discountPercentage,
    required this.validUntil,
    this.isActive = true,
  });

  factory PromotionModel.fromFirestore(Map<String, dynamic> data, String id) {
    return PromotionModel(
      id: id,
      code: data['code'] ?? '',
      discountPercentage: (data['discountPercentage'] ?? 0).toDouble(),
      validUntil: DateTime.parse(data['validUntil'] ?? DateTime.now().toIso8601String()),
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'code': code,
      'discountPercentage': discountPercentage,
      'validUntil': validUntil.toIso8601String(),
      'isActive': isActive,
    };
  }
}
