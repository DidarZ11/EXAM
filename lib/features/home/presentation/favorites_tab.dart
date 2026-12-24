import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../account/data/account_repository.dart';
import '../../auth/presentation/auth_cubit.dart';
import '../../catalog/presentation/basket_cubit.dart';
import '../../catalog/presentation/preview_product.dart';
import 'store_widgets.dart';
import 'tab_page.dart';

class FavoritesTab extends StatelessWidget {
  const FavoritesTab({
    required this.signedIn,
    required this.state,
    required this.snapshot,
    required this.purchased,
    required this.purchasedIds,
    required this.showPurchases,
    required this.onShowPurchases,
    required this.orders,
    required this.catalog,
    required this.open,
    super.key,
  });
  final bool signedIn;
  final BasketState state;
  final AsyncSnapshot<List<Order>> snapshot;
  final List<Product> purchased;
  final Set<int> purchasedIds;
  final bool showPurchases;
  final ValueChanged<bool> onShowPurchases;
  final VoidCallback orders;
  final OpenCatalog catalog;
  final PickProduct open;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final auth = context.watch<AuthCubit>().state;
    return TabPage(2, [
      if (signedIn) ...[
        Row(
          children: [
            Icon(
              state.sync == SyncStatus.synced
                  ? Icons.cloud_done_outlined
                  : Icons.cloud_queue,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                auth.account!.email,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: false,
              label: Text('${l.favorites} · ${state.likes.length}'),
            ),
            ButtonSegment(
              value: true,
              label: Text('${l.bought} · ${purchased.length}'),
            ),
          ],
          selected: {showPurchases},
          onSelectionChanged: (v) => onShowPurchases(v.single),
        ),
        const SizedBox(height: 10),
        if (showPurchases)
          TextButton.icon(
            onPressed: orders,
            icon: const Icon(Icons.receipt_long_outlined),
            label: Text(l.orders),
          )
        else
          const SyncNote(),
        const SizedBox(height: 12),
      ],
      if (showPurchases && snapshot.hasError)
        Text(l.syncError)
      else if (showPurchases && !snapshot.hasData)
        const LinearProgressIndicator()
      else if (showPurchases && purchased.isEmpty)
        EmptyTab(
          Icons.receipt_long_outlined,
          l.emptyOrders,
          l.toCatalog,
          catalog,
        )
      else if (!showPurchases && state.likes.isEmpty)
        EmptyTab(Icons.favorite_border, l.emptyLikes, l.toCatalog, catalog)
      else
        ProductGrid(
          showPurchases ? purchased : state.likes.toList(),
          open,
          bought: purchasedIds,
        ),
    ]);
  }
}
