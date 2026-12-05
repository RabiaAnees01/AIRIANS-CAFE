import 'package:material_ui/material_ui.dart';

import 'models/food_item.dart';
import 'screens/admin_alerts_screen.dart';
import 'screens/customize_order_screen.dart';
import 'screens/home_menu_screen.dart';
import 'screens/login_screen.dart';
import 'screens/profile_favorites_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/track_order_screen.dart';
import 'screens/vendor_dashboard_screen.dart';
import 'theme/app_theme.dart';

void main() => runApp(const AumcCafeteriaApp());

class AumcCafeteriaApp extends StatelessWidget {
  const AumcCafeteriaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AUMC Cafeteria',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: '/login',
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/login':
            return MaterialPageRoute<void>(
              builder: (_) => const LoginScreen(),
              settings: settings,
            );
          case '/signup':
            return MaterialPageRoute<void>(
              builder: (_) => const SignupScreen(),
              settings: settings,
            );
          case '/home':
            return MaterialPageRoute<void>(
              builder: (_) => const HomeMenuScreen(),
              settings: settings,
            );
          case '/customize-order':
            final item = settings.arguments;
            return MaterialPageRoute<void>(
              builder: (_) => CustomizeOrderScreen(
                item: item is FoodItem ? item : FoodItem.pizza,
              ),
              settings: settings,
            );
          case '/track-order':
            return MaterialPageRoute<void>(
              builder: (_) => const TrackOrderScreen(),
              settings: settings,
            );
          case '/profile':
            return MaterialPageRoute<void>(
              builder: (_) => const ProfileFavoritesScreen(),
              settings: settings,
            );
          case '/vendor':
            return MaterialPageRoute<void>(
              builder: (_) => const VendorDashboardScreen(),
              settings: settings,
            );
          case '/admin-alerts':
            return MaterialPageRoute<void>(
              builder: (_) => const AdminAlertsScreen(),
              settings: settings,
            );
          default:
            return MaterialPageRoute<void>(
              builder: (_) => const LoginScreen(),
              settings: settings,
            );
        }
      },
    );
  }
}
