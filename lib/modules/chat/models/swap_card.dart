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
  final SwapItem? requestedItem;
  final SwapItem? offeredItem;
  final String topUpSummary;
  final String? cancellationRequestedBy;

  const SwapCard({
    required this.id,
    required this.status,
    required this.statusLabel,
    required this.requester,
    required this.requestedItem,
    required this.offeredItem,
    required this.topUpSummary,
    required this.cancellationRequestedBy,
  });

  factory SwapCard.fromJson(Map<String, dynamic> json) {
    final requested = json['requested_item'];
    final offered = json['offered_item'];
    return SwapCard(
      id: json['id'] as int,
      status: json['status'] as String? ?? '',
      statusLabel: json['status_label'] as String? ?? '',
      requester: json['requester'] as String? ?? '',
      requestedItem:
          requested is Map<String, dynamic> ? SwapItem.fromJson(requested) : null,
      offeredItem:
          offered is Map<String, dynamic> ? SwapItem.fromJson(offered) : null,
      topUpSummary: json['top_up_summary'] as String? ?? '',
      cancellationRequestedBy: json['cancellation_requested_by'] as String?,
    );
  }
}