import 'swap_item.dart';

class SwapRequest {
  final int id;
  final int sender;
  final int recipient;
  final int? offeredItem;
  final int? requestedItem;
  final String status;
  final String? senderUsername;
  final String? recipientUsername;
  final SwapItem? offeredItemDetail;
  final SwapItem? requestedItemDetail;
  final String? topUpSummary;
  final DateTime? createdAt;

  SwapRequest({
    required this.id,
    required this.sender,
    required this.recipient,
    required this.offeredItem,
    required this.requestedItem,
    required this.status,
    this.senderUsername,
    this.recipientUsername,
    this.offeredItemDetail,
    this.requestedItemDetail,
    this.topUpSummary,
    this.createdAt,
  }); // Menutup constructor SwapRequest

  factory SwapRequest.fromJson(Map<String, dynamic> json) {
    return SwapRequest(
      id: json['id'],
      sender: json['sender'],
      recipient: json['recipient'],
      offeredItem: json['offered_item'],
      requestedItem: json['requested_item'],
      status: json['status'],
      senderUsername: json['sender_username'] as String?,
      recipientUsername: json['recipient_username'] as String?,
      topUpSummary: json['top_up_summary'] as String?,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'] as String),
      offeredItemDetail: json['offered_item_detail'] == null
          ? null
          : SwapItem.fromJson(
              json['offered_item_detail'] as Map<String, dynamic>,
            ),
      requestedItemDetail: json['requested_item_detail'] == null
          ? null
          : SwapItem.fromJson(
              json['requested_item_detail'] as Map<String, dynamic>,
            ),
    );
  }
}
