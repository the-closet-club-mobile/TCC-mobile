import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:the_closet_club_mobile/modules/chat/models/conversation.dart';
import 'package:the_closet_club_mobile/modules/chat/services/chat_service.dart';

/// Holds the conversation list, its loading and error state, and the search query.
class ConversationsProvider extends ChangeNotifier {
  ConversationsProvider(this._service) {
    load();
    // Same idea as the web list, which refreshes every 5 seconds.
    _timer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => load(silent: true),
    );
  }

  final ChatService _service;
  Timer? _timer;
  bool _fetching = false;
  bool _disposed = false;

  List<Conversation> _all = [];
  bool loading = true;
  String? error;
  bool needsLogin = false;
  String query = '';

  /// Conversations that match the search query (username, item or last message).
  List<Conversation> get visible {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _all;
    return _all.where((c) {
      return c.other.username.toLowerCase().contains(q) ||
          c.preview.toLowerCase().contains(q) ||
          c.itemName.toLowerCase().contains(q);
    }).toList();
  }

  bool get isEmpty => _all.isEmpty;

  int get unreadTotal => _all.fold(0, (sum, c) => sum + c.unread);

  void setQuery(String value) {
    query = value;
    notifyListeners();
  }

  /// A silent load keeps the current list on screen while refreshing.
  Future<void> load({bool silent = false}) async {
    if (_fetching) return;
    _fetching = true;
    if (!silent) {
      loading = true;
      error = null;
      needsLogin = false;
      notifyListeners();
    }
    try {
      _all = await _service.fetchConversations();
      error = null;
      needsLogin = false;
    } on ChatException catch (e) {
      if (!silent || _all.isEmpty || e.unauthorized) {
        error = e.message;
        needsLogin = e.unauthorized;
        if (e.unauthorized) _all = [];
      }
    } finally {
      loading = false;
      _fetching = false;
    }
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
