import 'dart:io';

import 'package:dio/dio.dart';
import 'package:exam/features/catalog/data/catalog_api.dart';
import 'package:exam/features/catalog/data/catalog_repository.dart';
import 'package:exam/features/catalog/presentation/catalog_cubit.dart';
import 'package:exam/features/catalog/presentation/preview_product.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final snapshot = CatalogRepository.decode(
    File('assets/catalog.json').readAsStringSync(),
  );
  test('Every local product and category has a photo', () {
    expect(snapshot.map((p) => p.id).toSet(), hasLength(516));
    expect(snapshot.map((p) => p.category).toSet(), Category.values.toSet());
    for (final p in snapshot) {
      expect(File(productAsset(p.id)).existsSync(), isTrue);
    }
    for (final c in Category.values) {
      expect(snapshot.singleWhere((p) => p.id == c.cover).category, c);
    }
  });

  test('Retrofit keeps local products on connection failure and empty response, then refreshes', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://dummyjson.com/'));
    addTearDown(dio.close);
    var attempt = 0;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          attempt++;
          if (attempt == 1) {
            handler.reject(
              DioException(
                requestOptions: request,
                type: DioExceptionType.connectionError,
              ),
            );
            return;
          }
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: <String, dynamic>{
                'products': [
                  if (attempt > 2)
                    {
                      'id': 1,
                      'title': 'Test',
                      'category': 'beauty',
                      'price': 3.0,
                      'rating': 4.7,
                      'stock': 2,
                    },
                ],
              },
            ),
          );
        },
      ),
    );
    final cubit = CatalogCubit(CatalogRepository(CatalogApi(dio), snapshot));
    addTearDown(cubit.close);
    await cubit.refresh();
    expect(cubit.state.status, CatalogStatus.offline);
    expect(cubit.state.items, snapshot);
    await cubit.refresh();
    expect(cubit.state.status, CatalogStatus.empty);
    expect(cubit.state.items, snapshot);
    await cubit.refresh();
    expect(cubit.state.status, CatalogStatus.ready);
    expect(cubit.state.items.length, snapshot.length);
    expect(cubit.state.items.first.price, 1500);
    expect(cubit.state.items.first.ru, snapshot.first.ru);
  });
}
