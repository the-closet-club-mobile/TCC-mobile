import 'chat_user.dart';

/// One row in the conversation list.
class Conversation {
  final int id;
  final ChatUser other;
  final int? itemId;
  final String itemName;
  final bool accepted;
  final bool isRequest;
  final String preview;
  final DateTime lastTime;
  final int unread;

  const Conversation({
    required this.id,
    required this.other,
    required this.itemId,
    required this.itemName,
    required this.accepted,
    required this.isRequest,
    required this.preview,
    required this.lastTime,
    required this.unread,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    return Conversation(
      id: json['id'] as int,
      other: ChatUser.fromJson(json['other'] as Map<String, dynamic>),
      itemId: json['item_id'] as int?,
      itemName: json['item_name'] as String? ?? '',
      accepted: json['accepted'] as bool? ?? true,
      isRequest: json['is_request'] as bool? ?? false,
      preview: json['preview'] as String? ?? '',
      lastTime: DateTime.parse(json['last_time'] as String),
      unread: json['unread'] as int? ?? 0,
    );
  }
}

/// Header information returned together with the messages of a room.
class ConversationInfo {
  final int id;
  final int meId;  
  final ChatUser other;
  final int? itemId;
  final String itemName;
  final bool accepted;
  final bool isRequest;
  final bool blockedByMe;
  final bool blockedMe;

  const ConversationInfo({
    required this.id,
    required this.meId,    
    required this.other,
    required this.itemId,
    required this.itemName,
    required this.accepted,
    required this.isRequest,
    required this.blockedByMe,
    required this.blockedMe,
  });

  String get otherUsername => other.username;

  factory ConversationInfo.fromJson(Map<String, dynamic> json) {
    return ConversationInfo(
      id: json['id'] as int,
      meId: json['me_id'] as int? ?? 0,      
      other: ChatUser.fromJson(json['other'] as Map<String, dynamic>),
      itemId: json['item_id'] as int?,
      itemName: json['item_name'] as String? ?? '',
      accepted: json['accepted'] as bool? ?? true,
      isRequest: json['is_request'] as bool? ?? false,
      blockedByMe: json['blocked_by_me'] as bool? ?? false,
      blockedMe: json['blocked_me'] as bool? ?? false,
    );
  }
}