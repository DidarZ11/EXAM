import 'package:cloud_firestore/cloud_firestore.dart';

typedef Review = ({String uid, int stars, String text, DateTime? date});

class ReviewRepository {
  ReviewRepository(this.db, this.uid);
  final FirebaseFirestore db;
  final String? uid;

  CollectionReference<Map<String, dynamic>> _entries(int product) =>
      db.collection('novaReviews').doc('$product').collection('entries');

  Stream<List<Review>> watch(int product) =>
      _entries(product)
          .orderBy('updatedAt', descending: true)
          .snapshots()
          .map(
            (page) => [
              for (final doc in page.docs)
                (
                  uid: doc.id,
                  stars: doc.get('stars') as int,
                  text: doc.get('text') as String,
                  date: (doc.get('updatedAt') as Timestamp?)?.toDate(),
                ),
            ],
          );

  Future<void> save(int product, int stars, String text) => _entries(product)
      .doc(uid!)
      .set({
        'stars': stars,
        'text': text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> remove(int product) => _entries(product).doc(uid!).delete();
}
