import 'package:material_ui/material_ui.dart';
import 'package:the_closet_club_mobile/modules/chat/services/chat_service.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';

const List<(String, String)> _reasons = [
  ('spam', 'Spam or promotion'),
  ('penipuan', 'Scam'),
  ('pelecehan', 'Harassment or offensive language'),
  ('tidak_pantas', 'Inappropriate content'),
  ('lainnya', 'Other'),
];

/// Returns true when the report was submitted.
Future<bool> showReportDialog(
  BuildContext context, {
  required ChatService service,
  required int conversationId,
  required String username,
  int? messageId,
  String? messageLabel,
}) async {
  final sent = await showDialog<bool>(
    context: context,
    builder: (_) => _ReportDialog(
      service: service,
      conversationId: conversationId,
      username: username,
      messageId: messageId,
      messageLabel: messageLabel,
    ),
  );
  return sent ?? false;
}

class _ReportDialog extends StatefulWidget {
  final ChatService service;
  final int conversationId;
  final String username;
  final int? messageId;
  final String? messageLabel;

  const _ReportDialog({
    required this.service,
    required this.conversationId,
    required this.username,
    this.messageId,
    this.messageLabel,
  });

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  final TextEditingController _detail = TextEditingController();
  String? _reason;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _detail.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_reason == 'lainnya' && _detail.text.trim().isEmpty) {
      setState(
        () => _error = 'Please describe the problem when choosing "Other".',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.service.reportConversation(
        widget.conversationId,
        reason: _reason!,
        detail: _detail.text.trim(),
        messageId: widget.messageId,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ChatException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.messageLabel;
    return AlertDialog(
      title: const Text('Report'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label != null && label.isNotEmpty
                  ? 'Reporting message: "$label"'
                  : 'Reporting ${widget.username}',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final (value, text) in _reasons)
                  ChoiceChip(
                    label: Text(text),
                    selected: _reason == value,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _reason = value),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _detail,
              maxLength: 500,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Detail (required for "Other")',
              ),
            ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: AppColors.danger)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy || _reason == null ? null : _submit,
          child: const Text('Submit report'),
        ),
      ],
    );
  }
}
