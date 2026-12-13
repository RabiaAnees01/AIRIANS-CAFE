import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../models/admin_alert_model.dart';
import '../models/in_app_notification.dart';
import '../models/order_model.dart';
import '../services/cafeteria_service.dart';
import '../theme/app_theme.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _service = CafeteriaService.instance;
  bool _markingAll = false;

  late final _profileStream = _service.watchCurrentUserProfile();
  late final _notificationsStream = _service.currentUserNotifications;
  late final _ordersStream = _service.currentUser == null
      ? Stream<List<OrderModel>>.value(const [])
      : _service.getOrdersForUser(_service.currentUser!.uid);
  late final _adminAlertsStream = _service.adminAlerts;

  void _goBack(BuildContext context) {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, '/home');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Back',
        onPressed: () => _goBack(context),
        icon: const Icon(Icons.arrow_back),
      ),
      title: const Text('Notifications'),
    ),
    body: StreamBuilder<Map<String, dynamic>>(
      stream: _profileStream,
      builder: (context, profileSnapshot) {
        final profile = profileSnapshot.data ?? const <String, dynamic>{};
        final settings = profile['settings'] is Map
            ? Map<String, dynamic>.from(profile['settings'] as Map)
            : const <String, dynamic>{};
        final orderUpdates = settings['orderUpdates'] as bool? ?? true;
        final role = (profile['role'] as String? ?? '').trim().toLowerCase();

        return StreamBuilder<List<Map<String, dynamic>>>(
          stream: _notificationsStream,
          builder: (context, notificationSnapshot) {
            final errors = <Object>[
              if (profileSnapshot.hasError) profileSnapshot.error!,
              if (notificationSnapshot.hasError) notificationSnapshot.error!,
            ];
            final documents = notificationSnapshot.data ?? const [];
            if (role == 'admin') {
              return StreamBuilder<List<AdminAlertModel>>(
                stream: _adminAlertsStream,
                builder: (context, alertsSnapshot) {
                  if (alertsSnapshot.hasError) errors.add(alertsSnapshot.error!);
                  return _buildFeed(
                    profile: profile,
                    documents: documents,
                    adminAlerts: alertsSnapshot.data ?? const [],
                    errors: errors,
                  );
                },
              );
            }
            if (role == 'student' && orderUpdates) {
              return StreamBuilder<List<OrderModel>>(
                stream: _ordersStream,
                builder: (context, ordersSnapshot) {
                  if (ordersSnapshot.hasError) errors.add(ordersSnapshot.error!);
                  return _buildFeed(
                    profile: profile,
                    documents: documents,
                    orders: ordersSnapshot.data ?? const [],
                    errors: errors,
                  );
                },
              );
            }
            return _buildFeed(
              profile: profile,
              documents: documents,
              errors: errors,
            );
          },
        );
      },
    ),
  );

  Widget _buildFeed({
    required Map<String, dynamic> profile,
    required List<Map<String, dynamic>> documents,
    List<OrderModel> orders = const [],
    List<AdminAlertModel> adminAlerts = const [],
    List<Object> errors = const [],
  }) {
    final storedReadIds = profile['readNotificationIds'];
    final readIds = storedReadIds is List
        ? storedReadIds.whereType<String>().toSet()
        : <String>{};
    final settings = profile['settings'] is Map
        ? Map<String, dynamic>.from(profile['settings'] as Map)
        : const <String, dynamic>{};
    final orderUpdates = settings['orderUpdates'] as bool? ?? true;
    final notifications = <InAppNotification>[
      ...InAppNotification.samples(
        readIds,
      ).where((item) => orderUpdates || item.id != InAppNotification.sampleIds[0]),
      ...documents.where((data) {
        final type = _nonEmpty(data['type'])?.toLowerCase() ?? '';
        return orderUpdates || !type.contains('order');
      }).map((data) {
        final type = _nonEmpty(data['type'])?.toLowerCase() ?? '';
        final createdAt = _dateFrom(data['createdAt']);
        return InAppNotification(
          id: data['id'] as String? ?? '',
          title: _nonEmpty(data['title']) ?? 'Cafeteria Update',
          message: _nonEmpty(data['message']) ?? 'There is a new update.',
          icon: type.contains('order')
              ? Icons.receipt_long_outlined
              : type.contains('stock') || type.contains('price')
              ? Icons.inventory_2_outlined
              : type.contains('deal')
              ? Icons.local_offer_outlined
              : Icons.notifications_active_outlined,
          kind: NotificationKind.firestore,
          isRead: data['isRead'] as bool? ?? false,
          createdAt: createdAt,
          timeLabel: _formatDate(createdAt),
        );
      }),
      ...orders.map((order) {
        final id = InAppNotification.orderNotificationId(
          order.id,
          order.status,
        );
        final isReady = order.status.toLowerCase() == 'ready';
        final isCompleted = order.status.toLowerCase() == 'completed';
        final isPreparing = order.status.toLowerCase() == 'preparing';
        return InAppNotification(
          id: id,
          title: isCompleted
              ? 'Order Completed'
              : isReady
              ? 'Ready for Pickup'
              : isPreparing
              ? 'Order Being Prepared'
              : 'Order Confirmed',
          message:
              'Order #${order.number} • ${order.itemName} • Token ${order.token}',
          icon: isReady || isCompleted
              ? Icons.check_circle_outline
              : Icons.receipt_long_outlined,
          kind: NotificationKind.order,
          isRead: readIds.contains(id),
          createdAt: order.createdAt,
          timeLabel: _formatDate(order.createdAt),
          orderId: order.id,
        );
      }),
      ...adminAlerts.map((alert) {
        final id = InAppNotification.adminAlertNotificationId(alert.id);
        return InAppNotification(
          id: id,
          title: alert.title,
          message: alert.message,
          icon: Icons.notifications_active_outlined,
          kind: NotificationKind.adminAlert,
          isRead: readIds.contains(id),
          timeLabel: alert.time,
        );
      }),
    ];
    notifications.sort((a, b) {
      if (a.createdAt == null) return b.createdAt == null ? 0 : 1;
      if (b.createdAt == null) return -1;
      return b.createdAt!.compareTo(a.createdAt!);
    });

    final unreadCount = notifications.where((item) => !item.isRead).length;
    return Column(
      children: [
        if (errors.isNotEmpty)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.amber.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Some live updates could not be loaded. Cached and sample updates remain available. '
              '${CafeteriaService.friendlyError(errors.first)}',
              style: const TextStyle(color: AppTheme.ink, fontSize: 12),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 6),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Recent activity',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              TextButton.icon(
                onPressed: unreadCount == 0 || _markingAll
                    ? null
                    : () => _markAllAsRead(notifications),
                icon: _markingAll
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.done_all),
                label: const Text('Mark all as read'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: notifications.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final notification = notifications[index];
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: (notification.isRead
                            ? AppTheme.muted
                            : AppTheme.amber)
                        .withValues(alpha: 0.12),
                    child: Icon(
                      notification.icon,
                      color: notification.isRead
                          ? AppTheme.muted
                          : AppTheme.amber,
                    ),
                  ),
                  title: Text(
                    notification.title,
                    style: TextStyle(
                      fontWeight: notification.isRead
                          ? FontWeight.w500
                          : FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${notification.message}\n${notification.timeLabel ?? _formatDate(notification.createdAt)}',
                  ),
                  isThreeLine: true,
                  trailing: notification.isRead
                      ? const Icon(Icons.chevron_right, color: AppTheme.muted)
                      : const Icon(Icons.circle, color: AppTheme.amber, size: 10),
                  onTap: () => _openNotification(notification),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _openNotification(InAppNotification notification) async {
    try {
      if (!notification.isRead) {
        if (notification.kind == NotificationKind.firestore) {
          await _service.markNotificationRead(notification.id);
        } else {
          await _service.markGeneratedNotificationsRead([notification.id]);
        }
      }
      if (notification.orderId != null && mounted) {
        await Navigator.pushNamed(
          context,
          '/track-order',
          arguments: notification.orderId,
        );
      }
    } catch (error) {
      if (mounted) {
        _showMessage(
          'Unable to update notification: '
          '${CafeteriaService.friendlyError(error)}',
        );
      }
    }
  }

  Future<void> _markAllAsRead(List<InAppNotification> notifications) async {
    final unread = notifications.where((item) => !item.isRead).toList();
    setState(() => _markingAll = true);
    try {
      await _service.markAllNotificationsRead(
        firestoreIds: unread
            .where((item) => item.kind == NotificationKind.firestore)
            .map((item) => item.id)
            .toList(),
        generatedIds: unread
            .where((item) => item.kind != NotificationKind.firestore)
            .map((item) => item.id)
            .toList(),
      );
    } catch (error) {
      if (mounted) {
        _showMessage(
          'Unable to mark notifications as read: '
          '${CafeteriaService.friendlyError(error)}',
        );
      }
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  static String? _nonEmpty(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  static DateTime? _dateFrom(Object? value) => switch (value) {
    Timestamp timestamp => timestamp.toDate(),
    DateTime dateTime => dateTime,
    _ => null,
  };

  static String _formatDate(DateTime? date) => date == null
      ? 'Just now'
      : '${date.toLocal().month}/${date.toLocal().day}/${date.toLocal().year}';
}
