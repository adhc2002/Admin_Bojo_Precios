class AuditoriaTemporal {
  final String id;
  final String inventarioId;
  final String productoId;
  final String usuarioId;
  final String usuarioNombre;
  final DateTime? reservadoEn;
  final DateTime? expiraEn;
  final String estado;

  const AuditoriaTemporal({
    required this.id,
    required this.inventarioId,
    required this.productoId,
    required this.usuarioId,
    required this.usuarioNombre,
    required this.reservadoEn,
    required this.expiraEn,
    required this.estado,
  });

  bool get activa => estado == 'reservado';
  bool get vencida => expiraEn != null && expiraEn!.isBefore(DateTime.now());
}
