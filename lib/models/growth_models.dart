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
  final double avgRating;
  final int reviewCount;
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
    this.avgRating = 0.0,
    this.reviewCount = 0,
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
      avgRating: (json['avg_rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (json['review_count'] as num?)?.toInt() ?? 0,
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

class TransitStation {
  final String code;
  final String line;
  final String lineName;
  final String lineColor;
  final String nameTh;
  final String nameEn;
  final double latitude;
  final double longitude;

  const TransitStation({
    required this.code,
    required this.line,
    required this.lineName,
    required this.lineColor,
    required this.nameTh,
    required this.nameEn,
    required this.latitude,
    required this.longitude,
  });

  String localizedName(String langCode) => langCode == 'th' ? nameTh : nameEn;

  int get lineColorValue {
    final cleaned = lineColor.trim().replaceFirst('#', '');
    if (cleaned.length == 6 && RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(cleaned)) {
      return int.parse('FF$cleaned', radix: 16);
    }
    return 0xFF14428A;
  }

  factory TransitStation.fromJson(Map<String, dynamic> json) => TransitStation(
        code: json['code'] as String? ?? '',
        line: json['line'] as String? ?? '',
        lineName: json['line_name'] as String? ?? '',
        lineColor: json['line_color'] as String? ?? '#14428A',
        nameTh: json['name_th'] as String? ?? '',
        nameEn: json['name_en'] as String? ?? '',
        latitude: (json['latitude'] as num?)?.toDouble() ?? 13.7563,
        longitude: (json['longitude'] as num?)?.toDouble() ?? 100.5018,
      );
}

class AgentReview {
  final String id;
  final String agentId;
  final String reviewerId;
  final String reviewerName;
  final String? reviewerPhotoUrl;
  final String? propertyId;
  final String? propertyName;
  final int rating;
  final String comment;
  final bool isVerifiedInteraction;
  final String updatedAt;

  const AgentReview({
    required this.id,
    required this.agentId,
    required this.reviewerId,
    required this.reviewerName,
    this.reviewerPhotoUrl,
    this.propertyId,
    this.propertyName,
    required this.rating,
    this.comment = '',
    this.isVerifiedInteraction = true,
    this.updatedAt = '',
  });

  factory AgentReview.fromJson(Map<String, dynamic> json) => AgentReview(
        id: json['id'] as String? ?? '',
        agentId: json['agent_id'] as String? ?? '',
        reviewerId: json['reviewer_id'] as String? ?? '',
        reviewerName: json['reviewer_name'] as String? ?? '',
        reviewerPhotoUrl: json['reviewer_photo_url'] as String?,
        propertyId: json['property_id'] as String?,
        propertyName: json['property_name'] as String?,
        rating: (json['rating'] as num?)?.toInt() ?? 5,
        comment: json['comment'] as String? ?? '',
        isVerifiedInteraction: json['is_verified_interaction'] as bool? ?? true,
        updatedAt: json['updated_at'] as String? ?? '',
      );
}

class AgentReviewsResponse {
  final String agentId;
  final double avgRating;
  final int reviewCount;
  final bool canReview;
  final List<AgentReview> items;

  const AgentReviewsResponse({
    required this.agentId,
    required this.avgRating,
    required this.reviewCount,
    required this.canReview,
    this.items = const [],
  });

  factory AgentReviewsResponse.fromJson(Map<String, dynamic> json) => AgentReviewsResponse(
        agentId: json['agent_id'] as String? ?? '',
        avgRating: (json['avg_rating'] as num?)?.toDouble() ?? 0.0,
        reviewCount: (json['review_count'] as num?)?.toInt() ?? 0,
        canReview: json['can_review'] as bool? ?? false,
        items: (json['items'] as List<dynamic>? ?? const [])
            .map((e) => AgentReview.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class PriceHistoryPoint {
  final String id;
  final String propertyId;
  final int price;
  final String note;
  final String recordedAt;

  const PriceHistoryPoint({
    required this.id,
    required this.propertyId,
    required this.price,
    this.note = '',
    this.recordedAt = '',
  });

  factory PriceHistoryPoint.fromJson(Map<String, dynamic> json) => PriceHistoryPoint(
        id: json['id'] as String? ?? '',
        propertyId: json['property_id'] as String? ?? '',
        price: (json['price'] as num?)?.toInt() ?? 0,
        note: json['note'] as String? ?? '',
        recordedAt: json['recorded_at'] as String? ?? '',
      );
}

class AgentLead {
  final String id;
  final String ownerId;
  final String? propertyId;
  final String? propertyName;
  final String? propertySlug;
  final String contactName;
  final String contactPhone;
  final String contactEmail;
  final String stage;
  final int? budget;
  final String notes;
  final String? nextFollowUp;

  const AgentLead({
    required this.id,
    required this.ownerId,
    this.propertyId,
    this.propertyName,
    this.propertySlug,
    required this.contactName,
    this.contactPhone = '',
    this.contactEmail = '',
    this.stage = 'new',
    this.budget,
    this.notes = '',
    this.nextFollowUp,
  });

  AgentLead copyWith({String? stage}) => AgentLead(
        id: id,
        ownerId: ownerId,
        propertyId: propertyId,
        propertyName: propertyName,
        propertySlug: propertySlug,
        contactName: contactName,
        contactPhone: contactPhone,
        contactEmail: contactEmail,
        stage: stage ?? this.stage,
        budget: budget,
        notes: notes,
        nextFollowUp: nextFollowUp,
      );

  factory AgentLead.fromJson(Map<String, dynamic> json) => AgentLead(
        id: json['id'] as String? ?? '',
        ownerId: json['owner_id'] as String? ?? '',
        propertyId: json['property_id'] as String?,
        propertyName: json['property_name'] as String?,
        propertySlug: json['property_slug'] as String?,
        contactName: json['contact_name'] as String? ?? '',
        contactPhone: json['contact_phone'] as String? ?? '',
        contactEmail: json['contact_email'] as String? ?? '',
        stage: json['stage'] as String? ?? 'new',
        budget: (json['budget'] as num?)?.toInt(),
        notes: json['notes'] as String? ?? '',
        nextFollowUp: json['next_follow_up'] as String?,
      );
}

class CalendarEventItem {
  final String id;
  final String source;
  final String title;
  final String date;
  final String timeLabel;
  final String status;
  final String counterpartyName;
  final String note;

  const CalendarEventItem({
    required this.id,
    required this.source,
    required this.title,
    required this.date,
    required this.timeLabel,
    required this.status,
    required this.counterpartyName,
    this.note = '',
  });

  factory CalendarEventItem.fromJson(Map<String, dynamic> json) => CalendarEventItem(
        id: json['id'] as String? ?? '',
        source: json['source'] as String? ?? '',
        title: json['title'] as String? ?? '',
        date: json['date'] as String? ?? '',
        timeLabel: json['time_label'] as String? ?? '',
        status: json['status'] as String? ?? '',
        counterpartyName: json['counterparty_name'] as String? ?? '',
        note: json['note'] as String? ?? '',
      );
}
