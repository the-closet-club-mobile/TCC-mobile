import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/modules/auth/screens/auth_screen.dart';

Future<bool> requireLogin(BuildContext context) async {
  final request = context.read<CookieRequest>();
  if (request.loggedIn) return true;
  final loggedIn = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (loginContext) => Scaffold(
        appBar: AppBar(title: const Text('Log in')),
        body: AuthScreen(
          onLoginSuccess: () => Navigator.of(loginContext).pop(true),
        ),
      ),
    ),
  );
  return loggedIn == true;
}