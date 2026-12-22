import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/catalog_repository.dart';
import '../domain/product.dart';

enum CatalogStatus { loading, ready, offline, empty }

typedef CatalogState = ({List<Product> items, CatalogStatus status});

class CatalogCubit extends Cubit<CatalogState> {
  CatalogCubit(this.repository)
    : super((items: repository.snapshot, status: CatalogStatus.ready));
  final CatalogRepository repository;
  Future<void> refresh() async {
    if (state.status == CatalogStatus.loading) return;
    emit((items: state.items, status: CatalogStatus.loading));
    try {
      final items = await repository.refresh();
      if (!isClosed) {
        emit((
          items: items.isEmpty ? state.items : items,
          status: items.isEmpty ? CatalogStatus.empty : CatalogStatus.ready,
        ));
      }
    } catch (error, trace) {
      if (!isClosed) addError(error, trace);
      if (!isClosed) emit((items: state.items, status: CatalogStatus.offline));
    }
  }
}
