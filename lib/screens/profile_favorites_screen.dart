import 'package:material_ui/material_ui.dart';

import '../models/food_item.dart';
import '../models/order_model.dart';
import '../services/cafeteria_service.dart';
import '../theme/app_theme.dart';
import '../widgets/food_item_image.dart';
import '../widgets/bottom_nav_bar.dart';

class ProfileFavoritesScreen extends StatefulWidget {
  const ProfileFavoritesScreen({super.key});

  @override
  State<ProfileFavoritesScreen> createState() => _ProfileFavoritesScreenState();
}

class _ProfileFavoritesScreenState extends State<ProfileFavoritesScreen> {
  final _service = CafeteriaService.instance;
  late final Future<Map<String, dynamic>> _profile = _service
      .getCurrentUserProfile();

  Future<void> _openSettings() async {
    try {
      final profile = await _service.getCurrentUserProfile();
      if (!mounted) return;
      final settings = profile['settings'] is Map
          ? Map<String, dynamic>.from(profile['settings'] as Map)
          : <String, dynamic>{};
      var orderUpdates = settings['orderUpdates'] as bool? ?? true;
      var offlineMode = settings['offlineMode'] as bool? ?? false;
      var savingOrderUpdates = false;
      var savingOfflineMode = false;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Profile Settings'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Order updates'),
                  subtitle: const Text('Save whether you want order updates'),
                  value: orderUpdates,
                  onChanged: (value) async {
                    if (savingOrderUpdates) return;
                    setDialogState(() {
                      orderUpdates = value;
                      savingOrderUpdates = true;
                    });
                    try {
                      await _service.saveProfileSetting('orderUpdates', value);
                    } catch (error) {
                      if (dialogContext.mounted) {
                        setDialogState(() => orderUpdates = !value);
                      }
                      if (dialogContext.mounted) {
                        _showMessage(
                          'Unable to save setting: '
                          '${CafeteriaService.friendlyError(error)}',
                        );
                      }
                    } finally {
                      if (dialogContext.mounted) {
                        setDialogState(() => savingOrderUpdates = false);
                      }
                    }
                  },
                  secondary: savingOrderUpdates
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Offline mode'),
                  subtitle: const Text(
                    'Pause Firestore network sync and use cached data',
                  ),
                  value: offlineMode,
                  onChanged: (value) async {
                    if (savingOfflineMode) return;
                    setDialogState(() {
                      offlineMode = value;
                      savingOfflineMode = true;
                    });
                    try {
                      await _service.setOfflineMode(value);
                    } catch (error) {
                      if (dialogContext.mounted) {
                        setDialogState(() => offlineMode = !value);
                      }
                      if (dialogContext.mounted) {
                        _showMessage(
                          'Unable to save setting: '
                          '${CafeteriaService.friendlyError(error)}',
                        );
                      }
                    } finally {
                      if (dialogContext.mounted) {
                        setDialogState(() => savingOfflineMode = false);
                      }
                    }
                  },
                  secondary: savingOfflineMode
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  try {
                    await _service.signOut();
                    if (dialogContext.mounted) {
                      Navigator.pushNamedAndRemoveUntil(
                        dialogContext,
                        '/login',
                        (_) => false,
                      );
                    }
                  } catch (error) {
                    if (dialogContext.mounted) {
                      _showMessage(
                        'Unable to sign out: '
                        '${CafeteriaService.friendlyError(error)}',
                      );
                    }
                  }
                },
                child: const Text('Sign Out'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        _showMessage(
          'Unable to load settings: '
          '${CafeteriaService.friendlyError(error)}',
        );
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _reorder() async {
    try {
      final item = await _service.menuItems.first.timeout(
        const Duration(seconds: 20),
      );
      final pizza = item.where((food) => food.id == FoodItem.pizza.id);
      if (pizza.isEmpty || !pizza.first.isOrderable) {
        _showMessage('Pizza is currently unavailable to reorder.');
        return;
      }
      final profile = await _profile;
      final orderId = await _service.createOrder(
        itemId: pizza.first.id,
        itemName: pizza.first.name,
        itemCount: 1,
        pickupTime: '11:30 AM Break',
        rollNumber: profile['rollNumber'] as String? ?? '',
        spiceLevel: 'Medium',
        addOns: const [],
      );
      if (mounted) {
        Navigator.pushNamed(context, '/track-order', arguments: orderId);
      }
    } catch (error) {
      _showMessage(
        'Unable to reorder: ${CafeteriaService.friendlyError(error)}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacementNamed(context, '/home');
            }
          },
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('My Profile'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<Map<String, dynamic>>(
          future: _profile,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Unable to load profile: '
                    '${CafeteriaService.friendlyError(snapshot.error!)}',
                  ),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final profile = snapshot.data!;
            final role = CafeteriaService.normalizeRole(
              profile['role'] as String? ?? 'student',
            );
            final idLabel = switch (role) {
              'vendor' => 'Stall ID',
              'admin' => 'Staff ID',
              _ => 'Roll No',
            };
            final profileId = switch (role) {
              'vendor' => profile['vendorId'] ?? profile['roleId'],
              'admin' => profile['adminId'] ?? profile['roleId'],
              _ => profile['rollNumber'] ?? profile['roleId'],
            };
            return ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 30,
                          backgroundColor: AppTheme.background,
                          child: Icon(
                            Icons.person,
                            color: AppTheme.navy,
                            size: 34,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile['name'] as String? ??
                                    _service.currentUser?.displayName ??
                                    'User',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$idLabel: ${profileId is String && profileId.isNotEmpty ? profileId : 'Not set'}',
                                style: const TextStyle(color: AppTheme.muted),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                role[0].toUpperCase() + role.substring(1),
                                style: const TextStyle(
                                  color: AppTheme.navy,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                if (role == 'student') ...[
                  _SectionHeader(
                    title: 'My Favorites',
                    action: 'See All',
                    onTap: () => Navigator.pushNamed(context, '/favorites'),
                  ),
                  const SizedBox(height: 10),
                  const _FavoritePreview(),
                  const SizedBox(height: 22),
                  _SectionHeader(
                    title: 'Recent Orders',
                    action: 'See All',
                    onTap: () => Navigator.pushNamed(context, '/track-order'),
                  ),
                  const SizedBox(height: 10),
                  _RecentOrders(onReorder: _reorder),
                ] else if (role == 'vendor') ...[
                  Text(
                    'Vendor account',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Manage your incoming orders, menu items, prices, and stock from the vendor dashboard.',
                    style: TextStyle(color: AppTheme.muted),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () =>
                        Navigator.pushReplacementNamed(context, '/vendor'),
                    icon: const Icon(Icons.dashboard_outlined),
                    label: const Text('Open Vendor Dashboard'),
                  ),
                ] else ...[
                  Text(
                    'Administrator account',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Review live cafeteria alerts, vendors, menu stock, prices, and orders.',
                    style: TextStyle(color: AppTheme.muted),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.pushReplacementNamed(
                      context,
                      '/admin-alerts',
                    ),
                    icon: const Icon(Icons.admin_panel_settings_outlined),
                    label: const Text('Open Admin Oversight'),
                  ),
                ],
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: FutureBuilder<String>(
        future: _service.getCurrentUserRole(),
        builder: (context, snapshot) {
          if (snapshot.data == 'admin') return const SizedBox.shrink();
          return BottomNavBar(
            selectedIndex: 3,
            vendor: snapshot.data == 'vendor',
          );
        },
      ),
    );
  }
}

class _FavoritePreview extends StatelessWidget {
  const _FavoritePreview();

  @override
  Widget build(BuildContext context) => StreamBuilder<List<FoodItem>>(
    stream: CafeteriaService.instance.menuItems,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Text(
          'Unable to load favorites: '
          '${CafeteriaService.friendlyError(snapshot.error!)}',
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      return StreamBuilder<Map<String, dynamic>>(
        stream: CafeteriaService.instance.watchCurrentUserProfile(),
        builder: (context, profileSnapshot) {
          if (profileSnapshot.hasError) {
            return Text(
              'Unable to load favorites: '
              '${CafeteriaService.friendlyError(profileSnapshot.error!)}',
            );
          }
          if (!profileSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final ids = profileSnapshot.data!['favoriteItemIds'];
          final favorites = snapshot.data!
              .where((item) => ids is List && ids.contains(item.id))
              .toList();
          if (favorites.isEmpty) {
            return const Text(
              'No favorites yet. Tap the heart on a menu item to save it.',
              style: TextStyle(color: AppTheme.muted),
            );
          }
          return SizedBox(
            height: 122,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: favorites.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) => SizedBox(
                width: 180,
                child: _FavoriteCard(item: favorites[index]),
              ),
            ),
          );
        },
      );
    },
  );
}

class _RecentOrders extends StatelessWidget {
  const _RecentOrders({required this.onReorder});

  final VoidCallback onReorder;

  @override
  Widget build(BuildContext context) {
    final user = CafeteriaService.instance.currentUser;
    if (user == null) return const Text('Please sign in to view orders.');
    return StreamBuilder<List<OrderModel>>(
      stream: CafeteriaService.instance.getOrdersForUser(user.uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text(
            'Unable to load recent orders: '
            '${CafeteriaService.friendlyError(snapshot.error!)}',
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.data!.isEmpty) {
          return const Text(
            'No recent orders yet.',
            style: TextStyle(color: AppTheme.muted),
          );
        }
        return Column(
          children: snapshot.data!
              .map(
                (order) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: AppTheme.background,
                        child: Icon(
                          Icons.receipt_long_outlined,
                          color: AppTheme.navy,
                        ),
                      ),
                      title: Text(order.itemName),
                      subtitle: Text('${order.status} • Token ${order.token}'),
                      trailing: Text(
                        'Rs. ${order.total}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard({required this.item});

  final FoodItem item;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          SizedBox(
            width: 42,
            height: 42,
            child: FoodItemImage(
              item: item,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text('Rs. ${item.price}'),
              ],
            ),
          ),
          const Icon(Icons.favorite, color: AppTheme.amber, size: 19),
        ],
      ),
    ),
  );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.action,
    required this.onTap,
  });

  final String title;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      TextButton(onPressed: onTap, child: Text('$action >')),
    ],
  );
}
