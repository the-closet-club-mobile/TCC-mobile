import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../services/swap_service.dart';

class SwapReviewScreen extends StatefulWidget {
  final int requestId;
  final String username;

  const SwapReviewScreen({
    super.key,
    required this.requestId,
    required this.username,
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
      await SwapService(context.read<CookieRequest>()).submitReview(
        widget.requestId, _rating!, _comment.text,
      );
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
    return Scaffold(
      appBar: AppBar(title: const Text('Review swap')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Your swap with ${widget.username}',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 24),
                  DropdownButtonFormField<int>(
                    decoration: const InputDecoration(labelText: 'Rating'),
                    items: [
                      for (var rating = 1; rating <= 5; rating++)
                        DropdownMenuItem(value: rating,
                            child: Text('$rating ${rating == 1 ? 'star' : 'stars'}')),
                    ],
                    onChanged: _saving ? null : (value) => setState(() => _rating = value),
                    validator: (value) => value == null ? 'Choose a rating.' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _comment,
                    enabled: !_saving,
                    minLines: 3,
                    maxLines: 6,
                    decoration: const InputDecoration(labelText: 'Comment'),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Write a short review.' : null,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(_error!),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _saving ? null : _submit,
                    child: Text(_saving ? 'Submitting...' : 'Submit review'),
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
