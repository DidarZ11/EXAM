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
        name: row['title'] as String,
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

  Future<List<Product>> refresh() async {
    final response = await api.fetch();
    final rows = {for (final row in response.products) row['id']: row};
    if (rows.isEmpty) return [];
    return [
      for (final p in snapshot)
        if (p.id < 1000 && rows[p.id]?['category'] == p.slug)
          _product(rows[p.id]!, p)
        else
          p,
    ];
  }
}
