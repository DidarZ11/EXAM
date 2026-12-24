import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/generated/app_localizations.dart';
import 'preview_product.dart';

enum SortOrder {
  popular,
  cheap,
  expensive,
  rating;

  String label(AppLocalizations l) => switch (this) {
    popular => l.popular,
    cheap => l.cheaper,
    expensive => l.pricier,
    rating => l.rating,
  };
}

enum CatalogFilter {
  available,
  top,
  budget;

  bool accepts(Product p) => switch (this) {
    available => p.stock > 0,
    top => p.rating >= 4,
    budget => p.price <= 50000,
  };
}

class CatalogFilterState {
  const CatalogFilterState({
    required this.popular,
    required this.products,
    required this.sizes,
    required this.category,
    required this.query,
    required this.filters,
    required this.capacity,
    required this.order,
  });
  // The whole catalog in storefront order, before any filter.
  final List<Product> popular;
  final List<Product> products;
  final List<int> sizes;
  final Category? category;
  final String query;
  final Set<CatalogFilter> filters;
  final int? capacity;
  final SortOrder order;

  bool get isFiltered =>
      category != null ||
      query.isNotEmpty ||
      filters.isNotEmpty ||
      capacity != null;
}

class CatalogFilterCubit extends Cubit<CatalogFilterState> {
  CatalogFilterCubit(this._items, this._strings)
    : super(_apply(popularProducts(_items), _strings));
  List<Product> _items;
  // Search also matches translated category names.
  AppLocalizations _strings;

  void updateItems(List<Product> items) {
    if (isClosed || identical(items, _items)) return;
    _items = items;
    _refresh(popular: popularProducts(items));
  }

  void localize(AppLocalizations strings) {
    if (isClosed || strings.localeName == _strings.localeName) return;
    _strings = strings;
    _refresh();
  }

  void search(String query) => emit(
    _apply(
      state.popular,
      _strings,
      category: state.category,
      query: query,
      filters: state.filters,
      capacity: state.capacity,
      order: state.order,
    ),
  );

  void setFilters(Set<CatalogFilter> filters) => emit(
    _apply(
      state.popular,
      _strings,
      category: state.category,
      query: state.query,
      filters: filters,
      capacity: state.capacity,
      order: state.order,
    ),
  );

  void setCapacity(int? capacity) => emit(
    _apply(
      state.popular,
      _strings,
      category: state.category,
      query: state.query,
      filters: state.filters,
      capacity: capacity,
      order: state.order,
    ),
  );

  void sort(SortOrder order) => emit(
    _apply(
      state.popular,
      _strings,
      category: state.category,
      query: state.query,
      filters: state.filters,
      capacity: state.capacity,
      order: order,
    ),
  );

  // Clears search and filters but keeps the chosen sort order.
  void reset([Category? category]) => emit(
    _apply(state.popular, _strings, category: category, order: state.order),
  );

  void _refresh({List<Product>? popular}) => emit(
    _apply(
      popular ?? state.popular,
      _strings,
      category: state.category,
      query: state.query,
      filters: state.filters,
      capacity: state.capacity,
      order: state.order,
    ),
  );

  static CatalogFilterState _apply(
    List<Product> popular,
    AppLocalizations strings, {
    Category? category,
    String query = '',
    Set<CatalogFilter> filters = const {},
    int? capacity,
    SortOrder order = SortOrder.popular,
  }) {
    final matches = filterProducts(
      popular,
      category,
      query,
      order,
      strings,
    ).where((p) => filters.every((f) => f.accepts(p))).toList();
    return CatalogFilterState(
      popular: popular,
      products: capacity == null
          ? matches
          : matches.where((p) => p.storage == capacity).toList(),
      sizes: <int>{
        ?capacity,
        ...matches.map((p) => p.storage).whereType<int>(),
      }.toList()..sort(),
      category: category,
      query: query,
      filters: filters,
      capacity: capacity,
      order: order,
    );
  }
}

List<Product> filterProducts(
  List<Product> all,
  Category? category,
  String query,
  SortOrder sort,
  AppLocalizations l,
) {
  final q = query.trim().toLowerCase().split(RegExp(r'\s+'));
  final list = all
      .where(
        (p) =>
            (category == null || p.category == category) &&
            (q.first.isEmpty ||
                [
                      p.name,
                      p.sku,
                      p.brand,
                      p.chip,
                      p.screen,
                      p.color,
                      if (p.storage == 1024) '1024',
                      p.ru,
                      p.kk,
                      p.category.title(l),
                    ]
                    .whereType<String>()
                    .join(' ')
                    .toLowerCase()
                    .containsAllTerms(q)),
      )
      .toList();
  switch (sort) {
    case SortOrder.cheap:
      list.sort((a, b) => a.price.compareTo(b.price));
    case SortOrder.expensive:
      list.sort((a, b) => b.price.compareTo(a.price));
    case SortOrder.rating:
      list.sort((a, b) => b.rating.compareTo(a.rating));
    case SortOrder.popular:
      break;
  }
  return list;
}

List<Product> popularProducts(List<Product> all) {
  final list = all.toList();
  const picks = [
    106,
    174,
    1191,
    2014,
    101,
    2001,
    88,
    8,
    1177,
    14,
    2009,
    78,
    1149,
    2003,
    158,
    140,
    6,
    90,
    123,
  ];
  final rank = {for (final (i, id) in picks.indexed) id: i};
  // Rotate through categories instead of showing a whole page of one model.
  final counts = <String, int>{};
  for (final p in list) {
    if (rank.containsKey(p.id)) continue;
    final round = counts.update(p.slug, (n) => n + 1, ifAbsent: () => 0);
    rank[p.id] =
        picks.length + round * Category.values.length + p.category.index;
  }
  list.sort((a, b) => rank[a.id]!.compareTo(rank[b.id]!));
  return list;
}

extension on String {
  bool containsAllTerms(List<String> terms) => terms.every(contains);
}
