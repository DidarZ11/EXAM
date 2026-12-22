import 'package:cloud_firestore/cloud_firestore.dart';

import '../../catalog/domain/product.dart';

typedef Recipient = ({String name, String city});
typedef OrderLine = ({int id, int quantity, int price, String title});
typedef Order = ({
  String id,
  bool demo,
  DateTime date,
  Recipient recipient,
  int total,
  List<OrderLine> items,
});

class CartChanged implements Exception {}

class AccountRepository {
  AccountRepository(this.db, String uid)
    : user = db.collection('novaUsers').doc(uid);
  final FirebaseFirestore db;
  final DocumentReference<Map<String, dynamic>> user;
  CollectionReference<Map<String, dynamic>> get orders =>
      user.collection('orders');
  Recipient _recipient(Map<String, dynamic>? row) =>
      (name: row?['name'] ?? '', city: row?['city'] ?? '');
  Stream<Recipient> profile() =>
      user.snapshots().map((doc) => _recipient(doc.data()));
  Future<void> save(Recipient profile) => db.runTransaction<void>((tx) async {
    await tx.get(user);
    tx.set(user, {'name': profile.name, 'city': profile.city});
  });
  Stream<List<Order>> history() => orders
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs.map((doc) {
          final data = doc.data();
          return (
            id: doc.id,
            demo: (data['items'] as List).first['demo'] == true,
            date: (data['createdAt'] as Timestamp).toDate(),
            recipient: _recipient(data),
            total: data['total'] as int,
            items: (data['items'] as List)
                .map(
                  (row) => (
                    id: row['id'] as int,
                    title: row['title'] as String,
                    quantity: row['quantity'] as int,
                    price: row['price'] as int,
                  ),
                )
                .toList(),
          );
        }).toList(),
      );

  Future<String> buyDemo(Product product) async {
    final lines = orderItems({product: 1});
    lines.single['demo'] = true;
    final ref = orders.doc();
    await db.runTransaction<void>((tx) async {
      final profile = _recipient((await tx.get(user)).data());
      tx.set(ref, {
        'createdAt': FieldValue.serverTimestamp(),
        'name': profile.name.isEmpty ? 'NOVA Demo' : profile.name,
        'city': profile.city.isEmpty ? 'Online' : profile.city,
        'items': lines,
        'total': product.price,
      });
    });
    return ref.id;
  }

  Future<String> place(Recipient recipient, Map<Product, int> cart) async {
    final order = orders.doc();
    final items = orderItems(cart);
    final total = cart.entries.fold<int>(
      0,
      (v, e) => v + e.key.price * e.value,
    );
    await db.runTransaction((tx) async {
      final refs = {
        for (final e in cart.entries)
          user.collection('cart').doc(e.key.id.toString()): e.value,
      };
      for (final e in refs.entries) {
        final current = await tx.get(e.key);
        if (current.data()?['quantity'] != e.value) throw CartChanged();
      }
      tx.set(order, {
        'name': recipient.name,
        'city': recipient.city,
        'createdAt': FieldValue.serverTimestamp(),
        'items': items,
        'total': total,
      });
      for (final ref in refs.keys) {
        tx.delete(ref);
      }
    });
    return order.id;
  }
}

List<Map<String, Object>> orderItems(Map<Product, int> cart) {
  if (cart.isEmpty ||
      cart.entries.any(
        (e) => e.value <= 0 || e.value > 99 || e.value > e.key.stock,
      )) {
    throw CartChanged();
  }
  return [
    for (final e in cart.entries)
      {
        'id': e.key.id,
        'title': e.key.name,
        'quantity': e.value,
        'price': e.key.price,
      },
  ];
}
