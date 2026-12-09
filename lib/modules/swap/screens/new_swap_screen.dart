import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';

import '../models/swap_item.dart';
import '../services/swap_service.dart';

class NewSwapScreen extends StatefulWidget {
  final bool interested;
  final String? closetUsername;
  final bool embedded;
  final ValueChanged<bool?>? onFinished;

  const NewSwapScreen({
    super.key,
    this.interested = false,
    this.closetUsername,
    this.embedded = false,
    this.onFinished,
  });

  @override
  State<NewSwapScreen> createState() => _NewSwapScreenState();
}

class _NewSwapScreenState extends State<NewSwapScreen> {
  late final SwapService _service;
  final _searchController = TextEditingController();
  List<SwapItem> _items = [];
  Map<int, int> _interestIds = {};
  Map<int, bool> _availability = {};
  Map<int, ({int id, String status})> _activeRequests = {};
  final _skippedIds = <int>{};
  String _statusFilter = '';
  bool _loading = true;
  bool _sending = false;
  bool _showingDetails = false;
  bool _confirming = false;
  int _loadVersion = 0;
  String? _error;

  bool get _isDiscover => !widget.interested && widget.closetUsername == null;

  void _finish([bool? created]) {
    if (widget.embedded) {
      widget.onFinished?.call(created);
    } else {
      Navigator.of(context).pop(created);
    }
  }

  String _itemNotice(SwapItem item) {
    final active = _activeRequests[item.id];
    if (widget.interested && active != null) {
      final status = switch (active.status) {
        'countered' => 'Counter offered',
        'accepted' => 'Accepted',
        'in_progress' => 'In progress',
        _ => 'Pending',
      };
      return 'Request #${active.id} - $status';
    }
    if (widget.interested && _availability[item.id] == false) {
      return 'Unavailable for swap';
    }
    return switch (item.status) {
      'top_up' => 'Swap + top-up',
      'barter' => 'Open to swap',
      'swapped' => 'Already swapped',
      'personal' => 'Personal collection',
      'donate' => 'Free to a good home',
      _ => item.status,
    };
  }

  void _skip(SwapItem item) {
    setState(() => _skippedIds.add(item.id));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Skipped ${item.name}.'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              if (mounted) setState(() => _skippedIds.remove(item.id));
            },
          ),
        ),
      );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _service = SwapService(context.read<CookieRequest>());
    _load();
  }

  Future<void> _load() async {
    if (_sending || _confirming || _showingDetails) return;
    final version = ++_loadVersion;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      List<SwapItem> items;
      final interestIds = <int, int>{};
      final availability = <int, bool>{};
      final activeRequests = <int, ({int id, String status})>{};
      if (widget.closetUsername != null) {
        items = await _service.getUserPieces(widget.closetUsername!);
      } else {
        final interests = await _service.getInterests();
        for (final interest in interests) {
          interestIds[interest.item.id] = interest.id;
          if (interest.available != null) {
            availability[interest.item.id] = interest.available!;
          }
          if (interest.activeRequestId != null) {
            activeRequests[interest.item.id] = (
              id: interest.activeRequestId!,
              status: interest.activeRequestStatus ?? 'pending',
            );
          }
        }
        items = widget.interested
            ? interests.map((interest) => interest.item).toList()
            : (await _service.getAvailableItems())
                  .where((item) => !interestIds.containsKey(item.id))
                  .toList();
      }
      if (!mounted || version != _loadVersion) return;
      setState(() {
        _items = items;
        _interestIds = interestIds;
        _availability = availability;
        _activeRequests = activeRequests;
      });
    } on SwapException catch (e) {
      if (!mounted || version != _loadVersion) return;
      if (e.unauthorized) {
        _finish();
        return;
      }
      setState(() => _error = e.message);
    } finally {
      if (mounted && version == _loadVersion) setState(() => _loading = false);
    }
  }

  Future<void> _removeInterest(SwapItem item) async {
    if (_sending) return;
    final id = _interestIds[item.id];
    if (id == null) return;
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove saved piece?'),
        content: const Text(
          'This removes the piece from Interested. Any existing swap request stays unchanged.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (remove != true || !mounted || _sending) return;
    setState(() => _sending = true);
    try {
      await _service.removeInterest(id);
      if (mounted) {
        setState(() => _sending = false);
        await _load();
      }
    } on SwapException catch (e) {
      if (mounted && e.unauthorized) {
        _finish();
        return;
      }
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _showDetails(SwapItem item) async {
    if (_sending || _showingDetails || _confirming) return;
    _showingDetails = true;
    bool? sendRequest;
    try {
      sendRequest = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        constraints: const BoxConstraints(maxWidth: 560),
        builder: (context) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: 'Close details',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 240,
                    child: ColoredBox(
                      color: AppColors.surface,
                      child: item.photo == null
                          ? const Icon(
                              Icons.checkroom,
                              size: 48,
                              color: AppColors.forest,
                            )
                          : Image.network(
                              item.photo!,
                              fit: BoxFit.contain,
                              semanticLabel: item.name,
                              errorBuilder: (_, _, _) => const Center(
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  size: 48,
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(item.name, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                Text('From ${item.owner}'),
                const SizedBox(height: 16),
                const Divider(color: AppColors.sand),
                const SizedBox(height: 8),
                Text('Size: ${item.size == 'ONE' ? 'One size' : item.size}'),
                if (item.condition != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Condition: ${switch (item.condition) {
                      'new' => 'Brand new',
                      'very_good' => 'Very good',
                      'good' => 'Good',
                      'fair' => 'Fair',
                      _ => item.condition!,
                    }}',
                  ),
                ],
                const SizedBox(height: 8),
                Text(switch (item.status) {
                  'barter' => 'Open to swap',
                  'top_up' => 'Swap + top-up',
                  'swapped' => 'Already swapped',
                  'donate' => 'Free to a good home',
                  'personal' => 'Personal collection',
                  _ => item.status,
                }),
                if (item.description?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Description',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(item.description!),
                ],
                if (widget.interested &&
                    _activeRequests.containsKey(item.id)) ...[
                  const SizedBox(height: 20),
                  Text(_itemNotice(item)),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('View outgoing requests'),
                  ),
                ] else if (widget.interested &&
                    _availability[item.id] == false) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'This piece is no longer available for a new swap request.',
                  ),
                ] else if (widget.closetUsername == null &&
                    (item.status == 'barter' || item.status == 'top_up')) ...[
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).pop(true),
                    icon: const Icon(Icons.swap_horiz),
                    label: const Text('Request swap'),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    } finally {
      _showingDetails = false;
    }
    if (sendRequest == false && mounted) {
      _finish(false);
      return;
    }
    if (sendRequest == true && mounted) await _propose(item);
  }

  Future<void> _propose(SwapItem item) async {
    if (_sending || _confirming) return;
    setState(() => _confirming = true);
    bool? confirmed;
    try {
      confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Send swap request?'),
          content: Text(
            'Request ${item.name} from ${item.owner}? '
            'The owner can then choose a piece from your closet.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Send request'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
    if (confirmed != true || !mounted || _sending) return;
    setState(() => _sending = true);
    try {
      final created = await _service.createRequest(item.id);
      if (!mounted) return;
      _finish(created);
    } on SwapException catch (e) {
      if (!mounted) return;
      if (e.unauthorized) {
        _finish();
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _discoveryCard(SwapItem item) {
    final busy = _sending || _confirming || _showingDetails;
    final condition = switch (item.condition) {
      'new' => 'Brand new',
      'very_good' => 'Very good',
      'good' => 'Good',
      'fair' => 'Fair',
      _ => item.condition,
    };
    return Card(
      margin: EdgeInsets.zero,
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              SizedBox(
                width: double.infinity,
                height: (MediaQuery.sizeOf(context).height * .36).clamp(
                  180.0,
                  340.0,
                ),
                child: item.photo == null
                    ? const Center(
                        child: Icon(
                          Icons.checkroom,
                          size: 64,
                          color: AppColors.forest,
                        ),
                      )
                    : Image.network(
                        item.photo!,
                        fit: BoxFit.contain,
                        semanticLabel: item.name,
                        errorBuilder: (_, _, _) => const Center(
                          child: Icon(Icons.broken_image_outlined, size: 48),
                        ),
                      ),
              ),
              Positioned(
                top: 16,
                left: 16,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.forest,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Text(
                      _itemNotice(item),
                      style: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(color: AppColors.cream),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  'Size ${item.size == 'ONE' ? 'One size' : item.size}${condition == null ? '' : ' · $condition'}',
                ),
                const SizedBox(height: 4),
                Text(
                  'From ${item.owner}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton.filled(
                      tooltip: 'Skip piece',
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        foregroundColor: AppColors.surface,
                      ),
                      onPressed: busy ? null : () => _skip(item),
                      icon: const Icon(Icons.close),
                    ),
                    Flexible(
                      child: TextButton(
                        onPressed: busy ? null : () => _showDetails(item),
                        child: const Text(
                          'View details',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    IconButton.filled(
                      tooltip: 'Request swap',
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.forest,
                        foregroundColor: AppColors.cream,
                      ),
                      onPressed: busy ? null : () => _propose(item),
                      icon: const Icon(Icons.check),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final matchingItems = _items
        .where(
          (item) =>
              (_statusFilter.isEmpty || item.status == _statusFilter) &&
              (item.name.toLowerCase().contains(query) ||
                  item.owner.toLowerCase().contains(query) ||
                  item.size.toLowerCase().contains(query)),
        )
        .toList();
    final visibleItems = matchingItems
        .where((item) => !_isDiscover || !_skippedIds.contains(item.id))
        .toList();
    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: Text(
                widget.closetUsername != null
                    ? "${widget.closetUsername}'s closet"
                    : widget.interested
                    ? 'Interested'
                    : 'Choose a piece to swap',
              ),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _sending ? () async {} : _load,
              child: _error == null && _items.isEmpty
                  ? CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Center(
                              child: Text(
                                widget.closetUsername != null
                                    ? 'No pieces to show.'
                                    : widget.interested
                                    ? 'No saved pieces yet.'
                                    : 'No pieces are available for swap yet.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      children: [
                        if (_error == null) ...[
                          TextField(
                            controller: _searchController,
                            enabled: !_sending,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText: 'Search pieces, owners or sizes',
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: query.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: 'Clear search',
                                      onPressed: () => setState(
                                        () => _searchController.clear(),
                                      ),
                                      icon: const Icon(Icons.close),
                                    ),
                              filled: true,
                              fillColor: AppColors.surface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (widget.closetUsername == null) ...[
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final (value, label) in [
                                  ('', 'All'),
                                  ('barter', 'Swap only'),
                                  ('top_up', 'Swap + top-up'),
                                ])
                                  ChoiceChip(
                                    label: Text(label),
                                    selected: _statusFilter == value,
                                    onSelected: _sending
                                        ? null
                                        : (_) => setState(
                                            () => _statusFilter = value,
                                          ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (_isDiscover && _skippedIds.isNotEmpty)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: _sending
                                    ? null
                                    : () {
                                        ScaffoldMessenger.of(context)
                                            .hideCurrentSnackBar();
                                        setState(() => _skippedIds.clear());
                                      },
                                icon: const Icon(Icons.replay),
                                label: Text(
                                  'Review skipped (${_skippedIds.length})',
                                ),
                              ),
                            ),
                          if (_isDiscover && visibleItems.isNotEmpty) ...[
                            Text(
                              'Swipe left to skip, right to request a swap.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                          ],
                          if (visibleItems.isEmpty)
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Text(
                                matchingItems.isEmpty
                                    ? 'No pieces match your search.'
                                    : 'You have seen all matching pieces. Choose Review skipped to see them again.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                        ],
                        if (_sending) const LinearProgressIndicator(),
                        if (_error != null) ...[
                          Text(_error!, textAlign: TextAlign.center),
                          TextButton(
                            onPressed: _load,
                            child: const Text('Retry'),
                          ),
                        ] else
                          for (final item
                              in _isDiscover
                                  ? visibleItems.take(1)
                                  : visibleItems)
                            Align(
                              alignment: Alignment.topCenter,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: _isDiscover ? 420 : double.infinity,
                                ),
                                child: Dismissible(
                                  key: ValueKey(item.id),
                                  direction:
                                      _isDiscover &&
                                          !_sending &&
                                          !_showingDetails &&
                                          !_confirming
                                      ? DismissDirection.horizontal
                                      : DismissDirection.none,
                                  confirmDismiss: (direction) async {
                                    if (_sending ||
                                        _showingDetails ||
                                        _confirming) {
                                      return false;
                                    }
                                    if (direction ==
                                        DismissDirection.startToEnd) {
                                      await _propose(item);
                                      return false;
                                    }
                                    return true;
                                  },
                                  onDismissed: (_) => _skip(item),
                                  background: Container(
                                    margin: const EdgeInsets.all(4),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                    ),
                                    alignment: Alignment.centerLeft,
                                    decoration: BoxDecoration(
                                      color: AppColors.forest,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.swap_horiz,
                                          color: AppColors.cream,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'Request swap',
                                          style: TextStyle(
                                            color: AppColors.cream,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  secondaryBackground: Container(
                                    margin: const EdgeInsets.all(4),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                    ),
                                    alignment: Alignment.centerRight,
                                    decoration: BoxDecoration(
                                      color: AppColors.sand,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.skip_next,
                                          color: AppColors.forest,
                                        ),
                                        SizedBox(width: 8),
                                        Text('Skip'),
                                      ],
                                    ),
                                  ),
                                  child: _isDiscover
                                      ? _discoveryCard(item)
                                      : Card(
                                          child: ListTile(
                                            leading: SizedBox(
                                              width: 56,
                                              height: 56,
                                              child: item.photo == null
                                                  ? const Icon(Icons.checkroom)
                                                  : Image.network(
                                                      item.photo!,
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (_, _, _) =>
                                                          const Icon(
                                                            Icons
                                                                .broken_image_outlined,
                                                          ),
                                                    ),
                                            ),
                                            title: Text(item.name),
                                            subtitle: Text(
                                              '${item.owner} · ${item.size}\n'
                                              '${_itemNotice(item)}',
                                            ),
                                            isThreeLine: true,
                                            trailing:
                                                widget.closetUsername != null
                                                ? null
                                                : widget.interested
                                                ? IconButton(
                                                    tooltip: 'Remove from Interested',
                                                    onPressed: _sending
                                                        ? null
                                                        : () => _removeInterest(
                                                            item,
                                                          ),
                                                    icon: const Icon(
                                                      Icons
                                                          .bookmark_remove_outlined,
                                                    ),
                                                  )
                                                : IconButton(
                                                    tooltip: 'Skip piece',
                                                    onPressed: _sending
                                                        ? null
                                                        : () => _skip(item),
                                                    icon: const Icon(
                                                      Icons.close,
                                                    ),
                                                  ),
                                            onTap: _sending
                                                ? null
                                                : () => _showDetails(item),
                                          ),
                                        ),
                                ),
                              ),
                            ),
                      ],
                    ),
            ),
    );
  }
}
