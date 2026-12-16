import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../models/admin_alert_model.dart';
import '../models/food_item.dart';
import '../models/order_model.dart';
import '../services/cafeteria_service.dart';
import '../theme/app_theme.dart';
import '../widgets/food_item_image.dart';
import '../widgets/menu_item_editor.dart';

class AdminAlertsScreen extends StatefulWidget {
  const AdminAlertsScreen({super.key});

  @override
  State<AdminAlertsScreen> createState() => _AdminAlertsScreenState();
}

class _AdminAlertsScreenState extends State<AdminAlertsScreen> {
  late final Future<String> _role = CafeteriaService.instance
      .getCurrentUserRole();

  @override
  void initState() {
    super.initState();
    _seedMenu();
  }

  Future<void> _seedMenu() async {
    try {
      await CafeteriaService.instance.seedMenuIfEmpty();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to prepare menu defaults: '
            '${CafeteriaService.friendlyError(error)}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
    future: _role,
    builder: (context, roleSnapshot) {
      if (roleSnapshot.hasError) {
        return Scaffold(
          appBar: AppBar(
            leading: _adminBackButton(context),
            title: const Text('Admin Oversight'),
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
            leading: _adminBackButton(context),
            title: const Text('Admin Oversight'),
          ),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      if (roleSnapshot.data != 'admin') {
        return Scaffold(
          appBar: AppBar(
            leading: _adminBackButton(context),
            title: const Text('Admin Oversight'),
          ),
          body: const Center(
            child: Text('This oversight screen is available to admins only.'),
          ),
        );
      }
      return const _AdminDashboard();
    },
  );
}

Widget _adminBackButton(BuildContext context) => IconButton(
  tooltip: 'Back',
  onPressed: () {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, '/profile');
    }
  },
  icon: const Icon(Icons.arrow_back),
);

class _AdminDashboard extends StatefulWidget {
  const _AdminDashboard();

  @override
  State<_AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<_AdminDashboard> {
  final Set<String> _dismissingAlertIds = <String>{};

  Future<void> _sendNote(BuildContext context, AdminAlertModel alert) async {
    final controller = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send Note to Vendor'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Note about ${alert.title.toLowerCase()}',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Send Note'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!context.mounted || note == null) return;
    if (note.isEmpty) {
      _showMessage(context, 'Enter a note before sending.');
      return;
    }
    try {
      await CafeteriaService.instance.sendVendorNote(
        alertId: alert.id,
        note: note,
      );
      if (context.mounted) _showMessage(context, 'Note sent to vendor.');
    } catch (error) {
      if (context.mounted) {
        _showMessage(
          context,
          'Unable to send note: ${CafeteriaService.friendlyError(error)}',
        );
      }
    }
  }

  Future<void> _removeAlert(BuildContext context, AdminAlertModel alert) async {
    if (_dismissingAlertIds.contains(alert.id)) return;
    setState(() => _dismissingAlertIds.add(alert.id));
    try {
      await CafeteriaService.instance.removeAlert(alert.id);
      if (context.mounted) _showMessage(context, 'Alert dismissed.');
    } catch (error) {
      if (context.mounted) {
        _showMessage(
          context,
          'Unable to dismiss alert: ${CafeteriaService.friendlyError(error)}',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _dismissingAlertIds.remove(alert.id));
      }
    }
  }

  static void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Back',
        onPressed: () {
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          } else {
            Navigator.pushReplacementNamed(context, '/profile');
          }
        },
        icon: const Icon(Icons.arrow_back),
      ),
      title: const Text('Admin Oversight'),
      actions: [
        IconButton(
          tooltip: 'Profile',
          onPressed: () => Navigator.pushNamed(context, '/profile'),
          icon: const Icon(Icons.person_outline),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        Text(
          'Live System Alerts',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        const _LiveSystemAlerts(),
        const SizedBox(height: 22),
        Text('Firestore Alerts', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        _FirestoreAlerts(
          dismissingAlertIds: _dismissingAlertIds,
          onRemove: (alert) => _removeAlert(context, alert),
          onSendNote: (alert) => _sendNote(context, alert),
        ),
        const SizedBox(height: 22),
        Text(
          'Vendor / Stall Oversight',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        const _VendorDirectory(),
        const SizedBox(height: 22),
        Text(
          'Menu and Stock Oversight',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        const _MenuOversight(),
        const SizedBox(height: 22),
        Text('Order Oversight', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        const _OrderOversight(),
      ],
    ),
  );
}

class _LiveSystemAlerts extends StatelessWidget {
  const _LiveSystemAlerts();

  @override
  Widget build(BuildContext context) => StreamBuilder<List<FoodItem>>(
    stream: CafeteriaService.instance.menuItems,
    builder: (context, menuSnapshot) {
      if (menuSnapshot.hasError) {
        return _ErrorText(
          message:
              'Unable to inspect menu: '
              '${CafeteriaService.friendlyError(menuSnapshot.error!)}',
        );
      }
      if (!menuSnapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final menuAlerts = menuSnapshot.data!
          .where((item) => !item.inStock || (item.stockQuantity ?? 999) <= 5)
          .toList();
      return StreamBuilder<List<OrderModel>>(
        stream: CafeteriaService.instance.allOrders,
        builder: (context, orderSnapshot) {
          if (orderSnapshot.hasError) {
            return _ErrorText(
              message:
                  'Unable to inspect orders: '
                  '${CafeteriaService.friendlyError(orderSnapshot.error!)}',
            );
          }
          if (!orderSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final now = DateTime.now();
          final escalatedOrders = orderSnapshot.data!.where((order) {
            if (order.createdAt == null) return false;
            final rawAge = now.difference(order.createdAt!);
            final age = rawAge.isNegative ? Duration.zero : rawAge;
            return order.status != 'Ready' &&
                age >= const Duration(minutes: 20);
          }).toList();
          return StreamBuilder<List>>(
            stream: CafeteriaService.instance.vendors,
            builder: (context, vendorSnapshot) {
              if (vendorSnapshot.hasError) {
                return _ErrorText(
                  message:
                      'Unable to inspect vendor updates: '
                      '${CafeteriaService.friendlyError(vendorSnapshot.error!)}',
                );
              }
              if (!vendorSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final recentVendors = vendorSnapshot.data!.where((vendor) {
                final value = vendor['updatedAt'] ?? vendor['createdAt'];
                final updatedAt = switch (value) {
                  Timestamp timestamp => timestamp.toDate(),
                  DateTime dateTime => dateTime,
                  _ => null,
                };
                return updatedAt != null &&
                    now.difference(updatedAt) <= const Duration(hours: 24);
              }).toList();
              if (menuAlerts.isEmpty &&
                  escalatedOrders.isEmpty &&
                  recentVendors.isEmpty) {
                return const _EmptyCard(
                  message:
                      'No low-stock, out-of-stock, vendor-update, or escalated-order alerts.',
                );
              }
              return Column(
                children: [
                  for (final item in menuAlerts)
                    _SystemAlertCard(
                      icon: Icons.inventory_2_outlined,
                      title: item.inStock
                          ? 'Low stock: ${item.name}'
                          : 'Out of stock: ${item.name}',
                      message: item.inStock
                          ? '${item.stockQuantity} remaining • ${item.category}'
                          : '${item.category} item is unavailable for ordering.',
                      onTap: () => showMenuItemEditor(context, item: item),
                    ),
                  for (final vendor in recentVendors)
                    _SystemAlertCard(
                      icon: Icons.storefront_outlined,
                      title: 'Vendor profile updated',
                      message:
                          '${vendor['name'] as String? ?? 'Vendor'} • ${vendor['vendorId'] ?? vendor['roleId'] ?? 'No stall ID'}',
                    ),
                  for (final order in escalatedOrders)
                    _SystemAlertCard(
                      icon: Icons.warning_amber_rounded,
                      title: 'Order #${order.number} needs attention',
                      message:
                          '${order.itemName} has been ${order.status.toLowerCase()} for over 20 minutes.',
                    ),
                ],
              );
            },
          );
        },
      );
    },
  );
}

class _FirestoreAlerts extends StatelessWidget {
  const _FirestoreAlerts({
    required this.dismissingAlertIds,
    required this.onRemove,
    required this.onSendNote,
  });

  final Set<String> dismissingAlertIds;
  final ValueChanged<AdminAlertModel> onRemove;
  final ValueChanged<AdminAlertModel> onSendNote;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<AdminAlertModel>>(
    stream: CafeteriaService.instance.adminAlerts,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return _ErrorText(
          message:
              'Unable to load alerts: '
              '${CafeteriaService.friendlyError(snapshot.error!)}',
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.data!.isEmpty) {
        return const _EmptyCard(message: 'No manually reported alerts.');
      }
      return Column(
        children: snapshot.data!
            .map((alert) {
              final isDismissing = dismissingAlertIds.contains(alert.id);
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.notifications_active_outlined,
                            color: AppTheme.amber,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              alert.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            alert.time,
                            style: const TextStyle(
                              color: AppTheme.muted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(alert.message),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: isDismissing
                                ? null
                                : () => onRemove(alert),
                            child: const Text('Dismiss'),
                          ),
                          ElevatedButton(
                            onPressed: () => onSendNote(alert),
                            child: const Text('Send Vendor Note'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            })
            .toList(),
      );
    },
  );
}

class _VendorDirectory extends StatelessWidget {
  const _VendorDirectory();

  @override
  Widget build(
    BuildContext context,
  ) => StreamBuilder<List>>(
    stream: CafeteriaService.instance.vendors,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return _ErrorText(
          message:
              'Unable to load vendors: '
              '${CafeteriaService.friendlyError(snapshot.error!)}',
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.data!.isEmpty) {
        return const _EmptyCard(message: 'No vendor accounts found.');
      }
      return Column(
        children: snapshot.data!.map((vendor) {
          final id = vendor['vendorId'] ?? vendor['roleId'];
          return Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppTheme.background,
                child: Icon(Icons.storefront_outlined, color: AppTheme.navy),
              ),
              title: Text(vendor['name'] as String? ?? 'Vendor'),
              subtitle: Text(
                'Stall ID: ${id is String && id.isNotEmpty ? id : 'Not set'} • ${vendor['email'] as String? ?? 'No email'}',
              ),
            ),
          );
        }).toList(),
      );
    },
  );
}

class _MenuOversight extends StatelessWidget {
  const _MenuOversight();

  @override
  Widget build(BuildContext context) => StreamBuilder<List<FoodItem>>(
    stream: CafeteriaService.instance.menuItems,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return _ErrorText(
          message:
              'Unable to load menu: '
              '${CafeteriaService.friendlyError(snapshot.error!)}',
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.data!.isEmpty) {
        return const _EmptyCard(message: 'No menu items found.');
      }
      return Column(
        children: snapshot.data!
            .map(
              (item) => Card(
                child: ListTile(
                  leading: SizedBox(
                    width: 48,
                    height: 48,
                    child: FoodItemImage(
                      item: item,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  title: Text(item.name),
                  subtitle: Text(
                    '${item.category} • Rs. ${item.price} • ${item.inStock ? 'Available' : 'Unavailable'}${item.stockQuantity == null ? '' : ' • ${item.stockQuantity} left'}',
                  ),
                  trailing: IconButton(
                    tooltip: 'Manage price and stock',
                    onPressed: () => showMenuItemEditor(context, item: item),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ),
              ),
            )
            .toList(),
      );
    },
  );
}

class _OrderOversight extends StatelessWidget {
  const _OrderOversight();

  @override
  Widget build(BuildContext context) => StreamBuilder<List<OrderModel>>(
    stream: CafeteriaService.instance.allOrders,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return _ErrorText(
          message:
              'Unable to load orders: '
              '${CafeteriaService.friendlyError(snapshot.error!)}',
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.data!.isEmpty) {
        return const _EmptyCard(message: 'No orders found.');
      }
      return Column(
        children: snapshot.data!
            .map(
              (order) => Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.receipt_long_outlined,
                    color: AppTheme.navy,
                  ),
                  title: Text('#${order.number} • ${order.itemName}'),
                  subtitle: Text(
                    '${order.status} • Rs. ${order.total} • ${order.pickupTime}',
                  ),
                ),
              ),
            )
            .toList(),
      );
    },
  );
}

class _SystemAlertCard extends StatelessWidget {
  const _SystemAlertCard({
    required this.icon,
    required this.title,
    required this.message,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Icon(icon, color: AppTheme.amber),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(message),
      trailing: onTap == null ? null : const Icon(Icons.edit_outlined),
      onTap: onTap,
    ),
  );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Text(message, style: const TextStyle(color: AppTheme.muted)),
    ),
  );
}

class _ErrorText extends StatelessWidget {
  const _ErrorText({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: Text(message, style: const TextStyle(color: AppTheme.muted)),
  );
}
