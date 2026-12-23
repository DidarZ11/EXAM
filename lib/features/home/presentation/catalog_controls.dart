import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/nova_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/presentation/preview_product.dart';

const languages = {'ru': 'Русский', 'kk': 'Қазақша', 'en': 'English'};

Future<void> pickLanguage(BuildContext context) async {
  final code = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final lang in languages.entries)
            ListTile(
              title: Text(lang.value),
              trailing: lang.key == AppLocalizations.of(sheet).localeName
                  ? const Icon(Icons.check)
                  : null,
              onTap: () => Navigator.pop(sheet, lang.key),
            ),
        ],
      ),
    ),
  );
  if (context.mounted && code != null) {
    await context.read<SettingsCubit>().language(code);
  }
}

class CategoryGallery extends StatelessWidget {
  const CategoryGallery(this.choose, {this.active, super.key});
  final ValueChanged<Category?> choose;
  final Category? active;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    Widget tile(Category c, VoidCallback tap) => Material(
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(18),
      color: c == active ? NovaTheme.lime : colors.surfaceContainerLow,
      child: InkWell(
        onTap: tap,
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 5, 8, 1),
                child: Image.asset(productAsset(c.cover), fit: BoxFit.contain),
              ),
            ),
            SizedBox(
              height: 38,
              child: Center(
                child: Text(
                  c.title(l),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: c == active ? NovaTheme.ink : colors.onSurface,
                    fontSize: 12,
                    height: 1.1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    void showCategories() {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (sheet) => FractionallySizedBox(
          heightFactor: .86,
          child: SafeArea(
            child: Column(
              children: [
                ListTile(
                  leading: const CloseButton(),
                  title: Text(
                    l.categories,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                  trailing: TextButton(
                    onPressed: () {
                      Navigator.pop(sheet);
                      choose(null);
                    },
                    child: Text(l.all),
                  ),
                ),
                Expanded(
                  child: GridView.extent(
                    maxCrossAxisExtent: 145,
                    childAspectRatio: .87,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    padding: const EdgeInsets.all(14),
                    children: [
                      for (final c in Category.values)
                        tile(c, () {
                          Navigator.pop(sheet);
                          choose(c);
                        }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l.categories,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 21,
                ),
              ),
            ),
            TextButton(
              onPressed: showCategories,
              child: Text('${l.all}  ${Category.values.length} →'),
            ),
          ],
        ),
        SizedBox(
          height: 108,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: Category.values.length,
            separatorBuilder: (_, index) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final c = Category.values[i];
              return SizedBox(width: 98, child: tile(c, () => choose(c)));
            },
          ),
        ),
      ],
    );
  }
}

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

String capacityLabel(int value, AppLocalizations l) =>
    value == 1024 ? '1 ${l.tbUnit}' : '$value ${l.gbUnit}';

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

class QuickFilters extends StatelessWidget {
  const QuickFilters(this.active, this.onChange, {super.key});
  final Set<CatalogFilter> active;
  final ValueChanged<Set<CatalogFilter>> onChange;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final labels = {
      CatalogFilter.available: l.stock,
      CatalogFilter.top: '★ 4.0+',
      CatalogFilter.budget: '≤ ${priceLabel(50000, l)}',
    };
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          if (active.isNotEmpty)
            IconButton(
              tooltip: l.clearSearch,
              onPressed: () => onChange({}),
              icon: const Icon(Icons.close),
            ),
          for (final e in labels.entries)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                selected: active.contains(e.key),
                label: Text(e.value),
                shape: const StadiumBorder(),
                onSelected: (yes) {
                  final next = {...active};
                  if (yes) {
                    next.add(e.key);
                  } else {
                    next.remove(e.key);
                  }
                  onChange(next);
                },
              ),
            ),
        ],
      ),
    );
  }
}
