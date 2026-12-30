class SearchFilter {
  final String? query;
  final int? propertyType;
  final String? listingIntent;
  final bool verifiedOnly;
  final String? province;
  final int? minPrice;
  final int? maxPrice;
  final double? minSize;
  final double? maxSize;
  final int? familySize;
  final int? bedrooms;
  final int? bathrooms;
  final int? parkingSpaces;
  final bool hasFurniture;
  final double? minLat;
  final double? maxLat;
  final double? minLng;
  final double? maxLng;
  final String? transitStation;
  final double? centerLat;
  final double? centerLng;
  final double? radiusKm;
  final String sort;
  final int page;
  final int limit;

  const SearchFilter({
    this.query,
    this.propertyType,
    this.listingIntent,
    this.verifiedOnly = false,
    this.province,
    this.minPrice,
    this.maxPrice,
    this.minSize,
    this.maxSize,
    this.familySize,
    this.bedrooms,
    this.bathrooms,
    this.parkingSpaces,
    this.hasFurniture = false,
    this.minLat,
    this.maxLat,
    this.minLng,
    this.maxLng,
    this.transitStation,
    this.centerLat,
    this.centerLng,
    this.radiusKm,
    this.sort = 'newest',
    this.page = 1,
    this.limit = 12,
  });

  bool get hasMapBounds =>
      minLat != null ||
      maxLat != null ||
      minLng != null ||
      maxLng != null ||
      (transitStation != null && transitStation!.isNotEmpty) ||
      (centerLat != null && centerLng != null);

  Map<String, dynamic> toQueryParams() {
    final map = <String, dynamic>{
      'sort': sort,
      'page': page,
      'limit': limit,
    };
    if (query != null && query!.trim().isNotEmpty) map['q'] = query!.trim();
    if (propertyType != null) map['property_type'] = propertyType;
    if (listingIntent != null && listingIntent!.isNotEmpty) {
      map['listing_intent'] = listingIntent;
    }
    if (verifiedOnly) map['verified_only'] = true;
    if (province != null && province!.trim().isNotEmpty) map['province'] = province!.trim();
    if (minPrice != null) map['min_price'] = minPrice;
    if (maxPrice != null) map['max_price'] = maxPrice;
    if (minSize != null) map['min_size'] = minSize;
    if (maxSize != null) map['max_size'] = maxSize;
    if (familySize != null) map['family_size'] = familySize;
    if (bedrooms != null) map['bedrooms'] = bedrooms;
    if (bathrooms != null) map['bathrooms'] = bathrooms;
    if (parkingSpaces != null) map['parking_spaces'] = parkingSpaces;
    if (hasFurniture) map['has_furniture'] = true;
    if (minLat != null) map['min_lat'] = minLat;
    if (maxLat != null) map['max_lat'] = maxLat;
    if (minLng != null) map['min_lng'] = minLng;
    if (maxLng != null) map['max_lng'] = maxLng;
    if (transitStation != null && transitStation!.trim().isNotEmpty) {
      map['transit_station'] = transitStation!.trim();
    }
    if (centerLat != null) map['center_lat'] = centerLat;
    if (centerLng != null) map['center_lng'] = centerLng;
    if (radiusKm != null) map['radius_km'] = radiusKm;
    return map;
  }

  SearchFilter copyWith({
    String? query,
    int? propertyType,
    bool clearType = false,
    String? listingIntent,
    bool clearIntent = false,
    bool? verifiedOnly,
    String? province,
    bool clearProvince = false,
    int? minPrice,
    int? maxPrice,
    double? minSize,
    double? maxSize,
    int? familySize,
    int? bedrooms,
    int? bathrooms,
    int? parkingSpaces,
    bool? hasFurniture,
    double? minLat,
    double? maxLat,
    double? minLng,
    double? maxLng,
    String? transitStation,
    double? centerLat,
    double? centerLng,
    double? radiusKm,
    bool clearBounds = false,
    String? sort,
    int? page,
    int? limit,
  }) {
    return SearchFilter(
      query: query ?? this.query,
      propertyType: clearType ? null : (propertyType ?? this.propertyType),
      listingIntent: clearIntent ? null : (listingIntent ?? this.listingIntent),
      verifiedOnly: verifiedOnly ?? this.verifiedOnly,
      province: clearProvince ? null : (province ?? this.province),
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      minSize: minSize ?? this.minSize,
      maxSize: maxSize ?? this.maxSize,
      familySize: familySize ?? this.familySize,
      bedrooms: bedrooms ?? this.bedrooms,
      bathrooms: bathrooms ?? this.bathrooms,
      parkingSpaces: parkingSpaces ?? this.parkingSpaces,
      hasFurniture: hasFurniture ?? this.hasFurniture,
      minLat: clearBounds ? null : (minLat ?? this.minLat),
      maxLat: clearBounds ? null : (maxLat ?? this.maxLat),
      minLng: clearBounds ? null : (minLng ?? this.minLng),
      maxLng: clearBounds ? null : (maxLng ?? this.maxLng),
      transitStation: clearBounds ? null : (transitStation ?? this.transitStation),
      centerLat: clearBounds ? null : (centerLat ?? this.centerLat),
      centerLng: clearBounds ? null : (centerLng ?? this.centerLng),
      radiusKm: clearBounds ? null : (radiusKm ?? this.radiusKm),
      sort: sort ?? this.sort,
      page: page ?? this.page,
      limit: limit ?? this.limit,
    );
  }
}
