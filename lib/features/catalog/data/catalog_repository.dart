import 'dart:convert';

import '../domain/product.dart';
import 'catalog_api.dart';

class CatalogRepository {
  CatalogRepository(this.api, this.snapshot);
  final CatalogApi api;
  final List<Product> snapshot;

  static List<Product> decode(String text) => (jsonDecode(text) as List)
      .cast<Map<String, dynamic>>()
      .map((row) => _product(row))
      .toList();

  // Fixed demo prices in KZT, independent of current exchange rates.
  static Product _product(Map<String, dynamic> row, [Product? saved]) =>
      Product(
        id: row['id'] as int,
        name: saved?.family != null ? saved!.name : row['title'] as String,
        family: saved?.family ?? row['family'] as int?,
        storage: saved?.storage ?? row['storage'] as int?,
        photoId: saved?.photoId ?? row['photoId'] as int?,
        chip: saved?.chip ?? row['chip'] as String?,
        screen: saved?.screen ?? row['screen'] as String?,
        color: saved?.color ?? row['color'] as String?,
        season: saved?.season ?? row['season'] as String?,
        slug: row['category'] as String,
        price: ((row['price'] as num) * 500).round(),
        rating: (row['rating'] as num).toDouble(),
        stock: row['stock'] as int,
        brand: saved?.brand ?? row['brand'] as String?,
        sku: saved?.sku ?? row['sku'] as String?,
        images:
            saved?.images ??
            (row['images'] as List?)?.cast<String>() ??
            const [],
        ru: saved?.ru ?? row['ru'] as String?,
        kk: saved?.kk ?? row['kk'] as String?,
      );

  Future<Map<int, Product>> refresh() async {
    final response = await api.fetch();
    final rows = {for (final row in response.products) row['id']: row};
    return {
      for (final p in snapshot)
        if (p.id < 1000 && rows[p.id]?['category'] == p.slug)
          p.id: _product(rows[p.id]!, p),
    };
  }
}
