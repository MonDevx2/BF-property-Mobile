class ChatRoomSummary {
  final String id;
  final String propertyId;
  final String propertyName;
  final String propertySlug;
  final String? propertyImage;
  final int propertyPrice;
  final String listingIntent;
  final String buyerId;
  final String sellerId;
  final String counterpartId;
  final String counterpartName;
  final String? counterpartAvatar;
  final String counterpartRole;
  final bool counterpartOnline;
  final String lastMessagePreview;
  final String lastMessageAt;
  final int unreadCount;
  final String createdAt;

  const ChatRoomSummary({
    required this.id,
    required this.propertyId,
    required this.propertyName,
    required this.propertySlug,
    this.propertyImage,
    required this.propertyPrice,
    required this.listingIntent,
    required this.buyerId,
    required this.sellerId,
    required this.counterpartId,
    required this.counterpartName,
    this.counterpartAvatar,
    required this.counterpartRole,
    required this.counterpartOnline,
    required this.lastMessagePreview,
    required this.lastMessageAt,
    required this.unreadCount,
    required this.createdAt,
  });

  factory ChatRoomSummary.fromJson(Map<String, dynamic> json) {
    return ChatRoomSummary(
      id: json['id'] as String? ?? '',
      propertyId: json['property_id'] as String? ?? '',
      propertyName: json['property_name'] as String? ?? '',
      propertySlug: json['property_slug'] as String? ?? '',
      propertyImage: json['property_image'] as String?,
      propertyPrice: (json['property_price'] as num?)?.toInt() ?? 0,
      listingIntent: json['listing_intent'] as String? ?? 'sale',
      buyerId: json['buyer_id'] as String? ?? '',
      sellerId: json['seller_id'] as String? ?? '',
      counterpartId: json['counterpart_id'] as String? ?? '',
      counterpartName: json['counterpart_name'] as String? ?? '',
      counterpartAvatar: json['counterpart_avatar'] as String?,
      counterpartRole: json['counterpart_role'] as String? ?? 'seller',
      counterpartOnline: json['counterpart_online'] as bool? ?? false,
      lastMessagePreview: json['last_message_preview'] as String? ?? '',
      lastMessageAt: json['last_message_at'] as String? ?? '',
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at'] as String? ?? '',
    );
  }

  ChatRoomSummary copyWith({
    bool? counterpartOnline,
    String? lastMessagePreview,
    String? lastMessageAt,
    int? unreadCount,
  }) {
    return ChatRoomSummary(
      id: id,
      propertyId: propertyId,
      propertyName: propertyName,
      propertySlug: propertySlug,
      propertyImage: propertyImage,
      propertyPrice: propertyPrice,
      listingIntent: listingIntent,
      buyerId: buyerId,
      sellerId: sellerId,
      counterpartId: counterpartId,
      counterpartName: counterpartName,
      counterpartAvatar: counterpartAvatar,
      counterpartRole: counterpartRole,
      counterpartOnline: counterpartOnline ?? this.counterpartOnline,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      unreadCount: unreadCount ?? this.unreadCount,
      createdAt: createdAt,
    );
  }
}

class ChatMessageModel {
  final String id;
  final String roomId;
  final String senderId;
  final String senderName;
  final String body;
  final String? readAt;
  final String createdAt;

  const ChatMessageModel({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.senderName,
    required this.body,
    this.readAt,
    required this.createdAt,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: json['id'] as String? ?? '',
      roomId: json['room_id'] as String? ?? '',
      senderId: json['sender_id'] as String? ?? '',
      senderName: json['sender_name'] as String? ?? '',
      body: json['body'] as String? ?? '',
      readAt: json['read_at'] as String?,
      createdAt: json['created_at'] as String? ?? '',
    );
  }

  ChatMessageModel copyWith({String? readAt}) {
    return ChatMessageModel(
      id: id,
      roomId: roomId,
      senderId: senderId,
      senderName: senderName,
      body: body,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt,
    );
  }
}

class ChatRoomsPayload {
  final List<ChatRoomSummary> rooms;
  final int totalUnread;
  final bool wsConnected;

  const ChatRoomsPayload({
    required this.rooms,
    required this.totalUnread,
    this.wsConnected = false,
  });

  factory ChatRoomsPayload.fromJson(Map<String, dynamic> json) {
    final rooms = (json['rooms'] as List<dynamic>? ?? [])
        .map((e) => ChatRoomSummary.fromJson(e as Map<String, dynamic>))
        .toList();
    return ChatRoomsPayload(
      rooms: rooms,
      totalUnread: (json['total_unread'] as num?)?.toInt() ?? 0,
    );
  }

  ChatRoomsPayload copyWith({
    List<ChatRoomSummary>? rooms,
    int? totalUnread,
    bool? wsConnected,
  }) {
    return ChatRoomsPayload(
      rooms: rooms ?? this.rooms,
      totalUnread: totalUnread ?? this.totalUnread,
      wsConnected: wsConnected ?? this.wsConnected,
    );
  }
}
