import 'package:cloud_firestore/cloud_firestore.dart';

class UbicacionInventario {
  final String id;
  final String sede;
  final String nombre;
  final List<String> alias;
  final bool activa;

  const UbicacionInventario({
    required this.id,
    required this.sede,
    required this.nombre,
    required this.alias,
    required this.activa,
  });

  factory UbicacionInventario.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return UbicacionInventario(
      id: doc.id,
      sede: data['sede']?.toString() ?? '',
      nombre: data['nombre']?.toString() ?? doc.id,
      alias: ((data['alias'] as List?) ?? const [])
          .map((e) => e.toString())
          .where((e) => e.trim().isNotEmpty)
          .toList(),
      activa: data['activa'] != false,
    );
  }

  Map<String, dynamic> toMap() => {
        'sede': sede,
        'nombre': nombre,
        'alias': alias,
        'activa': activa,
        'actualizado_en': FieldValue.serverTimestamp(),
      };

  UbicacionInventario copyWith({
    String? nombre,
    List<String>? alias,
    bool? activa,
  }) => UbicacionInventario(
        id: id,
        sede: sede,
        nombre: nombre ?? this.nombre,
        alias: alias ?? this.alias,
        activa: activa ?? this.activa,
      );
}

String normalizarUbicacion(String value) {
  const replacements = {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ü': 'u',
    'ñ': 'n',
  };

  var result = value.trim().toLowerCase();
  replacements.forEach((key, replacement) {
    result = result.replaceAll(key, replacement);
  });
  result = result.replaceAll(RegExp(r'[^a-z0-9]+'), ' ');
  return result.replaceAll(RegExp(r'\s+'), ' ').trim();
}
