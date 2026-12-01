class SwapItem {
  final int id;
  final String name;
  final String? photo;

  const SwapItem({required this.id, required this.name, this.photo});

  factory SwapItem.fromJson(Map<String, dynamic> json) {
    return SwapItem(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      photo: json['photo'] as String?,
    );
  }
}

/// Read-only summary of the swap request attached to a swap message.
class SwapCard {
  final int id;
  final String status;
  final String statusLabel;
  final String requester;
  final int senderId;
  final int recipientId;
  final SwapItem? requestedItem;
  final SwapItem? offeredItem;
  final String topUpSummary;
  final int? cancellationRequestedById;
  final String? cancellationRequestedBy;
  final bool senderConfirmed;
  final bool recipientConfirmed;

  const SwapCard({
    required this.id,
    required this.status,
    required this.statusLabel,
    required this.requester,
    required this.senderId,
    required this.recipientId,
    required this.requestedItem,
    required this.offeredItem,
    required this.topUpSummary,
    required this.cancellationRequestedById,
    required this.cancellationRequestedBy,
    required this.senderConfirmed,
    required this.recipientConfirmed,
  });

  factory SwapCard.fromJson(Map<String, dynamic> json) {
    final requested = json['requested_item'];
    final offered = json['offered_item'];
    return SwapCard(
      id: json['id'] as int,
      status: json['status'] as String? ?? '',
      statusLabel: json['status_label'] as String? ?? '',
      requester: json['requester'] as String? ?? '',
      senderId: json['sender_id'] as int? ?? 0,
      recipientId: json['recipient_id'] as int? ?? 0,
      requestedItem: requested is Map<String, dynamic>
          ? SwapItem.fromJson(requested)
          : null,
      offeredItem: offered is Map<String, dynamic>
          ? SwapItem.fromJson(offered)
          : null,
      topUpSummary: json['top_up_summary'] as String? ?? '',
      cancellationRequestedById: json['cancellation_requested_by_id'] as int?,
      cancellationRequestedBy: json['cancellation_requested_by'] as String?,
      senderConfirmed: json['sender_confirmed'] as bool? ?? false,
      recipientConfirmed: json['recipient_confirmed'] as bool? ?? false,
    );
  }
}
