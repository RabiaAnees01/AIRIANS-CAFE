import 'package:material_ui/material_ui.dart';

import '../models/order_model.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_nav_bar.dart';

class VendorDashboardScreen extends StatefulWidget {
  const VendorDashboardScreen({super.key});

  @override
  State<VendorDashboardScreen> createState() => _VendorDashboardScreenState();
}

class _VendorDashboardScreenState extends State<VendorDashboardScreen> {
  List<OrderModel> _orders = const [
    OrderModel(number: '1075', itemCount: 2, pickupTime: '11:30 AM'),
    OrderModel(number: '1076', itemCount: 1, pickupTime: '11:45 AM'),
    OrderModel(number: '1077', itemCount: 3, pickupTime: '12:00 PM'),
  ];
  final Map<String, bool> _stock = {
    'Chicken Burger': true,
    'Pizza': true,
    'Cold Drink': false,
  };

  void _markReady(int index) {
    setState(() {
      _orders = [
        for (var i = 0; i < _orders.length; i++)
          if (i == index) _orders[i].copyWith(status: 'Ready') else _orders[i],
      ];
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Order #${_orders[index].number} marked ready.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vendor Dashboard'),
        actions: [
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
              'Incoming Orders (${_orders.length})',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            ...List.generate(_orders.length, (index) {
              final order = _orders[index];
              final ready = order.status == 'Ready';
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
                              color: ready ? AppTheme.emerald : AppTheme.amber,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(child: Text('${order.itemCount} Items')),
                            Text(
                              order.pickupTime,
                              style: const TextStyle(color: AppTheme.muted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: ready ? null : () => _markReady(index),
                            child: Text(ready ? 'Ready' : 'Mark Ready'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 14),
            Text(
              'Menu Stock Control',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            Card(
              child: Column(
                children: _stock.entries.map((entry) {
                  return SwitchListTile(
                    title: Text(entry.key),
                    subtitle: Text(entry.value ? 'In Stock' : 'Out of Stock'),
                    value: entry.value,
                    activeThumbColor: AppTheme.emerald,
                    onChanged: (value) => setState(() {
                      _stock[entry.key] = value;
                    }),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(selectedIndex: 0, vendor: true),
    );
  }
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
