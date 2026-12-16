import 'package:material_ui/material_ui.dart';

import '../models/order_model.dart';
import '../services/cafeteria_service.dart';
import '../theme/app_theme.dart';

Widget _backButton(BuildContext context, {String fallbackRoute = '/home'}) =>
    IconButton(
      tooltip: 'Back',
      onPressed: () {
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        } else {
          Navigator.pushReplacementNamed(context, fallbackRoute);
        }
      },
      icon: const Icon(Icons.arrow_back),
    );

class TrackOrderScreen extends StatelessWidget {
  const TrackOrderScreen({super.key});

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
    future: CafeteriaService.instance.getCurrentUserRole(),
    builder: (context, roleSnapshot) {
      if (roleSnapshot.hasError) {
        return Scaffold(
          appBar: AppBar(
            leading: _backButton(context),
            title: const Text('Track Order'),
          ),
          body: Center(
            child: Text(
              'Unable to verify your role: '
              '${CafeteriaService.friendlyError(roleSnapshot.error!)}',
            ),
          ),
        );
      }
      if (!roleSnapshot.hasData) {
        return Scaffold(
          appBar: AppBar(
            leading: _backButton(context),
            title: const Text('Track Order'),
          ),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      final role = roleSnapshot.data!;
      if (role == 'vendor') return const _VendorOrdersScreen();
      if (role != 'student') {
        return Scaffold(
          appBar: AppBar(
            leading: _backButton(context),
            title: const Text('Track Order'),
          ),
          body: const Center(
            child: Text('Order tracking is available to student accounts.'),
          ),
        );
      }
      return const _StudentOrdersScreen();
    },
  );
}

class _StudentOrdersScreen extends StatelessWidget {
  const _StudentOrdersScreen();

  @override
  Widget build(BuildContext context) {
    final service = CafeteriaService.instance;
    final user = service.currentUser;
    final requestedOrderId = ModalRoute.of(context)?.settings.arguments;
    if (user == null) {
      return const _MessageScreen(
        message: 'Please sign in to view your orders.',
      );
    }
    if (requestedOrderId is String && requestedOrderId.trim().isNotEmpty) {
      return StreamBuilder<OrderModel?>(
        stream: service.watchOrder(requestedOrderId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _MessageScreen(
              message:
                  'Unable to track order: '
                  '${CafeteriaService.friendlyError(snapshot.error!)}',
            );
          }
          if (!snapshot.hasData) {
            return const _LoadingScreen();
          }
          final order = snapshot.data;
          if (order == null || order.userId != user.uid) {
            return const _MessageScreen(
              message: 'This order is unavailable for your account.',
            );
          }
          return _OrderDetailsScreen(order: order);
        },
      );
    }
    return Scaffold(
      appBar: AppBar(
        leading: _backButton(context),
        title: const Text('My Orders'),
      ),
      body: StreamBuilder<List<OrderModel>>(
        stream: service.getOrdersForUser(user.uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load your orders: '
                  '${CafeteriaService.friendlyError(snapshot.error!)}',
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.data!.isEmpty) {
            return const Center(child: Text('You have no orders yet.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final order = snapshot.data![index];
              return _OrderListTile(
                order: order,
                onTap: () => Navigator.pushNamed(
                  context,
                  '/track-order',
                  arguments: order.id,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _VendorOrdersScreen extends StatelessWidget {
  const _VendorOrdersScreen();

  Future<void> _advanceOrder(BuildContext context, OrderModel order) async {
    if (order.id.trim().isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid order ID. Unable to update.')),
        );
      }
      return;
    }
    final nextStatus = switch (order.status) {
      'Received' => 'Preparing',
      'Preparing' => 'Ready',
      'Ready' => 'Completed',
      _ => null,
    };
    if (nextStatus == null) return;
    try {
      await CafeteriaService.instance.updateOrderStatus(order.id, nextStatus);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Order #${order.number} marked $nextStatus.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Unable to update order: '
              '${CafeteriaService.friendlyError(error)}',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = CafeteriaService.instance.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(
        leading: _backButton(context, fallbackRoute: '/vendor'),
        title: const Text('Incoming Orders'),
      ),
      body: StreamBuilder<List<OrderModel>>(
        stream: CafeteriaService.instance.allOrders,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load incoming orders: '
                  '${CafeteriaService.friendlyError(snapshot.error!)}',
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final orders = snapshot.data!
              .where((order) => uid != null && order.vendorId == uid)
              .toList();
          if (orders.isEmpty) {
            return const Center(child: Text('No incoming orders.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final order = orders[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _OrderListTile(order: order),
                      if (const ['Received', 'Preparing', 'Ready'].contains(
                        order.status,
                      )) ...[
                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: () => _advanceOrder(context, order),
                          child: Text(
                            switch (order.status) {
                              'Received' => 'Start Preparing',
                              'Preparing' => 'Mark Ready',
                              _ => 'Mark Completed',
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _OrderDetailsScreen extends StatelessWidget {
  const _OrderDetailsScreen({required this.order});

  final OrderModel order;

  static const _steps = ['Received', 'Preparing', 'Ready', 'Completed'];

  @override
  Widget build(BuildContext context) {
    final step = _steps.indexOf(order.status).clamp(0, _steps.length - 1);
    return Scaffold(
      appBar: AppBar(
        leading: _backButton(context),
        title: const Text('Track Order'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    'Order #${order.number}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text('${order.itemCount} × ${order.itemName}'),
                  Text('Rs. ${order.total} • ${order.pickupTime}'),
                  const SizedBox(height: 10),
                  Text(
                    'Token ${order.token}',
                    style: const TextStyle(
                      color: AppTheme.navy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Payment: ${order.paymentMethod} • ${order.paymentStatus}',
                    style: TextStyle(
                      color: order.paymentStatus == 'Paid'
                          ? AppTheme.emerald
                          : AppTheme.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (order.transactionId != null)
                    Text(
                      'Transaction: ${order.transactionId}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppTheme.muted,
                        fontSize: 12,
                      ),
                    ),
                  if (order.status == 'Payment Pending')
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(
                        'Payment is pending. Your order will be sent to the vendor after payment is confirmed.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.amber),
                      ),
                    ),
                  const SizedBox(height: 24),
                  if (order.status != 'Payment Pending')
                    for (var index = 0; index < _steps.length; index++)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: index <= step
                              ? AppTheme.emerald
                              : AppTheme.border,
                          child: Icon(
                            index < step ? Icons.check : Icons.circle,
                            size: index < step ? 18 : 10,
                            color: Colors.white,
                          ),
                        ),
                        title: Text(_steps[index]),
                        trailing: index == step
                            ? const Icon(
                                Icons.radio_button_checked,
                                color: AppTheme.emerald,
                              )
                            : null,
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => Navigator.pushNamedAndRemoveUntil(
              context,
              '/home',
              (_) => false,
            ),
            child: const Text('Back to Home'),
          ),
        ],
      ),
    );
  }
}

class _OrderListTile extends StatelessWidget {
  const _OrderListTile({required this.order, this.onTap});

  final OrderModel order;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: const CircleAvatar(
      backgroundColor: AppTheme.background,
      child: Icon(Icons.receipt_long_outlined, color: AppTheme.navy),
    ),
    title: Text(
      '#${order.number} • ${order.itemName}',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    subtitle: Text(
      '${order.itemCount} item(s) • ${order.status} • ${order.pickupTime}\n'
      '${order.paymentMethod} • ${order.paymentStatus}',
    ),
    trailing: onTap == null
        ? Text('Rs. ${order.total}')
        : const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(leading: _backButton(context), title: const Text('Orders')),
    body: const Center(child: CircularProgressIndicator()),
  );
}

class _MessageScreen extends StatelessWidget {
  const _MessageScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(leading: _backButton(context), title: const Text('Orders')),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    ),
  );
}
