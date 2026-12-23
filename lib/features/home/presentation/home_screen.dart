import '../../account/presentation/demo_checkout.dart';

import 'dart:async';

import 'package:firebase_core/firebase_core.dart';

import '../../catalog/data/review_repository.dart';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../notifications/push_cubit.dart';
import '../../notifications/push_tile.dart';
import '../../account/data/account_repository.dart';
import '../../account/presentation/account_pages.dart';
import 'product_details.dart';
import '../../../core/config/firebase_services.dart';

import '../../auth/presentation/auth_cubit.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../catalog/data/user_items_repository.dart';
import '../../catalog/presentation/catalog_cubit.dart';
import 'catalog_controls.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/nova_theme.dart';
import '../../../core/config/app_config.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/presentation/preview_product.dart';
import '../../catalog/presentation/basket_cubit.dart';
import 'store_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final uid = context.select((AuthCubit c) => c.state.account?.uid);
    return BlocProvider(
      key: ValueKey(uid),
      create: (context) => BasketCubit(
        context.read<CatalogCubit>().repository.snapshot,
        uid == null || !FirebaseServices.syncEnabled
            ? null
            : FirestoreItems(FirebaseServices.db, uid),
      ),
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
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  PushCubit? push;
  final subscriptions = <StreamSubscription<RemoteMessage>>[];
  late final transition = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    value: 1,
  );
  late final ease = CurvedAnimation(
    parent: transition,
    curve: Curves.easeOutCubic,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final uid = context.read<AuthCubit>().state.account?.uid;
    if (uid != null &&
        !FirebaseServices.local &&
        FirebaseServices.syncEnabled) {
      final cubit = PushCubit(
        uid,
        FirebaseServices.db,
        context.read<SharedPreferencesAsync>(),
        FirebaseMessaging.instance,
      );
      push = cubit;
      subscriptions.add(cubit.opened.listen(navigatePush));
      subscriptions.add(cubit.received.listen(showPush));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) cubit.start(AppLocalizations.of(context).localeName);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = AppLocalizations.of(context).localeName;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) push?.language(locale);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) push?.refresh();
  }

  void showPush(RemoteMessage message) {
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    final notification = message.notification;
    final title = notification?.title ?? AppConfig.name;
    final body = notification?.body ?? l.pushNew;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 10),
          content: Text(
            '$title\n$body',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          action: SnackBarAction(
            label: l.pushOpen,
            onPressed: () => navigatePush(message),
          ),
        ),
      );
  }

  void navigatePush(RemoteMessage message) {
    if (!mounted) return;
    // Keep any open recipient form intact. Navigate when the user leaves it.
    if (editing) {
      pendingPush = message;
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
    switch (PushTarget.parse(message.data['screen'])) {
      case PushTarget.product:
        final id = int.tryParse(message.data['productId']?.toString() ?? '');
        final p = context.read<BasketCubit>().byId[id];
        if (p == null) {
          catalog();
        } else {
          open(p);
        }
      case PushTarget.cart:
        select(3);
      case PushTarget.favorites:
        select(2);
      case PushTarget.orders:
        orders();
      case PushTarget.catalog:
        catalog();
    }
  }

  Future<void> logout() async {
    final auth = context.read<AuthCubit>();
    if (push != null && !await push!.disable()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).pushError)),
        );
      }
      return;
    }
    if (mounted) await auth.signOut();
  }

  int tab = 0;
  final history = <int>[];
  Set<CatalogFilter> filters = {};
  int? capacity;
  SortOrder order = SortOrder.popular;
  void back() {
    focus.unfocus();
    setState(() {
      if (tab == 1 &&
          (category != null ||
              query.text.isNotEmpty ||
              filters.isNotEmpty ||
              capacity != null)) {
        capacity = null;
        filters = {};
        category = null;
        query.clear();

        results.jumpTo(0);
      } else {
        if (!MediaQuery.disableAnimationsOf(context)) {
          transition.forward(from: 0);
        }
        tab = history.isEmpty ? 0 : history.removeLast();
      }
    });
  }

  Category? category;
  final query = TextEditingController();
  final focus = FocusNode();
  final results = ScrollController();
  List<Product>? _catalog;
  late List<Product> picks;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final s in subscriptions) {
      s.cancel();
    }
    push?.close();
    ease.dispose();
    transition.dispose();
    query.dispose();
    focus.dispose();
    results.dispose();
    super.dispose();
  }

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

  void catalog([Category? filter]) {
    capacity = null;
    query.clear();

    filters = {};
    category = filter;
    if (results.hasClients) results.jumpTo(0);
    if (tab == 1) {
      setState(() {});
    } else {
      select(1);
    }
  }

  late final AccountRepository? account = _account();
  AccountRepository? _account() {
    final uid = context.read<AuthCubit>().state.account?.uid;
    return uid == null || !FirebaseServices.syncEnabled
        ? null
        : AccountRepository(FirebaseServices.db, uid);
  }

  late final Stream<List<Order>>? purchases = account?.history();
  bool showPurchases = false;
  late final Stream<Recipient>? profile = account?.profile();
  Recipient recipient = (name: '', city: '');
  Future<void> open(Product product) async {
    focus.unfocus();
    final cubit = context.read<BasketCubit>();
    final items = context.read<CatalogCubit>().state.items;
    final result = await Navigator.push<Object>(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: ProductDetails(
            product,
            items,
            canBuy: account != null,
            reviews: FirebaseServices.syncEnabled && Firebase.apps.isNotEmpty
                ? ReviewRepository(FirebaseServices.db, account?.user.id)
                : null,
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (result == true) select(3);
    if (result == 'signIn') AuthScreen.open(context);
    if (result is Product) {
      if (account == null) {
        AuthScreen.open(context);
        return;
      }
      editing = true;
      final history = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: false,
        useSafeArea: true,
        builder: (_) => DemoCheckout(result, account!),
      );
      editing = false;
      if (!mounted) return;
      if (history == true) orders();
      final pending = pendingPush;
      pendingPush = null;
      if (pending != null) navigatePush(pending);
    }
  }

  void orders() {
    final products = context.read<BasketCubit>().byId;
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => OrdersPage(account!, products)),
    );
  }

  bool editing = false;
  RemoteMessage? pendingPush;
  Future<void> edit({Map<Product, int>? cart}) async {
    editing = true;
    try {
      await _showEditor(cart);
    } finally {
      editing = false;
      final pending = pendingPush;
      pendingPush = null;
      if (mounted && pending != null) navigatePush(pending);
    }
  }

  Future<void> _showEditor(Map<Product, int>? cart) async {
    final l = AppLocalizations.of(context);
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            RecipientPage(repo: account!, initial: recipient, cart: cart),
      ),
    );
    if (!mounted || result == null) return;
    if (cart == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.saved)));
      return;
    }
    final view = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        icon: const Icon(Icons.check_circle_outline, size: 50),
        title: Text(l.orderDone),
        content: Text(
          '${orderNumber(result)}\n${l.demoOrder}',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(l.continueShopping),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l.orders),
          ),
        ],
      ),
    );
    if (!mounted) return;
    select(0);
    if (view == true) orders();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Order>>(
    stream: purchases,
    builder: (context, snapshot) => store(context, snapshot),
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
    final auth = context.watch<AuthCubit>().state;
    final syncNote = state.sync == SyncStatus.error
        ? TextButton.icon(
            onPressed: context.read<BasketCubit>().connect,
            icon: const Icon(Icons.refresh),
            label: Text('${l.syncError}. ${l.retry}'),
          )
        : Text(
            switch (state.sync) {
              SyncStatus.guest =>
                auth.account == null ? l.guestData : l.preview,
              SyncStatus.synced => l.synced,
              _ => l.syncing,
            },
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          );
    final dark = Theme.of(context).brightness == Brightness.dark;
    final labels = [l.home, l.catalog, l.favorites, l.cart, l.profile];
    const icons = [
      Icons.home_outlined,
      Icons.grid_view_rounded,
      Icons.favorite_border,
      Icons.shopping_bag_outlined,
      Icons.person_outline,
    ];
    if (!identical(_catalog, data.items)) {
      _catalog = data.items;
      picks = popularProducts(data.items);
    }
    final matches = filterProducts(
      picks,
      category,
      query.text,
      order,
      l,
    ).where((p) => filters.every((f) => f.accepts(p))).toList();
    final sizes = <int>{
      ?capacity,
      ...matches.map((p) => p.storage).whereType<int>(),
    }.toList()..sort();
    final products = capacity == null
        ? matches
        : matches.where((p) => p.storage == capacity).toList();
    final purchasedIds = {
      for (final o in snapshot.data ?? const <Order>[])
        for (final item in o.items) item.id,
    };
    final purchased = [
      for (final id in purchasedIds)
        if (current.containsKey(id)) current[id]!,
    ];
    final preferred = {
      for (final p in [...state.likes, ...purchased]) p.slug,
    };
    final suggestions = picks
        .where(
          (p) =>
              preferred.contains(p.slug) &&
              !purchasedIds.contains(p.id) &&
              !state.likes.contains(p) &&
              p.stock > 0,
        )
        .take(8)
        .toList();

    Widget page(int id, List<Widget> children) {
      final scroll = CustomScrollView(
        physics: id == 1 ? const AlwaysScrollableScrollPhysics() : null,
        key: PageStorageKey(id),
        primary: false,
        controller: id == 1 ? results : null,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            sliver: SliverMainAxisGroup(
              slivers: [
                for (final child in children)
                  if (child is ProductGrid)
                    child
                  else
                    SliverToBoxAdapter(child: child),
              ],
            ),
          ),
        ],
      );

      if (id != 1) return scroll;
      return RefreshIndicator(
        onRefresh: context.read<CatalogCubit>().refresh,
        child: scroll,
      );
    }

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
                  page(0, [
                    search(false),
                    const SizedBox(height: 16),
                    Spotlight(open),
                    const SizedBox(height: 12),
                    CategoryGallery(catalog),
                    if (suggestions.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        l.forYou,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(
                        height: 160,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: suggestions.length,
                          separatorBuilder: (_, i) => const SizedBox(width: 10),
                          itemBuilder: (_, i) {
                            final item = suggestions[i];
                            return SizedBox(
                              width: 130,
                              child: InkWell(
                                onTap: () => open(item),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Center(
                                        child: item.photo(size: 104),
                                      ),
                                    ),
                                    Text(
                                      item.title(l),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    FittedBox(
                                      child: Text(
                                        priceLabel(item.price, l),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            l.allProducts,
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
                              Text(picks.length.toString()),
                              const Icon(Icons.arrow_forward, size: 16),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ProductGrid(picks, open, bought: purchasedIds),
                  ]),
                  page(1, [
                    search(true),
                    const SizedBox(height: 10),
                    if (query.text.isEmpty && category == null)
                      CategoryGallery(catalog),
                    QuickFilters(filters, (value) {
                      results.jumpTo(0);
                      setState(() => filters = value);
                    }),
                    if (capacity != null ||
                        (sizes.isNotEmpty &&
                            (category == Category.smartphones ||
                                query.text.trim().isNotEmpty)))
                      Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(l.storageLabel),
                          for (final size in sizes)
                            FilterChip(
                              showCheckmark: false,
                              label: Text(capacityLabel(size, l)),
                              selected: size == capacity,
                              onSelected: (yes) =>
                                  setState(() => capacity = yes ? size : null),
                            ),
                        ],
                      ),
                    if (data.status == CatalogStatus.loading)
                      const LinearProgressIndicator()
                    else if (data.status != CatalogStatus.ready)
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              data.status == CatalogStatus.empty
                                  ? l.noCatalogUpdates
                                  : l.offline,
                            ),
                          ),
                          TextButton(
                            onPressed: context.read<CatalogCubit>().refresh,
                            child: Text(l.retry),
                          ),
                        ],
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${category?.title(l) ?? l.items} · ${products.length}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                              if (data.checked > 0 &&
                                  category == null &&
                                  products.length == data.items.length)
                                Text(
                                  l.checkedProducts(data.checked),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                            ],
                          ),
                        ),
                        if (data.status == CatalogStatus.ready)
                          IconButton(
                            tooltip: l.refreshCatalog,
                            onPressed: context.read<CatalogCubit>().refresh,
                            icon: const Icon(Icons.refresh_rounded),
                          ),
                        if (category != null)
                          IconButton(
                            tooltip: l.seeAll,
                            onPressed: () => catalog(),
                            icon: const Icon(Icons.close),
                          ),
                        PopupMenuButton<SortOrder>(
                          tooltip: l.sort,
                          initialValue: order,
                          onSelected: (value) {
                            results.jumpTo(0);
                            setState(() {
                              order = value;
                            });
                          },
                          itemBuilder: (_) => [
                            for (final value in SortOrder.values)
                              PopupMenuItem(
                                value: value,
                                child: Text(value.label(l)),
                              ),
                          ],
                          icon: const Icon(Icons.sort_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (products.isEmpty)
                      empty(Icons.search_off, l.noResults)
                    else
                      ProductGrid(products, open, bought: purchasedIds),
                  ]),
                  page(2, [
                    if (account != null) ...[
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
                            label: Text(
                              '${l.favorites} · ${state.likes.length}',
                            ),
                          ),
                          ButtonSegment(
                            value: true,
                            label: Text('${l.bought} · ${purchased.length}'),
                          ),
                        ],
                        selected: {showPurchases},
                        onSelectionChanged: (v) =>
                            setState(() => showPurchases = v.single),
                      ),
                      const SizedBox(height: 10),
                      if (showPurchases)
                        TextButton.icon(
                          onPressed: orders,
                          icon: const Icon(Icons.receipt_long_outlined),
                          label: Text(l.orders),
                        )
                      else
                        syncNote,
                      const SizedBox(height: 12),
                    ],
                    if (showPurchases && snapshot.hasError)
                      Text(l.syncError)
                    else if (showPurchases && !snapshot.hasData)
                      const LinearProgressIndicator()
                    else if (showPurchases && purchased.isEmpty)
                      empty(Icons.receipt_long_outlined, l.emptyOrders)
                    else if (!showPurchases && state.likes.isEmpty)
                      empty(Icons.favorite_border, l.emptyLikes)
                    else
                      ProductGrid(
                        showPurchases ? purchased : state.likes.toList(),
                        open,
                        bought: purchasedIds,
                      ),
                  ]),
                  page(3, [
                    if (state.cart.isEmpty)
                      empty(Icons.shopping_bag_outlined, l.emptyCart)
                    else ...[
                      for (final e in state.cart.entries)
                        CartRow(e.key, e.value),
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
                      if (account != null) ...[
                        FilledButton.icon(
                          onPressed:
                              state.sync != SyncStatus.synced ||
                                  state.cart.entries.any(
                                    (e) => e.value > e.key.stock,
                                  )
                              ? null
                              : () => edit(cart: state.cart),
                          icon: const Icon(Icons.shopping_bag_outlined),
                          label: Text(l.checkout),
                        ),
                        if (state.cart.entries.any(
                          (e) => e.value > e.key.stock,
                        ))
                          Text(l.orderLimit),
                      ] else if (auth.account == null &&
                          FirebaseServices.syncEnabled)
                        FilledButton(
                          onPressed: () => AuthScreen.open(context),
                          child: Text(l.signInOrder),
                        ),
                      const SizedBox(height: 12),
                      syncNote,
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
                      auth.account?.email ?? l.guest,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (auth.account == null) ...[
                      if (FirebaseServices.syncEnabled)
                        Text(l.authHint, textAlign: TextAlign.center),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: () => AuthScreen.open(context),
                        icon: const Icon(Icons.login),
                        label: Text('${l.signIn} / ${l.signUp}'),
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (account != null) ...[
                      StreamBuilder<Recipient>(
                        stream: profile,
                        builder: (context, snapshot) {
                          if (snapshot.hasData) recipient = snapshot.data!;
                          return ListTile(
                            leading: const Icon(Icons.manage_accounts_outlined),
                            title: Text(l.editProfile),
                            subtitle: snapshot.hasError
                                ? Text(l.syncError)
                                : recipient.name.isEmpty
                                ? null
                                : Text('${recipient.name} · ${recipient.city}'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => edit(),
                          );
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.receipt_long_outlined),
                        title: Text(l.purchases),
                        subtitle: Text(
                          snapshot.hasError
                              ? l.syncError
                              : "${l.bought} · ${purchased.length}",
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: orders,
                      ),
                    ],
                    for (final id in [2, 3])
                      ListTile(
                        leading: Icon(icons[id]),
                        title: Text(labels[id]),
                        trailing: Text(
                          '${id == 2 ? state.likes.length : state.count}  ›',
                        ),
                        onTap: () {
                          if (id == 2) showPurchases = false;
                          select(id);
                        },
                      ),
                    if (push != null) PushTile(push!),
                    ListTile(
                      leading: const Icon(Icons.language),
                      title: Text(l.language),
                      subtitle: Text(languages[l.localeName]!),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => pickLanguage(context),
                    ),
                    SwitchListTile(
                      secondary: const Icon(Icons.dark_mode_outlined),
                      title: Text(l.dark),
                      value: dark,
                      onChanged: context.read<SettingsCubit>().setDark,
                    ),
                    const Divider(height: 40),
                    syncNote,
                    if (auth.account != null) ...[
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: auth.busy ? null : logout,
                        icon: const Icon(Icons.logout),
                        label: Text(l.signOut),
                      ),
                      if (auth.error != null) Text(l.authFailed),
                    ],
                  ]),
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
