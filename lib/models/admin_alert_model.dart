import 'package:cloud_firestore/cloud_firestore.dart';

class AdminAlertModel {
  const AdminAlertModel({
    required this.id,
    required this.title,
    required this.time,
    required this.message,
  });

  final String id;
  final String title;
  final String time;
  final String message;

  factory AdminAlertModel.fromMap(String id, Map<String, dynamic> data) {
    final createdAt = data['createdAt'];
    final timestamp = switch (createdAt) {
      Timestamp value => value.toDate(),
      DateTime value => value,
      _ => null,
    };
    final time = timestamp == null
        ? 'Just now'
        : timestamp.toLocal().toString().substring(0, 16);
    final rawTitle = (data['title'] as String?)?.trim();
    final rawMessage = (data['message'] as String?)?.trim();
    return AdminAlertModel(
      id: id,
      title: rawTitle == null || rawTitle.isEmpty ? 'Alert' : rawTitle,
      time: time,
      message: rawMessage ?? '',
    );
  }
}
