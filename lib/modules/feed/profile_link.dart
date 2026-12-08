import 'package:material_ui/material_ui.dart';
import 'package:the_closet_club_mobile/modules/auth/screens/public_profile_screen.dart';

void openPublicProfile(BuildContext context, String username) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => PublicProfileScreen(username: username),
    ),
  );
}