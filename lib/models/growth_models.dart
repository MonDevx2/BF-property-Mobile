import 'property_model.dart';

class AgentSummary {
  final String id;
  final String displayName;
  final String? photoUrl;
  final String bio;
  final String? agencyName;
  final String? licenseNo;
  final bool isVerifiedAgent;
  final int responseRate;
  final int listingCount;
  final int verifiedListings;
  final int totalViews;
  final String memberSince;

  const AgentSummary({
    required this.id,
    required this.displayName,
    this.photoUrl,
    this.bio = '',
    this.agencyName,
    this.licenseNo,
    this.isVerifiedAgent = false,
    this.responseRate = 100,
    this.listingCount = 0,
    this.verifiedListings = 0,
    this.totalViews = 0,
    this.memberSince = '',
  });

  factory AgentSummary.fromJson(Map<String, dynamic> json) {
    return AgentSummary(
      id: json['id'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      photoUrl: json['photo_url'] as String?,
      bio: json['bio'] as String? ?? '',
      agencyName: json['agency_name'] as String?,
      licenseNo: json['license_no'] as String?,
      isVerifiedAgent: json['is_verified_agent'] as bool? ?? false,
      responseRate: (json['response_rate'] as num?)?.toInt() ?? 100,
      listingCount: (json['listing_count'] as num?)?.toInt() ?? 0,
      verifiedListings: (json['verified_listings'] as num?)?.toInt() ?? 0,
      totalViews: (json['total_views'] as num?)?.toInt() ?? 0,
      memberSince: json['member_since'] as String? ?? '',
    );
  }
}

class AgentProfileStats {
  final int totalListings;
  final int verifiedListings;
  final int featuredListings;
  final int totalViews;
  final int avgPrice;

  const AgentProfileStats({
    this.totalListings = 0,
    this.verifiedListings = 0,
    this.featuredListings = 0,
    this.totalViews = 0,
    this.avgPrice = 0,
  });

  factory AgentProfileStats.fromJson(Map<String, dynamic> json) {
    return AgentProfileStats(
      totalListings: (json['total_listings'] as num?)?.toInt() ?? 0,
      verifiedListings: (json['verified_listings'] as num?)?.toInt() ?? 0,
      featuredListings: (json['featured_listings'] as num?)?.toInt() ?? 0,
      totalViews: (json['total_views'] as num?)?.toInt() ?? 0,
      avgPrice: (json['avg_price'] as num?)?.toInt() ?? 0,
    );
  }
}

class AgentProfileResponse {
  final AgentSummary agent;
  final AgentProfileStats stats;
  final List<PropertyModel> properties;

  const AgentProfileResponse({
    required this.agent,
    required this.stats,
    this.properties = const [],
  });

  factory AgentProfileResponse.fromJson(Map<String, dynamic> json) {
    return AgentProfileResponse(
      agent: AgentSummary.fromJson(json['agent'] as Map<String, dynamic>? ?? const {}),
      stats: AgentProfileStats.fromJson(json['stats'] as Map<String, dynamic>? ?? const {}),
      properties: (json['properties'] as List<dynamic>? ?? const [])
          .map((e) => PropertyModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class MarketStatsModel {
  final String propertyId;
  final String listingIntent;
  final int propertyType;
  final String province;
  final String district;
  final double propertyPricePerUnit;
  final double districtAvgPerUnit;
  final double provinceAvgPerUnit;
  final double areaAvgPerUnit;
  final int comparableCount;
  final double diffPercentVsArea;
  final String pricePosition;
  final int estimatedMinPrice;
  final int estimatedMidPrice;
  final int estimatedMaxPrice;
  final bool usedFallback;

  const MarketStatsModel({
    required this.propertyId,
    required this.listingIntent,
    required this.propertyType,
    required this.province,
    required this.district,
    required this.propertyPricePerUnit,
    required this.districtAvgPerUnit,
    required this.provinceAvgPerUnit,
    required this.areaAvgPerUnit,
    required this.comparableCount,
    required this.diffPercentVsArea,
    required this.pricePosition,
    required this.estimatedMinPrice,
    required this.estimatedMidPrice,
    required this.estimatedMaxPrice,
    required this.usedFallback,
  });

  factory MarketStatsModel.fromJson(Map<String, dynamic> json) {
    return MarketStatsModel(
      propertyId: json['property_id'] as String? ?? '',
      listingIntent: json['listing_intent'] as String? ?? 'sale',
      propertyType: (json['property_type'] as num?)?.toInt() ?? 1,
      province: json['province'] as String? ?? '',
      district: json['district'] as String? ?? '',
      propertyPricePerUnit: (json['property_price_per_unit'] as num?)?.toDouble() ?? 0.0,
      districtAvgPerUnit: (json['district_avg_per_unit'] as num?)?.toDouble() ?? 0.0,
      provinceAvgPerUnit: (json['province_avg_per_unit'] as num?)?.toDouble() ?? 0.0,
      areaAvgPerUnit: (json['area_avg_per_unit'] as num?)?.toDouble() ?? 0.0,
      comparableCount: (json['comparable_count'] as num?)?.toInt() ?? 0,
      diffPercentVsArea: (json['diff_percent_vs_area'] as num?)?.toDouble() ?? 0.0,
      pricePosition: json['price_position'] as String? ?? 'fair_market',
      estimatedMinPrice: (json['estimated_min_price'] as num?)?.toInt() ?? 0,
      estimatedMidPrice: (json['estimated_mid_price'] as num?)?.toInt() ?? 0,
      estimatedMaxPrice: (json['estimated_max_price'] as num?)?.toInt() ?? 0,
      usedFallback: json['used_fallback'] as bool? ?? false,
    );
  }
}

class PriceEstimateModel {
  final String province;
  final String district;
  final int propertyType;
  final String listingIntent;
  final double propertySize;
  final double avgPricePerUnit;
  final int comparableCount;
  final int estimatedMinPrice;
  final int estimatedMidPrice;
  final int estimatedMaxPrice;
  final bool usedFallback;

  const PriceEstimateModel({
    required this.province,
    required this.district,
    required this.propertyType,
    required this.listingIntent,
    required this.propertySize,
    required this.avgPricePerUnit,
    required this.comparableCount,
    required this.estimatedMinPrice,
    required this.estimatedMidPrice,
    required this.estimatedMaxPrice,
    required this.usedFallback,
  });

  factory PriceEstimateModel.fromJson(Map<String, dynamic> json) {
    return PriceEstimateModel(
      province: json['province'] as String? ?? '',
      district: json['district'] as String? ?? '',
      propertyType: (json['property_type'] as num?)?.toInt() ?? 1,
      listingIntent: json['listing_intent'] as String? ?? 'sale',
      propertySize: (json['property_size'] as num?)?.toDouble() ?? 0.0,
      avgPricePerUnit: (json['avg_price_per_unit'] as num?)?.toDouble() ?? 0.0,
      comparableCount: (json['comparable_count'] as num?)?.toInt() ?? 0,
      estimatedMinPrice: (json['estimated_min_price'] as num?)?.toInt() ?? 0,
      estimatedMidPrice: (json['estimated_mid_price'] as num?)?.toInt() ?? 0,
      estimatedMaxPrice: (json['estimated_max_price'] as num?)?.toInt() ?? 0,
      usedFallback: json['used_fallback'] as bool? ?? false,
    );
  }
}

class PushSubscriptionModel {
  final String id;
  final String userId;
  final String platform;
  final String endpointOrToken;
  final bool enabled;
  final String createdAt;
  final String updatedAt;

  const PushSubscriptionModel({
    required this.id,
    required this.userId,
    required this.platform,
    required this.endpointOrToken,
    required this.enabled,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PushSubscriptionModel.fromJson(Map<String, dynamic> json) {
    return PushSubscriptionModel(
      id: json['id'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      platform: json['platform'] as String? ?? 'web',
      endpointOrToken: json['endpoint_or_token'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? true,
      createdAt: json['created_at'] as String? ?? '',
      updatedAt: json['updated_at'] as String? ?? '',
    );
  }
}

class BankInterestRate {
  final String id;
  final String code;
  final String nameTh;
  final String nameEn;
  final String brandColor;
  final double mrrRate;
  final double promoRate3y;
  final double effectiveRate;
  final int maxLtvPercent;
  final int maxTermYears;
  final String noteTh;
  final String noteEn;
  final bool isActive;
  final int sortOrder;

  const BankInterestRate({
    required this.id,
    required this.code,
    required this.nameTh,
    required this.nameEn,
    this.brandColor = '#1E4598',
    required this.mrrRate,
    required this.promoRate3y,
    required this.effectiveRate,
    this.maxLtvPercent = 90,
    this.maxTermYears = 30,
    this.noteTh = '',
    this.noteEn = '',
    this.isActive = true,
    this.sortOrder = 0,
  });

  String localizedName(String langCode) => langCode == 'th' ? nameTh : nameEn;
  String localizedNote(String langCode) => langCode == 'th' ? noteTh : noteEn;

  int get brandColorValue {
    final cleaned = brandColor.trim().replaceFirst('#', '');
    if (cleaned.length == 6 && RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(cleaned)) {
      return int.parse('FF$cleaned', radix: 16);
    }
    return 0xFF1E4598;
  }

  factory BankInterestRate.fromJson(Map<String, dynamic> json) {
    return BankInterestRate(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      nameTh: json['name_th'] as String? ?? '',
      nameEn: json['name_en'] as String? ?? '',
      brandColor: json['brand_color'] as String? ?? '#1E4598',
      mrrRate: (json['mrr_rate'] as num?)?.toDouble() ?? 0.0,
      promoRate3y: (json['promo_rate_3y'] as num?)?.toDouble() ?? 0.0,
      effectiveRate: (json['effective_rate'] as num?)?.toDouble() ?? 0.0,
      maxLtvPercent: (json['max_ltv_percent'] as num?)?.toInt() ?? 90,
      maxTermYears: (json['max_term_years'] as num?)?.toInt() ?? 30,
      noteTh: json['note_th'] as String? ?? '',
      noteEn: json['note_en'] as String? ?? '',
      isActive: json['is_active'] as bool? ?? true,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}
