import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/app_constants.dart';

class PointsModel {
  final String id;
  final int pointsEarned;
  final String reason;
  final String appointmentId;
  final DateTime createdAt;
  final String entryType;
  final String? rewardId;
  final String? rewardName;
  final String? redemptionRequestId;

  PointsModel({
    required this.id,
    required this.pointsEarned,
    required this.reason,
    required this.appointmentId,
    required this.createdAt,
    this.entryType = AppConstants.pointsEntryEarned,
    this.rewardId,
    this.rewardName,
    this.redemptionRequestId,
  });

  factory PointsModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? const {};
    return PointsModel(
      id: doc.id,
      pointsEarned: (data['pointsEarned'] as num?)?.toInt() ?? 0,
      reason: data['reason'] ?? '',
      appointmentId: data['appointmentId'] ?? '',
      createdAt: _parseCreatedAt(data['createdAt']),
      entryType: data['entryType'] ?? AppConstants.pointsEntryEarned,
      rewardId: data['rewardId'],
      rewardName: data['rewardName'],
      redemptionRequestId: data['redemptionRequestId'],
    );
  }

  factory PointsModel.fromAppointment(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? const {};
    final serviceName = data['serviceName']?.toString() ?? 'Servicio atendido';
    return PointsModel(
      id: doc.id,
      pointsEarned: (data['pointsAwarded'] as num?)?.toInt() ?? 0,
      reason: 'Servicio atendido: $serviceName',
      appointmentId: doc.id,
      createdAt: _parseCreatedAt(data['completedAt'] ?? data['createdAt']),
      entryType: AppConstants.pointsEntryEarned,
    );
  }

  bool get isRedemption => entryType == AppConstants.pointsEntryRedeemed;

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
      'entryType': entryType,
      'rewardId': rewardId,
      'rewardName': rewardName,
      'redemptionRequestId': redemptionRequestId,
    };
  }
}
