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
    return NavigationBar(
      selectedIndex: selectedIndex,
      backgroundColor: Colors.white,
      indicatorColor: AppTheme.navy.withValues(alpha: 0.1),
      onDestinationSelected: (index) {
        if (vendor) {
          if (index == 0) Navigator.pushReplacementNamed(context, '/vendor');
          if (index == 1) Navigator.pushNamed(context, '/track-order');
          if (index == 2) Navigator.pushReplacementNamed(context, '/vendor');
          if (index == 3) Navigator.pushNamed(context, '/profile');
          return;
        }
        if (index == 0) Navigator.pushReplacementNamed(context, '/home');
        if (index == 1) Navigator.pushNamed(context, '/track-order');
        if (index == 2) {
          Navigator.pushNamed(context, '/favorites');
        }
        if (index == 3) {
          Navigator.pushReplacementNamed(context, '/profile');
        }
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
