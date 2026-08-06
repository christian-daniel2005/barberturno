import 'package:cloud_firestore/cloud_firestore.dart';

class RewardsModel {
  final String id;
  final String name;
  final String description;
  final int pointsCost;
  final bool isActive;

  RewardsModel({
    required this.id,
    required this.name,
    required this.description,
    required this.pointsCost,
    this.isActive = true,
  });

  factory RewardsModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return RewardsModel(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      pointsCost: data['pointsCost'] ?? 0,
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'pointsCost': pointsCost,
      'isActive': isActive,
    };
  }
}
