import 'package:material_ui/material_ui.dart';

enum NotificationKind { firestore, order, sample, adminAlert }

class InAppNotification {
  const InAppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.icon,
    required this.kind,
    required this.isRead,
    this.createdAt,
    this.timeLabel,
    this.orderId,
  });

  final String id;
  final String title;
  final String message;
  final IconData icon;
  final NotificationKind kind;
  final bool isRead;
  final DateTime? createdAt;
  final String? timeLabel;
  final String? orderId;

  static const sampleIds = [
    'sample_order_confirmed',
    'sample_cafeteria_deal',
    'sample_stock_update',
  ];

  static String orderNotificationId(String orderId, String status) =>
      'order_${orderId}_${status.toLowerCase()}';

  static String adminAlertNotificationId(String alertId) => 'admin_$alertId';

  static List<InAppNotification> samples(Set<String> readIds) => [
    InAppNotification(
      id: sampleIds[0],
      title: 'Order Confirmed',
      message: 'Your order has been received and is being prepared.',
      icon: Icons.receipt_long_outlined,
      kind: NotificationKind.sample,
      isRead: readIds.contains(sampleIds[0]),
      timeLabel: 'Sample update',
    ),
    InAppNotification(
      id: sampleIds[1],
      title: 'New Cafeteria Deal',
      message: 'Enjoy a fresh meal deal from the cafeteria today.',
      icon: Icons.local_offer_outlined,
      kind: NotificationKind.sample,
      isRead: readIds.contains(sampleIds[1]),
      timeLabel: 'Sample update',
    ),
    InAppNotification(
      id: sampleIds[2],
      title: 'Stock / Price Update',
      message: 'Menu availability and prices may change during the day.',
      icon: Icons.campaign_outlined,
      kind: NotificationKind.sample,
      isRead: readIds.contains(sampleIds[2]),
      timeLabel: 'Sample update',
    ),
  ];
}
