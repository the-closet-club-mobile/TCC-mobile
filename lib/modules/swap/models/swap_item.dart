class SwapItem {
  final int id;
  final String name;
  final String owner;
  final String? photo;
  final String size;
  final String status;
  final String? condition;
  final String? description;

  const SwapItem({
    required this.id,
    required this.name,
    required this.owner,
    required this.photo,
    required this.size,
    required this.status,
    this.condition,
    this.description,
  });

  factory SwapItem.fromJson(Map<String, dynamic> json) => SwapItem(
    id: json['id'] as int,
    name: json['name'] as String,
    owner: json['owner'] as String,
    photo: json['photo'] as String?,
    size: json['size'] as String,
    status: json['status'] as String,
    condition: json['condition'] as String?,
    description: json['description'] as String?,
  );
}
