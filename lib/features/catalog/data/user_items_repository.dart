import 'package:cloud_firestore/cloud_firestore.dart';

enum Section { cart, favorites }

typedef ItemSnapshot = ({Map<int, int> quantities, bool pending});

abstract interface class UserItemsRepository {
  Stream<ItemSnapshot> watch(Section section);
  Future<void> set(Section section, int productId, int quantity);
}

class FirestoreItems implements UserItemsRepository {
  FirestoreItems(this.db, this.uid);
  final FirebaseFirestore db;
  final String uid;
  CollectionReference<Map<String, dynamic>> collection(Section section) =>
      db.collection('novaUsers').doc(uid).collection(section.name);

  @override
  Stream<ItemSnapshot> watch(Section section) => collection(section)
      .snapshots(includeMetadataChanges: true)
      .map(
        (result) => (
          pending:
              result.metadata.isFromCache || result.metadata.hasPendingWrites,
          quantities: {
            for (final doc in result.docs)
              int.parse(doc.id): doc.get('quantity') as int,
          },
        ),
      );

  @override
  Future<void> set(Section section, int productId, int quantity) {
    final ref = collection(section).doc(productId.toString());
    return quantity == 0 ? ref.delete() : ref.set({'quantity': quantity});
  }
}
