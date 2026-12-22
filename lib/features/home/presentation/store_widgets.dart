import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/nova_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/presentation/preview_product.dart';
import '../../catalog/presentation/preview_cubit.dart';

typedef PickProduct = void Function(PreviewProduct);

class ProductGrid extends StatelessWidget {
  const ProductGrid(this.products, this.open, {super.key});
  final List<PreviewProduct> products;
  final PickProduct open;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final cart = context.select((PreviewCubit c) => c.state.cart);
    return LayoutBuilder(
      builder: (context, box) {
        final columns = (box.maxWidth / 168).round().clamp(2, 5);
        final width = (box.maxWidth - 12 * (columns - 1)) / columns;
        return GridView.builder(
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 16,
            mainAxisExtent:
                width + 14 + MediaQuery.textScalerOf(context).scale(48),
          ),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final p = products[index];
            final inCart = cart.containsKey(p);
            return InkWell(
              onTap: () => open(p),
              borderRadius: BorderRadius.circular(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: p.photo(),
                          ),
                        ),
                        Positioned(top: 4, right: 4, child: LikeButton(p)),
                        Positioned(
                          bottom: 6,
                          right: 6,
                          child: IconButton.filled(
                            tooltip: inCart ? l.openCart : l.add,
                            style: IconButton.styleFrom(
                              backgroundColor: inCart
                                  ? NovaTheme.lime
                                  : NovaTheme.ink,
                              foregroundColor: inCart
                                  ? NovaTheme.ink
                                  : Colors.white,
                            ),
                            onPressed: () {
                              if (inCart) {
                                open(p);
                              } else {
                                context.read<PreviewCubit>().quantity(p, 1);
                              }
                            },
                            icon: Icon(
                              inCart ? Icons.check : Icons.add,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    priceLabel(p.price, l),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    p.title(l),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class LikeButton extends StatelessWidget {
  const LikeButton(this.p, {super.key});
  final PreviewProduct p;
  @override
  Widget build(BuildContext context) {
    final liked = context.select((PreviewCubit c) => c.state.likes.contains(p));
    return IconButton(
      tooltip: AppLocalizations.of(context).favorites,
      style: IconButton.styleFrom(
        backgroundColor: Theme.of(context).colorScheme.surface,
      ),
      onPressed: () => context.read<PreviewCubit>().toggle(p),
      icon: Icon(
        liked ? Icons.favorite : Icons.favorite_border,
        color: liked ? const Color(0xffe94759) : null,
        size: 21,
      ),
    );
  }
}

class Spotlight extends StatelessWidget {
  const Spotlight(this.open, {super.key});
  final PickProduct open;

  @override
  Widget build(BuildContext context) {
    const p = PreviewProduct.max;
    final l = AppLocalizations.of(context);
    return Material(
      color: NovaTheme.lime,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => open(p),
        child: Stack(
          children: [
            Positioned.fill(
              child: Align(
                alignment: const Alignment(1.2, 0),
                child: FractionallySizedBox(
                  widthFactor: .56,
                  child: Transform.rotate(
                    angle: -.21,
                    child: Transform.scale(scale: 1.12, child: p.photo()),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(21, 20, 16, 18),
              child: FractionallySizedBox(
                widthFactor: .55,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.deal.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 11,
                        color: NovaTheme.ink,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const FittedBox(
                      child: Text(
                        'AirPods\nMax',
                        style: TextStyle(
                          fontSize: 34,
                          height: .98,
                          letterSpacing: -1.4,
                          fontWeight: FontWeight.w900,
                          color: NovaTheme.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      decoration: BoxDecoration(
                        color: NovaTheme.ink,
                        borderRadius: BorderRadius.circular(32),
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 15,
                      ),
                      child: FittedBox(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l.details,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Icon(
                              Icons.arrow_forward,
                              size: 17,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CategoryStrip extends StatelessWidget {
  const CategoryStrip(this.choose, {this.selected, super.key});
  final Category? selected;
  final ValueChanged<Category?> choose;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final category in [null, ...Category.values])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                showCheckmark: false,
                side: BorderSide.none,
                shape: const StadiumBorder(),
                backgroundColor: colors.surfaceContainerLow,
                selectedColor: colors.onSurface,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: category == selected
                      ? colors.surface
                      : colors.onSurface,
                ),
                avatar: Icon(
                  category?.icon ?? Icons.grid_view_rounded,
                  size: 17,
                  color: category == selected
                      ? colors.surface
                      : colors.onSurface,
                ),
                label: Text(category?.title(l) ?? l.all),
                selected: category == selected,
                onSelected: (_) => choose(category),
              ),
            ),
        ],
      ),
    );
  }
}

class CartRow extends StatelessWidget {
  const CartRow(this.product, this.quantity, {super.key});
  final PreviewProduct product;
  final int quantity;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cubit = context.read<PreviewCubit>();
    return Row(
      children: [
        product.photo(size: 82),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.title(l),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(priceLabel(product.price * quantity, l)),
              Row(
                children: [
                  IconButton(
                    tooltip: quantity == 1 ? l.remove : '−',
                    onPressed: () => cubit.quantity(product, quantity - 1),
                    icon: Icon(
                      quantity == 1 ? Icons.delete_outline : Icons.remove,
                    ),
                  ),
                  Text('$quantity'),
                  IconButton(
                    tooltip: '+',
                    onPressed: () => cubit.quantity(product, quantity + 1),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
