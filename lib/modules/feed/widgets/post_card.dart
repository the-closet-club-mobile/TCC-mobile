import 'package:material_ui/material_ui.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';
import 'package:the_closet_club_mobile/modules/feed/feed_style.dart';
import 'package:the_closet_club_mobile/modules/feed/models/outfit_post.dart';

class PostCard extends StatelessWidget {
  final OutfitPost post;
  final VoidCallback onTap;

  const PostCard({super.key, required this.post, required this.onTap});

  Widget _image() {
    const placeholder = ColoredBox(
      color: AppColors.sand,
      child: Center(child: Icon(Icons.broken_image_outlined)),
    );
    final url = post.image;
    if (url == null) return placeholder;
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      color: FeedColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: FeedColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(width: double.infinity, child: _image()),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                post.caption.isEmpty ? 'Untitled outfit' : post.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '@${post.author.username}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (post.author.isVerified)
                    const Padding(
                      padding: EdgeInsets.only(left: 2, right: 4),
                      child: Icon(Icons.verified,
                          size: 13, color: AppColors.forest),
                    ),
                  Icon(
                    post.liked ? Icons.favorite : Icons.favorite_border,
                    size: 14,
                    color: post.liked ? FeedColors.like : FeedColors.muted,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    '${post.likeCount}',
                    style: const TextStyle(
                        fontSize: 12, color: FeedColors.muted),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.shopping_bag_outlined,
                      size: 14, color: FeedColors.muted),
                  const SizedBox(width: 2),
                  Text(
                    '${post.clothes.length}',
                    style: const TextStyle(
                        fontSize: 12, color: FeedColors.muted),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}