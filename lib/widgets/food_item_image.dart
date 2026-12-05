import 'package:material_ui/material_ui.dart';

import '../models/food_item.dart';
import '../theme/app_theme.dart';

class FoodItemImage extends StatelessWidget {
  const FoodItemImage({
    required this.item,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    super.key,
  });

  final FoodItem item;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final imageUrl = item.imageUrl;
    final image = imageUrl == null || imageUrl.isEmpty
        ? _fallback()
        : Image.network(
            imageUrl,
            fit: BoxFit.cover,
            width: width,
            height: height,
            loadingBuilder: (context, child, progress) =>
                progress == null ? child : _fallback(),
            errorBuilder: (context, error, stackTrace) => _fallback(),
          );
    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox.expand(child: image),
    );
  }

  Widget _fallback() => ColoredBox(
    color: AppTheme.background,
    child: Center(child: Icon(item.icon, color: AppTheme.navy, size: 44)),
  );
}
