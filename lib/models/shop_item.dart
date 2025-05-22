class ShopItem {
  final String title;
  final String points;
  final int level;
  final String imagePath;

  ShopItem({
    required this.title,
    required this.points,
    required this.level,
    required this.imagePath,
  });

  factory ShopItem.fromMap(Map<String, dynamic> map) {
    return ShopItem(
      title: map['title'] as String,
      points: map['points'] as String,
      level: map['level'] as int,
      imagePath: map['imagePath'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'points': points,
      'level': level,
      'imagePath': imagePath,
    };
  }
}
