import 'package:material_ui/material_ui.dart';

import '../models/food_item.dart';
import '../services/cafeteria_service.dart';
import '../theme/app_theme.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('My Favorites')),
    body: StreamBuilder<Map<String, dynamic>>(
      stream: CafeteriaService.instance.watchCurrentUserProfile(),
      builder: (context, profileSnapshot) {
        if (profileSnapshot.hasError) {
          return Center(
            child: Text('Unable to load favorites: ${profileSnapshot.error}'),
          );
        }
        if (!profileSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final ids = profileSnapshot.data!['favoriteItemIds'];
        return StreamBuilder<List<FoodItem>>(
          stream: CafeteriaService.instance.menuItems,
          builder: (context, menuSnapshot) {
            if (menuSnapshot.hasError) {
              return Center(
                child: Text('Unable to load menu: ${menuSnapshot.error}'),
              );
            }
            if (!menuSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final favorites = menuSnapshot.data!
                .where((item) => ids is List && ids.contains(item.id))
                .toList();
            if (favorites.isEmpty) {
              return const Center(
                child: Text('No favorites yet. Add items from the menu.'),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: favorites.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = favorites[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.background,
                      child: Icon(item.icon, color: AppTheme.navy),
                    ),
                    title: Text(item.name),
                    subtitle: Text('${item.category} • Rs. ${item.price}'),
                    trailing: IconButton(
                      tooltip: 'Remove from favorites',
                      icon: const Icon(Icons.favorite, color: AppTheme.amber),
                      onPressed: () async {
                        try {
                          await CafeteriaService.instance.setFavorite(
                            item.id,
                            favorite: false,
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '${item.name} removed from favorites.',
                                ),
                              ),
                            );
                          }
                        } catch (error) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Unable to update favorite: $error',
                                ),
                              ),
                            );
                          }
                        }
                      },
                    ),
                    onTap: item.isOrderable
                        ? () => Navigator.pushNamed(
                            context,
                            '/customize-order',
                            arguments: item,
                          )
                        : null,
                  ),
                );
              },
            );
          },
        );
      },
    ),
  );
}
