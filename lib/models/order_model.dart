import 'package:cloud_firestore/cloud_firestore.dart';

class OrderModel {
  const OrderModel({
    required this.id,
    required this.number,
    required this.itemCount,
    required this.pickupTime,
    required this.token,
    required this.itemName,
    required this.total,
    this.status = 'Received',
    this.userId,
    this.vendorId,
    this.rollNumber = '',
    this.createdAt,
  });

  final String id;
  final String number;
  final int itemCount;
  final String pickupTime;
  final String token;
  final String itemName;
  final int total;
  final String status;
  final String? userId;
  final String? vendorId;
  final String rollNumber;
  final DateTime? createdAt;

  factory OrderModel.fromMap(String id, Map<String, dynamic> data) {
    final createdAtValue = data['createdAt'];
    final createdAt = switch (createdAtValue) {
      Timestamp value => value.toDate(),
      DateTime value => value,
      _ => null,
    };
    return OrderModel(
      id: id,
      number: id.substring(0, id.length < 6 ? id.length : 6).toUpperCase(),
      itemCount: (data['itemCount'] as num?)?.toInt() ?? 1,
      pickupTime: data['pickupTime'] as String? ?? 'Not set',
      token: data['token'] as String? ?? 'Pending',
      itemName: data['itemName'] as String? ?? 'Order',
      total: (data['total'] as num?)?.toInt() ?? 0,
      status: data['status'] as String? ?? 'Received',
      userId: data['userId'] as String?,
      vendorId: data['vendorId'] as String?,
      rollNumber: data['rollNumber'] as String? ?? '',
      createdAt: createdAt,
    );
  }
}
