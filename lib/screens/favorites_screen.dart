import 'package:material_ui/material_ui.dart';

import '../models/food_item.dart';
import '../services/cafeteria_service.dart';
import '../theme/app_theme.dart';
import '../widgets/food_item_image.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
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
      title: const Text('My Favorites'),
    ),
    body: StreamBuilder<Map<String, dynamic>>(
      stream: CafeteriaService.instance.watchCurrentUserProfile(),
      builder: (context, profileSnapshot) {
        if (profileSnapshot.hasError) {
          return Center(
            child: Text(
              'Unable to load favorites: '
              '${CafeteriaService.friendlyError(profileSnapshot.error!)}',
            ),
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
                child: Text(
                  'Unable to load menu: '
                  '${CafeteriaService.friendlyError(menuSnapshot.error!)}',
                ),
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
                    leading: SizedBox(
                      width: 48,
                      height: 48,
                      child: FoodItemImage(
                        item: item,
                        borderRadius: BorderRadius.circular(8),
                      ),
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
                                  'Unable to update favorite: '
                                  '${CafeteriaService.friendlyError(error)}',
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
