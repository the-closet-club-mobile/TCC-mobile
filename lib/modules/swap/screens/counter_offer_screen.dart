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
  final _amountFormKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  late final SwapService _service;
  CounterOfferOptions? _options;
  SwapItem? _selectedItem;
  String _topUpPayer = 'none';
  bool _loading = true;
  bool _sending = false;
  String? _error;

  bool get _allowsTopUp =>
      _selectedItem != null &&
      (_selectedItem!.status == 'top_up' ||
          _options?.requestedItem.status == 'top_up');

  @override
  void initState() {
    super.initState();
    _service = SwapService(context.read<CookieRequest>());
    _load();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  String? _validateAmount(String? value) {
    final amount = (value ?? '').trim();
    if (amount.isEmpty) return 'Enter the top-up amount.';
    if (!RegExp(r'^[0-9]{1,12}$').hasMatch(amount)) {
      return 'Use whole rupiah, up to 12 digits, without separators.';
    }
    if (int.parse(amount) < 1) return 'The amount must be at least Rp 1.';
    return null;
  }

  Future<void> _load() async {
    if (_sending) return;
    setState(() {
      _loading = true;
      _error = null;
      _selectedItem = null;
      _topUpPayer = 'none';
      _amountController.clear();
    });
    try {
      final options = await _service.getCounterOfferOptions(widget.requestId);
      if (!mounted) return;
      setState(() => _options = options);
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

  Future<void> _submit() async {
    final item = _selectedItem;
    if (item == null || _sending) return;
    final payer = _topUpPayer;
    final hasTopUp = payer != 'none';
    if (hasTopUp &&
        (!_allowsTopUp ||
            !(_amountFormKey.currentState?.validate() ?? false))) {
      return;
    }
    final amount = hasTopUp ? _amountController.text.trim() : null;
    final options = _options!;
    final payerName = payer == 'sender'
        ? options.senderUsername
        : options.recipientUsername;
    final payeeName = payer == 'sender'
        ? options.recipientUsername
        : options.senderUsername;
    final topUpSummary = hasTopUp
        ? '$payerName pays Rp $amount to $payeeName.'
        : 'No top-up.';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send counter-offer?'),
        content: Text(
          'Ask for ${item.name} in exchange for '
          '${options.requestedItem.name}? $topUpSummary '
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
        topUpPayer: payer,
        topUpAmount: amount,
      );
      if (!mounted) return;
      setState(() => _sending = false);
      Navigator.pop(context, true);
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
                        'Requested piece: ${options.requestedItem.name}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Choose a piece from ${options.senderUsername}\'s closet.',
                      ),
                      const SizedBox(height: 16),
                      if (options.items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Text(
                            '${options.senderUsername} has no pieces available for swap yet. Ask them to add a piece marked Open to swap or Swap + top-up.',
                            textAlign: TextAlign.center,
                          ),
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
                                  : () => setState(() {
                                      _selectedItem = item;
                                      if (!_allowsTopUp) {
                                        _topUpPayer = 'none';
                                        _amountController.clear();
                                      }
                                    }),
                            ),
                          ),
                      if (options.items.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Who pays the top-up?',
                            border: OutlineInputBorder(),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _topUpPayer,
                              isExpanded: true,
                              items: [
                                const DropdownMenuItem(
                                  value: 'none',
                                  child: Text('No top-up'),
                                ),
                                DropdownMenuItem(
                                  value: 'sender',
                                  child: Text(
                                    '${options.senderUsername} pays',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'recipient',
                                  child: Text(
                                    'I (${options.recipientUsername}) pay',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                              onChanged: !_allowsTopUp || _sending
                                  ? null
                                  : (value) {
                                      if (value != null) {
                                        setState(() {
                                          _topUpPayer = value;
                                          if (value == 'none') {
                                            _amountController.clear();
                                          }
                                        });
                                      }
                                    },
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _selectedItem == null
                              ? 'Choose a piece to see top-up options.'
                              : !_allowsTopUp
                              ? 'Top-up is available only when either piece allows it.'
                              : _topUpPayer == 'none'
                              ? 'This offer has no top-up.'
                              : 'A top-up amount is required before sending this offer.',
                        ),
                        if (_topUpPayer != 'none') ...[
                          const SizedBox(height: 16),
                          Form(
                            key: _amountFormKey,
                            child: TextFormField(
                              controller: _amountController,
                              enabled: !_sending,
                              keyboardType: TextInputType.number,
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              validator: _validateAmount,
                              decoration: const InputDecoration(
                                labelText: 'Top-up amount',
                                prefixText: 'Rp ',
                                hintText: '50000',
                                helperText:
                                    'Whole rupiah, without dots or commas.',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ],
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
