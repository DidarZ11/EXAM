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
    expect(snapshot, hasLength(3126));
    expect(snapshot.map((p) => p.id).toSet(), hasLength(snapshot.length));
    expect(Category.values, hasLength(40));
    expect(snapshot.map((p) => p.category).toSet(), Category.values.toSet());
    for (final p in snapshot) {
      expect('${p.ru} ${p.kk}', isNot(contains('???')), reason: p.name);
      expect(File(productAsset(p.photoId ?? p.id)).existsSync(), isTrue);
    }
    for (final c in Category.values) {
      expect(snapshot.singleWhere((p) => p.id == c.cover).category, c);
    }
  });

  test('Every phone color and capacity maps to a unique purchasable SKU', () {
    final phones = snapshot.where((p) => p.family != null);
    expect(phones.map((p) => p.family).toSet(), hasLength(18));
    expect(phones.map((p) => p.sku).toSet(), hasLength(phones.length));
    for (final phone in phones) {
      expect(phone.chip, isNotEmpty);
      expect(phone.screen, isNotEmpty);
      final family = phones.where((p) => p.family == phone.family);
      for (final size in family.map((p) => p.storage).toSet()) {
        final variant = family.singleWhere(
          (p) => p.storage == size && p.color == phone.color,
        );
        expect(variant.reviewId, phone.reviewId);
        expect(variant.photoId, phone.photoId);
      }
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
                      'id': attempt == 4
                          ? 99999
                          : attempt == 5
                          ? 2
                          : 1,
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
    expect(cubit.state.checked, 1);
    await cubit.refresh();
    expect(cubit.state.status, CatalogStatus.empty);
    expect(cubit.state.checked, 0);
    expect(cubit.state.items.first.price, 1500);
    await cubit.refresh();
    expect(cubit.state.items.first.price, 1500);
    expect(cubit.state.items[1].price, 1500);
  });
}
