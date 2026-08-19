import 'package:cloud_firestore/cloud_firestore.dart';

class ServiceModel {
  final String id;
  final String name;
  final String description;
  final String category; // tipo de servicio: permite filtrar barberos por especialidad
  final double price;
  final int durationMinutes;
  final String? imageUrl;
  final bool isActive;

  ServiceModel({
    required this.id,
    required this.name,
    required this.description,
    this.category = '',
    required this.price,
    required this.durationMinutes,
    this.imageUrl,
    this.isActive = true,
  });

  factory ServiceModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final name = data['name'] ?? '';
    final description = data['description'] ?? '';
    final category = data['category'] ?? '';
    final rawPrice = (data['price'] ?? 0).toDouble();
    final normalizedText = _normalizeText('$category $name $description');
    final adjustedPrice = _normalizeServicePrice(normalizedText, rawPrice);
    return ServiceModel(
      id: doc.id,
      name: name,
      description: description,
      category: category,
      price: adjustedPrice,
      durationMinutes: data['durationMinutes'] ?? 30,
      imageUrl: data['imageUrl'],
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'category': category,
      'price': price,
      'durationMinutes': durationMinutes,
      'imageUrl': imageUrl,
      'isActive': isActive,
    };
  }

  static double _normalizeServicePrice(String normalizedText, double price) {
    final isVarones = normalizedText.contains('varon') ||
        normalizedText.contains('varones') ||
        normalizedText.contains('cabello') ||
        normalizedText.contains('corte');

    if (isVarones && (price - 15).abs() < 0.01) {
      return 25;
    }
    return price;
  }

  static String _normalizeText(String input) {
    return input
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
