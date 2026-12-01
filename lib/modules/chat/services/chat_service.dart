import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:the_closet_club_mobile/core/api_config.dart';
import 'package:the_closet_club_mobile/modules/chat/models/chat_user.dart';
import 'package:the_closet_club_mobile/modules/chat/models/conversation.dart';
import 'package:the_closet_club_mobile/modules/chat/models/message.dart';
import 'package:the_closet_club_mobile/modules/chat/models/place.dart';

class ChatException implements Exception {
  final String message;
  final bool unauthorized;

  const ChatException(this.message, {this.unauthorized = false});

  @override
  String toString() => message;
}

class RoomData {
  final ConversationInfo info;
  final List<Message> messages;

  const RoomData({required this.info, required this.messages});
}

class ChatService {
  final CookieRequest request;

  ChatService(this.request);

  String _url(String path) => '${ApiConfig.baseUrl}/chat/api$path';

  /// Headers that carry the Django session cookie. Needed for file uploads
  /// and for loading attachment images, which are served behind the session.
  Map<String, String> get authHeaders {
    final headers = <String, String>{};
    request.headers.forEach((key, value) {
      if (key.toLowerCase() == 'cookie') headers['Cookie'] = value;
    });
    return headers;
  }

  /// DRF errors come back as {"detail": "..."}; turn them into exceptions.
  dynamic _checkError(dynamic data) {
    if (data is Map && data.containsKey('detail')) {
      final detail = data['detail'].toString();
      final unauthorized = detail.toLowerCase().contains('credentials');
      throw ChatException(
        unauthorized
            ? 'Your session has expired. Please log in again.'
            : detail,
        unauthorized: unauthorized,
      );
    }
    return data;
  }

  Future<dynamic> _get(String path) async {
    dynamic data;
    try {
      data = await request.get(_url(path));
    } on FormatException {
      throw const ChatException('Unexpected response from the server.');
    } catch (_) {
      throw const ChatException('Could not reach the server.');
    }
    return _checkError(data);
  }

  Future<dynamic> _post(
    String path, [
    Map<String, dynamic> body = const {},
  ]) async {
    dynamic data;
    try {
      data = await request.postJson(_url(path), jsonEncode(body));
    } on FormatException {
      throw const ChatException('Unexpected response from the server.');
    } catch (_) {
      throw const ChatException('Could not reach the server.');
    }
    return _checkError(data);
  }

  // Conversations

  Future<List<Conversation>> fetchConversations() async {
    final data = await _get('/conversations/');
    if (data is! List) {
      throw const ChatException('Unexpected response from the server.');
    }
    return data
        .map((e) => Conversation.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<RoomData> fetchRoom(int conversationId) async {
    final data = await _get('/conversations/$conversationId/messages/');
    if (data is! Map) {
      throw const ChatException('Unexpected response from the server.');
    }
    return RoomData(
      info: ConversationInfo.fromJson(
        data['conversation'] as Map<String, dynamic>,
      ),
      messages: (data['messages'] as List)
          .map((e) => Message.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<List<ChatUser>> searchUsers(String query) async {
    final data = await _get('/users/?q=${Uri.encodeQueryComponent(query)}');
    if (data is! List) {
      throw const ChatException('Unexpected response from the server.');
    }
    return data
        .map((e) => ChatUser.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Opens (or creates) a conversation and returns its id.
  Future<int> startConversation(
    int userId, {
    int? itemId,
    String? itemName,
  }) async {
    final data = await _post('/conversations/start/', {
      'user_id': userId,
      'item_id': ?itemId,
      'item_name': ?itemName,
    });
    return (data as Map)['id'] as int;
  }

  Future<void> acceptConversation(int conversationId) =>
      _post('/conversations/$conversationId/accept/');

  Future<void> deleteConversation(int conversationId) =>
      _post('/conversations/$conversationId/delete/');

  Future<void> blockUser(int conversationId) =>
      _post('/conversations/$conversationId/block/');

  Future<void> unblockUser(int conversationId) =>
      _post('/conversations/$conversationId/unblock/');

  Future<void> reportConversation(
    int conversationId, {
    required String reason,
    String detail = '',
    int? messageId,
  }) => _post('/conversations/$conversationId/report/', {
    'reason': reason,
    'detail': detail,
    'message_id': ?messageId,
  });

  // Messages

  Future<Message> sendMessage(
    int conversationId,
    String content, {
    int? replyTo,
  }) async {
    final data = await _post('/conversations/$conversationId/messages/', {
      'content': content,
      'reply_to': ?replyTo,
    });
    return Message.fromJson(data as Map<String, dynamic>);
  }

  Future<Message> editMessage(int messageId, String content) async {
    final data = await _post('/messages/$messageId/edit/', {
      'content': content,
    });
    return Message.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteMessage(int messageId) =>
      _post('/messages/$messageId/delete/');

  // Swap card actions

  /// Runs accept, decline, cancel, keep, start or complete on a swap request.
  /// Returns the notice text produced by the server.
  Future<String> swapAction(
    int conversationId,
    int swapRequestId,
    String action,
  ) async {
    final data = await _post(
      '/conversations/$conversationId/swap/$swapRequestId/$action/',
    );
    return (data as Map)['notice']?.toString() ?? '';
  }

  // Locations

  Future<List<Place>> searchPlaces(
    int conversationId,
    String query, {
    String category = '',
  }) async {
    final data = await _get(
      '/conversations/$conversationId/places/'
      '?q=${Uri.encodeQueryComponent(query)}'
      '&category=${Uri.encodeQueryComponent(category)}',
    );
    if (data is! List) {
      throw const ChatException('Unexpected response from the server.');
    }
    return data.map((e) => Place.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Message> sendLocation(int conversationId, Place place) async {
    final data = await _post('/conversations/$conversationId/location/', {
      'name': place.name,
      'address': place.address,
      'lat': place.lat,
      'lon': place.lon,
    });
    return Message.fromJson(data as Map<String, dynamic>);
  }

  // Attachments

  Future<Message> sendAttachment(
    int conversationId, {
    required String filename,
    required List<int> bytes,
  }) async {
    dynamic data;
    try {
      final req =
          http.MultipartRequest(
              'POST',
              Uri.parse(_url('/conversations/$conversationId/attach/')),
            )
            ..headers.addAll(authHeaders)
            ..files.add(
              http.MultipartFile.fromBytes('file', bytes, filename: filename),
            );
      final streamed = await req.send();
      data = jsonDecode(await streamed.stream.bytesToString());
    } catch (_) {
      throw const ChatException('Upload failed. Check the file and try again.');
    }
    _checkError(data);
    return Message.fromJson(data as Map<String, dynamic>);
  }
}
