import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';
import 'package:the_closet_club_mobile/core/time_format.dart';
import 'package:the_closet_club_mobile/modules/chat/models/conversation.dart';
import 'package:the_closet_club_mobile/modules/chat/models/message.dart';
import 'package:the_closet_club_mobile/modules/chat/models/place.dart';
import 'package:the_closet_club_mobile/modules/chat/services/chat_service.dart';
import 'package:the_closet_club_mobile/modules/chat/widgets/attach_sheet.dart';
import 'package:the_closet_club_mobile/modules/chat/widgets/location_sheet.dart';
import 'package:the_closet_club_mobile/modules/chat/widgets/message_bubble.dart';
import 'package:the_closet_club_mobile/modules/chat/widgets/quick_replies.dart';
import 'package:the_closet_club_mobile/modules/chat/widgets/report_dialog.dart';
import 'package:the_closet_club_mobile/modules/chat/widgets/user_avatar.dart';
import 'package:the_closet_club_mobile/modules/swap/screens/counter_offer_screen.dart';
import 'package:the_closet_club_mobile/modules/chat/screens/public_profile_screen.dart';
import 'package:the_closet_club_mobile/modules/auth/screens/user_closet_screen.dart';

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
  static const int _maxUploadBytes = 10 * 1024 * 1024;

  final TextEditingController _controller = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  late final ChatService _service;
  Timer? _poller;

  ConversationInfo? _info;
  List<Message> _messages = [];
  Message? _replyTo;
  bool _loading = true;
  bool _fetching = false;
  bool _sending = false;
  bool _expired = false;
  bool _swapBusy = false;
  bool _safetyDismissed = false;
  String? _uploadName;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = ChatService(context.read<CookieRequest>());
    _load();
    // Same idea as the web version: poll for new messages.
    _poller = Timer.periodic(
      const Duration(seconds: 4),
      (_) => _load(silent: true),
    );
  }

  @override
  void dispose() {
    _poller?.cancel();
    _controller.dispose();
    super.dispose();
  }

  // Loading and helpers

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
      if (e.unauthorized) {
        _poller?.cancel();
        setState(() {
          _expired = true;
          _error = e.message;
          _loading = false;
        });
      } else if (!silent || _info == null) {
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
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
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

  bool _isMine(Message m) {
    final me = _info?.meId;
    if (me != null && me != 0) return m.sender.id == me;
    return m.sender.username != _info?.otherUsername;
  }

  // Sending

  Future<bool> _postMessage(String text, {int? replyTo}) async {
    setState(() => _sending = true);
    try {
      await _service.sendMessage(widget.conversationId, text, replyTo: replyTo);
      await _load(silent: true);
      return true;
    } on ChatException catch (e) {
      _notify(e.message);
      return false;
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    final ok = await _postMessage(text, replyTo: _replyTo?.id);
    if (ok && mounted) {
      _controller.clear();
      setState(() => _replyTo = null);
    }
  }

  Future<void> _openAttachMenu() async {
    final choice = await showAttachSheet(context);
    if (choice == null || !mounted) return;
    switch (choice) {
      case AttachChoice.photo:
        await _pickImage(ImageSource.gallery);
        break;
      case AttachChoice.camera:
        await _pickImage(ImageSource.camera);
        break;
      case AttachChoice.document:
        await _pickDocument();
        break;
      case AttachChoice.location:
        await _pickLocation();
        break;
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 2048,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final name = picked.name.contains('.')
          ? picked.name
          : '${picked.name}.jpg';
      await _upload(name, bytes);
    } catch (_) {
      _notify(
        source == ImageSource.camera
            ? 'Could not open the camera.'
            : 'Could not open the gallery.',
      );
    }
  }

  Future<void> _pickDocument() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const [
          'pdf',
          'doc',
          'docx',
          'xls',
          'xlsx',
          'ppt',
          'pptx',
          'txt',
        ],
      );
      if (result.isEmpty) return;
      final file = result.single;
      final bytes = await file.xFile.readAsBytes();
      if (bytes.isEmpty) {
        _notify('Could not read the selected file.');
        return;
      }
      await _upload(file.name, bytes);
    } catch (_) {
      _notify('Could not open the file picker.');
    }
  }

  Future<void> _upload(String name, List<int> bytes) async {
    if (bytes.length > _maxUploadBytes) {
      _notify('File is too large. Maximum size is 10 MB.');
      return;
    }
    setState(() => _uploadName = name);
    try {
      await _service.sendAttachment(
        widget.conversationId,
        filename: name,
        bytes: bytes,
      );
      _notify('File sent');
      await _load(silent: true);
    } on ChatException catch (e) {
      _notify(e.message);
    } finally {
      if (mounted) setState(() => _uploadName = null);
    }
  }

  Future<void> _pickLocation() async {
    final place = await showModalBottomSheet<Place>(
      context: context,
      isScrollControlled: true,
      builder: (_) => LocationSheet(
        service: _service,
        conversationId: widget.conversationId,
      ),
    );
    if (place == null || !mounted) return;
    await _guard(() async {
      await _service.sendLocation(widget.conversationId, place);
    }, success: 'Location sent');
  }

  // Message actions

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
      builder: (dialogContext) {
        String? error;
        return StatefulBuilder(
          builder: (context, setLocal) => AlertDialog(
            title: const Text('Edit message'),
            content: TextField(
              controller: controller,
              autofocus: true,
              minLines: 1,
              maxLines: 5,
              maxLength: 2000,
              decoration: InputDecoration(errorText: error),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final text = controller.text.trim();
                  if (text.isEmpty) {
                    setLocal(() => error = 'Message cannot be empty.');
                    return;
                  }
                  Navigator.of(dialogContext).pop(text);
                },
                child: const Text('Save'),
              ),
            ],
          ),
        );
      },
    );
    if (result == null || result == m.content) return;
    await _guard(() async {
      await _service.editMessage(m.id, result);
    });
  }

  Future<void> _deleteMessage(Message m) async {
    final ok = await _confirm(
      'Delete message?',
      'This message will be deleted for all conversation participants.',
      'Yes, delete',
    );
    if (!ok) return;
    await _guard(
      () => _service.deleteMessage(m.id),
      success: 'Message deleted',
    );
  }

  Future<void> _onSwapAction(Message m, String action, String label) async {
    final card = m.swapCard;
    if (card == null || _swapBusy) return;
    final ok = await _confirm(
      '$label?',
      'This updates the swap request for both people.',
      label,
    );
    if (!ok || !mounted) return;
    setState(() => _swapBusy = true);
    try {
      final notice = await _service.swapAction(
        widget.conversationId,
        card.id,
        action,
      );
      _notify(notice.isEmpty ? 'Swap updated' : notice);
      await _load(silent: true);
    } on ChatException catch (e) {
      _notify(e.message);
    } finally {
      if (mounted) setState(() => _swapBusy = false);
    }
  }

  Future<void> _onSwapProposeItem(Message m) async {
    final card = m.swapCard;
    final info = _info;
    if (card == null || info == null || _swapBusy || _expired) return;
    if (card.status != 'pending' ||
        info.meId != card.recipientId ||
        info.blockedByMe ||
        info.blockedMe) {
      return;
    }

    setState(() => _swapBusy = true);
    try {
      final sent = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => CounterOfferScreen(requestId: card.id),
        ),
      );
      if (!mounted || sent != true) return;
      _notify('Counter-offer sent. Waiting for the requester to agree.');
      await _load(silent: true);
    } finally {
      if (mounted) setState(() => _swapBusy = false);
    }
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

  // Build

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
                const PopupMenuItem(
                  value: 'report',
                  child: Text('Report user'),
                ),
                PopupMenuItem(
                  value: info.blockedByMe ? 'unblock' : 'block',
                  child: Text(info.blockedByMe ? 'Unblock' : 'Block user'),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('Delete conversation'),
                ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          if (info != null && info.isRequest) _buildRequestBanner(info),
          if (info != null && info.itemName.isNotEmpty) _buildItemBanner(info),
          if (!_safetyDismissed) _buildSafetyBanner(),
          if (_expired) _buildExpiredBanner(),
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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: other == null
          ? null
          : () => openPublicProfile(context, other.username),
      child: Row(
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
      ),
    );
  }

  Widget _buildRequestBanner(ConversationInfo info) {
    return Container(
      width: double.infinity,
      color: AppColors.surface,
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
                const Text(
                  'Item being discussed',
                  style: TextStyle(fontSize: 11),
                ),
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

  Widget _buildSafetyBanner() {
    return Container(
      width: double.infinity,
      color: AppColors.sand.withValues(alpha: 0.5),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      child: Row(
        children: [
          const Icon(Icons.shield_outlined, size: 16, color: AppColors.forest),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Meet in public places, do not transfer funds before receiving items.',
              style: TextStyle(fontSize: 12),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => setState(() => _safetyDismissed = true),
            icon: const Icon(Icons.close, size: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildExpiredBanner() {
    return Container(
      width: double.infinity,
      color: AppColors.danger.withValues(alpha: 0.12),
      padding: const EdgeInsets.all(10),
      child: const Text(
        'Your session has expired. Please log in again.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.danger),
      ),
    );
  }

  /// Messages interleaved with a [DateTime] marker whenever the day changes.
  /// The list is reversed because the ListView scrolls from the bottom.
  List<Object> _buildItems() {
    final items = <Object>[];
    DateTime? previous;
    for (final m in _messages) {
      if (previous == null || !isSameDay(previous, m.createdAt)) {
        items.add(m.createdAt);
      }
      items.add(m);
      previous = m.createdAt;
    }
    return items.reversed.toList();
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
      return const Center(child: Text('Start a conversation by saying hello'));
    }
    final items = _buildItems();
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final item = items[i];
        if (item is DateTime) return _DaySeparator(label: formatDayLabel(item));
        final m = item as Message;
        return GestureDetector(
          onLongPress: () => _showMessageActions(m),
          child: MessageBubble(
            message: m,
            isMine: _isMine(m),
            imageHeaders: _service.authHeaders,
            meId: _info?.meId ?? 0,
            swapBlocked:
                (_info?.blockedByMe ?? false) || (_info?.blockedMe ?? false),
            swapBusy: _swapBusy,
            onSwapAction: (action, label) => _onSwapAction(m, action, label),
            onSwapProposeItem: () => _onSwapProposeItem(m),
            onSwapViewCloset: () {
              final other = _info?.otherUsername;
              if (other == null) return;
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => UserClosetScreen(username: other),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildNotice(String text, {Widget? action}) {
    return SafeArea(
      child: Container(
        width: double.infinity,
        color: AppColors.surface,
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
        border: const Border(
          left: BorderSide(color: AppColors.forest, width: 4),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Replying to ${_isMine(m) ? 'yourself' : m.sender.username}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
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

  Widget _buildUploadStatus() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Uploading $_uploadName...',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 4),
          const LinearProgressIndicator(),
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
    final busy = _sending || _uploadName != null;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_replyTo != null) _buildReplyChip(),
          if (_uploadName != null) _buildUploadStatus(),
          const SizedBox(height: 6),
          QuickReplies(
            enabled: !busy,
            onSelected: (text) => _postMessage(text),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 12, 8),
            child: Row(
              children: [
                IconButton(
                  onPressed: busy ? null : _openAttachMenu,
                  icon: const Icon(
                    Icons.add_circle_outline,
                    color: AppColors.forest,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 2000,
                    textCapitalization: TextCapitalization.sentences,
                    buildCounter:
                        (
                          context, {
                          required currentLength,
                          required isFocused,
                          required maxLength,
                        }) {
                          final left = (maxLength ?? 2000) - currentLength;
                          return left <= 200
                              ? Text(
                                  '$left characters remaining',
                                  style: const TextStyle(fontSize: 11),
                                )
                              : null;
                        },
                    decoration: InputDecoration(
                      hintText: 'Type a message',
                      filled: true,
                      fillColor: AppColors.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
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
                  onPressed: busy ? null : _send,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.forest,
                  ),
                  icon: _sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.cream,
                          ),
                        )
                      : const Icon(Icons.send, color: AppColors.cream),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DaySeparator extends StatelessWidget {
  final String label;

  const _DaySeparator({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Row(
        children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(label, style: const TextStyle(fontSize: 12)),
          ),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }
}
