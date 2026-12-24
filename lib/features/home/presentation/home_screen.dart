import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/nova_theme.dart';
import '../../../core/config/app_config.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../account/data/account_repository.dart';
import '../../catalog/data/user_items_repository.dart';
import '../../catalog/presentation/basket_cubit.dart';
import '../../catalog/presentation/catalog_cubit.dart';
import '../../catalog/presentation/catalog_filter_cubit.dart';
import '../../catalog/presentation/preview_product.dart';
import 'cart_tab.dart';
import 'catalog_controls.dart';
import 'catalog_tab.dart';
import 'favorites_tab.dart';
import 'home_tab.dart';
import 'profile_tab.dart';
import 'store_actions.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => BasketCubit(
            context.read<CatalogCubit>().repository.snapshot,
            context.read<UserItemsRepository?>(),
          ),
        ),
        BlocProvider(
          create: (context) =>
              CatalogFilterCubit(context.read<CatalogCubit>().state.items, l),
        ),
      ],
      child: const _Store(),
    );
  }
}

class _Store extends StatefulWidget {
  const _Store();
  @override
  State<_Store> createState() => _StoreState();
}

class _StoreState extends State<_Store>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin, StoreActions {
  late final transition = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    value: 1,
  );
  late final ease = CurvedAnimation(
    parent: transition,
    curve: Curves.easeOutCubic,
  );

  int tab = 0;
  final history = <int>[];
  bool showPurchases = false;
  final query = TextEditingController();
  @override
  final focus = FocusNode();
  final results = ScrollController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.read<CatalogFilterCubit>().localize(AppLocalizations.of(context));
  }

  @override
  void dispose() {
    ease.dispose();
    transition.dispose();
    query.dispose();
    focus.dispose();
    results.dispose();
    super.dispose();
  }

  void back() {
    focus.unfocus();
    final filter = context.read<CatalogFilterCubit>();
    if (tab == 1 && filter.state.isFiltered) {
      filter.reset();
      query.clear();
      results.jumpTo(0);
      return;
    }
    if (!MediaQuery.disableAnimationsOf(context)) transition.forward(from: 0);
    setState(() => tab = history.isEmpty ? 0 : history.removeLast());
  }

  @override
  void select(int index) {
    focus.unfocus();
    if (tab == index) return;
    if (!MediaQuery.disableAnimationsOf(context)) transition.forward(from: 0);
    setState(() {
      if (index == 0) {
        history.clear();
      } else {
        history.remove(tab);
        history.add(tab);
      }
      tab = index;
    });
  }

  @override
  void catalog([Category? filter]) {
    query.clear();
    context.read<CatalogFilterCubit>().reset(filter);
    if (results.hasClients) results.jumpTo(0);
    if (tab != 1) select(1);
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<CatalogCubit, CatalogState>(
        listener: (context, state) =>
            context.read<CatalogFilterCubit>().updateItems(state.items),
        child: StreamBuilder<List<Order>>(
          stream: purchases,
          builder: (context, snapshot) => store(context, snapshot),
        ),
      );

  Widget store(BuildContext context, AsyncSnapshot<List<Order>> snapshot) {
    final l = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final basket = context.watch<BasketCubit>().state;
    final data = context.watch<CatalogCubit>().state;
    final current = {for (final product in data.items) product.id: product};
    final state = BasketState(
      cart: {
        for (final e in basket.cart.entries)
          current[e.key.id] ?? e.key: e.value,
      },
      likes: {for (final p in basket.likes) current[p.id] ?? p},
      sync: basket.sync,
    );
    final dark = Theme.of(context).brightness == Brightness.dark;
    final signedIn = account != null;
    final labels = [l.home, l.catalog, l.favorites, l.cart, l.profile];
    const icons = [
      Icons.home_outlined,
      Icons.grid_view_rounded,
      Icons.favorite_border,
      Icons.shopping_bag_outlined,
      Icons.person_outline,
    ];
    final purchasedIds = {
      for (final o in snapshot.data ?? const <Order>[])
        for (final item in o.items) item.id,
    };
    final purchased = [
      for (final id in purchasedIds)
        if (current.containsKey(id)) current[id]!,
    ];

    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (popped, result) {
        if (!popped) back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: tab == 0 ? null : BackButton(onPressed: back),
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
            TextButton(
              onPressed: () => pickLanguage(context),
              child: Text(l.localeName.toUpperCase()),
            ),
            IconButton(
              tooltip: dark ? l.light : l.dark,
              onPressed: () => context.read<SettingsCubit>().setDark(!dark),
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
          child: FadeTransition(
            opacity: Tween<double>(begin: .45, end: 1).animate(ease),
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, .026),
                end: Offset.zero,
              ).animate(ease),
              child: IndexedStack(
                index: tab,
                children: [
                  HomeTab(
                    search: () {
                      catalog();
                      focus.requestFocus();
                    },
                    catalog: catalog,
                    open: open,
                    state: state,
                    purchased: purchased,
                    purchasedIds: purchasedIds,
                  ),
                  CatalogTab(
                    query: query,
                    focus: focus,
                    results: results,
                    catalog: catalog,
                    open: open,
                    purchasedIds: purchasedIds,
                  ),
                  FavoritesTab(
                    signedIn: signedIn,
                    state: state,
                    snapshot: snapshot,
                    purchased: purchased,
                    purchasedIds: purchasedIds,
                    showPurchases: showPurchases,
                    onShowPurchases: (value) =>
                        setState(() => showPurchases = value),
                    orders: orders,
                    catalog: catalog,
                    open: open,
                  ),
                  CartTab(
                    signedIn: signedIn,
                    state: state,
                    checkout: () => edit(cart: state.cart),
                    catalog: catalog,
                  ),
                  ProfileTab(
                    signedIn: signedIn,
                    state: state,
                    snapshot: snapshot,
                    purchased: purchased,
                    profile: profile,
                    recipient: recipient,
                    onRecipient: (value) => recipient = value,
                    push: push,
                    edit: edit,
                    orders: orders,
                    logout: logout,
                    openTab: (id) {
                      if (id == 2) showPurchases = false;
                      select(id);
                    },
                  ),
                ],
              ),
            ),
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
      ),
    );
  }
}
