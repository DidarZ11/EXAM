import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/nova_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/presentation/preview_product.dart';
import '../data/account_repository.dart';

String orderNumber(String id) => '#${id.substring(0, 8).toUpperCase()}';

class RecipientPage extends StatefulWidget {
  const RecipientPage({
    required this.repo,
    required this.initial,
    this.cart,
    super.key,
  });
  final AccountRepository repo;
  final Recipient initial;
  final Map<Product, int>? cart;
  @override
  State<RecipientPage> createState() => _RecipientPageState();
}

class _RecipientPageState extends State<RecipientPage> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.initial.name);
  late final city = TextEditingController(text: widget.initial.city);
  bool busy = false;
  String? error;
  @override
  void dispose() {
    name.dispose();
    city.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    final person = (name: name.text.trim(), city: city.text.trim());
    try {
      final cart = widget.cart;
      if (cart == null) {
        await widget.repo.save(person);
        if (mounted) Navigator.pop(context, 'saved');
      } else {
        final id = await widget.repo.place(person, cart);
        if (mounted) Navigator.pop(context, id);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e is CartChanged ? l.changed : l.authFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cart = widget.cart;
    Widget field(TextEditingController c, String title, IconData icon) =>
        TextFormField(
          controller: c,
          enabled: !busy,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: title,
            prefixIcon: Icon(icon),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          ),
          validator: (value) {
            final n = value?.trim().length ?? 0;
            return n < 2 || n > 60 ? l.fieldLength : null;
          },
        );
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(cart == null ? l.editProfile : l.checkout),
          automaticallyImplyLeading: !busy,
        ),
        body: SafeArea(
          child: Form(
            key: form,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (cart != null) ...[
                  Text(
                    l.orderSummary,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  for (final e in cart.entries)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: e.key.photo(size: 52),
                      title: Text(e.key.title(l)),
                      subtitle: Text(
                        '${e.value} × ${priceLabel(e.key.price, l)}',
                      ),
                      trailing: Text(priceLabel(e.value * e.key.price, l)),
                    ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.total),
                    trailing: Text(
                      priceLabel(
                        cart.entries.fold<int>(
                          0,
                          (a, e) => a + e.key.price * e.value,
                        ),
                        l,
                      ),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l.recipient,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
                const SizedBox(height: 18),
                field(name, l.name, Icons.person_outline),
                const SizedBox(height: 16),
                field(city, l.city, Icons.location_on_outlined),
                if (cart != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 18),
                    child: Text(l.demoOrder),
                  ),
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: busy ? null : save,
                  child: busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(),
                        )
                      : Text(cart == null ? l.save : l.confirmOrder),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class OrdersPage extends StatefulWidget {
  const OrdersPage(this.repo, this.products, {super.key});
  final AccountRepository repo;
  final Map<int, Product> products;
  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  late Stream<List<Order>> stream = widget.repo.history();
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.purchases)),
      body: SafeArea(
        child: StreamBuilder<List<Order>>(
          stream: stream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: TextButton(
                  onPressed: () =>
                      setState(() => stream = widget.repo.history()),
                  child: Text(l.retry),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final orders = snapshot.data!;
            if (orders.isEmpty) return Center(child: Text(l.emptyOrders));
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              itemBuilder: (context, i) {
                final o = orders[i];
                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: ExpansionTile(
                    key: PageStorageKey(o.id),
                    initiallyExpanded: i == 0,
                    leading: const CircleAvatar(
                      backgroundColor: NovaTheme.lime,
                      child: Icon(
                        Icons.receipt_long_outlined,
                        color: NovaTheme.ink,
                      ),
                    ),
                    title: Text(
                      '${orderNumber(o.id)} · ${o.demo ? l.paidDemo : l.placed}',
                    ),
                    subtitle: Text(
                      '${DateFormat.yMMMd(l.localeName).add_Hm().format(o.date)}\n${priceLabel(o.total, l)}',
                    ),
                    children: [
                      for (final item in o.items)
                        ListTile(
                          leading: widget.products[item.id]?.photo(size: 48),
                          title: Text(
                            widget.products[item.id]?.title(l) ?? item.title,
                          ),
                          subtitle: Text(
                            '${item.quantity} × ${priceLabel(item.price, l)}',
                          ),
                        ),
                      if (!o.demo)
                        ListTile(
                          leading: const Icon(Icons.person_outline),
                          title: Text(o.recipient.name),
                          subtitle: Text(o.recipient.city),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
