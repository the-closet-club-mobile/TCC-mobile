import 'package:material_ui/material_ui.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:the_closet_club_mobile/modules/chat/dev/dev_login_dialog.dart';

/// Returns true when the user is logged in, otherwise asks them to log in.
/// TODO: replace showDevLoginDialog with the real login screen once the
/// accounts module is integrated (the dev dialog is deleted before release).
Future<bool> requireLogin(BuildContext context) async {
  final request = context.read<CookieRequest>();
  if (request.loggedIn) return true;
  return showDevLoginDialog(context);
}