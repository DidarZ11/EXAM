import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/presentation/catalog_cubit.dart';
import '../../catalog/presentation/catalog_filter_cubit.dart';
import '../../catalog/presentation/preview_product.dart';
import 'catalog_controls.dart';
import 'store_widgets.dart';
import 'tab_page.dart';

class CatalogTab extends StatelessWidget {
  const CatalogTab({
    required this.query,
    required this.focus,
    required this.results,
    required this.catalog,
    required this.open,
    required this.purchasedIds,
    super.key,
  });
  final TextEditingController query;
  final FocusNode focus;
  final ScrollController results;
  final OpenCatalog catalog;
  final PickProduct open;
  final Set<int> purchasedIds;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final data = context.watch<CatalogCubit>().state;
    final filter = context.read<CatalogFilterCubit>();
    final state = context.watch<CatalogFilterCubit>().state;
    final CatalogFilterState(
      :category,
      :filters,
      :capacity,
      :order,
      :products,
      :sizes,
    ) = state;
    return TabPage(
      1,
      [
        StoreSearch(
          controller: query,
          focus: focus,
          onChanged: (value) {
            results.jumpTo(0);
            filter.search(value);
          },
          onClear: state.query.isEmpty ? null : () => catalog(category),
        ),
        const SizedBox(height: 10),
        if (state.query.isEmpty && category == null) CategoryGallery(catalog),
        QuickFilters(filters, (value) {
          results.jumpTo(0);
          filter.setFilters(value);
        }),
        if (capacity != null ||
            (sizes.isNotEmpty &&
                (category == Category.smartphones ||
                    state.query.trim().isNotEmpty)))
          Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(l.storageLabel),
              for (final size in sizes)
                FilterChip(
                  showCheckmark: false,
                  label: Text(capacityLabel(size, l)),
                  selected: size == capacity,
                  onSelected: (yes) => filter.setCapacity(yes ? size : null),
                ),
            ],
          ),
        if (data.status == CatalogStatus.loading)
          const LinearProgressIndicator()
        else if (data.status != CatalogStatus.ready)
          Row(
            children: [
              Expanded(
                child: Text(
                  data.status == CatalogStatus.empty
                      ? l.noCatalogUpdates
                      : l.offline,
                ),
              ),
              TextButton(
                onPressed: context.read<CatalogCubit>().refresh,
                child: Text(l.retry),
              ),
            ],
          ),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${category?.title(l) ?? l.items} · ${products.length}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  if (data.checked > 0 &&
                      category == null &&
                      products.length == data.items.length)
                    Text(
                      l.checkedProducts(data.checked),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            if (data.status == CatalogStatus.ready)
              IconButton(
                tooltip: l.refreshCatalog,
                onPressed: context.read<CatalogCubit>().refresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
            if (category != null)
              IconButton(
                tooltip: l.seeAll,
                onPressed: () => catalog(),
                icon: const Icon(Icons.close),
              ),
            PopupMenuButton<SortOrder>(
              tooltip: l.sort,
              initialValue: order,
              onSelected: (value) {
                results.jumpTo(0);
                filter.sort(value);
              },
              itemBuilder: (_) => [
                for (final value in SortOrder.values)
                  PopupMenuItem(value: value, child: Text(value.label(l))),
              ],
              icon: const Icon(Icons.sort_rounded),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (products.isEmpty)
          EmptyTab(Icons.search_off, l.noResults, l.clearSearch, catalog)
        else
          ProductGrid(products, open, bought: purchasedIds),
      ],
      controller: results,
      onRefresh: context.read<CatalogCubit>().refresh,
    );
  }
}
