class PromotionModel {
  final String id;
  final String name;
  final String code;
  final double discountPercentage;
  final DateTime validUntil;
  final String notes;
  final bool isActive;
  final bool appliesToAllServices;

  PromotionModel({
    required this.id,
    required this.name,
    required this.code,
    required this.discountPercentage,
    required this.validUntil,
    this.notes = '',
    this.isActive = true,
    this.appliesToAllServices = true,
  });

  factory PromotionModel.fromFirestore(Map<String, dynamic> data, String id) {
    return PromotionModel(
      id: id,
      name: data['name'] ?? '',
      code: data['code'] ?? '',
      discountPercentage: (data['discountPercentage'] ?? 0).toDouble(),
      validUntil: DateTime.parse(
          data['validUntil'] ?? DateTime.now().toIso8601String()),
      notes: data['notes'] ?? '',
      isActive: data['isActive'] ?? true,
      appliesToAllServices: data['appliesToAllServices'] ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'code': code,
      'discountPercentage': discountPercentage,
      'validUntil': validUntil.toIso8601String(),
      'notes': notes,
      'isActive': isActive,
      'appliesToAllServices': appliesToAllServices,
    };
  }
}
