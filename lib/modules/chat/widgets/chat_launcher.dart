import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/modules/chat/screens/chat_room_screen.dart';
import 'package:the_closet_club_mobile/modules/chat/services/chat_service.dart';

/// Opens (or creates) a conversation with [userId] and shows the chat room.
/// Other modules call this, for example from an "Interested" button on a post.
Future<void> openChatWithUser(
  BuildContext context, {
  required int userId,
  required String username,
  int? itemId,
  String? itemName,
}) async {
  final service = ChatService(context.read<CookieRequest>());
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    final id = await service.startConversation(
      userId,
      itemId: itemId,
      itemName: itemName,
    );
    await navigator.push(
      MaterialPageRoute(
        builder: (_) => ChatRoomScreen(conversationId: id, title: username),
      ),
    );
  } on ChatException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
  }
}
