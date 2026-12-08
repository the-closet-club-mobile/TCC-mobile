import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/modules/auth/screens/auth_screen.dart';

/// Makes sure the user is logged in before a feed action.
/// Opens the accounts login screen when needed and returns whether the user
/// is logged in afterwards.
Future<bool> requireLogin(BuildContext context) async {
  final request = context.read<CookieRequest>();
  if (request.loggedIn) return true;

  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (routeContext) => Scaffold(
        appBar: AppBar(title: const Text('Log in')),
        body: AuthScreen(
          onLoginSuccess: () => Navigator.of(routeContext).pop(),
        ),
      ),
    ),
  );
  // Checked after the screen closes, so going back without logging in
  // (or only registering) returns false.
  return request.loggedIn;
}