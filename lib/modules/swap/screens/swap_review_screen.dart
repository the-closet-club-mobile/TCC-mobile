import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';

import '../services/swap_service.dart';
import '../models/swap_item.dart';

class SwapReviewScreen extends StatefulWidget {
  final int requestId;
  final String username;
  final SwapItem? yourPiece;
  final SwapItem? theirPiece;

  const SwapReviewScreen({
    super.key,
    required this.requestId,
    required this.username,
    this.yourPiece,
    this.theirPiece,
  });

  @override
  State<SwapReviewScreen> createState() => _SwapReviewScreenState();
}

class _SwapReviewScreenState extends State<SwapReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _comment = TextEditingController();
  int? _rating;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await SwapService(context.read<CookieRequest>())
          .submitReview(widget.requestId, _rating!, _comment.text);
      if (mounted) Navigator.of(context).pop(true);
    } on SwapException catch (e) {
      if (mounted && e.unauthorized) {
        Navigator.of(context).pop();
        return;
      }
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final yourPiece = widget.yourPiece;
    final theirPiece = widget.theirPiece;
    return Scaffold(
      appBar: AppBar(title: const Text('Review swap')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  Text(
                    'Swap with ${widget.username}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Swap #${widget.requestId}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (yourPiece != null && theirPiece != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.sand),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.swap_horiz, color: AppColors.forest),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('You gave: ${yourPiece.name}'),
                                const SizedBox(height: 4),
                                Text('You received: ${theirPiece.name}'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    'Rating',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  FormField<int>(
                    validator: (value) =>
                        value == null ? 'Choose a rating.' : null,
                    builder: (field) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          children: [
                            for (var rating = 1; rating <= 5; rating++)
                              Semantics(
                                selected: field.value == rating,
                                child: IconButton(
                                  tooltip:
                                      '$rating ${rating == 1 ? 'star' : 'stars'}',
                                  iconSize: 32,
                                  color: AppColors.forest,
                                  onPressed: _saving
                                      ? null
                                      : () {
                                          field.didChange(rating);
                                          setState(() => _rating = rating);
                                        },
                                  icon: Icon(
                                    rating <= (field.value ?? 0)
                                        ? Icons.star_rounded
                                        : Icons.star_outline_rounded,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (field.value != null)
                          Text(
                            '${field.value} / 5',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        if (field.hasError)
                          Text(
                            field.errorText!,
                            style: const TextStyle(color: AppColors.danger),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _comment,
                    enabled: !_saving,
                    minLines: 4,
                    maxLines: 7,
                    decoration: const InputDecoration(
                      labelText: 'Comment (optional)',
                      hintText: 'How did the swap go?',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _error!,
                      style: const TextStyle(color: AppColors.danger),
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _saving ? null : _submit,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text(_saving ? 'Submitting...' : 'Submit review'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
