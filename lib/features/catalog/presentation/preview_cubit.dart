import 'package:flutter_bloc/flutter_bloc.dart';

import 'preview_product.dart';

class PreviewState {
  const PreviewState({this.likes = const {}, this.cart = const {}});
  final Set<PreviewProduct> likes;
  final Map<PreviewProduct, int> cart;
  int get total =>
      cart.entries.fold(0, (sum, e) => sum + e.key.price * e.value);
  int get count => cart.values.fold(0, (sum, n) => sum + n);
}

// Temporary UI data for the storefront preview. No account or cloud writes.
class PreviewCubit extends Cubit<PreviewState> {
  PreviewCubit() : super(const PreviewState());
  void toggle(PreviewProduct product) {
    final likes = {...state.likes};
    if (!likes.add(product)) likes.remove(product);
    emit(PreviewState(likes: Set.unmodifiable(likes), cart: state.cart));
  }

  void quantity(PreviewProduct product, int value) {
    final cart = {...state.cart};
    if (value <= 0) {
      cart.remove(product);
    } else {
      cart[product] = value;
    }
    emit(PreviewState(likes: state.likes, cart: Map.unmodifiable(cart)));
  }
}
