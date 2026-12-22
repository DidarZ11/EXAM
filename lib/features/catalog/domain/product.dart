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
  });
  final int id, price, stock;
  final double rating;
  final String slug, name;
  final String? ru, kk;

  @override
  int get hashCode => id.hashCode;
  @override
  bool operator ==(Object other) => other is Product && other.id == id;
}
