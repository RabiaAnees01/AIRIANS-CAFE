import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/food_item.dart';
import '../models/in_app_notification.dart';
import '../models/order_model.dart';
import '../services/cafeteria_service.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/custom_drawer.dart';
import '../widgets/food_item_image.dart';

class HomeMenuScreen extends StatefulWidget {
  const HomeMenuScreen({super.key});

  @override
  State<HomeMenuScreen> createState() => _HomeMenuScreenState();
}

class _HomeMenuScreenState extends State<HomeMenuScreen> {
  final _search = TextEditingController();
  String _category = 'All';
  String _query = '';
  final Set<String> _favoriteItemIds = {};
  late final Future<String> _userName =
      CafeteriaService.instance.getCurrentUserName();
  late final StreamSubscription<Map<String, dynamic>> _favoriteSubscription;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    final userId = CafeteriaService.instance.currentUser?.uid;
    _favoriteSubscription = CafeteriaService.instance
        .watchCurrentUserProfile()
        .listen(
          (profile) {
            final ids = profile['favoriteItemIds'];
            if (!mounted || ids is! List) return;
            setState(() {
              _favoriteItemIds
                ..clear()
                ..addAll(ids.whereType<String>());
            });
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!mounted ||
                CafeteriaService.instance.currentUser?.uid != userId) {
              return;
            }
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Unable to load favorites: '
                  '${CafeteriaService.friendlyError(error)}',
                ),
              ),
            );
          },
        );
  }

  Future<void> _toggleFavorite(FoodItem item) async {
    final favorite = !_favoriteItemIds.contains(item.id);
    try {
      await CafeteriaService.instance.setFavorite(item.id, favorite: favorite);
      if (!mounted) return;
      setState(() {
        if (favorite) {
          _favoriteItemIds.add(item.id);
        } else {
          _favoriteItemIds.remove(item.id);
        }
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to update favorite: '
            '${CafeteriaService.friendlyError(error)}',
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _searchDebounce?.cancel();
    unawaited(_favoriteSubscription.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const CustomDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              decoration: const BoxDecoration(
                color: AppTheme.navy,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Builder(
                        builder: (context) => IconButton(
                          onPressed: () => Scaffold.of(context).openDrawer(),
                          color: Colors.white,
                          icon: const Icon(Icons.menu),
                        ),
                      ),
                      const Spacer(),
                      _UnreadNotificationBell(
                        onPressed: () =>
                            Navigator.pushNamed(context, '/notifications'),
                      ),
                    ],
                  ),
                  FutureBuilder<String>(
                    future: _userName,
                    builder: (context, snapshot) {
                      final fallback =
                          CafeteriaService.instance.currentUser?.displayName
                                  ?.trim()
                                  .isNotEmpty ==
                              true
                          ? CafeteriaService.instance.currentUser!.displayName!
                                .trim()
                          : 'there';
                      return Text(
                        'Salam, ${snapshot.data ?? fallback}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Enjoy your meal!',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _search,
                    onChanged: (value) {
                      _searchDebounce?.cancel();
                      _searchDebounce = Timer(
                        const Duration(milliseconds: 180),
                        () {
                          if (mounted) {
                            setState(() => _query = value.toLowerCase());
                          }
                        },
                      );
                    },
                    decoration: InputDecoration(
                      hintText: 'Search food...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<FoodItem>>(
                stream: CafeteriaService.instance.menuItems,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Unable to load menu: '
                        '${CafeteriaService.friendlyError(snapshot.error!)}',
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final categories =
                      snapshot.data!
                          .map((item) => item.category)
                          .toSet()
                          .toList()
                        ..sort();
                  categories.remove('Deals');
                  categories.insert(0, 'Deals');
                  categories.insert(0, 'All');
                  if (!categories.contains(_category)) _category = 'All';
                  final visibleItems = snapshot.data!.where((item) {
                    final matchesCategory =
                        _category == 'All' ||
                        (_category == 'Deals'
                            ? item.isDeal
                            : item.category == _category);
                    final searchableText = [
                      item.name,
                      item.category,
                      item.description,
                      if (item.isDeal) 'deal',
                    ].join(' ').toLowerCase();
                    return matchesCategory && searchableText.contains(_query);
                  }).toList();
                  if (visibleItems.isEmpty) {
                    return Center(
                      child: Text(
                        _category == 'Deals'
                            ? 'No featured deals are available.'
                            : 'No food found.',
                      ),
                    );
                  }
                  return Column(
                    children: [
                      SizedBox(
                        height: 62,
                        child: ListView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          scrollDirection: Axis.horizontal,
                          children: categories.map((category) {
                            final selected = category == _category;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(category),
                                selected: selected,
                                selectedColor: AppTheme.navy,
                                labelStyle: TextStyle(
                                  color: selected ? Colors.white : AppTheme.ink,
                                  fontWeight: FontWeight.w600,
                                ),
                                onSelected: (_) =>
                                    setState(() => _category = category),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final columns = constraints.maxWidth > 650 ? 3 : 2;
                            return GridView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                              itemCount: visibleItems.length,
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    childAspectRatio: 0.7,
                                  ),
                              itemBuilder: (context, index) => _FoodCard(
                                item: visibleItems[index],
                                isFavorite: _favoriteItemIds.contains(
                                  visibleItems[index].id,
                                ),
                                onFavoriteTap: () =>
                                    _toggleFavorite(visibleItems[index]),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(selectedIndex: 0),
    );
  }
}

class _FoodCard extends StatelessWidget {
  const _FoodCard({
    required this.item,
    required this.isFavorite,
    required this.onFavoriteTap,
  });

  final FoodItem item;
  final bool isFavorite;
  final VoidCallback onFavoriteTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FoodItemImage(item: item),
                  ),
                  if (item.isDeal)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.amber,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Deal',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: IconButton(
                      tooltip: isFavorite
                          ? 'Remove from favorites'
                          : 'Add to favorites',
                      onPressed: onFavoriteTap,
                      icon: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: isFavorite ? AppTheme.amber : AppTheme.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 9),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: (item.isOrderable ? AppTheme.emerald : AppTheme.muted)
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                item.isOrderable
                    ? 'In Stock'
                    : item.ownerVendorId == null
                    ? 'Vendor Setup Needed'
                    : 'Out of Stock',
                style: TextStyle(
                  color: item.isOrderable ? AppTheme.emerald : AppTheme.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Rs. ${item.price}',
                    style: const TextStyle(
                      color: AppTheme.navy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Flexible(
                  child: SizedBox(
                    height: 34,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.amber,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppTheme.border,
                        disabledForegroundColor: AppTheme.muted,
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        textStyle: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: item.isOrderable
                          ? () => Navigator.pushNamed(
                              context,
                              '/customize-order',
                              arguments: item,
                            )
                          : null,
                      child: Text(item.isOrderable ? '+ Add' : 'Unavailable'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _UnreadNotificationBell extends StatefulWidget {
  const _UnreadNotificationBell({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_UnreadNotificationBell> createState() =>
      _UnreadNotificationBellState();
}

class _UnreadNotificationBellState extends State<_UnreadNotificationBell> {
  final _service = CafeteriaService.instance;
  late final _profileStream = _service.watchCurrentUserProfile();
  late final _notificationsStream = _service.currentUserNotifications;
  late final _ordersStream = _service.currentUser == null
      ? Stream<List<OrderModel>>.value(const [])
      : _service.getOrdersForUser(_service.currentUser!.uid);

  @override
  Widget build(BuildContext context) => StreamBuilder<Map<String, dynamic>>(
    stream: _profileStream,
    builder: (context, profileSnapshot) {
      final profile = profileSnapshot.data ?? const <String, dynamic>{};
      final settings = profile['settings'] is Map
          ? Map<String, dynamic>.from(profile['settings'] as Map)
          : const <String, dynamic>{};
      final orderUpdates = settings['orderUpdates'] as bool? ?? true;
      final role = (profile['role'] as String? ?? '').trim().toLowerCase();
      final readValue = profile['readNotificationIds'];
      final readIds = readValue is List
          ? readValue.whereType<String>().toSet()
          : <String>{};

      return StreamBuilder<List<Map<String, dynamic>>>(
        stream: _notificationsStream,
        builder: (context, notificationsSnapshot) {
          final unreadDocuments = (notificationsSnapshot.data ?? const [])
              .where((notification) {
                final isOrder = (notification['type'] as String? ?? '')
                    .toLowerCase()
                    .contains('order');
                return notification['isRead'] != true &&
                    (orderUpdates || !isOrder);
              })
              .length;
          final unreadSamples = InAppNotification.sampleIds
              .where(
                (id) =>
                    (orderUpdates || id != InAppNotification.sampleIds.first) &&
                    !readIds.contains(id),
              )
              .length;
          final count = unreadSamples + unreadDocuments;
          if (role == 'student' && orderUpdates) {
            return StreamBuilder<List<OrderModel>>(
              stream: _ordersStream,
              builder: (context, ordersSnapshot) {
                final unreadOrders =
                    (ordersSnapshot.data ?? const <OrderModel>[])
                        .where(
                          (order) => !readIds.contains(
                            InAppNotification.orderNotificationId(
                              order.id,
                              order.status,
                            ),
                          ),
                        )
                        .length;
                return _buildBell(count + unreadOrders);
              },
            );
          }
          return _buildBell(count);
        },
      );
    },
  );

  Widget _buildBell(int unreadCount) => IconButton(
    tooltip: unreadCount == 0
        ? 'Notifications'
        : '$unreadCount unread notifications',
    color: Colors.white,
    onPressed: widget.onPressed,
    icon: Stack(
      clipBehavior: Clip.none,
      children: [
        const Icon(Icons.notifications_none_outlined),
        if (unreadCount > 0)
          Positioned(
            top: -5,
            right: -7,
            child: Container(
              constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: const BoxDecoration(
                color: AppTheme.amber,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                unreadCount > 99 ? '99+' : '$unreadCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
