import 'package:material_ui/material_ui.dart';

import '../models/food_item.dart';
import '../services/cafeteria_service.dart';
import '../theme/app_theme.dart';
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
  bool _isOrdering = false;

  Future<void> _reorder() async {
    setState(() => _isOrdering = true);
    String? orderId;
    String? errorMessage;
    try {
      final profile = await _profile;
      orderId = await _service.createOrder(
        itemName: FoodItem.pizza.name,
        itemCount: 1,
        total: FoodItem.pizza.price,
        pickupTime: '11:30 AM Break',
        rollNumber: profile['rollNumber'] as String? ?? '',
        spiceLevel: 'Medium',
        addOns: const [],
      );
    } catch (error) {
      errorMessage = 'Unable to reorder: $error';
    }
    if (!mounted) return;
    setState(() => _isOrdering = false);
    if (errorMessage != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorMessage)));
      return;
    }
    Navigator.pushNamed(context, '/track-order', arguments: orderId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Settings'),
                content: const Text('Profile settings are available offline.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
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
                      child: Icon(Icons.person, color: AppTheme.navy, size: 34),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: FutureBuilder<Map<String, dynamic>>(
                        future: _profile,
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return Text(
                              'Unable to load profile: ${snapshot.error}',
                              style: const TextStyle(color: AppTheme.muted),
                            );
                          }
                          if (!snapshot.hasData) {
                            return const LinearProgressIndicator();
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                snapshot.data!['name'] as String? ?? 'User',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Roll No: ${snapshot.data!['rollNumber'] as String? ?? 'Not set'}',
                                style: const TextStyle(color: AppTheme.muted),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.emerald.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Offline Ready',
                        style: TextStyle(
                          color: AppTheme.emerald,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            _SectionHeader(
              title: 'My Favorites',
              action: 'See All',
              onTap: () {},
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _FavoriteCard(item: FoodItem.pizza)),
                const SizedBox(width: 12),
                Expanded(child: _FavoriteCard(item: FoodItem.burger)),
              ],
            ),
            const SizedBox(height: 22),
            _SectionHeader(
              title: 'Recent Orders',
              action: 'See All',
              onTap: () => Navigator.pushNamed(context, '/track-order'),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: AppTheme.background,
                          child: Icon(
                            Icons.local_pizza_outlined,
                            color: AppTheme.navy,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pizza',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Delivered • Today',
                                style: TextStyle(color: AppTheme.muted),
                              ),
                            ],
                          ),
                        ),
                        const Text(
                          'Rs. 450',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isOrdering ? null : _reorder,
                        icon: const Icon(Icons.replay, size: 18),
                        label: _isOrdering
                            ? const Text('Placing order...')
                            : const Text('1-Tap Reorder'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(selectedIndex: 3),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Icon(item.icon, color: AppTheme.navy, size: 30)),
              const Icon(Icons.favorite, color: AppTheme.amber, size: 19),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            'Rs. ${item.price}',
            style: const TextStyle(
              color: AppTheme.navy,
              fontWeight: FontWeight.w700,
            ),
          ),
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
