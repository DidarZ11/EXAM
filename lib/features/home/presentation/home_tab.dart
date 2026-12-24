import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/presentation/basket_cubit.dart';
import '../../catalog/presentation/catalog_filter_cubit.dart';
import '../../catalog/presentation/preview_product.dart';
import 'catalog_controls.dart';
import 'store_widgets.dart';
import 'tab_page.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({
    required this.search,
    required this.catalog,
    required this.open,
    required this.state,
    required this.purchased,
    required this.purchasedIds,
    super.key,
  });
  final VoidCallback search;
  final OpenCatalog catalog;
  final PickProduct open;
  final BasketState state;
  final List<Product> purchased;
  final Set<int> purchasedIds;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final picks = context.select((CatalogFilterCubit c) => c.state.popular);
    final preferred = {
      for (final p in [...state.likes, ...purchased]) p.slug,
    };
    final suggestions = picks
        .where(
          (p) =>
              preferred.contains(p.slug) &&
              !purchasedIds.contains(p.id) &&
              !state.likes.contains(p) &&
              p.stock > 0,
        )
        .take(8)
        .toList();
    return TabPage(0, [
      StoreSearch(onTap: search),
      const SizedBox(height: 16),
      Spotlight(open),
      const SizedBox(height: 12),
      CategoryGallery(catalog),
      if (suggestions.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text(
          l.forYou,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        SizedBox(
          height: 160,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: suggestions.length,
            separatorBuilder: (_, i) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final item = suggestions[i];
              return SizedBox(
                width: 130,
                child: InkWell(
                  onTap: () => open(item),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Center(child: item.photo(size: 104))),
                      Text(
                        item.title(l),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      FittedBox(
                        child: Text(
                          priceLabel(item.price, l),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              l.allProducts,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                letterSpacing: -.6,
              ),
            ),
          ),
          TextButton(
            onPressed: () => catalog(),
            child: Row(
              children: [
                Text(picks.length.toString()),
                const Icon(Icons.arrow_forward, size: 16),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      ProductGrid(picks, open, bought: purchasedIds),
    ]);
  }
}
