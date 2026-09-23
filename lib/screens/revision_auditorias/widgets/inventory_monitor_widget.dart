import 'package:flutter/material.dart';
import '../models/monitor_inventory_model.dart';
import '../models/ubicacion_inventario_model.dart';
import 'empty_state.dart';
import 'summary_stat_card.dart';

class InventoryMonitorWidget extends StatelessWidget {
  final Map<String, double>? stock;
  final Map<String, String>? names;
  final Map<String, double> physical;
  final String filter;
  final ValueChanged<String> onFilter;
  final VoidCallback onUpload;
  final VoidCallback onClear;
  final VoidCallback onExport;
  final VoidCallback onManageLocations;
  final VoidCallback onCloseInventory;
  final VoidCallback onRequestGroupRecheck;
  final VoidCallback onSelectDate;
  final DateTime inventoryDate;
  final List<UbicacionInventario> locations;
  final int completeLocations;
  final List<String> pendingLocations;
  final List<String> unknownLocations;
  final List<String> duplicateLocations;
  final bool inventoryComplete;
  final bool usedApprovedReports;
  final String? fileName;

  const InventoryMonitorWidget({
    super.key,
    required this.stock,
    required this.names,
    required this.physical,
    required this.filter,
    required this.onFilter,
    required this.onUpload,
    required this.onClear,
    required this.onExport,
    required this.onManageLocations,
    required this.onCloseInventory,
    required this.onRequestGroupRecheck,
    required this.onSelectDate,
    required this.inventoryDate,
    required this.locations,
    required this.completeLocations,
    required this.pendingLocations,
    required this.unknownLocations,
    required this.duplicateLocations,
    required this.inventoryComplete,
    required this.usedApprovedReports,
    this.fileName,
  });

  InventoryMonitorResult get result {
    if (stock == null) {
      return const InventoryMonitorResult(
        pendientes: [],
        faltantes: [],
        diferencias: [],
        perfectos: [],
        ubicacionesEsperadas: 0,
        ubicacionesCompletas: 0,
        ubicacionesPendientes: [],
        ubicacionesDesconocidas: [],
        ubicacionesDuplicadas: [],
        maestroCargado: false,
        inventarioCompleto: false,
      );
    }

    final definitivos =
        inventoryComplete &&
        unknownLocations.isEmpty &&
        duplicateLocations.isEmpty &&
        locations.isNotEmpty;
    final faltantes = <InventoryComparison>[];
    final diferencias = <InventoryComparison>[];
    final perfectos = <InventoryComparison>[];
    final provisionales = <InventoryComparison>[];

    for (final e in stock!.entries) {
      final hasPhysical = physical.containsKey(e.key);
      final fisico = physical[e.key] ?? 0;
      final diff = fisico - e.value;
      final comparison = InventoryComparison(
        id: e.key,
        nombre: names?[e.key] ?? 'Desconocido',
        sistema: e.value,
        fisico: fisico,
        definitivo: definitivos && hasPhysical,
        diferenciaProvisional:
            !definitivos && hasPhysical && diff.abs() > 0.000001,
        estado: !definitivos
            ? (hasPhysical ? 'provisional' : 'pendiente')
            : !hasPhysical
            ? 'sin_conteo'
            : diff.abs() <= 0.000001
            ? 'cuadra'
            : diff < 0
            ? 'diferencia'
            : 'sobrante',
      );

      if (!definitivos) {
        provisionales.add(comparison);
      } else if (!hasPhysical) {
      } else if (diff.abs() <= 0.000001) {
        perfectos.add(comparison);
      } else if (diff < 0) {
        faltantes.add(comparison);
        diferencias.add(comparison);
      } else {
        diferencias.add(comparison);
      }
    }

    return InventoryMonitorResult(
      pendientes: provisionales,
      faltantes: faltantes,
      diferencias: diferencias,
      perfectos: perfectos,
      ubicacionesEsperadas: locations.where((e) => e.activa).length,
      ubicacionesCompletas: completeLocations,
      ubicacionesPendientes: pendingLocations,
      ubicacionesDesconocidas: unknownLocations,
      ubicacionesDuplicadas: duplicateLocations,
      maestroCargado: true,
      inventarioCompleto: definitivos,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (stock == null) {
      return AuditEmptyState(
        title: 'Inventario maestro no cargado',
        subtitle:
            'Carga el Excel para activar la conciliación. El faltante real permanecerá bloqueado hasta cerrar todas las ubicaciones esperadas.',
        icon: Icons.table_chart_rounded,
        action: onUpload,
        actionLabel: 'Cargar Excel maestro',
      );
    }

    final r = result;
    final list = switch (filter) {
      'pendientes' => r.inventarioCompleto ? r.diferencias : r.pendientes,
      'faltantes' => r.faltantes,
      'diferencias' => r.diferencias,
      _ => r.perfectos,
    };

    final expected = r.ubicacionesEsperadas;
    final progress = expected == 0
        ? 0.0
        : (r.ubicacionesCompletas / expected).clamp(0.0, 1.0);

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          color: Colors.white,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Monitor de inventario',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${_date(inventoryDate)} · ${fileName ?? '${stock!.length} productos base'}',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: onSelectDate,
                    icon: const Icon(Icons.event_rounded, size: 17),
                    label: const Text('Fecha'),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: onManageLocations,
                    tooltip: 'Ubicaciones consolidadas',
                    icon: const Icon(Icons.account_tree_rounded),
                  ),
                  IconButton(
                    onPressed: onExport,
                    tooltip: 'Exportar',
                    icon: const Icon(Icons.download_rounded),
                  ),
                  IconButton(
                    onPressed: onUpload,
                    tooltip: 'Actualizar Excel',
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'clear') onClear();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'clear',
                        child: Text('Descartar Excel'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: r.inventarioCompleto
                      ? Colors.green.withValues(alpha: .07)
                      : Colors.orange.withValues(alpha: .07),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: r.inventarioCompleto
                        ? Colors.green.withValues(alpha: .18)
                        : Colors.orange.withValues(alpha: .18),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          r.inventarioCompleto
                              ? Icons.verified_rounded
                              : Icons.hourglass_top_rounded,
                          size: 18,
                          color: r.inventarioCompleto
                              ? Colors.green.shade700
                              : Colors.orange.shade800,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            expected == 0
                                ? 'Configura las ubicaciones esperadas antes de calcular faltantes.'
                                : r.inventarioCompleto
                                ? 'Inventario completo: ya se puede calcular el faltante real.'
                                : 'Seguimiento activo: puedes ver las diferencias provisionales con los inventarios que ya llegaron.',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Text(
                          '${r.ubicacionesCompletas}/$expected',
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: expected == 0 ? null : progress,
                        minHeight: 7,
                      ),
                    ),
                    if (r.ubicacionesPendientes.isNotEmpty) ...[
                      const SizedBox(height: 9),
                      Text(
                        'Pendientes: ${r.ubicacionesPendientes.join(' · ')}',
                        style: TextStyle(
                          color: Colors.orange.shade800,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    if (r.ubicacionesDesconocidas.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Nombres sin asignar: ${r.ubicacionesDesconocidas.join(' · ')}',
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    if (r.ubicacionesDuplicadas.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Reportes duplicados: ${r.ubicacionesDuplicadas.join(' · ')}',
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (r.inventarioCompleto)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: .07),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: Colors.green.withValues(alpha: .18),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lock_rounded, color: Colors.green),
                      const SizedBox(width: 9),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Inventario listo para cierre',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Al cerrar se actualiza el stock de la sede con la suma consolidada, no con reportes individuales.',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: onCloseInventory,
                        icon: const Icon(Icons.lock_rounded, size: 17),
                        label: const Text('Cerrar inventario'),
                      ),
                    ],
                  ),
                ),
              if (r.inventarioCompleto &&
                  (r.faltantes.isNotEmpty || r.diferencias.isNotEmpty))
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: .07),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: Colors.orange.withValues(alpha: .18),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.sync_problem_rounded,
                        color: Colors.orange,
                      ),
                      const SizedBox(width: 9),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hay diferencias que requieren validación',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Puedes solicitar un rechequeo grupal para todos los inventarios que participaron en este cierre.',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: onRequestGroupRecheck,
                        icon: const Icon(Icons.sync_rounded, size: 17),
                        label: const Text('Rechequear inventarios'),
                      ),
                    ],
                  ),
                ),
              LayoutBuilder(
                builder: (_, c) {
                  final wide = c.maxWidth > 850;
                  final cards = [
                    SummaryStatCard(
                      label: 'Provisionales',
                      value:
                          '${r.pendientes.where((e) => e.diferenciaProvisional).length}',
                      icon: Icons.hourglass_top_rounded,
                      color: Colors.orange,
                      onTap: () => onFilter('pendientes'),
                    ),
                    SummaryStatCard(
                      label: 'Faltantes reales',
                      value: '${r.faltantes.length}',
                      icon: Icons.warning_amber_rounded,
                      color: Colors.redAccent,
                      onTap: r.inventarioCompleto
                          ? () => onFilter('faltantes')
                          : null,
                    ),
                    SummaryStatCard(
                      label: 'Diferencias',
                      value: '${r.diferencias.length}',
                      icon: Icons.compare_arrows_rounded,
                      color: Colors.deepOrange,
                      onTap: r.inventarioCompleto
                          ? () => onFilter('diferencias')
                          : null,
                    ),
                    SummaryStatCard(
                      label: 'Cuadran',
                      value: '${r.perfectos.length}',
                      icon: Icons.verified_rounded,
                      color: Colors.green,
                      onTap: r.inventarioCompleto
                          ? () => onFilter('perfectos')
                          : null,
                    ),
                  ];
                  return GridView.count(
                    crossAxisCount: wide ? 4 : 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: wide ? 2.35 : 2.3,
                    children: cards,
                  );
                },
              ),
            ],
          ),
        ),
        if (!r.inventarioCompleto)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
            color: const Color(0xFFFFF7ED),
            child: const Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 17,
                  color: Color(0xFF9A3412),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Las diferencias provisionales se calculan con los inventarios ya aprobados. El faltante real solo se confirma cuando todas las ubicaciones están completas.',
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF9A3412),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: list.isEmpty
              ? AuditEmptyState(
                  title: filter == 'pendientes'
                      ? 'Inventario esperando cierre'
                      : 'No hay productos en esta categoría',
                  subtitle: filter == 'pendientes' && !r.inventarioCompleto
                      ? 'Aquí ves el resultado provisional con los inventarios que ya fueron aprobados.'
                      : null,
                  icon: filter == 'pendientes'
                      ? Icons.hourglass_empty_rounded
                      : Icons.done_all_rounded,
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(18),
                  itemCount: list.length,
                  itemBuilder: (_, i) => _InventoryRow(
                    item: list[i],
                    definitivo: r.inventarioCompleto,
                  ),
                ),
        ),
      ],
    );
  }

  static String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

class _InventoryRow extends StatelessWidget {
  final InventoryComparison item;
  final bool definitivo;

  const _InventoryRow({required this.item, required this.definitivo});

  @override
  Widget build(BuildContext context) {
    final color = item.diferenciaProvisional
        ? Colors.orange
        : !definitivo
        ? Colors.blueGrey
        : item.cuadra
        ? Colors.green
        : Colors.redAccent;

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withValues(alpha: .18)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.nombre,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  'ID: ${item.id}',
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                ),
              ],
            ),
          ),
          _Cell(label: 'Sistema', value: _fmt(item.sistema)),
          _Cell(label: 'Físico', value: _fmt(item.fisico)),
          Container(
            margin: const EdgeInsets.only(left: 14),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              item.diferenciaProvisional
                  ? 'PROV ${item.diferencia > 0 ? '+' : ''}${_fmt(item.diferencia)}'
                  : !definitivo
                  ? 'EN ESPERA'
                  : item.diferencia > 0
                  ? '+${_fmt(item.diferencia)}'
                  : _fmt(item.diferencia),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}

class _Cell extends StatelessWidget {
  final String label;
  final String value;

  const _Cell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Container(
    width: 85,
    margin: const EdgeInsets.only(left: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
        ),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    ),
  );
}
