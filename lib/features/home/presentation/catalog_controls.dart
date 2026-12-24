import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/nova_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/presentation/catalog_filter_cubit.dart';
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

String capacityLabel(int value, AppLocalizations l) =>
    value == 1024 ? '1 ${l.tbUnit}' : '$value ${l.gbUnit}';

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
