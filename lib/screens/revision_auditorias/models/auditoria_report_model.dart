import 'package:cloud_firestore/cloud_firestore.dart';

class AuditoriaReport {
  final String id;
  final Map<String, dynamic> data;

  const AuditoriaReport({required this.id, required this.data});

  factory AuditoriaReport.fromDocument(DocumentSnapshot doc) =>
      AuditoriaReport(id: doc.id, data: Map<String, dynamic>.from(doc.data() as Map));

  String get estado => data['estado']?.toString() ?? '';
  String get usuario => data['usuario']?.toString() ?? 'Sin usuario';
  String get pasillo => data['pasillo']?.toString() ?? 'Área sin nombre';
  String get sede => data['sede']?.toString() ?? data['sede_aplicada']?.toString() ?? '';
  String get ubicacionId => data['ubicacion_id']?.toString() ?? '';
  String get inventarioId => data['inventario_id']?.toString() ?? '';
  String get usuarioRechequeo => data['usuario_rechequeo']?.toString() ?? '';
  int get totalProductos => (data['total_productos'] as num?)?.toInt() ?? (items.length);

  Timestamp? get horaFin => data['hora_fin'] is Timestamp ? data['hora_fin'] as Timestamp : null;
  List<dynamic> get items => (data['items'] as List?) ?? const [];
  List<dynamic> get itemsRechequeados => (data['items_rechequeados'] as List?) ?? const [];

  bool get esRechequeado => estado == 'rechequeo_finalizado';
  bool get pendiente => estado == 'pendiente_revision' || estado == 'rechequeo_finalizado';
  bool get enRechequeo => estado == 'rechequeo' || estado == 'con_fallas';
  bool get aprobado => estado == 'aprobado';

  DateTime? get fecha => horaFin?.toDate();

  double cantidadFinal(String idProducto, dynamic original) {
    double cantidad = ((original['cantidad'] ?? 0) as num).toDouble();
    if (!esRechequeado) return cantidad;
    for (final item in itemsRechequeados) {
      if (item['id_producto'] == idProducto) {
        return ((item['cantidad'] ?? 0) as num).toDouble();
      }
    }
    return cantidad;
  }
}
