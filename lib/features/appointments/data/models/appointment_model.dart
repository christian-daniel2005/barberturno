import 'package:cloud_firestore/cloud_firestore.dart';

class AppointmentModel {
  final String id;
  final String clientId;
  final String clientName;
  final String barberId;
  final String barberName;
  final String serviceId;
  final String serviceName;
  final double servicePrice;
  final DateTime dateTime;
  final int durationMinutes;
  final String status; // pending, confirmed, rejected, completed, cancelled
  final int pointsAwarded;
  final String? notes;
  final String? branchId;
  final String? branchName;
  final DateTime createdAt;

  AppointmentModel({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.barberId,
    required this.barberName,
    required this.serviceId,
    required this.serviceName,
    required this.servicePrice,
    required this.dateTime,
    required this.durationMinutes,
    required this.status,
    this.pointsAwarded = 0,
    this.notes,
    this.branchId,
    this.branchName,
    required this.createdAt,
  });

  factory AppointmentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppointmentModel(
      id: doc.id,
      clientId: data['clientId'] ?? '',
      clientName: data['clientName'] ?? '',
      barberId: data['barberId'] ?? '',
      barberName: data['barberName'] ?? '',
      serviceId: data['serviceId'] ?? '',
      serviceName: data['serviceName'] ?? '',
      servicePrice: (data['servicePrice'] ?? 0).toDouble(),
      dateTime: _parseTimestamp(data['dateTime']),
      durationMinutes: data['durationMinutes'] ?? 30,
      status: data['status'] ?? 'pending',
      pointsAwarded: (data['pointsAwarded'] as num?)?.toInt() ?? 0,
      notes: data['notes'],
      branchId: data['branchId'],
      branchName: data['branchName'],
      createdAt: _parseTimestamp(data['createdAt']),
    );
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    if (value is DateTime) return value;
    return DateTime.now();
  }

  Map<String, dynamic> toFirestore() {
    return {
      'clientId': clientId,
      'clientName': clientName,
      'barberId': barberId,
      'barberName': barberName,
      'serviceId': serviceId,
      'serviceName': serviceName,
      'servicePrice': servicePrice,
      'dateTime': Timestamp.fromDate(dateTime),
      'durationMinutes': durationMinutes,
      'status': status,
      'pointsAwarded': pointsAwarded,
      'notes': notes,
      'branchId': branchId,
      'branchName': branchName,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  AppointmentModel copyWith({String? status, String? notes}) {
    return AppointmentModel(
      id: id,
      clientId: clientId,
      clientName: clientName,
      barberId: barberId,
      barberName: barberName,
      serviceId: serviceId,
      serviceName: serviceName,
      servicePrice: servicePrice,
      dateTime: dateTime,
      durationMinutes: durationMinutes,
      status: status ?? this.status,
      pointsAwarded: pointsAwarded,
      notes: notes ?? this.notes,
      branchId: branchId,
      branchName: branchName,
      createdAt: createdAt,
    );
  }
}
