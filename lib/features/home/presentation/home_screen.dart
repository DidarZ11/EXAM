import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/nova_theme.dart';
import '../../../core/config/app_config.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/presentation/preview_product.dart';
import '../../catalog/presentation/preview_cubit.dart';
import 'store_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => PreviewCubit(), child: const _Store());
}

class _Store extends StatefulWidget {
  const _Store();
  @override
  State<_Store> createState() => _StoreState();
}

class _StoreState extends State<_Store> {
  int tab = 0;
  Category? category;
  final query = TextEditingController();
  final focus = FocusNode();
  final results = ScrollController();

  @override
  void dispose() {
    query.dispose();
    focus.dispose();
    results.dispose();
    super.dispose();
  }

  void select(int index) {
    focus.unfocus();
    setState(() => tab = index);
  }

  void catalog([Category? filter]) {
    query.clear();
    category = filter;
    if (results.hasClients) results.jumpTo(0);
    select(1);
  }

  void open(PreviewProduct product) {
    final cubit = context.read<PreviewCubit>();
    final l = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => BlocProvider.value(
        value: cubit,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                alignment: Alignment.topRight,
                children: [
                  Center(child: product.photo(size: 230)),
                  LikeButton(product),
                ],
              ),
              Text(product.category.title(l)),
              Text(
                product.title(l),
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                priceLabel(product.price, l),
                style: const TextStyle(fontSize: 20),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  if (!cubit.state.cart.containsKey(product)) {
                    cubit.quantity(product, 1);
                  }
                  Navigator.pop(sheet);
                  select(3);
                },
                child: Text(
                  cubit.state.cart.containsKey(product) ? l.openCart : l.add,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final state = context.watch<PreviewCubit>().state;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final labels = [l.home, l.catalog, l.favorites, l.cart, l.profile];
    const icons = [
      Icons.home_outlined,
      Icons.grid_view_rounded,
      Icons.favorite_border,
      Icons.shopping_bag_outlined,
      Icons.person_outline,
    ];
    final products = PreviewProduct.values
        .where(
          (p) =>
              (category == null || category == p.category) &&
              p
                  .title(l)
                  .toLowerCase()
                  .contains(query.text.trim().toLowerCase()),
        )
        .toList();

    Widget page(int id, List<Widget> children) => ListView(
      key: PageStorageKey(id),
      primary: false,
      controller: id == 1 ? results : null,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: children,
    );

    Widget empty(IconData icon, String title) => Padding(
      padding: const EdgeInsets.only(top: 72),
      child: Column(
        children: [
          Icon(icon, size: 56),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => catalog(),
            child: Text(tab == 1 ? l.clearSearch : l.toCatalog),
          ),
        ],
      ),
    );

    Widget search(bool editable) => TextField(
      readOnly: !editable,
      controller: editable ? query : null,
      focusNode: editable ? focus : null,
      onTap: editable
          ? null
          : () {
              catalog();
              focus.requestFocus();
            },
      onChanged: (_) {
        results.jumpTo(0);
        setState(() {});
      },
      decoration: InputDecoration(
        hintText: l.search,
        filled: true,
        fillColor: colors.surfaceContainerLow,
        prefixIcon: const Icon(Icons.search),
        suffixIcon: editable && query.text.isNotEmpty
            ? IconButton(
                onPressed: () => catalog(category),
                tooltip: l.clearSearch,
                icon: const Icon(Icons.close),
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        toolbarHeight: 68,
        titleSpacing: 18,
        title: tab == 0
            ? Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: NovaTheme.lime,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.local_mall_outlined,
                      color: NovaTheme.ink,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Text(
                    AppConfig.name,
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1.2,
                    ),
                  ),
                ],
              )
            : Text(
                labels[tab],
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
        actions: [
          IconButton(
            tooltip: dark ? l.light : l.dark,
            onPressed: () => context.read<ThemeCubit>().setDark(!dark),
            icon: Icon(
              dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: IndexedStack(
          index: tab,
          children: [
            page(0, [
              search(false),
              const SizedBox(height: 16),
              Spotlight(open),
              const SizedBox(height: 12),
              CategoryStrip(catalog),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      l.popular,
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
                        Text(l.all),
                        const Icon(Icons.arrow_forward, size: 16),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ProductGrid(PreviewProduct.values, open),
            ]),
            page(1, [
              search(true),
              const SizedBox(height: 10),
              CategoryStrip(catalog, selected: category),
              const SizedBox(height: 14),
              if (products.isEmpty)
                empty(Icons.search_off, l.noResults)
              else
                ProductGrid(products, open),
            ]),
            page(2, [
              if (state.likes.isEmpty)
                empty(Icons.favorite_border, l.emptyLikes)
              else
                ProductGrid(state.likes.toList(), open),
            ]),
            page(3, [
              if (state.cart.isEmpty)
                empty(Icons.shopping_bag_outlined, l.emptyCart)
              else ...[
                for (final e in state.cart.entries) CartRow(e.key, e.value),
                const Divider(height: 36),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text(l.total, style: const TextStyle(fontSize: 20)),
                    Text(
                      priceLabel(state.total, l),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(l.preview),
              ],
            ]),
            page(4, [
              const SizedBox(height: 24),
              const CircleAvatar(
                radius: 40,
                backgroundColor: NovaTheme.lime,
                child: Icon(
                  Icons.person_outline,
                  color: NovaTheme.ink,
                  size: 42,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l.guest,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 28),
              for (final id in [2, 3])
                ListTile(
                  leading: Icon(icons[id]),
                  title: Text(labels[id]),
                  trailing: Text(
                    '${id == 2 ? state.likes.length : state.count}  ›',
                  ),
                  onTap: () => select(id),
                ),
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: Text(l.dark),
                value: dark,
                onChanged: context.read<ThemeCubit>().setDark,
              ),
              const Divider(height: 40),
              Text(l.preview, textAlign: TextAlign.center),
            ]),
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        child: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: select,
          destinations: [
            for (int i = 0; i < 5; i++)
              NavigationDestination(
                icon: i == 3 && state.count > 0
                    ? Badge.count(count: state.count, child: Icon(icons[i]))
                    : Icon(icons[i]),
                label: labels[i],
              ),
          ],
        ),
      ),
    );
  }
}
