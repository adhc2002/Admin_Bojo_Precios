import 'package:cloud_firestore/cloud_firestore.dart';

class ProductService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String _collection = 'productos';

  Future<List<QueryDocumentSnapshot>> fetchProducts() async {
    final List<QueryDocumentSnapshot> allDocs = [];
    Query q = _db.collection(_collection).orderBy('nombre').limit(500);
    DocumentSnapshot? lastDoc;

    while (true) {
      if (lastDoc != null) {
        q = _db.collection(_collection).orderBy('nombre').startAfterDocument(lastDoc).limit(500);
      }
      final snap = await q.get();
      if (snap.docs.isEmpty) break;
      allDocs.addAll(snap.docs);
      lastDoc = snap.docs.last;
      if (snap.docs.length < 500) break;
    }

    return allDocs;
  }

  Stream<QuerySnapshot> getProductsStream() {
    return _db.collection(_collection).orderBy('nombre').snapshots();
  }

  Future<void> updateProduct(String id, Map<String, dynamic> data) async {
    await _db.collection(_collection).doc(id).update(data);
  }

  Future<void> deleteProduct(String id) async {
    await _db.collection(_collection).doc(id).delete();
  }

  Future<void> addVariantCode(String mainId, String newCode) async {
    await _db.collection(_collection).doc(mainId).set({
      'codigos_adicionales': FieldValue.arrayUnion([newCode])
    }, SetOptions(merge: true));
  }
}