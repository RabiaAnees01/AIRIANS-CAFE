import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'models/food_item.dart';
import 'screens/admin_alerts_screen.dart';
import 'screens/customize_order_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/home_menu_screen.dart';
import 'screens/login_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/payment_screen.dart';
import 'screens/payment_qr_screen.dart';
import 'screens/profile_favorites_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/track_order_screen.dart';
import 'screens/vendor_dashboard_screen.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FirebaseAppBootstrap());
}

class FirebaseAppBootstrap extends StatefulWidget {
  const FirebaseAppBootstrap({super.key});

  @override
  State<FirebaseAppBootstrap> createState() => _FirebaseAppBootstrapState();
}

class _FirebaseAppBootstrapState extends State<FirebaseAppBootstrap> {
  late final Future<FirebaseApp> _initialization = Firebase.initializeApp()
      .timeout(const Duration(seconds: 20));

  @override
  Widget build(BuildContext context) => FutureBuilder<FirebaseApp>(
    future: _initialization,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return AumcCafeteriaApp(initializationError: snapshot.error);
      }
      if (snapshot.hasData) return const AumcCafeteriaApp();
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: _StartupScreen(),
      );
    },
  );
}

class AumcCafeteriaApp extends StatelessWidget {
  const AumcCafeteriaApp({this.initializationError, super.key});

  final Object? initializationError;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AIRIANS CAFE',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: initializationError == null
          ? null
          : FirebaseStartupFailure(error: initializationError.toString()),
      initialRoute: initializationError == null ? '/login' : null,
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
          case '/payment':
            final checkout = settings.arguments;
            if (checkout is! PaymentCheckout) {
              return MaterialPageRoute<void>(
                builder: (_) => const LoginScreen(),
                settings: settings,
              );
            }
            return MaterialPageRoute<void>(
              builder: (_) => PaymentScreen(checkout: checkout),
              settings: settings,
            );
          case '/payment-qr':
            final details = settings.arguments;
            if (details is! PaymentQrDetails) {
              return MaterialPageRoute<void>(
                builder: (_) => const LoginScreen(),
                settings: settings,
              );
            }
            return MaterialPageRoute<void>(
              builder: (_) => PaymentQrScreen(details: details),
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
          case '/favorites':
            return MaterialPageRoute<void>(
              builder: (_) => const FavoritesScreen(),
              settings: settings,
            );
          case '/notifications':
            return MaterialPageRoute<void>(
              builder: (_) => const NotificationsScreen(),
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

class FirebaseStartupFailure extends StatelessWidget {
  const FirebaseStartupFailure({required this.error, super.key});

  final String error;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_outlined,
                  size: 52,
                  color: AppTheme.navy,
                ),
                const SizedBox(height: 16),
                Text(
                  'Firebase could not be initialized.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                SelectableText(
                  error,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _StartupScreen extends StatelessWidget {
  const _StartupScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: AppTheme.navy,
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'AIRIANS CAFE',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 20),
          SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppTheme.amber,
            ),
          ),
        ],
      ),
    ),
  );
}
