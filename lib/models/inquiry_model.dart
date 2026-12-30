class InquiryModel {
  final String id;
  final String propertyId;
  final String name;
  final String email;
  final String phone;
  final String message;
  final String createdAt;

  const InquiryModel({
    required this.id,
    required this.propertyId,
    required this.name,
    required this.email,
    required this.phone,
    required this.message,
    required this.createdAt,
  });

  factory InquiryModel.fromJson(Map<String, dynamic> json) {
    return InquiryModel(
      id: json['id'] as String? ?? '',
      propertyId: json['property_id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      message: json['message'] as String? ?? '',
      createdAt: json['created_at'] as String? ?? '',
    );
  }
}
