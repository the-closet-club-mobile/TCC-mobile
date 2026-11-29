import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';
import 'package:the_closet_club_mobile/modules/chat/models/conversation.dart';
import 'package:the_closet_club_mobile/modules/chat/models/message.dart';
import 'package:the_closet_club_mobile/modules/chat/services/chat_service.dart';
import 'package:the_closet_club_mobile/modules/chat/widgets/message_bubble.dart';
import 'package:the_closet_club_mobile/modules/chat/widgets/report_dialog.dart';
import 'package:the_closet_club_mobile/modules/chat/widgets/user_avatar.dart';

class ChatRoomScreen extends StatefulWidget {
  final int conversationId;
  final String title;

  const ChatRoomScreen({
    super.key,
    required this.conversationId,
    required this.title,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final TextEditingController _controller = TextEditingController();
  late final ChatService _service;
  Timer? _poller;

  ConversationInfo? _info;
  List<Message> _messages = [];
  Message? _replyTo;
  bool _loading = true;
  bool _fetching = false;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = ChatService(context.read<CookieRequest>());
    _load();
    // Same idea as the web version: poll for new messages.
    _poller = Timer.periodic(const Duration(seconds: 4), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _poller?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (_fetching) return;
    _fetching = true;
    try {
      final room = await _service.fetchRoom(widget.conversationId);
      if (!mounted) return;
      setState(() {
        _info = room.info;
        _messages = room.messages;
        _error = null;
        _loading = false;
      });
    } on ChatException catch (e) {
      if (!mounted) return;
      if (!silent || _info == null) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    } finally {
      _fetching = false;
    }
  }

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Runs an API action, reports errors, and refreshes the room afterwards.
  Future<bool> _guard(Future<void> Function() action, {String? success}) async {
    try {
      await action();
    } on ChatException catch (e) {
      _notify(e.message);
      return false;
    }
    if (!mounted) return false;
    if (success != null) _notify(success);
    await _load(silent: true);
    return true;
  }

  Future<bool> _confirm(String title, String message, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  bool _isMine(Message m) => m.sender.username != _info?.otherUsername;

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await _service.sendMessage(widget.conversationId, text, replyTo: _replyTo?.id);
      _controller.clear();
      if (mounted) setState(() => _replyTo = null);
      await _load(silent: true);
    } on ChatException catch (e) {
      _notify(e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _showMessageActions(Message m) async {
    final mine = _isMine(m);
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.reply),
              title: const Text('Reply'),
              onTap: () => Navigator.of(sheetContext).pop('reply'),
            ),
            if (mine && m.type == 'text')
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit'),
                onTap: () => Navigator.of(sheetContext).pop('edit'),
              ),
            if (mine && m.type != 'swap')
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Delete'),
                onTap: () => Navigator.of(sheetContext).pop('delete'),
              ),
            if (!mine)
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: const Text('Report'),
                onTap: () => Navigator.of(sheetContext).pop('report'),
              ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case 'reply':
        setState(() => _replyTo = m);
        break;
      case 'edit':
        await _editMessage(m);
        break;
      case 'delete':
        await _deleteMessage(m);
        break;
      case 'report':
        await _reportMessage(m);
        break;
    }
  }

  Future<void> _editMessage(Message m) async {
    final controller = TextEditingController(text: m.content);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit message'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 1,
          maxLines: 5,
          maxLength: 2000,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null || result.isEmpty || result == m.content) return;
    await _guard(() => _service.editMessage(m.id, result));
  }

  Future<void> _deleteMessage(Message m) async {
    final ok = await _confirm(
      'Delete message?',
      'This message will be deleted for all conversation participants.',
      'Yes, delete',
    );
    if (!ok) return;
    await _guard(() => _service.deleteMessage(m.id), success: 'Message deleted');
  }

  Future<void> _reportMessage(Message m) async {
    final info = _info;
    if (info == null) return;
    final sent = await showReportDialog(
      context,
      service: _service,
      conversationId: widget.conversationId,
      username: info.otherUsername,
      messageId: m.id,
      messageLabel: m.previewText.length > 60
          ? '${m.previewText.substring(0, 60)}...'
          : m.previewText,
    );
    if (sent) _notify('Report sent. Thank you.');
  }

  Future<void> _onMenu(String value) async {
    final info = _info;
    if (info == null) return;
    switch (value) {
      case 'report':
        final sent = await showReportDialog(
          context,
          service: _service,
          conversationId: widget.conversationId,
          username: info.otherUsername,
        );
        if (sent) _notify('Report sent. Thank you.');
        break;
      case 'block':
        final ok = await _confirm(
          'Block ${info.otherUsername}?',
          '${info.otherUsername} cannot send you messages or start a new conversation. '
              'You also cannot send messages to them until unblocked. '
              'Conversation history will remain.',
          'Yes, block',
        );
        if (ok) {
          await _guard(
            () => _service.blockUser(widget.conversationId),
            success: 'User blocked',
          );
        }
        break;
      case 'unblock':
        await _guard(
          () => _service.unblockUser(widget.conversationId),
          success: 'User unblocked',
        );
        break;
      case 'delete':
        final ok = await _confirm(
          'Delete conversation?',
          'The conversation will be deleted from your list only. '
              '${info.otherUsername} will still see it on their end.',
          'Yes, delete',
        );
        if (!ok) return;
        try {
          await _service.deleteConversation(widget.conversationId);
        } on ChatException catch (e) {
          _notify(e.message);
          return;
        }
        if (mounted) Navigator.of(context).pop();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: _buildTitle(),
        actions: [
          if (info != null)
            PopupMenuButton<String>(
              onSelected: _onMenu,
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'report', child: Text('Report user')),
                PopupMenuItem(
                  value: info.blockedByMe ? 'unblock' : 'block',
                  child: Text(info.blockedByMe ? 'Unblock' : 'Block user'),
                ),
                const PopupMenuItem(value: 'delete', child: Text('Delete conversation')),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          if (info != null && info.isRequest) _buildRequestBanner(info),
          if (info != null && info.itemName.isNotEmpty) _buildItemBanner(info),
          Expanded(child: _buildMessages()),
          _buildComposer(),
        ],
      ),
    );
  }

  Widget _buildTitle() {
    final other = _info?.other;
    String subtitle = '';
    if (other != null) {
      subtitle = other.reviewCount > 0 && other.rating != null
          ? '★ ${other.rating!.toStringAsFixed(1)} · ${other.reviewCount} reviews'
          : 'No reviews yet';
    }
    return Row(
      children: [
        if (other != null) ...[
          UserAvatar(user: other, radius: 18),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      widget.title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                  if (other != null && other.isVerified) ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.verified, size: 16),
                  ],
                ],
              ),
              if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.cream.withValues(alpha: 0.85),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRequestBanner(ConversationInfo info) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${info.otherUsername} just reached out to you. '
            'Replying to a message will accept this conversation.',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              FilledButton(
                onPressed: () => _guard(
                  () => _service.acceptConversation(widget.conversationId),
                  success: 'Conversation accepted',
                ),
                child: const Text('Accept'),
              ),
              OutlinedButton(
                onPressed: () => _onMenu('block'),
                child: const Text('Block'),
              ),
              OutlinedButton(
                onPressed: () => _onMenu('report'),
                child: const Text('Report'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildItemBanner(ConversationInfo info) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.sand.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.checkroom, color: AppColors.forest),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Item being discussed', style: TextStyle(fontSize: 11)),
                Text(
                  info.itemName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessages() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null && _messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 8),
            FilledButton(onPressed: () => _load(), child: const Text('Retry')),
          ],
        ),
      );
    }
    if (_messages.isEmpty) {
      return const Center(child: Text('No messages yet. Say hello!'));
    }
    // Newest message at the bottom: reverse the list and the scroll direction.
    final reversed = _messages.reversed.toList();
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: reversed.length,
      itemBuilder: (context, i) {
        final m = reversed[i];
        return GestureDetector(
          onLongPress: () => _showMessageActions(m),
          child: MessageBubble(
            message: m,
            isMine: _isMine(m),
            imageHeaders: _service.authHeaders,
          ),          
        );
      },
    );
  }

  Widget _buildNotice(String text, {Widget? action}) {
    return SafeArea(
      child: Container(
        width: double.infinity,
        color: Colors.white,
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(text, textAlign: TextAlign.center),
            ?action,
          ],
        ),
      ),
    );
  }

  Widget _buildReplyChip() {
    final m = _replyTo!;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
      decoration: BoxDecoration(
        color: AppColors.sand.withValues(alpha: 0.5),
        border: const Border(left: BorderSide(color: AppColors.forest, width: 4)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Replying to ${_isMine(m) ? 'yourself' : m.sender.username}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                Text(
                  m.previewText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => setState(() => _replyTo = null),
            icon: const Icon(Icons.close, size: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildComposer() {
    final info = _info;
    if (info != null && info.blockedByMe) {
      return _buildNotice(
        'You blocked ${info.otherUsername}. Unblock to send a message.',
        action: TextButton(
          onPressed: () => _onMenu('unblock'),
          child: const Text('Unblock'),
        ),
      );
    }
    if (info != null && info.blockedMe) {
      return _buildNotice('You cannot send messages in this conversation.');
    }
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_replyTo != null) _buildReplyChip(),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 2000,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'Type a message',
                      counterText: '',
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _sending ? null : _send,
                  style: IconButton.styleFrom(backgroundColor: AppColors.forest),
                  icon: _sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}