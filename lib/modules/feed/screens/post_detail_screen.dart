import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';
import 'package:the_closet_club_mobile/core/time_format.dart';
import 'package:the_closet_club_mobile/modules/chat/chat_launcher.dart';
import 'package:the_closet_club_mobile/modules/feed/auth_gate.dart';
import 'package:the_closet_club_mobile/modules/feed/feed_style.dart';
import 'package:the_closet_club_mobile/modules/feed/models/outfit_post.dart';
import 'package:the_closet_club_mobile/modules/feed/services/feed_service.dart';
import 'package:the_closet_club_mobile/modules/feed/profile_link.dart';

class PostDetailScreen extends StatefulWidget {
  final int postId;

  /// Post already loaded by the feed list, shown immediately while we refresh.
  final OutfitPost? initial;

  /// Tells the feed list about a new like state or a deletion.
  final ValueChanged<OutfitPost>? onChanged;
  final ValueChanged<int>? onDeleted;

  const PostDetailScreen({
    super.key,
    required this.postId,
    this.initial,
    this.onChanged,
    this.onDeleted,
  });

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  late final FeedService _service;
  OutfitPost? _post;
  String? _error;
  bool _loading = true;
  bool _liking = false;

  @override
  void initState() {
    super.initState();
    _service = FeedService(context.read<CookieRequest>());
    _post = widget.initial;
    _loading = _post == null;
    _load();
  }

  Future<void> _load() async {
    if (_post == null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final post = await _service.fetchPost(widget.postId);
      if (!mounted) return;
      setState(() {
        _post = post;
        _loading = false;
        _error = null;
      });
      widget.onChanged?.call(post);
    } on FeedException catch (e) {
      if (!mounted) return;
      // Keep showing the post we already have; only show an error if empty.
      if (_post == null) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// True when logged in. A fresh login reloads the post so `liked` and
  /// `is_author` match the new session.
  Future<bool> _ensureLogin() async {
    final wasLoggedIn = context.read<CookieRequest>().loggedIn;
    if (!await requireLogin(context)) return false;
    if (!wasLoggedIn && mounted) await _load();
    return mounted;
  }

  Future<void> _toggleLike() async {
    if (_liking) return;
    if (!await _ensureLogin()) return;
    final post = _post;
    if (post == null) return;
    setState(() => _liking = true);
    try {
      final result = await _service.toggleLike(post.id);
      if (!mounted) return;
      final updated =
          post.copyWith(liked: result.liked, likeCount: result.likeCount);
      setState(() => _post = updated);
      widget.onChanged?.call(updated);
    } on FeedException catch (e) {
      _snack(e.unauthorized
          ? 'Your session has expired. Please log in again.'
          : e.message);
    } finally {
      if (mounted) setState(() => _liking = false);
    }
  }

  Future<void> _interested(TaggedClothing item) async {
    if (!await _ensureLogin()) return;
    final post = _post;
    if (post == null || !mounted) return;
    // Opens (or reuses) the chat with the post's author about this item.
    await openChatWithUser(
      context,
      userId: post.author.id,
      username: post.author.username,
      itemId: item.id,
      itemName: item.name,
    );
  }

  Future<void> _delete() async {
    final post = _post;
    if (post == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this outfit post?'),
        content: const Text("This can't be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await _service.deletePost(post.id);
      widget.onDeleted?.call(post.id);
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Outfit deleted.')));
    } on FeedException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Outfit')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 8),
            FilledButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      );
    }
    final post = _post!;
    return ListView(
      children: [
        if (post.image != null)
          AspectRatio(
            aspectRatio: 4 / 5,
            child: Image.network(
              post.image!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: AppColors.sand,
                child: Center(child: Icon(Icons.broken_image_outlined)),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _authorRow(post),
              if (post.caption.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(post.caption,
                    style: const TextStyle(fontSize: 16, height: 1.5)),
              ],
              const SizedBox(height: 16),
              _actions(post),
              const SizedBox(height: 24),
              Text('Items in this outfit',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              if (post.clothes.isEmpty)
                const Text(
                  'No items were tagged in this post.',
                  style: TextStyle(color: FeedColors.muted),
                )
              else
                for (final item in post.clothes)
                  _TaggedItemTile(
                    item: item,
                    // Same rule as the web: offered items, not your own post.
                    showInterested: item.isOffered && !post.isAuthor,
                    onInterested: () => _interested(item),
                  ),
            ],
          ),
        ),
      ],
    );
  }

    Widget _authorRow(OutfitPost post) {
    final avatar = post.author.avatar;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => openPublicProfile(context, post.author.username),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.forest,
              foregroundColor: Colors.white,
              backgroundImage: avatar == null ? null : NetworkImage(avatar),
              onBackgroundImageError: avatar == null ? null : (_, _) {},
              child: avatar == null
                  ? Text(post.author.username[0].toUpperCase())
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '@${post.author.username}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (post.author.isVerified) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified,
                            size: 16, color: AppColors.forest),
                      ],
                    ],
                  ),
                  Text(
                    formatDayLabel(post.createdAt),
                    style: const TextStyle(
                        fontSize: 13, color: FeedColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actions(OutfitPost post) {
    return Row(
      children: [
        OutlinedButton.icon(
          onPressed: _liking ? null : _toggleLike,
          style: OutlinedButton.styleFrom(
            foregroundColor: post.liked ? FeedColors.like : AppColors.ink,
          ),
          icon: Icon(post.liked ? Icons.favorite : Icons.favorite_border),
          label: Text('${post.likeCount}'),
        ),
        if (post.isAuthor) ...[
          const SizedBox(width: 10),
          OutlinedButton.icon(
            onPressed: _delete,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
            ),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete'),
          ),
        ],
      ],
    );
  }
}

class _TaggedItemTile extends StatelessWidget {
  final TaggedClothing item;
  final bool showInterested;
  final VoidCallback onInterested;

  const _TaggedItemTile({
    required this.item,
    required this.showInterested,
    required this.onInterested,
  });

  @override
  Widget build(BuildContext context) {
    const thumbFallback = SizedBox(
      width: 64,
      height: 64,
      child: ColoredBox(
        color: AppColors.sand,
        child: Icon(Icons.checkroom),
      ),
    );
    final photo = item.photo;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: FeedColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: FeedColors.line),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: photo == null
                ? thumbFallback
                : Image.network(
                    photo,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => thumbFallback,
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(
                  'Size ${item.sizeLabel} · ${item.conditionLabel}',
                  style: const TextStyle(fontSize: 13, color: FeedColors.muted),
                ),
                const SizedBox(height: 2),
                Text(
                  item.statusLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color:
                        item.isOffered ? AppColors.forest : FeedColors.muted,
                  ),
                ),
              ],
            ),
          ),
          if (showInterested) ...[
            const SizedBox(width: 8),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.ink),
              onPressed: onInterested,
              child: const Text('Interested'),
            ),
          ],
        ],
      ),
    );
  }
}