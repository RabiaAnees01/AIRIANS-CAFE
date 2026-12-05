import 'package:material_ui/material_ui.dart';

import '../models/admin_alert_model.dart';
import '../models/order_model.dart';
import '../services/cafeteria_service.dart';
import '../theme/app_theme.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  void _goBack(BuildContext context) {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, '/home');
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
    future: CafeteriaService.instance.getCurrentUserRole(),
    builder: (context, roleSnapshot) {
      final role = roleSnapshot.data;
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Back',
            onPressed: () => _goBack(context),
            icon: const Icon(Icons.arrow_back),
          ),
          title: const Text('Notifications'),
        ),
        body: roleSnapshot.hasError
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Unable to load notifications: '
                    '${CafeteriaService.friendlyError(roleSnapshot.error!)}',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : role == null
            ? const Center(child: CircularProgressIndicator())
            : role == 'admin'
            ? const _AdminNotifications()
            : const _OrderNotifications(),
      );
    },
  );
}

class _OrderNotifications extends StatelessWidget {
  const _OrderNotifications();
  @override
  Widget build(BuildContext context) => StreamBuilder<List<OrderModel>>(
    stream: CafeteriaService.instance.allOrders,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return _ErrorState(
          message:
              'Unable to load order updates: '
              '${CafeteriaService.friendlyError(snapshot.error!)}',
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final orders = snapshot.data!;
      if (orders.isEmpty) {
        return const _EmptyState(
          message: 'You are all caught up. New order updates will appear here.',
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: orders.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final order = orders[index];
          final isReady = order.status == 'Ready';
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: (isReady ? AppTheme.emerald : AppTheme.amber)
                    .withValues(alpha: 0.12),
                child: Icon(
                  isReady ? Icons.check_circle_outline : Icons.receipt_long,
                  color: isReady ? AppTheme.emerald : AppTheme.amber,
                ),
              ),
              title: Text(
                isReady ? 'Order ready for pickup' : 'Order ${order.status}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '#${order.number} • ${order.itemName} • Token ${order.token}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pushNamed(
                context,
                '/track-order',
                arguments: order.id,
              ),
            ),
          );
        },
      );
    },
  );
}

class _AdminNotifications extends StatelessWidget {
  const _AdminNotifications();

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<List<AdminAlertModel>>(
        stream: CafeteriaService.instance.adminAlerts,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _ErrorState(
              message:
                  'Unable to load announcements: '
                  '${CafeteriaService.friendlyError(snapshot.error!)}',
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.data!.isEmpty) {
            return const _EmptyState(
              message: 'There are no announcements or alerts right now.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final alert = snapshot.data![index];
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppTheme.background,
                    child: Icon(
                      Icons.notifications_active_outlined,
                      color: AppTheme.amber,
                    ),
                  ),
                  title: Text(
                    alert.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(alert.message),
                  trailing: Text(
                    alert.time,
                    style: const TextStyle(
                      color: AppTheme.muted,
                      fontSize: 11,
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(message, textAlign: TextAlign.center),
    ),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(message, textAlign: TextAlign.center),
    ),
  );
}
