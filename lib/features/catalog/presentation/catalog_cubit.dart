import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/catalog_repository.dart';
import '../domain/product.dart';

enum CatalogStatus { loading, ready, offline, empty }

typedef CatalogState = ({
  List<Product> items,
  CatalogStatus status,
  int checked,
});

class CatalogCubit extends Cubit<CatalogState> {
  CatalogCubit(this.repository)
    : super((
        items: repository.snapshot,
        status: CatalogStatus.ready,
        checked: 0,
      ));
  final CatalogRepository repository;
  Future<void> refresh() async {
    if (state.status == CatalogStatus.loading) return;
    emit((items: state.items, status: CatalogStatus.loading, checked: 0));
    try {
      final updates = await repository.refresh();
      if (!isClosed) {
        emit((
          items: updates.isEmpty
              ? state.items
              : [for (final item in state.items) updates[item.id] ?? item],
          status: updates.isEmpty ? CatalogStatus.empty : CatalogStatus.ready,
          checked: updates.length,
        ));
      }
    } catch (error, trace) {
      if (!isClosed) {
        addError(error, trace);
        emit((items: state.items, status: CatalogStatus.offline, checked: 0));
      }
    }
  }
}
