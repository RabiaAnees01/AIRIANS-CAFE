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
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 29,
                    backgroundColor: Colors.white24,
                    child: Icon(Icons.person, color: Colors.white, size: 32),
                  ),
                  SizedBox(height: 14),
                  Text(
                    'Rabia Anees',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text('Roll No: 243746', style: TextStyle(color: Colors.white70)),
                  SizedBox(height: 12),
                  _StatusBadge(label: 'Offline Ready'),
                ],
              ),
            ),
            _DrawerLink(
              icon: Icons.restaurant_menu,
              title: 'Menu Catalog',
              onTap: () => Navigator.pushReplacementNamed(context, '/home'),
            ),
            _DrawerLink(
              icon: Icons.receipt_long_outlined,
              title: 'My Orders',
              onTap: () => Navigator.pushNamed(context, '/track-order'),
            ),
            _DrawerLink(
              icon: Icons.location_on_outlined,
              title: 'Pickup Checkpoints',
              onTap: () => _showCheckpoints(context),
            ),
            _DrawerLink(
              icon: Icons.favorite_border,
              title: 'Favorites',
              onTap: () => Navigator.pushReplacementNamed(context, '/profile'),
            ),
            _DrawerLink(
              icon: Icons.settings_outlined,
              title: 'Settings',
              onTap: () => Navigator.pushNamed(context, '/profile'),
            ),
            _DrawerLink(
              icon: Icons.info_outline,
              title: 'About App',
              onTap: () => showAboutDialog(
                context: context,
                applicationName: 'AUMC Cafeteria',
                applicationVersion: '1.0',
                children: const [
                  Text('Campus food pre-orders for Air University Multan Campus.'),
                ],
              ),
            ),
            const Spacer(),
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
