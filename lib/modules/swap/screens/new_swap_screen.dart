import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../models/swap_item.dart';
import '../services/swap_service.dart';

class NewSwapScreen extends StatefulWidget {
  const NewSwapScreen({super.key});

  @override
  State<NewSwapScreen> createState() => _NewSwapScreenState();
}

class _NewSwapScreenState extends State<NewSwapScreen> {
  late final SwapService _service;
  List<SwapItem> _items = [];
  bool _loading = true;
  bool _sending = false;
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
      final items = await _service.getAvailableItems();
      if (!mounted) return;
      setState(() => _items = items);
    } on SwapException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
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
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose a piece to swap')),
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
                                'No pieces are available for swap yet.',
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
                        if (_sending) const LinearProgressIndicator(),
                        if (_error != null) ...[
                          Text(_error!, textAlign: TextAlign.center),
                          TextButton(
                            onPressed: _load,
                            child: const Text('Retry'),
                          ),
                        ] else
                          for (final item in _items)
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
                                trailing: const Icon(Icons.swap_horiz),
                                onTap: _sending ? null : () => _propose(item),
                              ),
                            ),
                      ],
                    ),
            ),
    );
  }
}
