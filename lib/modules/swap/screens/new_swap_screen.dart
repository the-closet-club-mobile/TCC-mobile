import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';

import '../models/swap_item.dart';
import '../services/swap_service.dart';

class NewSwapScreen extends StatefulWidget {
  final bool interested;
  final String? closetUsername;

  const NewSwapScreen({super.key, this.interested = false, this.closetUsername});

  @override
  State<NewSwapScreen> createState() => _NewSwapScreenState();
}

class _NewSwapScreenState extends State<NewSwapScreen> {
  late final SwapService _service;
  final _searchController = TextEditingController();
  List<SwapItem> _items = [];
  Map<int, int> _interestIds = {};
  String _statusFilter = '';
  bool _loading = true;
  bool _sending = false;
  String? _error;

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
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      List<SwapItem> items;
      final interestIds = <int, int>{};
      if (widget.closetUsername != null) {
        items = await _service.getUserPieces(widget.closetUsername!);
      } else {
        final interests = await _service.getInterests();
        for (final interest in interests) {
          interestIds[interest.item.id] = interest.id;
        }
        items = widget.interested
            ? interests.map((interest) => interest.item).toList()
            : (await _service.getAvailableItems())
                .where((item) => !interestIds.containsKey(item.id)).toList();
      }
      if (!mounted) return;
      setState(() {
        _items = items;
        _interestIds = interestIds;
      });
    } on SwapException catch (e) {
      if (!mounted) return;
      if (e.unauthorized) {
        Navigator.of(context).pop();
        return;
      }
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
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
        content: const Text('This removes the piece from Interested. Any existing swap request stays unchanged.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Back')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove')),
        ],
      ),
    );
    if (remove != true || !mounted || _sending) return;
    setState(() => _sending = true);
    try {
      await _service.removeInterest(id);
      if (mounted) await _load();
    } on SwapException catch (e) {
      if (mounted && e.unauthorized) {
        Navigator.of(context).pop();
        return;
      }
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _propose(SwapItem item) async {
    final confirmed = await showDialog<bool>(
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
    if (confirmed != true || !mounted || _sending) return;
    setState(() => _sending = true);
    try {
      final created = await _service.createRequest(item.id);
      if (!mounted) return;
      Navigator.pop(context, created);
    } on SwapException catch (e) {
      if (!mounted) return;
      if (e.unauthorized) {
        Navigator.of(context).pop();
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final visibleItems = _items.where((item) =>
        (_statusFilter.isEmpty || item.status == _statusFilter) && (
        item.name.toLowerCase().contains(query) ||
        item.owner.toLowerCase().contains(query) ||
        item.size.toLowerCase().contains(query))).toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.closetUsername != null
          ? "${widget.closetUsername}'s closet"
          : widget.interested ? 'Interested' : 'Choose a piece to swap')),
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
                                    : widget.interested ? 'No saved pieces yet.'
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
                                for (final (value, label) in [('', 'All'), ('barter', 'Swap only'), ('top_up', 'Swap + top-up')])
                                  ChoiceChip(
                                    label: Text(label),
                                    selected: _statusFilter == value,
                                    onSelected: _sending ? null : (_) => setState(() => _statusFilter = value),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (visibleItems.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Text(
                                'No pieces match your search.',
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
                          for (final item in visibleItems)
                            Card(
                              child: ListTile(
                                leading: SizedBox(
                                  width: 56,
                                  height: 56,
                                  child: item.photo == null
                                      ? const Icon(Icons.checkroom)
                                      : Image.network(
                                          item.photo!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => const Icon(
                                            Icons.broken_image_outlined,
                                          ),
                                        ),
                                ),
                                title: Text(item.name),
                                subtitle: Text(
                                  '${item.owner} · ${item.size}\n'
                                  '${item.status == 'top_up' ? 'Swap + top-up' : 'Open to swap'}',
                                ),
                                isThreeLine: true,
                                trailing: widget.closetUsername != null ? null
                                    : widget.interested
                                        ? IconButton(
                                            tooltip: 'Remove from Interested',
                                            onPressed: _sending ? null : () => _removeInterest(item),
                                            icon: const Icon(Icons.bookmark_remove_outlined),
                                          )
                                        : const Icon(Icons.swap_horiz),
                                onTap: _sending || widget.closetUsername != null
                                    ? null : () => _propose(item),
                              ),
                            ),
                      ],
                    ),
            ),
    );
  }
}
