import 'package:material_ui/material_ui.dart';

import '../models/food_item.dart';
import '../theme/app_theme.dart';

class FoodItemImage extends StatelessWidget {
  const FoodItemImage({
    required this.item,
    this.imageUrl,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    super.key,
  });

  final FoodItem item;
  final String? imageUrl;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final selectedUrl = imageUrl ?? item.imageUrl;
    final fallbackAsset = FoodItem.fallbackAssetFor(
      item.name,
      item.category,
    );
    if ((selectedUrl == null || selectedUrl.trim().isEmpty) &&
        item.imageAsset?.isNotEmpty == true) {
      return ClipRRect(
        borderRadius: borderRadius,
        child: SizedBox(
          width: width,
          height: height,
          child: _assetFallback(item, item.imageAsset, fallbackAsset),
        ),
      );
    }
    final urls = <String>{
      if (selectedUrl?.trim().isNotEmpty == true) selectedUrl!.trim(),
      FoodItem.defaultImageFor(item.name, item.category),
    }.toList();

    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        width: width,
        height: height,
        child: urls.isEmpty
            ? _assetFallback(item, item.imageAsset, fallbackAsset)
            : _NetworkFoodImage(
                item: item,
                urls: urls,
                index: 0,
                fallbackAsset: fallbackAsset,
              ),
      ),
    );
  }
}

class _NetworkFoodImage extends StatelessWidget {
  const _NetworkFoodImage({
    required this.item,
    required this.urls,
    required this.index,
    required this.fallbackAsset,
  });

  final FoodItem item;
  final List<String> urls;
  final int index;
  final String fallbackAsset;

  @override
  Widget build(BuildContext context) {
    final fallback = _assetFallback(item, item.imageAsset, fallbackAsset);
    return Image.network(
      urls[index],
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      cacheWidth: 512,
      cacheHeight: 512,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : fallback,
      errorBuilder: (context, error, stackTrace) => index + 1 < urls.length
          ? _NetworkFoodImage(
              item: item,
              urls: urls,
              index: index + 1,
              fallbackAsset: fallbackAsset,
            )
          : fallback,
    );
  }
}

Widget _assetFallback(FoodItem item, String? preferredAsset, String asset) =>
    Image.asset(
      preferredAsset ?? asset,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (context, error, stackTrace) => preferredAsset == null
          ? _lastResortFallback(item)
          : Image.asset(
              asset,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (context, error, stackTrace) =>
                  _lastResortFallback(item),
            ),
    );

Widget _lastResortFallback(FoodItem item) => ColoredBox(
  color: AppTheme.background,
  child: Center(child: Icon(item.icon, color: AppTheme.navy, size: 44)),
);
