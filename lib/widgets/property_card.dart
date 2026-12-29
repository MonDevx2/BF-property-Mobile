import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import '../core/l10n/app_localizations.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/currency_formatter.dart';
import '../models/property_model.dart';

Color statusColorFor(int status) {
  switch (status) {
    case 2:
      return AppTheme.statusNegotiating;
    case 3:
      return AppTheme.statusSold;
    case 4:
      return AppTheme.statusPrivate;
    default:
      return AppTheme.statusReady;
  }
}

class PropertyImage extends StatelessWidget {
  final String? url;
  final double height;
  final double? width;

  const PropertyImage({
    super.key,
    required this.url,
    this.height = 160,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final resolved = AppConfig.resolveImageUrl(url);
    if (resolved.isEmpty) {
      return Image.asset(
        'assets/images/type-house-img1.jpg',
        height: height,
        width: width ?? double.infinity,
        fit: BoxFit.cover,
      );
    }
    return Image.network(
      resolved,
      height: height,
      width: width ?? double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Image.asset(
        'assets/images/type-house-img1.jpg',
        height: height,
        width: width ?? double.infinity,
        fit: BoxFit.cover,
      ),
    );
  }
}

class PropertyCard extends StatelessWidget {
  final PropertyModel property;
  final String currency;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback? onFavoriteTap;
  final Widget? footer;
  final bool compact;

  const PropertyCard({
    super.key,
    required this.property,
    required this.currency,
    required this.onTap,
    this.isFavorite = false,
    this.onFavoriteTap,
    this.footer,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final imgUrl = property.firstImage ??
        (property.outsideImages.isNotEmpty
            ? property.outsideImages.first.original
            : null);
    final statusCol = statusColorFor(property.status);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                PropertyImage(
                  url: imgUrl,
                  height: compact ? 135 : 175,
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Wrap(
                    spacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: statusCol,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          l10n.statusLabel(property.status),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          l10n.propertyTypeLabel(property.propertyType),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (onFavoriteTap != null)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.92),
                      shape: const CircleBorder(),
                      child: IconButton(
                        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          isFavorite ? Icons.favorite : Icons.favorite_border,
                          size: 20,
                          color: isFavorite ? Colors.pink : Colors.black54,
                        ),
                        onPressed: onFavoriteTap,
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    property.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 14, color: Colors.grey),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          [property.district, property.province]
                              .where((s) => s.isNotEmpty)
                              .join(', '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    CurrencyFormatter.format(property.price, currency),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _Spec(icon: Icons.bed_outlined, label: '${property.bedrooms}'),
                      _Spec(icon: Icons.bathtub_outlined, label: '${property.bathrooms}'),
                      _Spec(icon: Icons.directions_car_outlined, label: '${property.parkingSpaces}'),
                      _Spec(
                        icon: Icons.square_foot,
                        label: '${property.propertySize.toStringAsFixed(0)} ${l10n.sizeUnit(property.propertyType)}',
                      ),
                    ],
                  ),
                  if (footer != null) ...[
                    const Divider(height: 18),
                    footer!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Spec extends StatelessWidget {
  final IconData icon;
  final String label;

  const _Spec({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(width: 3),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
