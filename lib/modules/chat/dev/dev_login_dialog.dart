import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/core/api_config.dart';

/// Temporary login for local testing while the accounts module is not
/// integrated. Delete this file and its usage in chat_screen.dart before release.
Future<bool> showDevLoginDialog(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => const _DevLoginDialog(),
  );
  return ok ?? false;
}

class _DevLoginDialog extends StatefulWidget {
  const _DevLoginDialog();

  @override
  State<_DevLoginDialog> createState() => _DevLoginDialogState();
}

class _DevLoginDialogState extends State<_DevLoginDialog> {
  final TextEditingController _username = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final request = context.read<CookieRequest>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final response = await request.login(
        '${ApiConfig.baseUrl}/chat/api/dev-login/',
        {'username': _username.text.trim(), 'password': _password.text},
      );
      if (!mounted) return;
      if (request.loggedIn) {
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _error = response['message']?.toString() ?? 'Login failed.';
          _busy = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not reach the server. Is it running locally?';
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Dev login'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _username,
            decoration: const InputDecoration(labelText: 'Username'),
          ),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: const Text('Log in'),
        ),
      ],
    );
  }
}
