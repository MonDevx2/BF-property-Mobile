class SavedSearchModel {
  final String id;
  final String name;
  final Map<String, dynamic> filters;
  final bool notifyEmail;
  final String createdAt;

  const SavedSearchModel({
    required this.id,
    required this.name,
    required this.filters,
    this.notifyEmail = true,
    required this.createdAt,
  });

  factory SavedSearchModel.fromJson(Map<String, dynamic> json) {
    return SavedSearchModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      filters: Map<String, dynamic>.from(json['filters'] as Map? ?? {}),
      notifyEmail: json['notify_email'] as bool? ?? true,
      createdAt: json['created_at'] as String? ?? '',
    );
  }
}

class AppNotificationModel {
  final String id;
  final String kind;
  final String title;
  final String body;
  final String? link;
  final bool isRead;
  final String createdAt;

  const AppNotificationModel({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    this.link,
    this.isRead = false,
    required this.createdAt,
  });

  factory AppNotificationModel.fromJson(Map<String, dynamic> json) {
    return AppNotificationModel(
      id: json['id'] as String? ?? '',
      kind: json['kind'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      link: json['link'] as String?,
      isRead: json['is_read'] as bool? ?? false,
      createdAt: json['created_at'] as String? ?? '',
    );
  }

  AppNotificationModel copyWith({bool? isRead}) => AppNotificationModel(
        id: id,
        kind: kind,
        title: title,
        body: body,
        link: link,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
      );
}

class NotificationsPayload {
  final List<AppNotificationModel> items;
  final int unreadCount;

  const NotificationsPayload({required this.items, required this.unreadCount});

  factory NotificationsPayload.fromJson(Map<String, dynamic> json) {
    return NotificationsPayload(
      items: (json['items'] as List<dynamic>? ?? [])
          .map((e) => AppNotificationModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class OwnerAnalyticsModel {
  final int totalListings;
  final int verifiedListings;
  final int totalViews;
  final int totalShares;
  final int totalFavorites;
  final int totalInquiries;
  final int pendingAppointments;

  const OwnerAnalyticsModel({
    required this.totalListings,
    required this.verifiedListings,
    required this.totalViews,
    this.totalShares = 0,
    required this.totalFavorites,
    required this.totalInquiries,
    required this.pendingAppointments,
  });

  factory OwnerAnalyticsModel.fromJson(Map<String, dynamic> json) {
    return OwnerAnalyticsModel(
      totalListings: (json['total_listings'] as num?)?.toInt() ?? 0,
      verifiedListings: (json['verified_listings'] as num?)?.toInt() ?? 0,
      totalViews: (json['total_views'] as num?)?.toInt() ?? 0,
      totalShares: (json['total_shares'] as num?)?.toInt() ?? 0,
      totalFavorites: (json['total_favorites'] as num?)?.toInt() ?? 0,
      totalInquiries: (json['total_inquiries'] as num?)?.toInt() ?? 0,
      pendingAppointments: (json['pending_appointments'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminOverviewModel {
  final int totalUsers;
  final int verifiedUsers;
  final int totalProperties;
  final int saleProperties;
  final int rentProperties;
  final int verifiedProperties;
  final int openReports;
  final int totalInquiries;
  final int pendingAppointments;

  const AdminOverviewModel({
    required this.totalUsers,
    required this.verifiedUsers,
    required this.totalProperties,
    required this.saleProperties,
    required this.rentProperties,
    required this.verifiedProperties,
    required this.openReports,
    required this.totalInquiries,
    required this.pendingAppointments,
  });

  factory AdminOverviewModel.fromJson(Map<String, dynamic> json) => AdminOverviewModel(
        totalUsers: (json['total_users'] as num?)?.toInt() ?? 0,
        verifiedUsers: (json['verified_users'] as num?)?.toInt() ?? 0,
        totalProperties: (json['total_properties'] as num?)?.toInt() ?? 0,
        saleProperties: (json['sale_properties'] as num?)?.toInt() ?? 0,
        rentProperties: (json['rent_properties'] as num?)?.toInt() ?? 0,
        verifiedProperties: (json['verified_properties'] as num?)?.toInt() ?? 0,
        openReports: (json['open_reports'] as num?)?.toInt() ?? 0,
        totalInquiries: (json['total_inquiries'] as num?)?.toInt() ?? 0,
        pendingAppointments: (json['pending_appointments'] as num?)?.toInt() ?? 0,
      );
}

class AdminPropertyModel {
  final String id;
  final String slug;
  final String name;
  final String listingIntent;
  final String province;
  final bool isVerified;
  final String ownerEmail;
  final int openReports;

  const AdminPropertyModel({
    required this.id,
    required this.slug,
    required this.name,
    required this.listingIntent,
    required this.province,
    required this.isVerified,
    required this.ownerEmail,
    required this.openReports,
  });

  factory AdminPropertyModel.fromJson(Map<String, dynamic> json) => AdminPropertyModel(
        id: json['id'] as String? ?? '',
        slug: json['slug'] as String? ?? '',
        name: json['name'] as String? ?? '',
        listingIntent: json['listing_intent'] as String? ?? 'sale',
        province: json['province'] as String? ?? '',
        isVerified: json['is_verified'] as bool? ?? false,
        ownerEmail: json['owner_email'] as String? ?? '',
        openReports: (json['open_reports'] as num?)?.toInt() ?? 0,
      );
}

class AdminReportModel {
  final String id;
  final String propertyName;
  final String propertySlug;
  final String reason;
  final String details;
  final String status;

  const AdminReportModel({
    required this.id,
    required this.propertyName,
    required this.propertySlug,
    required this.reason,
    required this.details,
    required this.status,
  });

  factory AdminReportModel.fromJson(Map<String, dynamic> json) => AdminReportModel(
        id: json['id'] as String? ?? '',
        propertyName: json['property_name'] as String? ?? '',
        propertySlug: json['property_slug'] as String? ?? '',
        reason: json['reason'] as String? ?? '',
        details: json['details'] as String? ?? '',
        status: json['status'] as String? ?? 'open',
      );
}

class AdminUserModel {
  final String id;
  final String email;
  final String displayName;
  final String role;
  final int listingCount;

  const AdminUserModel({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    required this.listingCount,
  });

  factory AdminUserModel.fromJson(Map<String, dynamic> json) => AdminUserModel(
        id: json['id'] as String? ?? '',
        email: json['email'] as String? ?? '',
        displayName: json['display_name'] as String? ?? '',
        role: json['role'] as String? ?? 'user',
        listingCount: (json['listing_count'] as num?)?.toInt() ?? 0,
      );
}
