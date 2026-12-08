import 'package:material_ui/material_ui.dart';
import 'package:the_closet_club_mobile/core/app_theme.dart';
import 'package:the_closet_club_mobile/modules/chat/models/swap_card.dart';

/// Called with the server action name (accept, decline, cancel, keep, start,
/// complete) and the button label, which is reused in the confirmation dialog.
typedef SwapActionCallback = void Function(String action, String label);

class SwapCardView extends StatelessWidget {
  final String title;
  final SwapCard? card;
  final int meId;
  final bool swapBlocked;
  final bool busy;
  final SwapActionCallback? onAction;

  /// Hooks for the Closet and Swap modules. They are shown to the recipient of
  /// a pending request and wired up when those modules are integrated.
  final VoidCallback? onViewCloset;
  final VoidCallback? onProposeItem;

  const SwapCardView({
    super.key,
    required this.title,
    required this.card,
    required this.meId,
    this.swapBlocked = false,
    this.busy = false,
    this.onAction,
    this.onViewCloset,
    this.onProposeItem,
  });

  static const Color _danger = AppColors.danger;
  static const Color _warning = AppColors.warning;

  @override
  Widget build(BuildContext context) {
    final data = card;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.sand),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          if (data == null)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Swap request unavailable',
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
            )
          else ...[
            _buildItems(data),
            const Divider(height: 1),
            _buildStatus(data),
            const Divider(height: 1),
            _buildActions(data),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      color: AppColors.forest,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.swap_horiz, color: AppColors.cream, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: AppColors.cream,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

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
            child: Container(
              height: 100,
              width: double.infinity,
              color: AppColors.sand.withValues(alpha: 0.35),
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

  Widget _buildItems(SwapCard data) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _itemTile(
              'Requested',
              data.requestedItem,
              'Item unavailable',
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _itemTile(
              'Offered',
              data.offeredItem,
              'No counter item yet',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatus(SwapCard data) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Status: ${data.statusLabel}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Requester: ${data.requester}',
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          if (data.topUpSummary.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(data.topUpSummary, style: const TextStyle(fontSize: 12)),
          ],
          if (data.cancellationRequestedBy != null) ...[
            const SizedBox(height: 2),
            Text(
              'Cancellation requested by ${data.cancellationRequestedBy} and awaiting response.',
              style: const TextStyle(fontSize: 12, color: _warning),
            ),
          ],
        ],
      ),
    );
  }

  // Actions

  Widget _note(String text, {Color? color}) {
    return SizedBox(
      width: double.infinity,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontStyle: FontStyle.italic,
          color: color,
        ),
      ),
    );
  }

  Widget _primary(String label, String action) {
    return FilledButton(
      onPressed: busy || onAction == null
          ? null
          : () => onAction!(action, label),
      child: Text(label),
    );
  }

  Widget _outlined(String label, VoidCallback? onPressed) {
    return OutlinedButton(
      onPressed: busy ? null : onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.forest,
        side: const BorderSide(color: AppColors.forest),
      ),
      child: Text(label),
    );
  }

  Widget _danger_(String label, String action) {
    return OutlinedButton(
      onPressed: busy || onAction == null
          ? null
          : () => onAction!(action, label),
      style: OutlinedButton.styleFrom(
        foregroundColor: _danger,
        side: BorderSide(color: _danger.withValues(alpha: 0.5)),
      ),
      child: Text(label),
    );
  }

  Widget _buildActions(SwapCard data) {
    final isSender = meId == data.senderId;
    final isRecipient = meId == data.recipientId;
    final children = <Widget>[];

    if (swapBlocked) {
      children.add(
        _note(
          'Chat is blocked. New offers and offer agreements are disabled; '
          'already agreed transactions can still be completed or cancelled.',
        ),
      );
    }

    switch (data.status) {
      case 'pending':
        if (isRecipient) {
          if (!swapBlocked) {
            if (onViewCloset != null) {
              children.add(_outlined('View Closet', onViewCloset));
            }
            if (onProposeItem != null) {
              children.add(
                FilledButton(
                  onPressed: busy ? null : onProposeItem,
                  child: const Text('Propose Item'),
                ),
              );
            }
          }
          children.add(_danger_('Decline', 'decline'));
        } else if (isSender) {
          children.add(
            _note(
              'Waiting for the recipient to select a counter item or decline.',
            ),
          );
          children.add(_danger_('Cancel request', 'cancel'));
        }
        break;
      case 'countered':
        if (isSender) {
          if (!swapBlocked) children.add(_primary('Agree', 'accept'));
          children.add(_danger_('Decline offer', 'decline'));
        } else if (isRecipient) {
          children.add(
            _note(
              'Waiting for the requester to confirm or decline the counter offer.',
            ),
          );
        }
        break;
      case 'accepted':
      case 'in_progress':
        final requestedBy = data.cancellationRequestedById;
        if (requestedBy != null) {
          if (requestedBy == meId) {
            children.add(
              _note(
                "Your cancellation request was sent. Waiting for the other party's response.",
              ),
            );
          } else {
            children.add(
              _note('The other party requested cancellation.', color: _warning),
            );
            children.add(_danger_('Approve cancellation', 'cancel'));
            children.add(_primary('Continue swap', 'keep'));
          }
        } else if (data.status == 'accepted') {
          children.add(_primary('Start exchange', 'start'));
          children.add(_danger_('Request cancellation', 'cancel'));
        } else {
          final confirmed =
              (isSender && data.senderConfirmed) ||
              (isRecipient && data.recipientConfirmed);
          if (confirmed) {
            children.add(
              _note(
                'Your completion confirmation has been recorded; waiting for the other party.',
              ),
            );
          } else {
            children.add(_primary('Confirm exchanged', 'complete'));
          }
          children.add(_danger_('Request cancellation', 'cancel'));
        }
        break;
      case 'completed':
        children.add(
          _note(
            'Exchange completed. Both items have been marked as exchanged.',
          ),
        );
        break;
      case 'declined':
        children.add(_note('This request has been declined.'));
        break;
      case 'cancelled':
        children.add(_note('This request has been cancelled.'));
        break;
    }

    if (children.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: children,
      ),
    );
  }
}
