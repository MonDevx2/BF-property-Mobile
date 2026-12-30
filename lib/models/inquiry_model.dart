class InquiryModel {
  final String id;
  final String propertyId;
  final String? propertyName;
  final String? propertySlug;
  final String? senderUserId;
  final String name;
  final String email;
  final String phone;
  final String message;
  final String? preferredDate;
  final String? preferredTime;
  final String appointmentStatus;
  final int replyCount;
  final String createdAt;

  const InquiryModel({
    required this.id,
    required this.propertyId,
    this.propertyName,
    this.propertySlug,
    this.senderUserId,
    required this.name,
    required this.email,
    required this.phone,
    required this.message,
    this.preferredDate,
    this.preferredTime,
    this.appointmentStatus = 'pending',
    this.replyCount = 0,
    required this.createdAt,
  });

  factory InquiryModel.fromJson(Map<String, dynamic> json) {
    return InquiryModel(
      id: json['id'] as String? ?? '',
      propertyId: json['property_id'] as String? ?? '',
      propertyName: json['property_name'] as String?,
      propertySlug: json['property_slug'] as String?,
      senderUserId: json['sender_user_id'] as String?,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      message: json['message'] as String? ?? '',
      preferredDate: json['preferred_date'] as String?,
      preferredTime: json['preferred_time'] as String?,
      appointmentStatus: json['appointment_status'] as String? ?? 'pending',
      replyCount: (json['reply_count'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at'] as String? ?? '',
    );
  }
}

class InquiryReplyModel {
  final String id;
  final String inquiryId;
  final String? senderUserId;
  final String senderName;
  final String senderRole;
  final String message;
  final String createdAt;

  const InquiryReplyModel({
    required this.id,
    required this.inquiryId,
    this.senderUserId,
    required this.senderName,
    required this.senderRole,
    required this.message,
    required this.createdAt,
  });

  factory InquiryReplyModel.fromJson(Map<String, dynamic> json) {
    return InquiryReplyModel(
      id: json['id'] as String? ?? '',
      inquiryId: json['inquiry_id'] as String? ?? '',
      senderUserId: json['sender_user_id'] as String?,
      senderName: json['sender_name'] as String? ?? '',
      senderRole: json['sender_role'] as String? ?? 'buyer',
      message: json['message'] as String? ?? '',
      createdAt: json['created_at'] as String? ?? '',
    );
  }
}

class MyInquiriesPayload {
  final List<InquiryModel> received;
  final List<InquiryModel> sent;

  const MyInquiriesPayload({required this.received, required this.sent});

  factory MyInquiriesPayload.fromJson(Map<String, dynamic> json) {
    return MyInquiriesPayload(
      received: (json['received'] as List<dynamic>? ?? [])
          .map((e) => InquiryModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      sent: (json['sent'] as List<dynamic>? ?? [])
          .map((e) => InquiryModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
