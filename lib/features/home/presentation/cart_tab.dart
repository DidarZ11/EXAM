import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/firebase_services.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/auth_cubit.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../catalog/presentation/basket_cubit.dart';
import '../../catalog/presentation/preview_product.dart';
import 'store_widgets.dart';
import 'tab_page.dart';

class CartTab extends StatelessWidget {
  const CartTab({
    required this.signedIn,
    required this.state,
    required this.checkout,
    required this.catalog,
    super.key,
  });
  final bool signedIn;
  final BasketState state;
  final VoidCallback checkout;
  final OpenCatalog catalog;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final auth = context.watch<AuthCubit>().state;
    return TabPage(3, [
      if (state.cart.isEmpty)
        EmptyTab(Icons.shopping_bag_outlined, l.emptyCart, l.toCatalog, catalog)
      else ...[
        for (final e in state.cart.entries) CartRow(e.key, e.value),
        const Divider(height: 36),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text(l.total, style: const TextStyle(fontSize: 20)),
            Text(
              priceLabel(state.total, l),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (signedIn) ...[
          FilledButton.icon(
            onPressed:
                state.sync != SyncStatus.synced ||
                    state.cart.entries.any((e) => e.value > e.key.stock)
                ? null
                : checkout,
            icon: const Icon(Icons.shopping_bag_outlined),
            label: Text(l.checkout),
          ),
          if (state.cart.entries.any((e) => e.value > e.key.stock))
            Text(l.orderLimit),
        ] else if (auth.account == null && FirebaseServices.syncEnabled)
          FilledButton(
            onPressed: () => AuthScreen.open(context),
            child: Text(l.signInOrder),
          ),
        const SizedBox(height: 12),
        const SyncNote(),
      ],
    ]);
  }
}
