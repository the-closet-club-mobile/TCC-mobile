import 'swap_item.dart';

class CounterOfferOptions {
  final List<SwapItem> items;
  final SwapItem requestedItem;
  final String senderUsername;
  final String recipientUsername;

  const CounterOfferOptions({
    required this.items,
    required this.requestedItem,
    required this.senderUsername,
    required this.recipientUsername,
  });

  factory CounterOfferOptions.fromJson(Map<String, dynamic> json) =>
      CounterOfferOptions(
        items: (json['items'] as List)
            .map((item) => SwapItem.fromJson(item as Map<String, dynamic>))
            .toList(),
        requestedItem: SwapItem.fromJson(
          json['requested_item'] as Map<String, dynamic>,
        ),
        senderUsername: json['sender_username'] as String,
        recipientUsername: json['recipient_username'] as String,
      );
}
