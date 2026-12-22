import 'package:exam/features/auth/domain/auth_repository.dart';
import 'package:exam/features/notifications/push_cubit.dart';

import 'dart:io';

import 'package:exam/features/catalog/data/catalog_repository.dart';

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:exam/app/nova_app.dart';
import 'package:exam/app/startup/startup_cubit.dart';
import 'package:exam/core/errors/app_failure.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class GuestRepository extends Fake implements AuthRepository {
  @override
  Account? get current => null;
  @override
  Stream<Account?> get changes => const Stream.empty();
}

void main() {
  test('Push navigation only accepts supported destinations', () {
    for (final target in PushTarget.values) {
      expect(PushTarget.parse(target.name), target);
    }
    for (final invalid in [null, 'https://example.com', 'unknown', 12]) {
      expect(PushTarget.parse(invalid), PushTarget.catalog);
    }
  });
  final snapshot = CatalogRepository.decode(
    File('assets/catalog.json').readAsStringSync(),
  );
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  testWidgets('NOVA starts on a small screen with shared services', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final init = Completer<void>();
    await tester.pumpWidget(
      NovaApp(
        auth: GuestRepository(),
        snapshot: snapshot,
        initialize: () => init.future,
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('NOVA'), findsNothing);
    init.complete();
    await tester.pumpAndSettle();
    final context = tester.element(find.text('NOVA'));
    final client = context.read<Dio>();
    expect(Uri.parse(client.options.baseUrl).isAbsolute, isTrue);
    expect(client.options.connectTimeout, isNotNull);
    final prefs = context.read<SharedPreferencesAsync>();
    await prefs.setString('probe', 'ok');
    expect(await prefs.getString('probe'), 'ok');
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Store tabs retain search, favorites, cart and theme', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      NovaApp(
        auth: GuestRepository(),
        snapshot: snapshot,
        initialize: () async {},
        locale: const Locale('ru'),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    final tabs = find.byType(NavigationDestination);
    await tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'watch');
    await tester.pumpAndSettle();
    expect(find.text('Apple Watch Series 4'), findsOneWidget);
    await tap(find.byIcon(Icons.favorite_border).first);
    await tap(tabs.at(2));
    expect(find.text('Apple Watch Series 4'), findsOneWidget);
    await tap(find.text('Apple Watch Series 4'));
    await tap(find.text('В корзину'));
    await tap(find.byTooltip('+'));
    expect(find.text('2'), findsWidgets);
    expect(find.textContaining('349'), findsNWidgets(2));
    await tap(tabs.at(4));
    await tap(find.byType(Switch));
    expect(
      Theme.of(tester.element(find.byType(Switch))).brightness,
      Brightness.dark,
    );
    await tap(tabs.at(1));
    expect(find.text('watch'), findsOneWidget);
    await tap(tabs.first);
    expect(find.text('NOVA'), findsOneWidget);
  });

  testWidgets('Back arrow, Android back, language and category selection', (
    tester,
  ) async {
    await tester.pumpWidget(
      NovaApp(
        auth: GuestRepository(),
        snapshot: snapshot,
        initialize: () async {},
        locale: const Locale('ru'),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    final tabs = find.byType(NavigationDestination);
    await tap(tabs.at(1));
    await tap(find.text('Смартфоны'));
    expect(find.text('Смартфоны · 66'), findsOneWidget);
    await tap(tabs.at(3));
    await tap(find.byType(BackButton));
    expect(find.text('Смартфоны · 66'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Товары · 516'), findsOneWidget);
    await tap(tabs.at(3));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Товары · 516'), findsOneWidget);
    await tap(find.text('RU'));
    await tap(find.text('English'));
    expect(find.text('Products · 516'), findsOneWidget);
    await tap(find.text('EN'));
    await tap(find.text('Қазақша'));
    expect(find.text('Тауарлар · 516'), findsOneWidget);
    expect(await SharedPreferencesAsync().getString('language'), 'kk');
  });

  for (final entry in {
    'ru': 'Повторить',
    'kk': 'Қайталау',
    'en': 'Retry',
  }.entries) {
    testWidgets('Localized retry in ${entry.key}', (tester) async {
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.localesTestValue = [Locale(entry.key)];
      addTearDown(dispatcher.clearLocalesTestValue);
      var attempts = 0;
      await tester.pumpWidget(
        NovaApp(
          auth: GuestRepository(),
          snapshot: snapshot,
          initialize: () async {
            if (++attempts == 1) throw Exception('internal failure');
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('internal failure'), findsNothing);
      await tester.tap(find.text(entry.value));
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(find.text('NOVA'), findsOneWidget);
    });
  }

  test(
    'Concurrent startup and late completion after disposal are safe',
    () async {
      var attempts = 0;
      final init = Completer<void>();
      final cubit = StartupCubit(() {
        attempts++;
        return init.future;
      });
      final first = cubit.start();
      await cubit.start();
      expect(attempts, 1);
      await cubit.close();
      init.complete();
      await first;
      expect(cubit.state, isA<Starting>());
    },
  );

  test('Network, permissions and unexpected errors are distinct', () {
    expect(
      AppFailure.from(
        DioException(
          requestOptions: RequestOptions(),
          type: DioExceptionType.connectionTimeout,
        ),
      ),
      AppFailure.network,
    );
    expect(
      AppFailure.from(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      ),
      AppFailure.denied,
    );
    expect(AppFailure.from(const FormatException()), AppFailure.unexpected);
  });
}
