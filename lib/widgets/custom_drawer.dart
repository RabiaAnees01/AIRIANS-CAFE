import 'package:material_ui/material_ui.dart';

import '../services/cafeteria_service.dart';
import '../theme/app_theme.dart';

class CustomDrawer extends StatelessWidget {
  const CustomDrawer({super.key});

  void _showCheckpoints(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pickup Checkpoints'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.storefront_outlined, color: AppTheme.navy),
              title: Text('Main Canteen Express Counter'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.location_on_outlined, color: AppTheme.navy),
              title: Text('CS Block Kiosk'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
              color: AppTheme.navy,
              child: FutureBuilder<Map<String, dynamic>>(
                future: CafeteriaService.instance.getCurrentUserProfile(),
                builder: (context, snapshot) {
                  final profile = snapshot.data ?? const <String, dynamic>{};
                  final role = profile['role'] is String
                      ? (profile['role'] as String).trim().toLowerCase()
                      : 'student';
                  final idLabel = role == 'vendor'
                      ? 'Stall ID'
                      : role == 'admin'
                      ? 'Staff ID'
                      : 'Roll No';
                  final id = role == 'vendor'
                      ? profile['vendorId'] ?? profile['roleId']
                      : role == 'admin'
                      ? profile['adminId'] ?? profile['roleId']
                      : profile['rollNumber'] ?? profile['roleId'];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const CircleAvatar(
                        radius: 29,
                        backgroundColor: Colors.white24,
                        child: Icon(
                          Icons.person,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        profile['name'] as String? ??
                            CafeteriaService
                                .instance
                                .currentUser
                                ?.displayName ??
                            'User',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$idLabel: ${id is String && id.isNotEmpty ? id : 'Not set'}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 12),
                      _StatusBadge(
                        label: role[0].toUpperCase() + role.substring(1),
                      ),
                    ],
                  );
                },
              ),
            ),
            Expanded(
              child: FutureBuilder<String>(
                future: CafeteriaService.instance.getCurrentUserRole(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'Unable to load role: '
                          '${CafeteriaService.friendlyError(snapshot.error!)}',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final role = snapshot.data!;
                  if (role == 'vendor') {
                    return ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        _DrawerLink(
                          icon: Icons.dashboard_outlined,
                          title: 'Vendor Dashboard',
                          onTap: () => Navigator.pushReplacementNamed(
                            context,
                            '/vendor',
                          ),
                        ),
                        _DrawerLink(
                          icon: Icons.receipt_long_outlined,
                          title: 'Incoming Orders',
                          onTap: () =>
                              Navigator.pushNamed(context, '/track-order'),
                        ),
                        _DrawerLink(
                          icon: Icons.person_outline,
                          title: 'Vendor Profile',
                          onTap: () => Navigator.pushNamed(context, '/profile'),
                        ),
                        _DrawerLink(
                          icon: Icons.settings_outlined,
                          title: 'Settings',
                          onTap: () => Navigator.pushNamed(context, '/profile'),
                        ),
                      ],
                    );
                  }
                  if (role == 'admin') {
                    return ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        _DrawerLink(
                          icon: Icons.admin_panel_settings_outlined,
                          title: 'Admin Oversight',
                          onTap: () => Navigator.pushReplacementNamed(
                            context,
                            '/admin-alerts',
                          ),
                        ),
                        _DrawerLink(
                          icon: Icons.person_outline,
                          title: 'Admin Profile',
                          onTap: () => Navigator.pushNamed(context, '/profile'),
                        ),
                        _DrawerLink(
                          icon: Icons.settings_outlined,
                          title: 'Settings',
                          onTap: () => Navigator.pushNamed(context, '/profile'),
                        ),
                      ],
                    );
                  }
                  return ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      _DrawerLink(
                        icon: Icons.restaurant_menu,
                        title: 'Menu Catalog',
                        onTap: () =>
                            Navigator.pushReplacementNamed(context, '/home'),
                      ),
                      _DrawerLink(
                        icon: Icons.receipt_long_outlined,
                        title: 'My Orders',
                        onTap: () =>
                            Navigator.pushNamed(context, '/track-order'),
                      ),
                      _DrawerLink(
                        icon: Icons.location_on_outlined,
                        title: 'Pickup Checkpoints',
                        onTap: () => _showCheckpoints(context),
                      ),
                      _DrawerLink(
                        icon: Icons.favorite_border,
                        title: 'Favorites',
                        onTap: () => Navigator.pushNamed(context, '/favorites'),
                      ),
                      _DrawerLink(
                        icon: Icons.person_outline,
                        title: 'My Profile',
                        onTap: () => Navigator.pushNamed(context, '/profile'),
                      ),
                      _DrawerLink(
                        icon: Icons.settings_outlined,
                        title: 'Settings',
                        onTap: () => Navigator.pushNamed(context, '/profile'),
                      ),
                    ],
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    try {
                      await CafeteriaService.instance.signOut();
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Unable to log out: $error')),
                        );
                      }
                      return;
                    }
                    if (context.mounted) {
                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        '/login',
                        (_) => false,
                      );
                    }
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Logout'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerLink extends StatelessWidget {
  const _DrawerLink({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, color: AppTheme.navy),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
    onTap: onTap,
  );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppTheme.emerald,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}
