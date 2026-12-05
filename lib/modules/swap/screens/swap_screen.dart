import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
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
              padding: EdgeInsets.all(16),
              child: const Text(
                'Swap Requests',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: () => _newRequest(tabContext),
                  icon: const Icon(Icons.add),
                  label: const Text('New swap'),
                ),
              ),
            ),
            const TabBar(
              tabs: [
                Tab(text: 'Incoming'),
                Tab(text: 'Outgoing'),
              ],
            ),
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
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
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
          ] else if (_requests.isEmpty) ...[
            const SizedBox(height: 48),
            Text(
              'No ${widget.direction} swap requests yet',
              textAlign: TextAlign.center,
            ),
          ] else
            for (final request in _requests) _buildRequest(request),
        ],
      ),
    );
  }

  Widget _buildRequest(SwapRequest request) {
    final incoming = widget.direction == 'incoming';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Swap #${request.id}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text('Status: ${_statusLabel(request.status)}'),
            Text(
              incoming
                  ? 'From user #${request.sender}'
                  : 'To user #${request.recipient}',
            ),
            const SizedBox(height: 8),
            Text(
              request.requestedItem == null
                  ? 'Requested item unavailable'
                  : 'Requested item #${request.requestedItem}',
            ),
            Text(
              request.offeredItem == null
                  ? 'Counter item not selected or unavailable'
                  : 'Counter item #${request.offeredItem}',
            ),
          ],
        ),
      ),
    );
  }
}
