import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../app/theme/nova_theme.dart';
import '../../catalog/presentation/basket_cubit.dart';
import '../../catalog/presentation/preview_product.dart';
import 'store_widgets.dart';
import 'catalog_controls.dart';
import 'product_reviews.dart';
import '../../catalog/data/review_repository.dart';

class ProductDetails extends StatefulWidget {
  const ProductDetails(
    this.initial,
    this.catalog, {
    required this.canBuy,
    this.reviews,
    super.key,
  });
  final bool canBuy;
  final ReviewRepository? reviews;
  final Product initial;
  final List<Product> catalog;
  @override
  State<ProductDetails> createState() => _ProductDetailsState();
}

class _ProductDetailsState extends State<ProductDetails> {
  late Product p = widget.initial;
  int photo = 0;
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final inCart = context.select(
      (BasketCubit c) => c.state.cart.containsKey(p),
    );
    final variants = p.family == null
        ? <Product>[]
        : widget.catalog.where((item) => item.family == p.family).toList();
    final sizes = variants.map((item) => item.storage!).toSet().toList()
      ..sort();
    final shades = variants
        .map((item) => item.color!)
        .where((s) => s.isNotEmpty)
        .toSet();
    void choose(Product item) => setState(() {
      p = item;
      photo = 0;
    });
    final related = widget.catalog
        .where((other) => other.reviewId != p.reviewId && other.slug == p.slug)
        .take(6);
    final count = p.images.isEmpty ? 1 : p.images.length;
    Widget spec(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(p.category.title(l)),
        actions: [LikeButton(p), const SizedBox(width: 10)],
      ),
      body: ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
        children: [
          Container(
            height: 275,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Stack(
              children: [
                PageView.builder(
                  key: ValueKey(p.id),
                  itemCount: count,
                  onPageChanged: (i) => setState(() => photo = i),
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    child: InteractiveViewer(
                      maxScale: 3,
                      panEnabled: false,
                      child: i == 0
                          ? p.photo()
                          : Image.network(
                              p.images[i],
                              fit: BoxFit.contain,
                              errorBuilder: (_, e, s) => p.photo(),
                              loadingBuilder: (_, child, progress) =>
                                  progress == null
                                  ? child
                                  : const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                            ),
                    ),
                  ),
                ),
                if (count > 1)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 13,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (int i = 0; i < count; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.all(3),
                            width: i == photo ? 20 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: i == photo
                                  ? colors.primary
                                  : colors.outlineVariant,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            p.title(l),
            style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: NovaTheme.lime,
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                child: Text(
                  '★ ${p.rating.toStringAsFixed(1)} · ${l.sourceRating}',
                  style: const TextStyle(
                    color: NovaTheme.ink,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(p.stock == 0 ? l.outOfStock : '${l.stock} · ${p.stock}'),
            ],
          ),
          if (variants.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              l.storageLabel,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final size in sizes)
                  ChoiceChip(
                    label: Text(capacityLabel(size, l)),
                    selected: p.storage == size,
                    onSelected: (_) => choose(
                      variants.firstWhere(
                        (item) => item.storage == size && item.color == p.color,
                      ),
                    ),
                  ),
              ],
            ),
            if (shades.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                l.colorLabel,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final shade in shades)
                    ChoiceChip(
                      label: Text(shade),
                      selected: p.color == shade,
                      onSelected: (_) => choose(
                        variants.firstWhere(
                          (item) =>
                              item.color == shade && item.storage == p.storage,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
          const SizedBox(height: 22),
          Text(
            l.specifications,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (p.brand != null) spec(l.brand, p.brand!),
          if (p.chip != null) spec(l.chipLabel, p.chip!),
          if (p.screen != null) spec(l.screenLabel, p.screen!),
          if (p.storage != null)
            spec(l.storageLabel, capacityLabel(p.storage!, l)),
          if (p.color?.isNotEmpty == true)
            spec(
              l.colorLabel,
              p.family != null
                  ? p.color!
                  : l.localeName == 'en'
                  ? p.color!
                  : p.title(l).split(' · ').last,
            ),
          if (p.season != null)
            spec(l.seasonLabel, switch (p.season) {
              'Summer' => l.summerSeason,
              'Spring' => l.springSeason,
              'Winter' => l.winterSeason,
              _ => l.fallSeason,
            }),
          spec(l.categoryLabel, p.category.title(l)),
          spec(l.sku, p.sku ?? p.id.toString()),
          if (widget.reviews != null)
            ProductReviews(
              widget.reviews!,
              p.reviewId,
              key: ValueKey(p.reviewId),
            ),
          if (related.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(l.moreLike, style: Theme.of(context).textTheme.titleMedium),
            SizedBox(
              height: 110 + MediaQuery.textScalerOf(context).scale(46),
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final other in related)
                    SizedBox(
                      width: 125,
                      child: InkWell(
                        onTap: () {
                          scroll.jumpTo(0);
                          setState(() {
                            p = other;
                            photo = 0;
                          });
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: other.photo(size: 105)),
                            Text(
                              other.title(l),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              priceLabel(other.price, l),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        priceLabel(p.price, l),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: !inCart && p.stock == 0
                          ? null
                          : () {
                              if (!inCart) {
                                context.read<BasketCubit>().quantity(p, 1);
                              }
                              Navigator.pop(context, true);
                            },
                      child: Text(
                        inCart ? l.openCart : l.add,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: NovaTheme.lime,
                    foregroundColor: NovaTheme.ink,
                  ),
                  icon: const Icon(Icons.credit_card),
                  onPressed: p.stock == 0
                      ? null
                      : () => Navigator.pop(context, p),
                  label: Text(
                    p.stock == 0
                        ? l.outOfStock
                        : widget.canBuy
                        ? l.buyDemo
                        : l.demoSignin,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
