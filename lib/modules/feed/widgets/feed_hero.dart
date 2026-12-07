import 'package:material_ui/material_ui.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';
import 'package:the_closet_club_mobile/modules/feed/feed_style.dart';
import 'package:the_closet_club_mobile/modules/feed/models/outfit_post.dart';

class FeedHero extends StatelessWidget {
  final List<OutfitPost> latest;
  final FeedStats? stats;
  final VoidCallback onPost;
  final ValueChanged<OutfitPost> onOpen;

  const FeedHero({
    super.key,
    required this.latest,
    required this.stats,
    required this.onPost,
    required this.onOpen,
  });

  // Width share, height and corner shape of each tile, left to right.
  static const List<({int flex, double height, BorderRadius radius})> _blobs = [
    (
      flex: 10,
      height: 76,
      radius: BorderRadius.only(
        topLeft: Radius.circular(38),
        topRight: Radius.circular(14),
        bottomLeft: Radius.circular(14),
        bottomRight: Radius.circular(38),
      ),
    ),
    (
      flex: 11,
      height: 104,
      radius: BorderRadius.only(
        topLeft: Radius.circular(16),
        topRight: Radius.circular(44),
        bottomLeft: Radius.circular(36),
        bottomRight: Radius.circular(16),
      ),
    ),
    (
      flex: 15,
      height: 132,
      radius: BorderRadius.only(
        topLeft: Radius.circular(60),
        topRight: Radius.circular(60),
        bottomLeft: Radius.circular(16),
        bottomRight: Radius.circular(16),
      ),
    ),
    (
      flex: 11,
      height: 104,
      radius: BorderRadius.only(
        topLeft: Radius.circular(44),
        topRight: Radius.circular(16),
        bottomLeft: Radius.circular(16),
        bottomRight: Radius.circular(36),
      ),
    ),
    (
      flex: 10,
      height: 76,
      radius: BorderRadius.only(
        topLeft: Radius.circular(14),
        topRight: Radius.circular(38),
        bottomLeft: Radius.circular(38),
        bottomRight: Radius.circular(14),
      ),
    ),
  ];

  // Newest photo goes in the centre tile, the rest spread outward.
  static const List<int> _photoOrder = [2, 1, 3, 0, 4];

  // Colour of a tile that has no photo yet.
  static const List<Color> _fills = [
    FeedColors.sage,
    FeedColors.blush,
    AppColors.forest,
    FeedColors.blush,
    FeedColors.sage,
  ];

  Widget _tile(int i, OutfitPost? post) {
    final url = post?.image;
    final blob = ClipRRect(
      borderRadius: _blobs[i].radius,
      child: url == null
          ? ColoredBox(color: _fills[i])
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => ColoredBox(color: _fills[i]),
            ),
    );
    if (post == null) return blob;
    return GestureDetector(onTap: () => onOpen(post), child: blob);
  }

  Widget _mosaic() {
    final byTile = <int, OutfitPost>{
      for (var k = 0; k < _photoOrder.length && k < latest.length; k++)
        _photoOrder[k]: latest[k],
    };
    return SizedBox(
      height: 132,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < _blobs.length; i++)
            Expanded(
              flex: _blobs[i].flex,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    height: _blobs[i].height,
                    width: double.infinity,
                    child: _tile(i, byTile[i]),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = stats;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF8F3E9), Color(0xFFFBE9DD)],
        ),
        border: Border(bottom: BorderSide(color: FeedColors.line)),
      ),
      child: Column(
        children: [
          const Text(
            'A CLEANER WORLD · A BRIGHTER WARDROBE',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.6,
              color: AppColors.forest,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Wear Again. Share More.\nWaste Less.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 10),
          const Text(
            "Browse outfits from the community. Every piece tagged here lives "
            "in someone's closet, ready to swap, top up or pass on.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onPost,
            style: FilledButton.styleFrom(backgroundColor: AppColors.ink),
            icon: const Icon(Icons.add),
            label: const Text('Post an outfit'),
          ),
          const SizedBox(height: 22),
          _mosaic(),
          if (s != null) ...[
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _Stat(value: s.outfits, label: 'Outfits shared'),
                _Stat(value: s.offered, label: 'Pieces on offer'),
                _Stat(value: s.members, label: 'Members'),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final int value;
  final String label;

  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$value',
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: FeedColors.muted),
        ),
      ],
    );
  }
}