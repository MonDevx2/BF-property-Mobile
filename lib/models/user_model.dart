class UserModel {
  final String id;
  final String email;
  final String displayName;
  final String? photoUrl;
  final String? phone;
  final int? gender;
  final String? birthday;
  final String role;
  final String? emailVerifiedAt;
  final String? lastSignInAt;
  final String createdAt;
  final List<String> favoriteIds;

  const UserModel({
    required this.id,
    required this.email,
    required this.displayName,
    this.photoUrl,
    this.phone,
    this.gender,
    this.birthday,
    this.role = 'user',
    this.emailVerifiedAt,
    this.lastSignInAt,
    required this.createdAt,
    this.favoriteIds = const [],
  });

  bool get isEmailVerified => emailVerifiedAt != null && emailVerifiedAt!.isNotEmpty;
  bool get isAdmin => role == 'admin';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      photoUrl: json['photo_url'] as String?,
      phone: json['phone'] as String?,
      gender: (json['gender'] as num?)?.toInt(),
      birthday: json['birthday'] as String?,
      role: json['role'] as String? ?? 'user',
      emailVerifiedAt: json['email_verified_at'] as String?,
      lastSignInAt: json['last_sign_in_at'] as String?,
      createdAt: json['created_at'] as String? ?? '',
      favoriteIds: (json['favorite_ids'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'display_name': displayName,
        'photo_url': photoUrl,
        'phone': phone,
        'gender': gender,
        'birthday': birthday,
        'role': role,
        'email_verified_at': emailVerifiedAt,
        'last_sign_in_at': lastSignInAt,
        'created_at': createdAt,
        'favorite_ids': favoriteIds,
      };

  UserModel copyWith({
    String? displayName,
    String? photoUrl,
    String? phone,
    int? gender,
    String? birthday,
    String? emailVerifiedAt,
    List<String>? favoriteIds,
  }) {
    return UserModel(
      id: id,
      email: email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      phone: phone ?? this.phone,
      gender: gender ?? this.gender,
      birthday: birthday ?? this.birthday,
      role: role,
      emailVerifiedAt: emailVerifiedAt ?? this.emailVerifiedAt,
      lastSignInAt: lastSignInAt,
      createdAt: createdAt,
      favoriteIds: favoriteIds ?? this.favoriteIds,
    );
  }
}
