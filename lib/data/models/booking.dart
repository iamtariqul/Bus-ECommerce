import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:task_manger/data/models/car_service_product.dart';

class Booking {
  final String id;
  final String serviceId;
  final String serviceName;
  final double servicePrice;
  final String customerName;
  final String phoneNumber;
  final DateTime appointmentDate;
  final String appointmentTime;
  final String status; // 'pending', 'confirmed', 'completed', 'cancelled'
  final DateTime createdAt;
  final String userId;

  Booking({
    required this.id,
    required this.serviceId,
    required this.serviceName,
    required this.servicePrice,
    required this.customerName,
    required this.phoneNumber,
    required this.appointmentDate,
    required this.appointmentTime,
    this.status = 'pending',
    required this.createdAt,
    required this.userId,
  });

  // Create from Firebase document
  factory Booking.fromFirebase(String id, Map<String, dynamic> data) {
    // Handle date conversion
    DateTime? appointmentDate;
    final dateField = data['appointmentDate'];
    
    if (dateField is Timestamp) {
      appointmentDate = dateField.toDate();
    } else if (dateField is DateTime) {
      appointmentDate = dateField;
    }
    
    // Handle created timestamp
    DateTime? createdTimestamp;
    final createdAtField = data['createdAt'];
    
    if (createdAtField is Timestamp) {
      createdTimestamp = createdAtField.toDate();
    } else if (createdAtField is DateTime) {
      createdTimestamp = createdAtField;
    }

    // Get status and ensure it's lowercase for consistency
    String status = (data['status'] ?? 'pending').toString().toLowerCase();

    return Booking(
      id: id,
      serviceId: data['serviceId'] ?? '',
      serviceName: data['serviceName'] ?? '',
      servicePrice: (data['servicePrice'] ?? 0.0).toDouble(),
      customerName: data['customerName'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      appointmentDate: appointmentDate ?? DateTime.now(),
      appointmentTime: data['appointmentTime'] ?? '',
      status: status,
      createdAt: createdTimestamp ?? DateTime.now(),
      userId: data['userId'] ?? '',
    );
  }

  // Convert to map for Firebase
  Map<String, dynamic> toFirebase() {
    return {
      'serviceId': serviceId,
      'serviceName': serviceName,
      'servicePrice': servicePrice,
      'customerName': customerName,
      'phoneNumber': phoneNumber,
      'appointmentDate': Timestamp.fromDate(appointmentDate),
      'appointmentTime': appointmentTime,
      'status': status.toLowerCase(), // Ensure lowercase storage
      'createdAt': FieldValue.serverTimestamp(),
      'userId': userId,
    };
  }

  // Create booking from service
  factory Booking.fromService({
    required CarServiceProduct service,
    required String customerName,
    required String phoneNumber,
    required DateTime appointmentDate,
    required String appointmentTime,
    required String userId,
  }) {
    return Booking(
      id: '',
      serviceId: service.id,
      serviceName: service.name,
      servicePrice: service.price,
      customerName: customerName,
      phoneNumber: phoneNumber,
      appointmentDate: appointmentDate,
      appointmentTime: appointmentTime,
      createdAt: DateTime.now(),
      userId: userId,
    );
  }
} 