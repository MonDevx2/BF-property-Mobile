class SearchFilter {
  final String? query;
  final int? propertyType;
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
  final String sort;
  final int page;
  final int limit;

  const SearchFilter({
    this.query,
    this.propertyType,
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
    this.sort = 'newest',
    this.page = 1,
    this.limit = 12,
  });

  Map<String, dynamic> toQueryParams() {
    final map = <String, dynamic>{
      'sort': sort,
      'page': page,
      'limit': limit,
    };
    if (query != null && query!.trim().isNotEmpty) map['q'] = query!.trim();
    if (propertyType != null) map['property_type'] = propertyType;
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
    return map;
  }

  SearchFilter copyWith({
    String? query,
    int? propertyType,
    bool clearType = false,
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
    String? sort,
    int? page,
    int? limit,
  }) {
    return SearchFilter(
      query: query ?? this.query,
      propertyType: clearType ? null : (propertyType ?? this.propertyType),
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
      sort: sort ?? this.sort,
      page: page ?? this.page,
      limit: limit ?? this.limit,
    );
  }
}
