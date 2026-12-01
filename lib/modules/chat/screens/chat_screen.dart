import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';
import 'package:the_closet_club_mobile/core/time_format.dart';
import 'package:the_closet_club_mobile/modules/chat/dev/dev_login_dialog.dart';
import 'package:the_closet_club_mobile/modules/chat/models/conversation.dart';
import 'package:the_closet_club_mobile/modules/chat/screens/chat_room_screen.dart';
import 'package:the_closet_club_mobile/modules/chat/services/chat_service.dart';
import 'package:the_closet_club_mobile/modules/chat/state/conversations_provider.dart';
import 'package:the_closet_club_mobile/modules/chat/widgets/new_chat_sheet.dart';
import 'package:the_closet_club_mobile/modules/chat/widgets/user_avatar.dart';

/// Chat tab. The provider is scoped to this screen so the shared app skeleton stays untouched.
class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) =>
          ConversationsProvider(ChatService(ctx.read<CookieRequest>())),
      child: const _ConversationListView(),
    );
  }
}

class _ConversationListView extends StatelessWidget {
  const _ConversationListView();

  Future<void> _openRoom(BuildContext context, int id, String title) async {
    final provider = context.read<ConversationsProvider>();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatRoomScreen(conversationId: id, title: title),
      ),
    );
    provider.load(silent: true); // refresh previews and unread counts on return
  }

  Future<void> _newChat(BuildContext context) async {
    final service = ChatService(context.read<CookieRequest>());
    final result = await showModalBottomSheet<({int id, String username})>(
      context: context,
      isScrollControlled: true,
      builder: (_) => NewChatSheet(service: service),
    );
    if (result == null || !context.mounted) return;
    await _openRoom(context, result.id, result.username);
  }

  Future<void> _devLogin(BuildContext context) async {
    final ok = await showDevLoginDialog(context);
    if (ok && context.mounted) context.read<ConversationsProvider>().load();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ConversationsProvider>();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Messages',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              IconButton(
                onPressed: () => provider.load(silent: true),
                icon: const Icon(Icons.refresh),
              ),
              FilledButton.icon(
                onPressed: () => _newChat(context),
                icon: const Icon(Icons.add),
                label: const Text('New'),
              ),
              const SizedBox(width: 8),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            onChanged: provider.setQuery,
            decoration: InputDecoration(
              hintText: 'Search conversations',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(child: _buildContent(context, provider)),
      ],
    );
  }

  Widget _buildContent(BuildContext context, ConversationsProvider provider) {
    if (provider.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    // ListView keeps pull-to-refresh working for the message states too.
    Future<void> refresh() => provider.load(silent: true);

    if (provider.error != null) {
      return RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          children: [
            const SizedBox(height: 120),
            Center(
              child: Text(
                provider.needsLogin
                    ? 'Please log in from the Account tab to see your chats.'
                    : provider.error!,
                textAlign: TextAlign.center,
              ),
            ),
            if (provider.needsLogin && kDebugMode)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Center(
                  child: FilledButton(
                    onPressed: () => _devLogin(context),
                    child: const Text('Dev login (debug only)'),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    final items = provider.visible;
    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          children: [
            const SizedBox(height: 120),
            Center(
              child: Text(
                provider.isEmpty ? 'No conversations yet.' : 'No results found',
              ),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView.separated(
        itemCount: items.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, i) => _buildTile(context, items[i]),
      ),
    );
  }

  Widget _buildTile(BuildContext context, Conversation c) {
    final preview = c.isRequest ? 'Message request · ${c.preview}' : c.preview;
    return ListTile(
      onTap: () => _openRoom(context, c.id, c.other.username),
      leading: UserAvatar(user: c.other),
      title: Row(
        children: [
          Flexible(
            child: Text(
              c.other.username,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          if (c.other.isVerified) ...[
            const SizedBox(width: 4),
            const Icon(Icons.verified, size: 16, color: AppColors.forest),
          ],
        ],
      ),
      subtitle: Text(
        c.itemName.isNotEmpty ? '${c.itemName} · $preview' : preview,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            formatChatTime(c.lastTime),
            style: const TextStyle(fontSize: 12),
          ),
          if (c.unread > 0)
            Container(
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.forest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${c.unread}',
                style: const TextStyle(color: AppColors.cream, fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }
}
