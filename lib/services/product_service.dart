// lib/services/product_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class ProductService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String _collection = 'productos';

  // 1. OBTENER STREAM (Solo ordenamos alfabéticamente desde Firebase)
  Stream<QuerySnapshot> getProductsStream() {
    return _db.collection(_collection).orderBy('nombre').snapshots();
  }

  // 2. ACTUALIZAR PRODUCTO
  Future<void> updateProduct(String id, Map<String, dynamic> data) async {
    await _db.collection(_collection).doc(id).update(data);
  }

  // 3. ELIMINAR PRODUCTO
  Future<void> deleteProduct(String id) async {
    await _db.collection(_collection).doc(id).delete();
  }

  // 4. VINCULAR CÓDIGO VARIANTE
  Future<void> addVariantCode(String mainId, String newCode) async {
    await _db.collection(_collection).doc(mainId).set({
      'codigos_adicionales': FieldValue.arrayUnion([newCode])
    }, SetOptions(merge: true));
  }
}