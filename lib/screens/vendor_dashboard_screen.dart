import 'package:material_ui/material_ui.dart';

import '../models/food_item.dart';
import '../models/order_model.dart';
import '../services/cafeteria_service.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/menu_item_editor.dart';
import '../widgets/food_item_image.dart';

class VendorDashboardScreen extends StatefulWidget {
  const VendorDashboardScreen({super.key});

  @override
  State<VendorDashboardScreen> createState() => _VendorDashboardScreenState();
}

class _VendorDashboardScreenState extends State<VendorDashboardScreen> {
  final _service = CafeteriaService.instance;
  final Set<String> _updatingStock = {};
  bool _menuEditorOpen = false;

  late final Future<String> _role = _service.getCurrentUserRole();
  late final Stream<List<OrderModel>> _orders = _service.allOrders;
  late final Stream<List<FoodItem>> _menuItems = _service.menuItems;

  @override
  void initState() {
    super.initState();
    _seedMenu();
  }

  Future<void> _seedMenu() async {
    try {
      await _service.seedMenuIfEmpty();
    } catch (error) {
      if (!mounted) return;
      _showMessage(
        'Unable to load menu stock: '
        '${CafeteriaService.friendlyError(error)}',
      );
    }
  }

  Future<void> _updateStatus(OrderModel order, String status) async {
    try {
      await _service.updateOrderStatus(order.id, status);
      if (mounted) _showMessage('Order #${order.number} marked $status.');
    } catch (error) {
      if (mounted) {
        _showMessage(
          'Unable to update order: ${CafeteriaService.friendlyError(error)}',
        );
      }
    }
  }

  Future<void> _toggleStock(FoodItem item, bool inStock) async {
    setState(() => _updatingStock.add(item.id));
    try {
      await _service.setStock(item.id, inStock);
    } catch (error) {
      if (mounted) {
        _showMessage(
          'Unable to update ${item.name}: '
          '${CafeteriaService.friendlyError(error)}',
        );
      }
    } finally {
      if (mounted) setState(() => _updatingStock.remove(item.id));
    }
  }

  Future<void> _changeStockQuantity(FoodItem item, int delta) async {
    final currentQuantity = item.stockQuantity ?? 0;
    final nextQuantity = currentQuantity + delta < 0
        ? 0
        : currentQuantity + delta;
    setState(() => _updatingStock.add(item.id));
    try {
      await _service.setStockQuantity(item.id, nextQuantity);
    } catch (error) {
      if (mounted) {
        _showMessage(
          'Unable to update ${item.name}: '
          '${CafeteriaService.friendlyError(error)}',
        );
      }
    } finally {
      if (mounted) setState(() => _updatingStock.remove(item.id));
    }
  }

  Future<void> _addMenuItem() async {
    if (_menuEditorOpen) return;
    setState(() => _menuEditorOpen = true);
    try {
      await showMenuItemEditor(context);
    } catch (error) {
      if (mounted) {
        _showMessage(
          'Unable to open menu editor: '
          '${CafeteriaService.friendlyError(error)}',
        );
      }
    } finally {
      if (mounted) setState(() => _menuEditorOpen = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _role,
      builder: (context, roleSnapshot) {
        if (roleSnapshot.hasError) {
          return Scaffold(
            appBar: AppBar(
              leading: _dashboardBackButton(context),
              title: const Text('Vendor Dashboard'),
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
              leading: _dashboardBackButton(context),
              title: const Text('Vendor Dashboard'),
            ),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (roleSnapshot.data != 'vendor') {
          return Scaffold(
            appBar: AppBar(
              leading: _dashboardBackButton(context),
              title: const Text('Vendor Dashboard'),
            ),
            body: const Center(
              child: Text('This dashboard is available to vendors only.'),
            ),
          );
        }
        return _buildDashboard(context);
      },
    );
  }

  Widget _buildDashboard(BuildContext context) {
    return Scaffold(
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
        title: const Text('Vendor Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Add product',
            onPressed: _menuEditorOpen ? null : _addMenuItem,
            icon: const Icon(Icons.add_circle_outline),
          ),
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.emerald.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              children: [
                Icon(Icons.circle, color: AppTheme.emerald, size: 9),
                SizedBox(width: 6),
                Text(
                  'Online',
                  style: TextStyle(
                    color: AppTheme.emerald,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
          children: [
            Text(
              'Incoming Orders',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            StreamBuilder<List<OrderModel>>(
              stream: _orders,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _StreamError(
                    message:
                        'Unable to load orders: '
                        '${CafeteriaService.friendlyError(snapshot.error!)}',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final uid = _service.currentUser?.uid;
                final orders = snapshot.data!
                    .where((order) => order.vendorId == uid)
                    .toList();
                if (orders.isEmpty) {
                  return const _EmptySection(message: 'No incoming orders.');
                }
                return Column(
                  children: orders.map((order) {
                    final ready = order.status == 'Ready';
                    final completed = order.status == 'Completed';
                    final awaitingPayment = order.status == 'Payment Pending';
                    final nextStatus = switch (order.status) {
                      'Received' => 'Preparing',
                      'Preparing' => 'Ready',
                      'Ready' => 'Completed',
                      _ => null,
                    };
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '#${order.number}',
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.navy,
                                      ),
                                    ),
                                  ),
                                  _StatusPill(
                                    label: order.status,
                                    color: ready || completed
                                        ? AppTheme.emerald
                                        : AppTheme.amber,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: _StatusPill(
                                  label:
                                      '${order.paymentMethod} • ${order.paymentStatus}',
                                  color: order.paymentStatus == 'Paid'
                                      ? AppTheme.emerald
                                      : AppTheme.amber,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${order.itemCount} × ${order.itemName}',
                                    ),
                                  ),
                                  Text(
                                    order.pickupTime,
                                    style: const TextStyle(
                                      color: AppTheme.muted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              if (awaitingPayment)
                                const Padding(
                                  padding: EdgeInsets.only(top: 12),
                                  child: Text(
                                    'Order will be available after payment.',
                                    style: TextStyle(color: AppTheme.muted),
                                  ),
                                )
                              else
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: nextStatus == null
                                        ? null
                                        : () =>
                                              _updateStatus(order, nextStatus),
                                    child: Text(
                                      nextStatus == null
                                          ? order.status
                                          : nextStatus == 'Preparing'
                                          ? 'Start Preparing'
                                          : nextStatus == 'Ready'
                                          ? 'Mark Ready'
                                          : 'Mark Completed',
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 14),
            Text(
              'Menu Stock Control',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            StreamBuilder<List<FoodItem>>(
              stream: _menuItems,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _StreamError(
                    message:
                        'Unable to load stock: '
                        '${CafeteriaService.friendlyError(snapshot.error!)}',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final uid = _service.currentUser?.uid;
                final items = snapshot.data!
                    .where(
                      (item) =>
                          item.ownerVendorId == null ||
                          item.ownerVendorId == uid,
                    )
                    .toList();
                if (items.isEmpty) {
                  return const _EmptySection(message: 'No menu items found.');
                }
                return Card(
                  child: Column(
                    children: items.map((item) {
                      final isUpdating = _updatingStock.contains(item.id);
                      return SwitchListTile(
                        title: Row(
                          children: [
                            SizedBox(
                              width: 42,
                              height: 42,
                              child: FoodItemImage(
                                item: item,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(item.name)),
                          ],
                        ),
<<<<<<< HEAD
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Rs. ${item.price} • ${item.inStock ? 'In Stock' : 'Out of Stock'}${item.stockQuantity == null ? '' : ' • ${item.stockQuantity} left'}',
                            ),
                            Row(
                              children: [
                                const Text('Quantity'),
                                const SizedBox(width: 6),
                                IconButton(
                                  tooltip: 'Decrease stock',
                                  visualDensity: VisualDensity.compact,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 32,
                                    height: 32,
                                  ),
                                  padding: EdgeInsets.zero,
                                  onPressed: isUpdating
                                      ? null
                                      : () => _changeStockQuantity(item, -1),
                                  icon: const Icon(Icons.remove, size: 18),
                                ),
                                SizedBox(
                                  width: 28,
                                  child: Text(
                                    '${item.stockQuantity ?? 0}',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Increase stock',
                                  visualDensity: VisualDensity.compact,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 32,
                                    height: 32,
                                  ),
                                  padding: EdgeInsets.zero,
                                  onPressed: isUpdating
                                      ? null
                                      : () => _changeStockQuantity(item, 1),
                                  icon: const Icon(Icons.add, size: 18),
                                ),
                              ],
                            ),
                          ],
=======
                        subtitle: Text(
                          'Rs. ${item.price} • ${item.inStock ? 'In Stock' : 'Out of Stock'}${item.stockQuantity == null ? '' : ' • ${item.stockQuantity} left'}${item.isDeal ? ' • Featured deal' : ''}',
>>>>>>> origin/main
                        ),
                        value: item.inStock,
                        activeThumbColor: AppTheme.emerald,
                        onChanged: isUpdating
                            ? null
                            : (value) => _toggleStock(item, value),
                        secondary: isUpdating
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : IconButton(
                                tooltip: 'Edit price and stock',
                                onPressed: () =>
                                    showMenuItemEditor(context, item: item),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(selectedIndex: 0, vendor: true),
    );
  }
}

Widget _dashboardBackButton(BuildContext context) => IconButton(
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

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(18),
    child: Center(child: Text(message)),
  );
}

class _StreamError extends StatelessWidget {
  const _StreamError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: Text(message, style: const TextStyle(color: AppTheme.muted)),
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
    ),
  );
}
