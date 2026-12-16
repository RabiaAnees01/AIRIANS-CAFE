import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class BottomNavBar extends StatelessWidget {
  const BottomNavBar({
    required this.selectedIndex,
    this.vendor = false,
    super.key,
  });

  final int selectedIndex;
  final bool vendor;

  void _navigateForVendor(BuildContext context, int index) {
    if (index == 0 || index == 2) {
      Navigator.pushReplacementNamed(context, '/vendor');
    } else if (index == 1) {
      Navigator.pushNamed(context, '/track-order');
    } else if (index == 3) {
      Navigator.pushNamed(context, '/profile');
    }
  }

  void _navigateForUser(BuildContext context, int index) {
    if (index == 0) {
      Navigator.pushReplacementNamed(context, '/home');
    } else if (index == 1) {
      Navigator.pushNamed(context, '/track-order');
    } else if (index == 2) {
      Navigator.pushNamed(context, '/favorites');
    } else if (index == 3) {
      Navigator.pushNamed(context, '/profile');
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = vendor
        ? const ['Home', 'Orders', 'Menu', 'Profile']
        : const ['Home', 'Orders', 'Favorites', 'Profile'];
    final icons = vendor
        ? const [
            Icons.dashboard_outlined,
            Icons.receipt_long_outlined,
            Icons.restaurant_menu,
            Icons.person_outline,
          ]
        : const [
            Icons.home_outlined,
            Icons.receipt_long_outlined,
            Icons.favorite_border,
            Icons.person_outline,
          ];
    final safeIndex = selectedIndex.clamp(0, labels.length - 1);

    return NavigationBar(
      selectedIndex: safeIndex,
      backgroundColor: Colors.white,
      indicatorColor: AppTheme.navy.withValues(alpha: 0.1),
      onDestinationSelected: (index) {
        if (index < 0 || index >= labels.length || index == safeIndex) return;
        if (vendor) {
          _navigateForVendor(context, index);
          return;
        }
        _navigateForUser(context, index);
      },
      destinations: List.generate(
        labels.length,
        (index) => NavigationDestination(
          icon: Icon(icons[index]),
          label: labels[index],
        ),
      ),
    );
  }
}

