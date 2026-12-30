import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../models/chat_models.dart';

class ChatRepository {
  final ApiClient _client;

  ChatRepository(this._client);

  Future<ChatRoomsPayload> listRooms() async {
    try {
      final resp = await _client.dio.get('/chat/rooms');
      return ChatRoomsPayload.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<ChatRoomSummary> openOrCreateRoom(String propertyId) async {
    try {
      final resp = await _client.dio.post('/chat/rooms', data: {
        'property_id': propertyId,
      });
      return ChatRoomSummary.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<List<ChatMessageModel>> listMessages(
    String roomId, {
    int limit = 100,
    String? q,
  }) async {
    try {
      final params = <String, dynamic>{'limit': limit};
      if (q != null && q.trim().isNotEmpty) {
        params['q'] = q.trim();
      }
      final resp = await _client.dio.get(
        '/chat/rooms/$roomId/messages',
        queryParameters: params,
      );
      final list = resp.data['data'] as List<dynamic>? ?? [];
      return list
          .map((e) => ChatMessageModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<ChatMessageModel> sendMessage(
    String roomId,
    String body, {
    String messageType = 'text',
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final resp = await _client.dio.post('/chat/rooms/$roomId/messages', data: {
        'body': body.trim(),
        'message_type': messageType,
        if (metadata != null) 'metadata': metadata,
      });
      return ChatMessageModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Map<String, String>> uploadChatImage(
    Uint8List bytes,
    String filename,
  ) async {
    try {
      final form = FormData.fromMap({
        'files': MultipartFile.fromBytes(bytes, filename: filename),
      });
      final resp = await _client.dio.post(
        '/uploads/images',
        queryParameters: {'category': 'chat'},
        data: form,
      );
      final urls = (resp.data['data']['urls'] as List<dynamic>? ?? const []);
      if (urls.isEmpty) {
        throw const ApiException(
          statusCode: 500,
          code: 'UPLOAD_FAILED',
          message: 'No image URL returned',
        );
      }
      final first = urls.first as Map<String, dynamic>;
      final orig = first['original'] as String? ?? '';
      return {
        'image_url': orig,
        'thumbnail_url': first['thumbnail'] as String? ?? orig,
      };
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<ChatMessageModel> updateViewingCardStatus(
    String roomId,
    String messageId,
    String status,
  ) async {
    try {
      final resp = await _client.dio.patch(
        '/chat/rooms/$roomId/messages/$messageId/viewing',
        data: {'status': status},
      );
      return ChatMessageModel.fromJson(resp.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> blockUser(String userId, {String? reason}) async {
    try {
      await _client.dio.post('/chat/blocks', data: {
        'user_id': userId,
        if (reason != null) 'reason': reason,
      });
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> unblockUser(String userId) async {
    try {
      await _client.dio.delete('/chat/blocks/$userId');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> reportRoom(
    String roomId, {
    required String reason,
    String details = '',
    String? messageId,
  }) async {
    try {
      await _client.dio.post('/chat/rooms/$roomId/report', data: {
        'reason': reason,
        'details': details,
        if (messageId != null) 'message_id': messageId,
      });
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> markRead(String roomId) async {
    try {
      await _client.dio.post('/chat/rooms/$roomId/read');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<String> requestWsTicket() async {
    try {
      final resp = await _client.dio.post('/chat/ws-ticket');
      return (resp.data['data'] as Map<String, dynamic>)['ticket'] as String;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
