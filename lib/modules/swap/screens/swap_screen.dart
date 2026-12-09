import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';
import 'package:the_closet_club_mobile/core/time_format.dart';
import 'package:the_closet_club_mobile/modules/auth/screens/auth_screen.dart';
import 'package:the_closet_club_mobile/modules/chat/chat_launcher.dart';
import 'package:the_closet_club_mobile/modules/swap/models/swap_item.dart';
import 'package:the_closet_club_mobile/modules/swap/models/swap_request.dart';
import 'package:the_closet_club_mobile/modules/swap/services/swap_service.dart';

import 'counter_offer_screen.dart';
import 'new_swap_screen.dart';
import 'swap_review_screen.dart';

class SwapScreen extends StatefulWidget {
  const SwapScreen({super.key});

  @override
  State<SwapScreen> createState() => _SwapScreenState();
}

class _SwapScreenState extends State<SwapScreen> {
  final _outgoingKey = GlobalKey<_SwapRequestListState>();
  int _section = 0;
  int _requestTab = 0;
  void _requireLogin() {
    if (!mounted) return;
    setState(() => context.read<CookieRequest>().loggedIn = false);
  }

  Future<void> _openLogin() async {
    final loggedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (loginContext) => Scaffold(
          appBar: AppBar(title: const Text('Log in')),
          body: AuthScreen(
            onLoginSuccess: () => Navigator.of(loginContext).pop(true),
          ),
        ),
      ),
    );
    if (!mounted || loggedIn != true) return;
    setState(() {});
  }

  Widget _loginBanner() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
          child: Text('Swap', style: Theme.of(context).textTheme.headlineSmall),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Card(
                        margin: EdgeInsets.zero,
                        color: AppColors.surface,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: AppColors.sand),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const Align(
                                alignment: Alignment.center,
                                child: CircleAvatar(
                                  radius: 28,
                                  backgroundColor: AppColors.cream,
                                  child: Icon(
                                    Icons.swap_horiz,
                                    size: 32,
                                    color: AppColors.forest,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                'Find your next swap',
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Log in to exchange pieces and keep track of your swap requests.',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 24),
                              FilledButton(
                                onPressed: _openLogin,
                                child: const Text('Log in'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _onDiscoveryFinished(bool? created) {
    if (!mounted) return;
    if (created == null) {
      _requireLogin();
      return;
    }
    setState(() {
      _section = 2;
      _requestTab = 1;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          created
              ? 'Swap request sent.'
              : 'You already have an active request for this piece.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!context.read<CookieRequest>().loggedIn) return _loginBanner();
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 808),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Text(
                'Swap',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                for (final (index, label) in [
                  'Discover',
                  'Interested',
                  'Swap requests',
                ].indexed)
                  Container(
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: _section == index
                              ? AppColors.forest
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: TextButton(
                      onPressed: () => setState(() => _section = index),
                      style: TextButton.styleFrom(
                        foregroundColor: _section == index
                            ? AppColors.forest
                            : AppColors.ink,
                        shape: const RoundedRectangleBorder(),
                      ),
                      child: Text(label),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Expanded(
              child: _section < 2
                  ? NewSwapScreen(
                      key: ValueKey(_section),
                      embedded: true,
                      interested: _section == 1,
                      onFinished: _onDiscoveryFinished,
                    )
                  : DefaultTabController(
                      length: 2,
                      initialIndex: _requestTab,
                      child: Builder(
                        builder: (tabContext) => Column(
                          children: [
                            _requestTabs(tabContext),
                            const SizedBox(height: 8),
                            Expanded(
                              child: TabBarView(
                                children: [
                                  _SwapRequestList(
                                    direction: 'incoming',
                                    onLoginRequired: _requireLogin,
                                  ),
                                  _SwapRequestList(
                                    key: _outgoingKey,
                                    direction: 'outgoing',
                                    onLoginRequired: _requireLogin,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _requestTabs(BuildContext context) {
    final controller = DefaultTabController.of(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (index, label) in ['Incoming', 'Outgoing'].indexed)
            ChoiceChip(
              label: Text(label),
              selected: controller.index == index,
              showCheckmark: false,
              selectedColor: AppColors.forest,
              backgroundColor: AppColors.surface,
              labelStyle: TextStyle(
                color: controller.index == index
                    ? AppColors.cream
                    : AppColors.ink,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: const StadiumBorder(),
              side: BorderSide(
                color: controller.index == index
                    ? AppColors.forest
                    : AppColors.sand,
              ),
              onSelected: (_) => controller.animateTo(index),
            ),
        ],
      ),
    );
  }
}

class _SwapRequestList extends StatefulWidget {
  final String direction;
  final VoidCallback onLoginRequired;

  const _SwapRequestList({
    super.key,
    required this.direction,
    required this.onLoginRequired,
  });

  @override
  State<_SwapRequestList> createState() => _SwapRequestListState();
}

class _SwapRequestListState extends State<_SwapRequestList> {
  late final SwapService _service;
  List<SwapRequest> _requests = [];
  final _searchController = TextEditingController();
  String _statusFilter = '';
  int? _openingChatId;
  int? _updatingId;
  Timer? _statusTimer;
  bool _loading = true;
  bool _fetching = false;
  bool _reloadAfterFetch = false;
  int _loadVersion = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = SwapService(context.read<CookieRequest>());
    _load();
    _statusTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted ||
          _loading ||
          _fetching ||
          _updatingId != null ||
          _openingChatId != null) {
        return;
      }
      if (!_canPoll()) return;
      final tabIndex = widget.direction == 'incoming' ? 0 : 1;
      if (DefaultTabController.of(context).index != tabIndex ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      if (widget.direction == 'incoming' ||
          _requests.any(
            (request) => {
              'pending',
              'countered',
              'accepted',
              'in_progress',
            }.contains(request.status),
          )) {
        _load(silent: true);
      }
    });
  }

  bool _canPoll() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) {
      return false;
    }

    // The main navigation keeps pages mounted inside an IndexedStack.
    // Stop polling when this list belongs to an inactive branch.
    final branch = <Widget>{widget};
    var visible = true;
    context.visitAncestorElements((element) {
      final ancestor = element.widget;
      if (ancestor is Offstage && ancestor.offstage ||
          ancestor is IndexedStack &&
              (ancestor.index == null ||
                  !branch.contains(ancestor.children[ancestor.index!]))) {
        visible = false;
        return false;
      }
      branch.add(ancestor);
      return true;
    });
    return visible;
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (_fetching) {
      if (!silent) _reloadAfterFetch = true;
      return;
    }
    final version = ++_loadVersion;
    _fetching = true;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final requests = await _service.getSwapRequests(widget.direction);
      if (!mounted || version != _loadVersion) return;
      setState(() {
        _requests = requests;
        _loading = false;
        _error = null;
      });
    } on SwapException catch (e) {
      if (!mounted || version != _loadVersion) return;
      if (e.unauthorized) {
        widget.onLoginRequired();
        return;
      }
      if (silent) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } finally {
      if (version == _loadVersion) _fetching = false;
      if (mounted && _reloadAfterFetch) {
        _reloadAfterFetch = false;
        unawaited(_load());
      }
    }
  }

  Future<void> _proposeItem(SwapRequest request) async {
    final sent = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CounterOfferScreen(requestId: request.id),
      ),
    );
    if (mounted && !context.read<CookieRequest>().loggedIn) {
      widget.onLoginRequired();
      return;
    }
    if (sent != true || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Counter offer sent.')));
    await _load();
  }

  Future<void> _openChat(SwapRequest request) async {
    if (_openingChatId != null) return;
    final incoming = widget.direction == 'incoming';
    final userId = incoming ? request.sender : request.recipient;
    final username = incoming
        ? request.senderUsername ?? 'user #$userId'
        : request.recipientUsername ?? 'user #$userId';
    setState(() => _openingChatId = request.id);
    try {
      await openChatWithUser(context, userId: userId, username: username);
    } finally {
      if (mounted) {
        setState(() => _openingChatId = null);
        await _load();
      }
    }
  }

  Future<void> _act(SwapRequest request, String action, String label) async {
    if (_updatingId != null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$label?'),
        content: Text(switch (action) {
          'accept' => 'Both pieces will be reserved for this swap.',
          'complete' => 'Confirm only after you have received your piece. Both people must confirm to finish the swap.',
          'cancel'
              when request.status == 'accepted' ||
                  request.status == 'in_progress' =>
            'Cancellation needs agreement from both people before the pieces are released.',
          'cancel' => 'This swap request will be cancelled.',
          'decline' => 'This swap offer will be declined.',
          'keep'
              when request.cancellationRequestedBy ==
                  (widget.direction == 'incoming'
                      ? request.recipient
                      : request.sender) =>
            'Withdraw your cancellation request and continue this swap. Both pieces stay reserved.',
          'keep' => 'Dismiss the cancellation request and continue this swap.',
          _ => 'Mark this exchange as started.',
        }),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(label),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _updatingId != null) return;
    setState(() => _updatingId = request.id);
    try {
      final notice = await _service.performAction(request.id, action);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(notice)));
      await _load();
    } on SwapException catch (e) {
      if (!mounted) return;
      if (e.unauthorized) {
        widget.onLoginRequired();
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
        await _load();
      }
    } finally {
      if (mounted) setState(() => _updatingId = null);
    }
  }

  Future<void> _review(SwapRequest request, String username) async {
    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SwapReviewScreen(
          requestId: request.id,
          username: username,
          yourPiece: widget.direction == 'incoming'
              ? request.requestedItemDetail
              : request.offeredItemDetail,
          theirPiece: widget.direction == 'incoming'
              ? request.offeredItemDetail
              : request.requestedItemDetail,
        ),
      ),
    );
    if (mounted && !context.read<CookieRequest>().loggedIn) {
      widget.onLoginRequired();
      return;
    }
    if (submitted != true || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Review submitted.')));
    await _load();
  }

  Widget _requestActions(SwapRequest request, String username) {
    final incoming = widget.direction == 'incoming';
    final myId = incoming ? request.recipient : request.sender;
    final cancellation = request.cancellationRequestedBy;
    final confirmed = incoming
        ? request.recipientConfirmed
        : request.senderConfirmed;
    final actions = <(String, String)>[];
    String? notice;
    switch (request.status) {
      case 'pending':
        if (incoming) {
          if (request.offeredItem != null) actions.add(('accept', 'Accept'));
          actions.add(('decline', 'Decline'));
        } else {
          actions.add(('cancel', 'Cancel request'));
        }
      case 'countered':
        if (!incoming) {
          actions.addAll([('accept', 'Accept'), ('decline', 'Decline')]);
        }
        actions.add(('cancel', 'Cancel request'));
      case 'accepted':
      case 'in_progress':
        if (cancellation == myId) {
          notice = 'Waiting for the other person to agree to cancellation.';
          actions.add(('keep', 'Withdraw cancellation'));
        } else if (cancellation != null) {
          notice = 'The other person requested cancellation.';
          actions.addAll([
            ('cancel', 'Agree to cancel'),
            ('keep', 'Continue swap'),
          ]);
        } else {
          if (request.status == 'accepted') {
            actions.add(('start', 'Start exchange'));
          } else if (!confirmed) {
            actions.add(('complete', 'Confirm receipt'));
          } else {
            notice = 'Your receipt is confirmed. Waiting for the other person.';
          }
          actions.add(('cancel', 'Request cancellation'));
        }
      case 'completed':
        notice = request.hasReviewed ? 'You have reviewed this swap.' : null;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (notice != null) ...[const SizedBox(height: 16), Text(notice)],
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: [
            if ((incoming
                    ? request.senderUsername
                    : request.recipientUsername) !=
                null)
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => NewSwapScreen(closetUsername: username),
                  ),
                ),
                child: const Text('View closet'),
              ),
            OutlinedButton.icon(
              onPressed: _openingChatId == null
                  ? () => _openChat(request)
                  : null,
              icon: const Icon(Icons.chat_bubble_outline),
              label: Text(
                _openingChatId == request.id ? 'Opening chat...' : 'Chat',
              ),
            ),
            if (incoming &&
                request.status == 'pending' &&
                request.requestedItem != null)
              FilledButton.icon(
                onPressed: _updatingId == null
                    ? () => _proposeItem(request)
                    : null,
                icon: const Icon(Icons.swap_horiz),
                label: const Text('Propose item'),
              ),
            for (final (action, label) in actions)
              OutlinedButton(
                onPressed: _updatingId == null
                    ? () => _act(request, action, label)
                    : null,
                child: Text(_updatingId == request.id ? 'Updating...' : label),
              ),
            if (request.status == 'completed' && !request.hasReviewed)
              FilledButton(
                onPressed: () => _review(request, username),
                child: const Text('Leave review'),
              ),
          ],
        ),
      ],
    );
  }

  String _statusLabel(String status) => switch (status) {
    'pending' => 'Pending',
    'countered' => 'Counter offered',
    'accepted' => 'Accepted',
    'in_progress' => 'In progress',
    'declined' => 'Declined',
    'cancelled' => 'Cancelled',
    'completed' => 'Completed',
    _ => status,
  };

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final query = _searchController.text.trim().toLowerCase();
    final visibleRequests = _requests.where((request) {
      if (_statusFilter.isNotEmpty && request.status != _statusFilter) {
        return false;
      }
      final partner = widget.direction == 'incoming'
          ? request.senderUsername ?? ''
          : request.recipientUsername ?? '';
      return [
        partner,
        request.offeredItemDetail?.name ?? '',
        request.requestedItemDetail?.name ?? '',
        'swap #${request.id}',
      ].any((value) => value.toLowerCase().contains(query));
    }).toList();

    return RefreshIndicator(
      onRefresh: _load,
      child: LayoutBuilder(
        builder: (context, constraints) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: constraints.maxWidth > 808
                ? (constraints.maxWidth - 760) / 2
                : 16,
            vertical: 16,
          ),
          children: [
            if (_error == null && _requests.isNotEmpty) ...[
              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search people, pieces or swap number',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () =>
                              setState(() => _searchController.clear()),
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
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                if (_error == null && _requests.isNotEmpty)
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 240),
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: _statusFilter,
                          underline: const SizedBox.shrink(),
                          items: [
                            const DropdownMenuItem(
                              value: '',
                              child: Text('All statuses'),
                            ),
                            for (final status in [
                              'pending',
                              'countered',
                              'accepted',
                              'in_progress',
                              'completed',
                              'declined',
                              'cancelled',
                            ])
                              DropdownMenuItem(
                                value: status,
                                child: Text(_statusLabel(status)),
                              ),
                          ],
                          onChanged: (value) =>
                              setState(() => _statusFilter = value ?? ''),
                        ),
                      ),
                    ),
                  ),
                if (_error != null || _requests.isEmpty) const Spacer(),
                IconButton(
                  onPressed: _load,
                  tooltip: 'Refresh swap requests',
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 48),
              Text(_error!, textAlign: TextAlign.center),
              Center(
                child: TextButton(onPressed: _load, child: const Text('Retry')),
              ),
            ] else if (_requests.isEmpty)
              _buildEmptyState()
            else if (visibleRequests.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(
                  children: [
                    const Text(
                      'No matching swap requests.',
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _searchController.clear();
                        _statusFilter = '';
                      }),
                      child: const Text('Clear filters'),
                    ),
                  ],
                ),
              )
            else
              for (final request in visibleRequests) _buildRequest(request),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final incoming = widget.direction == 'incoming';
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Card(
          color: AppColors.surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.sand),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.swap_horiz, size: 32, color: AppColors.forest),
                const SizedBox(height: 12),
                Text(
                  'No ${widget.direction} requests yet',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  incoming
                      ? 'Requests will appear here when someone is interested in your pieces.'
                      : 'Open Discover to send your first request.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRequest(SwapRequest request) {
    final incoming = widget.direction == 'incoming';
    final username = incoming
        ? request.senderUsername ?? 'user #${request.sender}'
        : request.recipientUsername ?? 'user #${request.recipient}';
    final createdAt = request.createdAt;
    final terms = request.topUpSummary;
    return Card(
      color: AppColors.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.sand),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  incoming ? 'From $username' : 'To $username',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel(request.status),
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Swap #${request.id}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (createdAt != null) ...[
              const SizedBox(height: 4),
              Text(
                '${formatDayLabel(createdAt)}, ${formatClock(createdAt)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: AppColors.sand),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final offered = _buildPiece(
                  incoming ? 'Piece from their closet' : 'Your piece',
                  request.offeredItemDetail,
                  request.offeredItem == null
                      ? 'No counter item selected yet'
                      : 'Counter item #${request.offeredItem}',
                );
                final requested = _buildPiece(
                  incoming ? 'Your piece' : 'Requested piece',
                  request.requestedItemDetail,
                  request.requestedItem == null
                      ? 'Requested item unavailable'
                      : 'Requested item #${request.requestedItem}',
                );
                if (constraints.maxWidth < 560) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [offered, const SizedBox(height: 20), requested],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: offered),
                    const SizedBox(width: 24),
                    Expanded(child: requested),
                  ],
                );
              },
            ),
            if (request.offeredItem != null &&
                terms != null &&
                terms.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.sand,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Proposed terms',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Text(terms),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            const Divider(color: AppColors.sand),
            _requestActions(request, username),
          ],
        ),
      ),
    );
  }

  Widget _buildPiece(String label, SwapItem? item, String fallback) {
    if (item == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 10),
          Text(fallback, style: Theme.of(context).textTheme.bodyMedium),
        ],
      );
    }
    final status = switch (item.status) {
      'barter' => 'Open to swap',
      'top_up' => 'Swap + top-up',
      'swapped' => 'Already swapped',
      'personal' => 'Personal collection',
      'donate' => 'Free to a good home',
      _ => item.status,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 72,
                height: 80,
                child: ColoredBox(
                  color: AppColors.cream,
                  child: item.photo == null
                      ? const Icon(Icons.checkroom, color: AppColors.forest)
                      : Image.network(
                          item.photo!,
                          fit: BoxFit.cover,
                          semanticLabel: item.name,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.broken_image_outlined,
                            color: AppColors.forest,
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text('Size ${item.size}'),
                  Text(status, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
