class Product {
  const Product({
    required this.id,
    required this.slug,
    required this.price,
    required this.name,
    required this.rating,
    required this.stock,
    this.ru,
    this.kk,
    this.brand,
    this.sku,
    this.images = const [],
  });
  final int id, price, stock;
  final double rating;
  final String slug, name;
  final String? ru, kk;
  final String? brand, sku;
  final List<String> images;

  @override
  int get hashCode => id.hashCode;
  @override
  bool operator ==(Object other) => other is Product && other.id == id;
}
