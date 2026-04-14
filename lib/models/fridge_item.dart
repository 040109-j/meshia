class FridgeItem {
  final int? id;
  final String name;
  bool isAvailable;

  FridgeItem({
    this.id,
    required this.name,
    this.isAvailable = true,
  });

  Map<String, dynamic> toMap() => {
    'name': name,
    'is_available': isAvailable ? 1 : 0,
  };
}
