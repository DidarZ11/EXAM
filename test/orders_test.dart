import 'package:exam/features/account/presentation/demo_checkout.dart';
import 'package:material_ui/material_ui.dart';
import 'package:exam/l10n/generated/app_localizations.dart';
import 'package:exam/features/account/presentation/account_pages.dart';
import 'package:exam/features/account/data/account_repository.dart';
import 'package:exam/features/catalog/domain/product.dart';
import 'package:flutter_test/flutter_test.dart';

class TestAccount extends Fake implements AccountRepository {
  int purchases = 0;
  @override
  Future<String> buyDemo(Product p) async {
    purchases++;
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return 'abc12345test';
  }

  Recipient? saved;
  @override
  Future<void> save(Recipient profile) async {
    saved = profile;
  }
}

void main() {
  testWidgets('Profile editor restores, validates and saves recipient data', (
    tester,
  ) async {
    final repo = TestAccount();
    const initial = (name: 'Nova Demo', city: 'Almaty');
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<String>(
                  builder: (_) => RecipientPage(repo: repo, initial: initial),
                ),
              ),
              child: const Text('Edit'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text(initial.name), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, '');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(repo.saved, isNull);
    await tester.enterText(find.byType(TextFormField).last, 'Astana');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(repo.saved, (name: initial.name, city: 'Astana'));
  });
  const p = Product(
    id: 3,
    slug: 'beauty',
    price: 3000,
    name: 'Powder',
    rating: 4,
    stock: 5,
  );
  testWidgets(
    'Demo confirmation prevents double submission and displays receipt',
    (tester) async {
      final repo = TestAccount();
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: DemoCheckout(p, repo)),
        ),
      );
      await tester.pumpAndSettle();
      expect(repo.purchases, 0);
      await tester.tap(find.byType(FilledButton));
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(repo.purchases, 1);
      expect(find.textContaining('#ABC12345'), findsOneWidget);
    },
  );
  test('Order keeps original item price and quantity', () {
    final cart = {p: 2};
    final lines = orderItems(cart);
    cart.clear();
    expect(lines.single, {
      'id': 3,
      'title': 'Powder',
      'price': 3000,
      'quantity': 2,
    });
  });
  test('Checkout rejects empty cart, invalid count or insufficient stock', () {
    for (final cart in <Map<Product, int>>[
      {},
      {p: 0},
      {p: -1},
      {p: 6},
    ]) {
      expect(() => orderItems(cart), throwsA(isA<CartChanged>()));
    }
  });
}
