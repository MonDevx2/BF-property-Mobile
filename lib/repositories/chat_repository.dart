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

  Future<List<ChatMessageModel>> listMessages(String roomId, {int limit = 100}) async {
    try {
      final resp = await _client.dio.get(
        '/chat/rooms/$roomId/messages',
        queryParameters: {'limit': limit},
      );
      final list = resp.data['data'] as List<dynamic>? ?? [];
      return list
          .map((e) => ChatMessageModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<ChatMessageModel> sendMessage(String roomId, String body) async {
    try {
      final resp = await _client.dio.post('/chat/rooms/$roomId/messages', data: {
        'body': body.trim(),
      });
      return ChatMessageModel.fromJson(resp.data['data'] as Map<String, dynamic>);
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
