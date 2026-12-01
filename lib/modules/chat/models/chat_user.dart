class ChatUser {
  final int id;
  final String username;
  final bool isVerified;
  final String? avatar;
  final int reviewCount;
  final double? rating;

  const ChatUser({
    required this.id,
    required this.username,
    required this.isVerified,
    this.avatar,
    this.reviewCount = 0,
    this.rating,
  });

  factory ChatUser.fromJson(Map<String, dynamic> json) {
    return ChatUser(
      id: json['id'] as int,
      username: json['username'] as String,
      isVerified: json['is_verified'] as bool? ?? false,
      avatar: json['avatar'] as String?,
      reviewCount: json['review_count'] as int? ?? 0,
      rating: (json['rating'] as num?)?.toDouble(),
    );
  }
}
