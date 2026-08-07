import 'package:cloud_firestore/cloud_firestore.dart';

class PointsModel {
  final String id;
  final int pointsEarned;
  final String reason;
  final String appointmentId;
  final DateTime createdAt;

  PointsModel({
    required this.id,
    required this.pointsEarned,
    required this.reason,
    required this.appointmentId,
    required this.createdAt,
  });

  factory PointsModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PointsModel(
      id: doc.id,
      pointsEarned: data['pointsEarned'] ?? 0,
      reason: data['reason'] ?? '',
      appointmentId: data['appointmentId'] ?? '',
      createdAt: _parseCreatedAt(data['createdAt']),
    );
  }

  static DateTime _parseCreatedAt(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    if (value is DateTime) return value;
    return DateTime.now();
  }

  Map<String, dynamic> toFirestore() {
    return {
      'pointsEarned': pointsEarned,
      'reason': reason,
      'appointmentId': appointmentId,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
