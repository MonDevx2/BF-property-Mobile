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
  final Map<String, double>? rates;
  final bool isFavorite;
  final bool isComparing;
  final VoidCallback onTap;
  final VoidCallback? onFavoriteTap;
  final VoidCallback? onCompareTap;
  final Widget? footer;
  final bool compact;

  const PropertyCard({
    super.key,
    required this.property,
    required this.currency,
    required this.onTap,
    this.rates,
    this.isFavorite = false,
    this.isComparing = false,
    this.onFavoriteTap,
    this.onCompareTap,
    this.footer,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final imgUrl = property.firstImage ??
        (property.outsideImages.isNotEmpty
            ? property.outsideImages.first.thumbnail
            : null);
    final statusCol = statusColorFor(property.status);
    final unit = l10n.sizeUnit(property.propertyType);
    final rentSuffix = property.isRent
        ? (l10n.locale.languageCode == 'th' ? '/เดือน' : l10n.locale.languageCode == 'zh' ? '/月' : '/mo')
        : '';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                PropertyImage(
                  url: imgUrl,
                  height: compact ? 132 : 182,
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.14),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.28),
                          ],
                          stops: const [0, 0.45, 1],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  right: 54,
                  child: Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    children: [
                      _Pill(
                        color: property.isRent ? AppTheme.teal : statusCol,
                        text: property.isRent
                            ? l10n.tr('rent')
                            : l10n.statusLabel(property.status),
                      ),
                      _Pill(
                        color: Colors.black.withValues(alpha: 0.62),
                        text: l10n.propertyTypeLabel(property.propertyType),
                      ),
                      if (property.isFeatured)
                        _Pill(
                          color: const Color(0xFFD97706),
                          text: '★ ${l10n.tr('featured')}',
                        ),
                      if (property.isVerified)
                        _Pill(
                          color: const Color(0xFF059669),
                          text: '✓ ${l10n.tr('verified')}',
                        ),
                      if (property.hasPriceDrop)
                        _Pill(
                          color: const Color(0xFFDC2626),
                          text: l10n.tr('priceDrop'),
                        ),
                    ],
                  ),
                ),
                if (onFavoriteTap != null)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.94),
                      shape: const CircleBorder(),
                      elevation: 1,
                      child: IconButton(
                        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          isFavorite ? Icons.favorite : Icons.favorite_border,
                          size: 19,
                          color: isFavorite ? Colors.pink : Colors.black54,
                        ),
                        onPressed: onFavoriteTap,
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: EdgeInsets.all(compact ? 11 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          property.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                fontSize: compact ? 14.5 : 16,
                              ),
                        ),
                      ),
                      if (onCompareTap != null)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          tooltip: l10n.tr('compare'),
                          icon: Icon(
                            Icons.compare_arrows,
                            size: 19,
                            color: isComparing ? AppTheme.navy : Colors.grey,
                          ),
                          onPressed: onCompareTap,
                        ),
                    ],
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
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: compact ? 7 : 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          '${CurrencyFormatter.format(property.price, currency, customRates: rates)}$rentSuffix',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: compact ? 16 : 18,
                                color: Theme.of(context).colorScheme.primary,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                        ),
                      ),
                      if (!compact && property.hasPriceDrop)
                        Text(
                          CurrencyFormatter.format(property.lastPrice!, currency, customRates: rates),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                decoration: TextDecoration.lineThrough,
                                color: Colors.grey,
                              ),
                        )
                      else if (!compact && property.pricePerUnit > 0)
                        Text(
                          '${CurrencyFormatter.format(property.pricePerUnit, currency, customRates: rates)}/$unit',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                        ),
                    ],
                  ),
                  SizedBox(height: compact ? 8 : 10),
                  Divider(height: 1, color: Theme.of(context).dividerColor.withValues(alpha: 0.35)),
                  SizedBox(height: compact ? 7 : 9),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _Spec(icon: Icons.bed_outlined, label: '${property.bedrooms}'),
                      _Spec(icon: Icons.bathtub_outlined, label: '${property.bathrooms}'),
                      _Spec(icon: Icons.directions_car_outlined, label: '${property.parkingSpaces}'),
                      _Spec(
                        icon: Icons.square_foot,
                        label: '${property.propertySize.toStringAsFixed(0)} $unit',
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

class _Pill extends StatelessWidget {
  final Color color;
  final String text;

  const _Pill({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w600),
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
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
