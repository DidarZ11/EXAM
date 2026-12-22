import 'package:material_ui/material_ui.dart';

import '../../../app/theme/nova_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/presentation/preview_product.dart';
import '../data/account_repository.dart';
import 'account_pages.dart';

class DemoCheckout extends StatefulWidget {
  const DemoCheckout(this.product, this.repo, {super.key});
  final Product product;
  final AccountRepository repo;
  @override
  State<DemoCheckout> createState() => _DemoCheckoutState();
}

class _DemoCheckoutState extends State<DemoCheckout> {
  bool busy = false, failed = false;
  String? receipt;

  Future<void> submit() async {
    if (busy || receipt != null) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final id = await widget.repo.buyDemo(widget.product);
      if (mounted) {
        setState(() {
          receipt = id;
          busy = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          failed = true;
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = widget.product;
    final theme = Theme.of(context);
    return PopScope(
      canPop: !busy,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      receipt == null ? l.demoPay : l.demoSuccess,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (!busy) const CloseButton(),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: NovaTheme.lime,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: DefaultTextStyle(
                  style: const TextStyle(
                    color: NovaTheme.ink,
                    fontWeight: FontWeight.w700,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            receipt == null
                                ? Icons.credit_card
                                : Icons.check_circle,
                            color: NovaTheme.ink,
                          ),
                          const Spacer(),
                          const Text(
                            'NOVA',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      Text(
                        priceLabel(p.price, l),
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        receipt == null
                            ? l.demoPay
                            : '${l.paidDemo} · ${orderNumber(receipt!)}',
                      ),
                    ],
                  ),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: p.photo(size: 56),
                title: Text(p.title(l)),
                subtitle: Text(p.category.title(l)),
              ),
              if (receipt == null) Text(l.demoNotice),
              if (failed)
                Text(
                  l.authFailed,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: busy
                    ? null
                    : receipt != null
                    ? () => Navigator.pop(context, true)
                    : submit,
                child: busy
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(receipt != null ? l.viewPurchase : l.demoConfirm),
              ),
              if (receipt != null)
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(l.continueShopping),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
