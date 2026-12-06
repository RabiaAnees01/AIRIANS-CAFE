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
    this.paymentMethod = 'Cash',
    this.paymentStatus = 'Pending',
    this.transactionId,
    this.paidAt,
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
  final String paymentMethod;
  final String paymentStatus;
  final String? transactionId;
  final DateTime? paidAt;

  factory OrderModel.fromMap(String id, Map<String, dynamic> data) {
    DateTime? dateFrom(Object? value) => switch (value) {
      Timestamp timestamp => timestamp.toDate(),
      DateTime date => date,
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
      createdAt: dateFrom(data['createdAt']),
      paymentMethod: data['paymentMethod'] as String? ?? 'Cash',
      paymentStatus: data['paymentStatus'] as String? ?? 'Pending',
      transactionId: data['transactionId'] as String?,
      paidAt: dateFrom(data['paidAt']),
    );
  }
}
