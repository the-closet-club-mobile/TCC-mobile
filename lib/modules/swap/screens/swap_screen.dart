import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';
import 'package:the_closet_club_mobile/core/time_format.dart';
import 'package:the_closet_club_mobile/modules/swap/models/swap_item.dart';
import 'package:the_closet_club_mobile/modules/swap/models/swap_request.dart';
import 'package:the_closet_club_mobile/modules/swap/services/swap_service.dart';

import 'new_swap_screen.dart';

class SwapScreen extends StatefulWidget {
  const SwapScreen({super.key});

  @override
  State<SwapScreen> createState() => _SwapScreenState();
}

class _SwapScreenState extends State<SwapScreen> {
  final _outgoingKey = GlobalKey<_SwapRequestListState>();

  Future<void> _newRequest(BuildContext tabContext) async {
    final created = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const NewSwapScreen()));
    if (created == null || !mounted || !tabContext.mounted) return;
    DefaultTabController.of(tabContext).animateTo(1);
    _outgoingKey.currentState?._load();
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
    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (tabContext) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Align(
                alignment: Alignment.topLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Swap requests',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Keep track of the pieces offered to you and the requests you've sent.",
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: () => _newRequest(tabContext),
                  icon: const Icon(Icons.add),
                  label: const Text('New swap'),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _requestTabs(tabContext),
            const SizedBox(height: 8),
            Expanded(
              child: TabBarView(
                children: [
                  const _SwapRequestList(direction: 'incoming'),
                  _SwapRequestList(key: _outgoingKey, direction: 'outgoing'),
                ],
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

  const _SwapRequestList({super.key, required this.direction});

  @override
  State<_SwapRequestList> createState() => _SwapRequestListState();
}

class _SwapRequestListState extends State<_SwapRequestList> {
  late final SwapService _service;
  List<SwapRequest> _requests = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = SwapService(context.read<CookieRequest>());
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final requests = await _service.getSwapRequests(widget.direction);
      if (!mounted) return;
      setState(() {
        _requests = requests;
        _loading = false;
      });
    } on SwapException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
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
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                onPressed: _load,
                tooltip: 'Refresh swap requests',
                icon: const Icon(Icons.refresh),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 48),
              Text(_error!, textAlign: TextAlign.center),
              Center(
                child: TextButton(onPressed: _load, child: const Text('Retry')),
              ),
            ] else if (_requests.isEmpty)
              _buildEmptyState()
            else
              for (final request in _requests) _buildRequest(request),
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
                      : 'Choose New swap to send your first request.',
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
          ],
        ),
      ),
    );
  }

  Widget _buildPiece(String label, SwapItem? item, String fallback) {
    final status = switch (item?.status) {
      'barter' => 'Open to swap',
      'top_up' => 'Swap + top-up',
      'swapped' => 'Already swapped',
      'personal' => 'Personal collection',
      'donate' => 'Free to a good home',
      _ => item?.status ?? '',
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
                  child: item?.photo == null
                      ? const Icon(Icons.checkroom, color: AppColors.forest)
                      : Image.network(
                          item!.photo!,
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
                    item?.name ?? fallback,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (item != null) ...[
                    const SizedBox(height: 4),
                    Text('Size ${item.size}'),
                    Text(status, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
