import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';
import 'package:the_closet_club_mobile/modules/feed/auth_gate.dart';
import 'package:the_closet_club_mobile/modules/feed/feed_style.dart';
import 'package:the_closet_club_mobile/modules/feed/models/feed_filters.dart';
import 'package:the_closet_club_mobile/modules/feed/models/outfit_post.dart';
import 'package:the_closet_club_mobile/modules/feed/profile_link.dart';
import 'package:the_closet_club_mobile/modules/feed/screens/post_detail_screen.dart';
import 'package:the_closet_club_mobile/modules/feed/screens/post_form_screen.dart';
import 'package:the_closet_club_mobile/modules/feed/services/feed_service.dart';
import 'package:the_closet_club_mobile/modules/feed/widgets/feed_hero.dart';
import 'package:the_closet_club_mobile/modules/feed/widgets/filter_sheet.dart';
import 'package:the_closet_club_mobile/modules/feed/widgets/post_card.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  late final FeedService _service;
  final ScrollController _scroll = ScrollController();
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;

  final List<OutfitPost> _posts = [];
  List<OutfitPost> _hero = []; // newest outfits for the hero mosaic
  FeedFilters _filters = const FeedFilters();
  FeedStats? _stats;
  int _page = 1;
  bool _hasNext = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  int _requestId = 0; // lets us ignore responses from outdated requests

  @override
  void initState() {
    super.initState();
    _service = FeedService(context.read<CookieRequest>());
    _scroll.addListener(_onScroll);
    _load();
    _loadStats();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  // ---- data ----

  Future<void> _load({bool spinner = true}) async {
    final id = ++_requestId;
    setState(() {
      if (spinner) _loading = true;
      _loadingMore = false;
      _error = null;
    });
    try {
      final result = await _service.fetchPosts(filters: _filters, page: 1);
      if (!mounted || id != _requestId) return;
      setState(() {
        _posts
          ..clear()
          ..addAll(result.posts);
        // Like the web, the hero always shows the newest posts.
        if (!_filters.hasFilters && _filters.sort == 'new') {
          _hero = result.posts.take(5).toList();
        }
        _page = result.page;
        _hasNext = result.hasNext;
        _loading = false;
      });
    } on FeedException catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasNext) return;
    final id = _requestId;
    setState(() => _loadingMore = true);
    try {
      final result =
          await _service.fetchPosts(filters: _filters, page: _page + 1);
      if (!mounted || id != _requestId) return;
      final known = _posts.map((p) => p.id).toSet();
      setState(() {
        _posts.addAll(result.posts.where((p) => !known.contains(p.id)));
        _page = result.page;
        _hasNext = result.hasNext;
        _loadingMore = false;
      });
    } on FeedException catch (e) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _loadStats() async {
    try {
      final stats = await _service.fetchStats();
      if (mounted) setState(() => _stats = stats);
    } on FeedException {
      // The hero just hides the numbers if the stats endpoint is unavailable.
    }
  }

  // ---- interactions ----

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 400) {
      _loadMore();
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      final q = value.trim();
      if (q == _filters.q) return;
      setState(() => _filters = _filters.copyWith(q: q));
      _load();
    });
  }

  void _setSort(String sort) {
    if (sort == _filters.sort) return;
    setState(() => _filters = _filters.copyWith(sort: sort));
    _load();
  }

  Future<void> _openFilters() async {
    final result = await showModalBottomSheet<FeedFilters>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => FilterSheet(initial: _filters),
    );
    if (result == null || !mounted) return;
    setState(() => _filters = result);
    _load();
  }

  void _clearAll() {
    _search.clear();
    setState(() => _filters = FeedFilters(sort: _filters.sort));
    _load();
  }

  Future<void> _openPost(OutfitPost post) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PostDetailScreen(
          postId: post.id,
          initial: post,
          onChanged: _replacePost,
          onDeleted: _removePost,
        ),
      ),
    );
  }

  void _replacePost(OutfitPost updated) {
    final i = _posts.indexWhere((p) => p.id == updated.id);
    if (i == -1 || !mounted) return;
    setState(() => _posts[i] = updated);
  }

  void _removePost(int id) {
    if (!mounted) return;
    setState(() {
      _posts.removeWhere((p) => p.id == id);
      _hero.removeWhere((p) => p.id == id);
    });
    _loadStats();
  }

  Future<void> _createPost() async {
    final wasLoggedIn = context.read<CookieRequest>().loggedIn;
    if (!await requireLogin(context)) return;
    if (!mounted) return;
    // A fresh login changes `liked` on every card, so refresh the list.
    if (!wasLoggedIn) _load(spinner: false);
    final created = await Navigator.of(context).push<OutfitPost>(
      MaterialPageRoute(builder: (_) => const PostFormScreen()),
    );
    if (created != null && mounted) {
      _load(spinner: false);
      _loadStats();
      if (_scroll.hasClients) _scroll.jumpTo(0);
    }
  }

  // ---- UI ----

  OutlineInputBorder _pill(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: BorderSide(color: color),
      );

  Widget _toolbar() {
    final active = _filters.activeCount;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onChanged: (v) {
                    setState(() {}); // refresh the clear button
                    _onSearchChanged(v);
                  },
                  decoration: InputDecoration(
                    hintText: 'Search outfits, users, items',
                    isDense: true,
                    filled: true,
                    fillColor: FeedColors.card,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _search.clear();
                              setState(() {});
                              _onSearchChanged('');
                            },
                          ),
                    border: _pill(FeedColors.line),
                    enabledBorder: _pill(FeedColors.line),
                    focusedBorder: _pill(AppColors.forest),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Filters',
                onPressed: _openFilters,
                icon: Badge(
                  isLabelVisible: active > 0,
                  label: Text('$active'),
                  child: const Icon(Icons.tune),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final e in sortChoices.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(e.value),
                      selected: _filters.sort == e.key,
                      selectedColor: AppColors.ink,
                      checkmarkColor: Colors.white,
                      labelStyle: TextStyle(
                        color: _filters.sort == e.key
                            ? Colors.white
                            : FeedColors.muted,
                      ),
                      onSelected: (_) => _setSort(e.key),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _results() {
    if (_loading) {
      return const [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 64),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      ];
    }
    if (_error != null) {
      return [
        SliverToBoxAdapter(
          child: _StateMessage(
            title: "Couldn't load the feed",
            body: _error!,
            actionLabel: 'Retry',
            onAction: _load,
          ),
        ),
      ];
    }
    if (_posts.isEmpty) {
      final filtered = _filters.hasFilters;
      return [
        SliverToBoxAdapter(
          child: _StateMessage(
            title: filtered ? 'No outfits match your filters' : 'No outfits yet',
            body: filtered
                ? 'Try removing a filter or searching for something else.'
                : "Be the first to share what you're wearing.",
            actionLabel: filtered ? 'Clear filters' : null,
            onAction: filtered ? _clearAll : null,
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.62,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, i) => PostCard(
              post: _posts[i],
              onTap: () => _openPost(_posts[i]),
              onAuthorTap: () =>
                  openPublicProfile(context, _posts[i].author.username),
            ),
            childCount: _posts.length,
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          // Bottom space keeps the last row clear of the floating button.
          padding: const EdgeInsets.fromLTRB(0, 20, 0, 88),
          child: Center(
            child: _loadingMore
                ? const CircularProgressIndicator()
                : _hasNext
                    ? const SizedBox.shrink()
                    : const Text(
                        "You're all caught up",
                        style: TextStyle(color: FeedColors.muted),
                      ),
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createPost,
        backgroundColor: AppColors.ink,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Post outfit'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _loadStats();
          await _load(spinner: false);
        },
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Same rule as the web: no hero while searching or filtering.
            // The keys stop the search field from being rebuilt (and losing
            // focus) when the hero disappears.
            if (!_filters.hasFilters)
              SliverToBoxAdapter(
                key: const ValueKey('feed-hero'),
                child: FeedHero(
                  latest: _hero,
                  stats: _stats,
                  onPost: _createPost,
                  onOpen: _openPost,
                ),
              ),
            SliverToBoxAdapter(
              key: const ValueKey('feed-toolbar'),
              child: _toolbar(),
            ),
            ..._results(),
          ],
        ),
      ),
    );
  }
}

class _StateMessage extends StatelessWidget {
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _StateMessage({
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 56),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(color: FeedColors.muted),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}