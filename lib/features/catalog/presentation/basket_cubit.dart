import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/product.dart';
import '../data/user_items_repository.dart';

enum SyncStatus { guest, pending, synced, error }

class BasketState {
  const BasketState({
    this.likes = const {},
    this.cart = const {},
    this.sync = SyncStatus.guest,
  });
  final Set<Product> likes;
  final Map<Product, int> cart;
  final SyncStatus sync;
  int get total =>
      cart.entries.fold(0, (sum, e) => sum + e.key.price * e.value);
  int get count => cart.values.fold(0, (sum, n) => sum + n);
}

class BasketCubit extends Cubit<BasketState> {
  BasketCubit(List<Product> products, [this.repo])
    : byId = {for (final p in products) p.id: p},
      super(const BasketState()) {
    if (repo != null) connect();
  }
  final UserItemsRepository? repo;
  final Map<int, Product> byId;
  final subscriptions = <StreamSubscription<ItemSnapshot>>[];
  final confirmed = <Section>{};
  bool failed = false;

  void connect() {
    final source = repo;
    if (source == null) return;
    for (final sub in subscriptions) {
      sub.cancel();
    }
    subscriptions.clear();
    confirmed.clear();
    failed = false;
    _update();
    for (final section in Section.values) {
      subscriptions.add(
        source.watch(section).listen((data) {
          if (isClosed) return;
          if (data.pending) {
            confirmed.remove(section);
          } else {
            confirmed.add(section);
          }
          final values = {
            for (final e in data.quantities.entries)
              if (byId.containsKey(e.key)) byId[e.key]!: e.value,
          };
          if (section == Section.cart) {
            _update(cart: values);
          } else {
            _update(likes: values.keys.toSet());
          }
        }, onError: _error),
      );
    }
  }

  void _error(Object error) {
    if (isClosed) return;
    failed = true;
    addError(error);
    _update();
  }

  void _update({Set<Product>? likes, Map<Product, int>? cart}) {
    final status = repo == null
        ? SyncStatus.guest
        : failed
        ? SyncStatus.error
        : confirmed.length == Section.values.length
        ? SyncStatus.synced
        : SyncStatus.pending;
    emit(
      BasketState(
        likes: likes ?? state.likes,
        cart: cart ?? state.cart,
        sync: status,
      ),
    );
  }

  void toggle(Product p) {
    if (isClosed) return;
    final likes = {...state.likes};
    if (!likes.add(p)) likes.remove(p);
    if (repo == null) {
      _update(likes: likes);
    } else {
      _save(Section.favorites, p, likes.contains(p) ? 1 : 0);
    }
  }

  void quantity(Product p, int value) {
    if (isClosed || value > 99 || value < 0) return;
    if (repo != null) {
      _save(Section.cart, p, value);
      return;
    }
    final cart = {...state.cart};
    if (value == 0) {
      cart.remove(p);
    } else {
      cart[p] = value;
    }
    _update(cart: cart);
  }

  Future<void> _save(Section section, Product p, int quantity) async {
    try {
      await repo!.set(section, p.id, quantity);
    } catch (e) {
      _error(e);
    }
  }

  @override
  Future<void> close() async {
    for (final sub in subscriptions) {
      await sub.cancel();
    }
    return super.close();
  }
}
