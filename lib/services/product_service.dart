// lib/services/product_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class ProductService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String _collection = 'productos';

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
