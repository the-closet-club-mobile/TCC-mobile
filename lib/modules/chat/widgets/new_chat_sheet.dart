import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:the_closet_club_mobile/modules/chat/models/chat_user.dart';
import 'package:the_closet_club_mobile/modules/chat/services/chat_service.dart';
import 'package:the_closet_club_mobile/modules/chat/widgets/user_avatar.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';

/// Bottom sheet that searches users and opens a conversation with the chosen one.
/// Pops with (id, username) of the conversation to open.
class NewChatSheet extends StatefulWidget {
  final ChatService service;

  const NewChatSheet({super.key, required this.service});

  @override
  State<NewChatSheet> createState() => _NewChatSheetState();
}

class _NewChatSheetState extends State<NewChatSheet> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  List<ChatUser> _users = [];
  bool _loading = true;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _search(value));
  }

  Future<void> _search(String query) async {
    setState(() {
      _loading = true;
      _error = null;
      _query = query.trim();
    });
    try {
      final users = await widget.service.searchUsers(query.trim());
      if (!mounted) return;
      setState(() {
        _users = users;
        _loading = false;
      });
    } on ChatException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _start(ChatUser user) async {
    try {
      final id = await widget.service.startConversation(user.id);
      if (!mounted) return;
      Navigator.of(context).pop((id: id, username: user.username));
    } on ChatException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'New message',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _controller,
                onChanged: _onChanged,
                decoration: const InputDecoration(
                  hintText: 'Search username',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(_error!, style: const TextStyle(color: AppColors.danger)),
              ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _users.isEmpty
                      ? Center(
                          child: Text(
                            _query.isEmpty
                                ? 'No other users yet'
                                : 'No users found with that name',
                          ),
                        )
                      : ListView.builder(
                          itemCount: _users.length,
                          itemBuilder: (context, i) {
                            final user = _users[i];
                            return ListTile(
                              leading: UserAvatar(user: user),
                              title: Text(user.username),
                              trailing: const Icon(Icons.chat_bubble_outline),
                              onTap: () => _start(user),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}