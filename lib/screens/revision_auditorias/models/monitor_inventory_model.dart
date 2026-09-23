class InventoryComparison {
  final String id;
  final String nombre;
  final double sistema;
  final double fisico;
  final bool definitivo;
  final String estado;
  final bool diferenciaProvisional;

  const InventoryComparison({
    required this.id,
    required this.nombre,
    required this.sistema,
    required this.fisico,
    required this.definitivo,
    required this.estado,
    this.diferenciaProvisional = false,
  });

  double get diferencia => fisico - sistema;
  bool get auditado => definitivo;
  bool get cuadra => definitivo && diferencia == 0;
}

class InventoryMonitorResult {
  final List<InventoryComparison> pendientes;
  final List<InventoryComparison> faltantes;
  final List<InventoryComparison> diferencias;
  final List<InventoryComparison> perfectos;

  final int ubicacionesEsperadas;
  final int ubicacionesCompletas;
  final List<String> ubicacionesPendientes;
  final List<String> ubicacionesDesconocidas;
  final List<String> ubicacionesDuplicadas;
  final bool maestroCargado;
  final bool inventarioCompleto;

  const InventoryMonitorResult({
    required this.pendientes,
    required this.faltantes,
    required this.diferencias,
    required this.perfectos,
    required this.ubicacionesEsperadas,
    required this.ubicacionesCompletas,
    required this.ubicacionesPendientes,
    required this.ubicacionesDesconocidas,
    required this.ubicacionesDuplicadas,
    required this.maestroCargado,
    required this.inventarioCompleto,
  });

  int get total =>
      pendientes.length + faltantes.length + diferencias.length + perfectos.length;

  int get auditados => faltantes.length + diferencias.length + perfectos.length;

  bool get puedeCalcularFaltanteReal =>
      maestroCargado && inventarioCompleto && ubicacionesDesconocidas.isEmpty && ubicacionesDuplicadas.isEmpty;
}
