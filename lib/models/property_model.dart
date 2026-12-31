class ImageItem {
  final String original;
  final String thumbnail;

  const ImageItem({required this.original, required this.thumbnail});

  factory ImageItem.fromJson(Map<String, dynamic> json) {
    final orig = json['original'] as String? ?? '';
    return ImageItem(
      original: orig,
      thumbnail: json['thumbnail'] as String? ?? orig,
    );
  }

  Map<String, dynamic> toJson() => {'original': original, 'thumbnail': thumbnail};
}

class NearbyPlace {
  final String name;
  final int distanceMeters;

  const NearbyPlace({required this.name, required this.distanceMeters});

  factory NearbyPlace.fromJson(Map<String, dynamic> json) {
    return NearbyPlace(
      name: json['name'] as String? ?? '',
      distanceMeters: (json['distance_meters'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'distance_meters': distanceMeters,
      };
}

class PropertyModel {
  final String id;
  final String ownerId;
  final String slug;
  final String name;
  final String? projectName;
  final String? building;
  final int propertyType;
  final String listingIntent;
  final int status;
  final int price;
  final int? rentDeposit;
  final int? minLeaseMonths;
  final bool isVerified;
  final bool isFeatured;
  final String? featuredUntil;
  final String? virtualTourUrl;
  final String? videoTourUrl;
  final int? lastPrice;
  final double propertySize;
  final double pricePerUnit;
  final int familySize;
  final int bedrooms;
  final int bathrooms;
  final int floors;
  final int parkingSpaces;
  final int? yearBuilt;
  final String detail;
  final double latitude;
  final double longitude;
  final String address;
  final String landmark;
  final String subDistrict;
  final String district;
  final String province;
  final String zipCode;
  final List<String> furniture;
  final List<String> centralServices;
  final List<NearbyPlace> nearbyPlaces;
  final String? firstImage;
  final List<ImageItem> outsideImages;
  final List<ImageItem> insideImages;
  final String contactEmail;
  final String ownerName;
  final int viewCount;
  final int shareCount;
  final String reviewStatus;
  final String? reviewNote;

  /// Set while the owner has not said whether the listing is still available.
  final String? askedAt;
  final bool isFavorite;
  final String createdAt;
  final String updatedAt;

  const PropertyModel({
    required this.id,
    required this.ownerId,
    required this.slug,
    required this.name,
    this.projectName,
    this.building,
    required this.propertyType,
    this.listingIntent = 'sale',
    required this.status,
    required this.price,
    this.rentDeposit,
    this.minLeaseMonths,
    this.isVerified = false,
    this.isFeatured = false,
    this.featuredUntil,
    this.virtualTourUrl,
    this.videoTourUrl,
    this.lastPrice,
    required this.propertySize,
    required this.pricePerUnit,
    required this.familySize,
    required this.bedrooms,
    required this.bathrooms,
    required this.floors,
    required this.parkingSpaces,
    this.yearBuilt,
    required this.detail,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.landmark,
    required this.subDistrict,
    required this.district,
    required this.province,
    required this.zipCode,
    this.furniture = const [],
    this.centralServices = const [],
    this.nearbyPlaces = const [],
    this.firstImage,
    this.outsideImages = const [],
    this.insideImages = const [],
    required this.contactEmail,
    required this.ownerName,
    required this.viewCount,
    this.shareCount = 0,
    this.reviewStatus = 'approved',
    this.reviewNote,
    this.askedAt,
    this.isFavorite = false,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isPendingReview => reviewStatus == 'pending';
  bool get needsChanges => reviewStatus == 'rejected';
  bool get isRent => listingIntent == 'rent';
  bool get hasPriceDrop => lastPrice != null && lastPrice! > price;

  factory PropertyModel.fromJson(Map<String, dynamic> json) {
    return PropertyModel(
      id: json['id'] as String? ?? '',
      ownerId: json['owner_id'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      name: json['name'] as String? ?? '',
      projectName: json['project_name'] as String?,
      building: json['building'] as String?,
      propertyType: (json['property_type'] as num?)?.toInt() ?? 1,
      listingIntent: json['listing_intent'] as String? ?? 'sale',
      status: (json['status'] as num?)?.toInt() ?? 1,
      price: (json['price'] as num?)?.toInt() ?? 0,
      rentDeposit: (json['rent_deposit'] as num?)?.toInt(),
      minLeaseMonths: (json['min_lease_months'] as num?)?.toInt(),
      isVerified: json['is_verified'] as bool? ?? false,
      isFeatured: json['is_featured'] as bool? ?? false,
      featuredUntil: json['featured_until'] as String?,
      virtualTourUrl: json['virtual_tour_url'] as String?,
      videoTourUrl: json['video_tour_url'] as String?,
      lastPrice: (json['last_price'] as num?)?.toInt(),
      propertySize: (json['property_size'] as num?)?.toDouble() ?? 0.0,
      pricePerUnit: (json['price_per_unit'] as num?)?.toDouble() ?? 0.0,
      familySize: (json['family_size'] as num?)?.toInt() ?? 1,
      bedrooms: (json['bedrooms'] as num?)?.toInt() ?? 0,
      bathrooms: (json['bathrooms'] as num?)?.toInt() ?? 0,
      floors: (json['floors'] as num?)?.toInt() ?? 1,
      parkingSpaces: (json['parking_spaces'] as num?)?.toInt() ?? 0,
      yearBuilt: (json['year_built'] as num?)?.toInt(),
      detail: json['detail'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 13.750573,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 100.498519,
      address: json['address'] as String? ?? '',
      landmark: json['landmark'] as String? ?? '',
      subDistrict: json['sub_district'] as String? ?? '',
      district: json['district'] as String? ?? '',
      province: json['province'] as String? ?? '',
      zipCode: json['zip_code'] as String? ?? '',
      furniture: (json['furniture'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      centralServices: (json['central_services'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      nearbyPlaces: (json['nearby_places'] as List<dynamic>?)
              ?.map((e) => NearbyPlace.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      firstImage: json['first_image'] as String?,
      outsideImages: (json['outside_images'] as List<dynamic>?)
              ?.map((e) => ImageItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      insideImages: (json['inside_images'] as List<dynamic>?)
              ?.map((e) => ImageItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      contactEmail: json['contact_email'] as String? ?? '',
      ownerName: json['owner_name'] as String? ?? '',
      viewCount: (json['view_count'] as num?)?.toInt() ?? 0,
      shareCount: (json['share_count'] as num?)?.toInt() ?? 0,
      // Older API versions do not send a review status: everything they return is live.
      reviewStatus: json['review_status'] as String? ?? 'approved',
      reviewNote: json['review_note'] as String?,
      askedAt: json['asked_at'] as String?,
      isFavorite: json['is_favorite'] as bool? ?? false,
      createdAt: json['created_at'] as String? ?? '',
      updatedAt: json['updated_at'] as String? ?? '',
    );
  }

  Map<String, dynamic> toPayload() => {
        'name': name,
        'project_name': projectName,
        'building': building,
        'property_type': propertyType,
        'listing_intent': listingIntent,
        'status': status,
        'price': price,
        'rent_deposit': rentDeposit,
        'min_lease_months': minLeaseMonths,
        'property_size': propertySize,
        'family_size': familySize,
        'bedrooms': bedrooms,
        'bathrooms': bathrooms,
        'floors': floors,
        'parking_spaces': parkingSpaces,
        'year_built': yearBuilt,
        'detail': detail,
        'latitude': latitude,
        'longitude': longitude,
        'address': address,
        'landmark': landmark,
        'sub_district': subDistrict,
        'district': district,
        'province': province,
        'zip_code': zipCode,
        'furniture': furniture,
        'central_services': centralServices,
        'nearby_places': nearbyPlaces.map((e) => e.toJson()).toList(),
        'outside_images': outsideImages.map((e) => e.toJson()).toList(),
        'inside_images': insideImages.map((e) => e.toJson()).toList(),
        'virtual_tour_url': virtualTourUrl,
        'video_tour_url': videoTourUrl,
        'contact_email': contactEmail.isEmpty ? null : contactEmail,
      };

  PropertyModel copyWith({bool? isFavorite, int? status, bool? isVerified, bool? isFeatured}) {
    return PropertyModel(
      id: id,
      ownerId: ownerId,
      slug: slug,
      name: name,
      projectName: projectName,
      building: building,
      propertyType: propertyType,
      listingIntent: listingIntent,
      status: status ?? this.status,
      price: price,
      rentDeposit: rentDeposit,
      minLeaseMonths: minLeaseMonths,
      isVerified: isVerified ?? this.isVerified,
      isFeatured: isFeatured ?? this.isFeatured,
      featuredUntil: featuredUntil,
      virtualTourUrl: virtualTourUrl,
      videoTourUrl: videoTourUrl,
      lastPrice: lastPrice,
      propertySize: propertySize,
      pricePerUnit: pricePerUnit,
      familySize: familySize,
      bedrooms: bedrooms,
      bathrooms: bathrooms,
      floors: floors,
      parkingSpaces: parkingSpaces,
      yearBuilt: yearBuilt,
      detail: detail,
      latitude: latitude,
      longitude: longitude,
      address: address,
      landmark: landmark,
      subDistrict: subDistrict,
      district: district,
      province: province,
      zipCode: zipCode,
      furniture: furniture,
      centralServices: centralServices,
      nearbyPlaces: nearbyPlaces,
      firstImage: firstImage,
      outsideImages: outsideImages,
      insideImages: insideImages,
      contactEmail: contactEmail,
      ownerName: ownerName,
      viewCount: viewCount,
      reviewStatus: reviewStatus,
      reviewNote: reviewNote,
      askedAt: askedAt,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
