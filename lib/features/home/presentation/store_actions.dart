import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/firebase_services.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../account/data/account_repository.dart';
import '../../account/presentation/account_pages.dart';
import '../../account/presentation/demo_checkout.dart';
import '../../auth/presentation/auth_cubit.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../catalog/data/review_repository.dart';
import '../../catalog/presentation/basket_cubit.dart';
import '../../catalog/presentation/catalog_cubit.dart';
import '../../catalog/presentation/preview_product.dart';
import '../../notifications/push_cubit.dart';
import 'product_details.dart';

// Push handling and the product, order and profile flows of the store.
mixin StoreActions<T extends StatefulWidget>
    on State<T>, WidgetsBindingObserver {
  FocusNode get focus;
  void select(int index);
  void catalog([Category? filter]);

  PushCubit? push;
  final subscriptions = <StreamSubscription<RemoteMessage>>[];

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
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final s in subscriptions) {
      s.cancel();
    }
    push?.close();
    super.dispose();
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

  late final account = context.read<AccountRepository?>();
  late final Stream<List<Order>>? purchases = account?.history();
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
            reviews: context.read<ReviewRepository?>(),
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
}
