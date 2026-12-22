import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/nova_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/presentation/preview_product.dart';
import '../../catalog/presentation/basket_cubit.dart';

import '../../catalog/presentation/catalog_cubit.dart';

typedef PickProduct = void Function(Product);

class ProductGrid extends StatelessWidget {
  const ProductGrid(
    this.products,
    this.open, {
    this.bought = const {},
    super.key,
  });
  final Set<int> bought;
  final List<Product> products;
  final PickProduct open;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final cart = context.select((BasketCubit c) => c.state.cart);
    return SliverLayoutBuilder(
      builder: (context, box) {
        final columns = (box.crossAxisExtent / 168).round().clamp(2, 5);
        final width = (box.crossAxisExtent - 12 * (columns - 1)) / columns;
        return SliverGrid.builder(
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
                        if (bought.contains(p.id))
                          Positioned(
                            top: 10,
                            left: 7,
                            right: 50,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: NovaTheme.lime,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  l.bought,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: NovaTheme.ink,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        Positioned(top: 4, right: 4, child: LikeButton(p)),
                        Positioned(
                          bottom: 6,
                          right: 6,
                          child: IconButton.filled(
                            tooltip: inCart || p.stock == 0 ? l.details : l.add,
                            style: IconButton.styleFrom(
                              backgroundColor: inCart
                                  ? NovaTheme.lime
                                  : NovaTheme.ink,
                              foregroundColor: inCart
                                  ? NovaTheme.ink
                                  : Colors.white,
                            ),
                            onPressed: () {
                              if (inCart || p.stock == 0) {
                                open(p);
                              } else {
                                context.read<BasketCubit>().quantity(p, 1);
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
  final Product p;
  @override
  Widget build(BuildContext context) {
    final liked = context.select((BasketCubit c) => c.state.likes.contains(p));
    return IconButton(
      tooltip: AppLocalizations.of(context).favorites,
      style: IconButton.styleFrom(
        backgroundColor: Theme.of(context).colorScheme.surface,
      ),
      onPressed: () => context.read<BasketCubit>().toggle(p),
      icon: AnimatedSwitcher(
        duration: Duration(
          milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 340,
        ),
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: Tween<double>(begin: .55, end: 1).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          ),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: Icon(
          liked ? Icons.favorite : Icons.favorite_border,
          key: ValueKey(liked),
          color: liked ? const Color(0xffe94759) : null,
          size: 21,
        ),
      ),
    );
  }
}

class Spotlight extends StatelessWidget {
  const Spotlight(this.open, {super.key});
  final PickProduct open;

  @override
  Widget build(BuildContext context) {
    final p = context.read<CatalogCubit>().repository.snapshot.firstWhere(
      (p) => p.id == 101,
    );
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

class CartRow extends StatelessWidget {
  const CartRow(this.product, this.quantity, {super.key});
  final Product product;
  final int quantity;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cubit = context.read<BasketCubit>();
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
                    onPressed: quantity >= 99 || quantity >= product.stock
                        ? null
                        : () => cubit.quantity(product, quantity + 1),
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
