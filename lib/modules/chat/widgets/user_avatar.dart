import 'package:material_ui/material_ui.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';
import 'package:the_closet_club_mobile/modules/chat/models/chat_user.dart';

class UserAvatar extends StatelessWidget {
  final ChatUser user;
  final double radius;

  const UserAvatar({super.key, required this.user, this.radius = 22});

  @override
  Widget build(BuildContext context) {
    final avatar = user.avatar;
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.sand,
      foregroundColor: AppColors.forest,
      backgroundImage: avatar != null ? NetworkImage(avatar) : null,
      onBackgroundImageError: avatar != null ? (_, _) {} : null,
      child: avatar == null
          ? Text(user.username.isEmpty ? '?' : user.username[0].toUpperCase())
          : null,
    );
  }
}
