import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';

import '../models/counter_offer_options.dart';
import '../models/swap_item.dart';
import '../services/swap_service.dart';

class CounterOfferScreen extends StatefulWidget {
  final int requestId;

  const CounterOfferScreen({super.key, required this.requestId});

  @override
  State<CounterOfferScreen> createState() => _CounterOfferScreenState();
}

class _CounterOfferScreenState extends State<CounterOfferScreen> {
  late final SwapService _service;
  CounterOfferOptions? _options;
  SwapItem? _selectedItem;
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
    if (_sending) return;
    setState(() {
      _loading = true;
      _error = null;
      _selectedItem = null;
    });
    try {
      final options = await _service.getCounterOfferOptions(widget.requestId);
      if (!mounted) return;
      setState(() => _options = options);
    } on SwapException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    final item = _selectedItem;
    if (item == null || _sending) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send counter-offer?'),
        content: Text(
          'Ask for ${item.name} in exchange for '
          '${_options!.requestedItem.name}, without a top-up? '
          'The requester must agree before the pieces are reserved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Send'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _sending) return;
    setState(() => _sending = true);
    try {
      await _service.sendCounterOffer(
        widget.requestId,
        itemId: item.id,
        topUpPayer: 'none',
      );
      if (!mounted) return;
      setState(() => _sending = false);
      Navigator.pop(context, true);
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
    final options = _options;
    return PopScope(
      canPop: !_sending,
      child: Scaffold(
        appBar: AppBar(title: const Text('Propose Item')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_error != null) ...[
                      Text(_error!, textAlign: TextAlign.center),
                      TextButton(onPressed: _load, child: const Text('Retry')),
                    ] else if (options != null) ...[
                      Text(
                        'In exchange for ${options.requestedItem.name}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Choose a piece from ${options.senderUsername}\'s closet.',
                      ),
                      const SizedBox(height: 8),
                      const Text('This offer has no top-up.'),
                      const SizedBox(height: 16),
                      if (options.items.isEmpty)
                        const Text(
                          'The requester has no pieces available for swap.',
                        )
                      else
                        for (final item in options.items)
                          Card(
                            color: _selectedItem?.id == item.id
                                ? AppColors.sand
                                : AppColors.surface,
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
                              subtitle: Text('Size: ${item.size}'),
                              trailing: Icon(
                                _selectedItem?.id == item.id
                                    ? Icons.check_circle
                                    : Icons.circle_outlined,
                                color: AppColors.forest,
                              ),
                              onTap: _sending
                                  ? null
                                  : () => setState(() => _selectedItem = item),
                            ),
                          ),
                    ],
                  ],
                ),
              ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              onPressed:
                  _loading ||
                      _error != null ||
                      _selectedItem == null ||
                      _sending
                  ? null
                  : _submit,
              child: Text(_sending ? 'Sending...' : 'Send counter-offer'),
            ),
          ),
        ),
      ),
    );
  }
}
