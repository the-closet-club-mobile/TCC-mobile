import 'package:material_ui/material_ui.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';
import 'package:the_closet_club_mobile/core/time_format.dart';
import 'package:the_closet_club_mobile/modules/chat/models/message.dart';
import 'package:the_closet_club_mobile/modules/chat/widgets/swap_card_view.dart';
import 'package:url_launcher/url_launcher.dart';

class MessageBubble extends StatelessWidget {
  final Message message;
  final bool isMine;

  /// Session cookie headers, needed to load chat images served behind login.
  final Map<String, String> imageHeaders;

  /// Id of the logged in user, used to pick the right swap card actions.
  final int meId;
  final bool swapBlocked;
  final bool swapBusy;
  final SwapActionCallback? onSwapAction;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    this.imageHeaders = const {},
    this.meId = 0,
    this.swapBlocked = false,
    this.swapBusy = false,
    this.onSwapAction,
  });

  @override
  Widget build(BuildContext context) {
    final isCard = message.type == 'swap' || message.type == 'location';
    final background = isCard
        ? Colors.transparent
        : (isMine ? AppColors.forest : AppColors.sand);
    final foreground = isMine && !isCard ? AppColors.cream : AppColors.ink;
    final width = MediaQuery.of(context).size.width;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: message.type == 'swap' ? width * 0.9 : width * 0.75,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 12),
          padding: isCard
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (message.hasReply) _buildReply(foreground),              
              _buildBody(foreground),
              const SizedBox(height: 4),
              Padding(
                padding: isCard
                    ? const EdgeInsets.symmetric(horizontal: 4)
                    : EdgeInsets.zero,
                child: _buildFooter(foreground),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReply(Color foreground) {
    final reply = message.replyTo;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: foreground.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: reply == null
          ? Text(
              'Original message unavailable',
              style: TextStyle(
                color: foreground,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reply.sender,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  reply.preview,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: foreground, fontSize: 12),
                ),
              ],
            ),
    );
  }

  Widget _iconLine(IconData icon, String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Flexible(child: Text(text, style: TextStyle(color: color))),
      ],
    );
  }

  Widget _buildBody(Color foreground) {
    switch (message.type) {
      case 'location':
        return _buildLocation();
      case 'image':
        return _buildImage(foreground);
      case 'file':
        return _iconLine(
          Icons.attach_file,
          '${message.attachmentName} (${_formatSize(message.attachmentSize)})',
          foreground,
        );
      case 'swap':
        return SwapCardView(
          title: message.content,
          card: message.swapCard,
          meId: meId,
          swapBlocked: swapBlocked,
          busy: swapBusy,
          onAction: onSwapAction,
        );
      default:
        return Text(message.content, style: TextStyle(color: foreground));
    }
  }

  // Location

  Future<void> _openMap() async {
    final lat = message.latitude;
    final lon = message.longitude;
    if (lat == null || lon == null) return;
    final uri = Uri.parse(
      'https://www.openstreetmap.org/?mlat=$lat&mlon=$lon#map=17/$lat/$lon',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget _buildLocation() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.sand),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 64,
            width: double.infinity,
            color: AppColors.sand.withValues(alpha: 0.5),
            child: const Icon(Icons.location_on, size: 30, color: AppColors.forest),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('MEETING LOCATION', style: TextStyle(fontSize: 10)),
                const SizedBox(height: 2),
                Text(
                  message.placeName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (message.address.isNotEmpty)
                  Text(message.address, style: const TextStyle(fontSize: 12)),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _openMap,
                  child: const Text('Open in Map'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Image

  Widget _buildImage(Color foreground) {
    final url = message.attachmentUrl;
    if (url == null) return _iconLine(Icons.image_outlined, 'Photo', foreground);
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        url,
        headers: imageHeaders,
        height: 200,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : const SizedBox(
                height: 200,
                child: Center(child: CircularProgressIndicator()),
              ),
        errorBuilder: (context, error, stack) =>
            _iconLine(Icons.broken_image_outlined, 'Photo unavailable', foreground),
      ),
    );
  }

  String _formatSize(int bytes) {
    if (bytes >= 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '$bytes B';
  }

  // Swap card (read only)

  Widget _itemTile(String label, SwapItem? item, String emptyText) {
    final placeholder = Container(
      height: 100,
      width: double.infinity,
      color: AppColors.sand.withValues(alpha: 0.5),
      child: const Icon(Icons.checkroom, color: AppColors.forest),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: const TextStyle(fontSize: 10)),
        const SizedBox(height: 4),
        if (item == null)
          Text(
            emptyText,
            style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 12),
          )
        else ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: item.photo == null
                ? placeholder
                : Image.network(
                    item.photo!,
                    height: 100,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stack) => placeholder,
                  ),
          ),
          const SizedBox(height: 4),
          Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ],
    );
  }

  Widget _buildSwapCard() {
    final card = message.swapCard;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.sand),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            color: AppColors.forest,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                const Icon(Icons.swap_horiz, color: AppColors.cream, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message.content,
                    style: const TextStyle(
                      color: AppColors.cream,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (card == null)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Swap request unavailable',
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _itemTile('Requested', card.requestedItem, 'Item unavailable'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _itemTile('Offered', card.offeredItem, 'No counter item yet'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Status: ${card.statusLabel}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text('Requester: ${card.requester}', style: const TextStyle(fontSize: 12)),
                  if (card.topUpSummary.isNotEmpty)
                    Text(card.topUpSummary, style: const TextStyle(fontSize: 12)),
                  if (card.cancellationRequestedBy != null)
                    Text(
                      'Cancellation requested by ${card.cancellationRequestedBy}.',
                      style: const TextStyle(fontSize: 12, color: _warning),
                    ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              color: AppColors.sand.withValues(alpha: 0.35),
              padding: const EdgeInsets.all(10),
              child: const Text(
                'Respond to this request from the Swap tab.',
                style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFooter(Color foreground) {
    final muted = foreground.withValues(alpha: 0.7);
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (message.isEdited)
          Text('edited · ', style: TextStyle(color: muted, fontSize: 10)),
        Text(formatClock(message.createdAt), style: TextStyle(color: muted, fontSize: 10)),
        if (isMine) ...[
          const SizedBox(width: 4),
          Icon(message.isRead ? Icons.done_all : Icons.done, size: 12, color: muted),
        ],
      ],
    );
  }
}