import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'revision_auditorias/models/auditoria_report_model.dart';
import 'revision_auditorias/models/reporte_z_model.dart';
import 'revision_auditorias/models/ubicacion_inventario_model.dart';
import 'revision_auditorias/services/auditoria_firestore_service.dart';
import 'revision_auditorias/services/financial_local_service.dart';
import 'revision_auditorias/services/inventory_excel_service.dart';
import 'revision_auditorias/services/ubicaciones_inventario_service.dart';
import 'revision_auditorias/widgets/auditoria_status_badge.dart';
import 'revision_auditorias/widgets/empty_state.dart';
import 'revision_auditorias/widgets/financial_control_widget.dart';
import 'revision_auditorias/widgets/financial_history_sheet.dart';
import 'revision_auditorias/widgets/inventory_monitor_widget.dart';
import 'revision_auditorias/widgets/ubicaciones_consolidadas_sheet.dart';
import 'revision_auditorias/widgets/report_card.dart';
import 'revision_auditorias/widgets/review_report_sheet.dart';
import 'revision_auditorias/widgets/summary_stat_card.dart';

class RevisionAuditoriasScreen extends StatefulWidget {
  const RevisionAuditoriasScreen({super.key});

  @override
  State<RevisionAuditoriasScreen> createState() =>
      _RevisionAuditoriasScreenState();
}

class _RevisionAuditoriasScreenState extends State<RevisionAuditoriasScreen> {
  static const _primary = Color(0xFF0F172A);
  static const _accent = Color(0xFF0284C7);
  static const _background = Color(0xFFF6F8FB);

  final _auditService = AuditoriaFirestoreService();
  final _financialService = FinancialLocalService();
  final _excelService = InventoryExcelService();
  final _ubicacionesService = UbicacionesInventarioService();
  final _ventaCtrl = TextEditingController();
  final _faltanteCtrl = TextEditingController();
  final _pageController = PageController();

  String _sede = 'sanare';
  String _monitorFilter = 'faltantes';
  String _auditFilter = 'pendientes';
  String? _masterFileName;
  Map<String, double>? _masterStock;
  Map<String, String>? _masterNames;
  DateTime? _manualDate;
  DateTime _inventarioFecha = DateTime.now();
  double _ventaSistema = 0;
  double _faltante = 0;
  List<ReporteZDia> _zDays = [ReporteZDia()];
  int _section = 0;
  StreamSubscription? _financialLoadGuard;
  bool _loadingMasterFromCloud = false;

  @override
  void initState() {
    super.initState();
    _loadFinancialDraft();
    _loadPersistedMaster();
  }

  @override
  void dispose() {
    _ventaCtrl.dispose();
    _faltanteCtrl.dispose();
    _pageController.dispose();
    _financialLoadGuard?.cancel();
    super.dispose();
  }

  double get _totalZ => _zDays.fold(0, (sum, d) => sum + d.total);
  double get _ventaTeorica => _ventaSistema + _faltante;
  double get _porcentaje =>
      _ventaSistema <= 0 ? 0 : (_faltante / _ventaSistema) * 100;
  double get _diferencia => _totalZ - _ventaTeorica;

  Future<void> _loadFinancialDraft() async {
    final draft = await _financialService.load(_sede);
    if (!mounted) return;
    setState(() {
      _ventaSistema = draft.ventaSistema;
      _faltante = draft.faltante;
      _zDays = draft.reportes;
      _ventaCtrl.text = draft.ventaSistema == 0
          ? ''
          : draft.ventaSistema.toString();
      _faltanteCtrl.text = draft.faltante == 0 ? '' : draft.faltante.toString();
    });
  }

  Future<void> _saveFinancialDraft() =>
      _financialService.save(_sede, _ventaSistema, _faltante, _zDays);

  Future<void> _changeSede(String value) async {
    setState(() {
      _sede = value;
      _masterStock = null;
      _masterNames = null;
      _masterFileName = null;
    });
    await _loadFinancialDraft();
    await _loadPersistedMaster();
  }

  Future<void> _loadPersistedMaster() async {
    if (_loadingMasterFromCloud) return;
    _loadingMasterFromCloud = true;
    try {
      final data = await _auditService.cargarMaestro(_sede);
      if (!mounted || data == null) return;
      final rawStock = (data['stock'] as Map?) ?? const {};
      final rawNames = (data['names'] as Map?) ?? const {};
      final stock = <String, double>{};
      final names = <String, String>{};
      for (final e in rawStock.entries) {
        stock[e.key.toString()] =
            (e.value as num?)?.toDouble() ??
            double.tryParse(e.value.toString()) ??
            0;
      }
      for (final e in rawNames.entries) {
        names[e.key.toString()] = e.value.toString();
      }
      setState(() {
        _masterStock = stock;
        _masterNames = names;
        _masterFileName = data['file_name']?.toString() ?? 'Maestro guardado';
      });
      _toast('Maestro restaurado: ${stock.length} productos.', Colors.blueGrey);
    } catch (e) {
      if (mounted)
        _toast(
          'No se pudo restaurar el Excel maestro guardado: $e',
          Colors.orange,
        );
    } finally {
      _loadingMasterFromCloud = false;
    }
  }

  List<AuditoriaReport> _reportsForSede(List<AuditoriaReport> all) {
    // Compatibilidad: reportes antiguos sin campo sede siguen visibles.
    return all.where((r) => r.sede.isEmpty || r.sede == _sede).toList();
  }

  bool _sameDay(DateTime? a, DateTime b) {
    if (a == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  List<UbicacionInventario> _activeLocations(
    List<UbicacionInventario> locations,
  ) => locations.where((e) => e.activa).toList();

  String? _resolveLocationId(
    AuditoriaReport report,
    List<UbicacionInventario> locations,
  ) {
    if (report.ubicacionId.isNotEmpty &&
        locations.any((e) => e.id == report.ubicacionId && e.activa)) {
      return report.ubicacionId;
    }

    final normalizedReport = normalizarUbicacion(report.pasillo);
    for (final location in locations.where((e) => e.activa)) {
      final candidates = <String>{
        location.nombre,
        ...location.alias,
      }.map(normalizarUbicacion);
      if (candidates.contains(normalizedReport)) return location.id;
    }
    return null;
  }

  _InventoryConsolidation _consolidateInventory(
    List<AuditoriaReport> reports,
    List<UbicacionInventario> locations,
  ) {
    final active = _activeLocations(locations);
    final byLocation = <String, List<AuditoriaReport>>{};
    final unknown = <String>{};

    final cycleReports = reports
        .where((r) => r.aprobado && _sameDay(r.fecha, _inventarioFecha))
        .toList();

    for (final report in cycleReports) {
      final locationId = _resolveLocationId(report, locations);
      if (locationId == null) {
        unknown.add(report.pasillo);
        continue;
      }
      byLocation.putIfAbsent(locationId, () => []).add(report);
    }

    final pending = <String>[];
    final duplicate = <String>[];
    final physical = <String, double>{};
    final acceptedReportIds = <String>[];
    final acceptedLocationIds = <String>[];
    final reportIdsByProduct = <String, Set<String>>{};

    for (final location in active) {
      final matching = byLocation[location.id] ?? const <AuditoriaReport>[];
      if (matching.isEmpty) {
        pending.add(location.nombre);
        continue;
      }
      if (matching.length > 1) {
        duplicate.add('${location.nombre} (${matching.length} reportes)');
        continue;
      }

      final report = matching.single;
      acceptedReportIds.add(report.id);
      acceptedLocationIds.add(location.id);
      for (final item in report.items) {
        final id = item['id_producto']?.toString();
        if (id == null || id.isEmpty) continue;
        final qty = report.cantidadFinal(id, item);
        physical[id] = (physical[id] ?? 0) + qty;
        reportIdsByProduct.putIfAbsent(id, () => <String>{}).add(report.id);
      }
    }

    final complete =
        active.isNotEmpty &&
        pending.isEmpty &&
        duplicate.isEmpty &&
        unknown.isEmpty &&
        acceptedLocationIds.length == active.length;

    return _InventoryConsolidation(
      physical: physical,
      pendingLocations: pending,
      unknownLocations: unknown.toList()..sort(),
      duplicateLocations: duplicate,
      complete: complete,
      reportIds: acceptedReportIds,
      locationIds: acceptedLocationIds,
      cycleReports: cycleReports,
      reportIdsByProduct: reportIdsByProduct.map(
        (k, v) => MapEntry(k, v.toList()),
      ),
    );
  }

  Future<void> _selectInventoryDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _inventarioFecha,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(
          context,
        ).copyWith(colorScheme: const ColorScheme.light(primary: _primary)),
        child: child!,
      ),
    );
    if (date != null) setState(() => _inventarioFecha = date);
  }

  void _openLocationsManager() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => UbicacionesConsolidadasSheet(
        sede: _sede,
        service: _ubicacionesService,
      ),
    );
  }

  Future<void> _closeConsolidatedInventory(
    List<AuditoriaReport> reports,
    List<UbicacionInventario> locations,
  ) async {
    final data = _consolidateInventory(reports, locations);
    if (_masterStock == null) {
      _toast('Carga primero el Excel maestro.', Colors.orange);
      return;
    }
    if (!data.complete) {
      _toast('El inventario todavía no está listo para cierre.', Colors.orange);
      return;
    }

    final missingProducts = _masterStock!.keys
        .where((id) => !data.physical.containsKey(id))
        .length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cerrar inventario consolidado'),
        content: Text(
          'Se consolidarán ${data.locationIds.length} ubicaciones y se actualizará el stock de ${data.physical.length} productos con conteo explícito. $missingProducts productos del maestro no aparecen en los reportes y no se modificarán. Esta acción representa el cierre de ${_formatDate(_inventarioFecha)}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cerrar y actualizar stock'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    _showLoader();
    try {
      await _auditService.cerrarInventarioConsolidado(
        sede: _sede,
        fechaCiclo: _inventoryDateKey(),
        physical: data.physical,
        reportes: data.reportIds,
        ubicaciones: data.locationIds,
      );
      if (mounted) Navigator.pop(context);
      _toast(
        'Inventario consolidado cerrado y stock actualizado.',
        Colors.green,
      );
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _toast('Error cerrando inventario: $e', Colors.redAccent);
    }
  }

  String _inventoryDateKey() =>
      '${_inventarioFecha.year.toString().padLeft(4, '0')}-${_inventarioFecha.month.toString().padLeft(2, '0')}-${_inventarioFecha.day.toString().padLeft(2, '0')}';

  Future<void> _pickExcel() async {
    try {
      final data = await _excelService.pickMaster();
      if (data == null) return;
      setState(() {
        _masterStock = data.stock;
        _masterNames = data.names;
        _masterFileName = data.fileName;
      });
      await _auditService.guardarMaestro(
        sede: _sede,
        stock: data.stock,
        names: data.names,
        fileName: data.fileName,
      );
      _toast(
        'Excel cargado y guardado: ${data.stock.length} productos base.',
        Colors.green,
      );
    } catch (e) {
      _toast('Error al leer Excel: $e', Colors.redAccent);
    }
  }

  Future<void> _clearExcel() async {
    setState(() {
      _masterStock = null;
      _masterNames = null;
      _masterFileName = null;
    });
    try {
      await _auditService.limpiarMaestro(_sede);
      _toast('Maestro descartado para $_sede.', Colors.orange);
    } catch (e) {
      _toast('No se pudo eliminar el maestro guardado: $e', Colors.redAccent);
    }
  }

  void _exportGlobal(Map<String, double> physical) {
    if (_masterStock == null || _masterNames == null) return;
    try {
      final bytes = _excelService.exportGlobal(
        _masterStock!,
        _masterNames!,
        physical,
      );
      if (bytes != null)
        _toast(
          'Reporte global generado en memoria. Integra file_saver/share_plus para guardarlo.',
          Colors.green,
        );
    } catch (e) {
      _toast('Error exportando: $e', Colors.redAccent);
    }
  }

  void _exportReport(AuditoriaReport report) {
    try {
      final bytes = _excelService.exportReport(report.data);
      if (bytes != null)
        _toast(
          'Reporte de ${report.usuario} generado en memoria.',
          Colors.green,
        );
    } catch (e) {
      _toast('Error exportando reporte: $e', Colors.redAccent);
    }
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _manualDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(
          context,
        ).copyWith(colorScheme: const ColorScheme.light(primary: _primary)),
        child: child!,
      ),
    );
    if (date != null) setState(() => _manualDate = date);
  }

  Future<void> _archiveFinancial() async {
    if (_ventaSistema <= 0) {
      _toast('Ingresa primero la venta depositada del sistema.', Colors.orange);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cerrar control financiero'),
        content: Text(
          'Se archivará el control de ${_manualDate == null ? 'hoy' : _formatDate(_manualDate!)} para ${_sede == 'sanare' ? 'Sanare' : 'Bojó'}. Esta operación conservará los datos en historial_financiero.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Seguir revisando'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cerrar y archivar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    _showLoader();
    try {
      await _auditService.archivarControl(
        fecha: _manualDate,
        sede: _sede,
        ventaSistema: _ventaSistema,
        faltante: _faltante,
        ventaTeorica: _ventaTeorica,
        totalZ: _totalZ,
        diferencia: _diferencia,
        porcentajeMerma: _porcentaje,
        reportesZ: _zDays.map((e) => e.toMap()).toList(),
      );
      await _financialService.clear(_sede);
      if (mounted) Navigator.pop(context);
      setState(() {
        _ventaSistema = 0;
        _faltante = 0;
        _ventaCtrl.clear();
        _faltanteCtrl.clear();
        _manualDate = null;
        _zDays = [ReporteZDia()];
      });
      _toast('Control archivado correctamente.', Colors.green);
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _toast('Error al archivar: $e', Colors.redAccent);
    }
  }

  Future<void> _deleteHistory(String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('¿Eliminar control?'),
        content: const Text(
          'Esta acción elimina el registro de historial_financiero de forma permanente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _auditService.eliminarControl(id);
    _toast('Control eliminado.', Colors.orange);
  }

  void _openHistory() => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => FractionallySizedBox(
      heightFactor: .90,
      child: FinancialHistorySheet(
        stream: _auditService.streamHistorial(),
        onDelete: _deleteHistory,
      ),
    ),
  );

  Future<void> _approve(AuditoriaReport report) async {
    if (_masterStock == null) {
      _toast(
        'Carga el Excel maestro antes de aprobar con seguridad.',
        Colors.orange,
      );
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('¿Aprobar este reporte?'),
        content: const Text(
          'El reporte quedará aprobado para el inventario consolidado. El stock de la sede no se actualizará todavía; solo se actualizará al cerrar el inventario completo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.green.shade600,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sí, actualizar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    _showLoader();
    try {
      await _auditService.aprobarReporte(idReporte: report.id, sede: _sede);
      if (mounted) Navigator.pop(context);
      if (mounted) Navigator.pop(context);
      _toast(
        'Reporte aprobado. Queda disponible para el cierre consolidado.',
        Colors.green,
      );
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _toast('Error aprobando reporte: $e', Colors.redAccent);
    }
  }

  Future<void> _requestRecheck(AuditoriaReport report) async {
    final ctrl = TextEditingController();
    final message = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Solicitar rechequeo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'El reporte volverá al estado de rechequeo. Puedes dejar una nota para el trabajador.',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: ctrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Ej.: Revisen el estante inferior...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.orange.shade700,
            ),
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            child: const Text('Solicitar'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (message == null) return;
    _showLoader();
    try {
      await _auditService.solicitarRechequeo(report.id, message);
      if (mounted) Navigator.pop(context);
      if (mounted) Navigator.pop(context);
      _toast('Rechequeo solicitado.', Colors.orange);
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _toast('Error solicitando rechequeo: $e', Colors.redAccent);
    }
  }

  Future<void> _requestConsolidatedRecheck(
    List<AuditoriaReport> reports,
    List<UbicacionInventario> locations,
  ) async {
    final data = _consolidateInventory(reports, locations);
    if (!data.complete || data.reportIds.isEmpty || _masterStock == null)
      return;

    final differingProducts = <String>[];
    for (final e in _masterStock!.entries) {
      final physical = data.physical[e.key];
      if (physical != null && (physical - e.value).abs() > 0.000001) {
        differingProducts.add(e.key);
      }
    }
    if (differingProducts.isEmpty) {
      _toast(
        'No hay diferencias definitivas que requieran rechequeo.',
        Colors.green,
      );
      return;
    }

    final affected = data.reportIds.map((id) {
      final report = data.cycleReports.firstWhere((r) => r.id == id);
      final location = _resolveLocationId(report, locations);
      final matchingLocation = locations
          .where((l) => l.id == location)
          .toList();
      final label = matchingLocation.isEmpty
          ? report.pasillo
          : matchingLocation.first.nombre;
      return '$label · ${report.usuario}';
    }).toList();

    final ctrl = TextEditingController(
      text:
          'Se detectaron diferencias en el inventario consolidado. Rechequeo grupal solicitado para validar los conteos que componen el cuadre. Productos con diferencia: ${differingProducts.length}.',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Solicitar rechequeo grupal'),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'La diferencia involucra ${data.reportIds.length} inventario(s):',
              ),
              const SizedBox(height: 8),
              ...affected.map(
                (e) => Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text('• $e', style: const TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Mensaje para todos',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.sync_problem_rounded),
            label: const Text('Rechequear todos'),
          ),
        ],
      ),
    );
    final message = ctrl.text.trim();
    ctrl.dispose();
    if (ok != true) return;

    _showLoader();
    try {
      await _auditService.solicitarRechequeoMultiples(
        reportIds: data.reportIds,
        mensaje: message.isEmpty
            ? 'Rechequeo grupal por diferencias en inventario consolidado.'
            : message,
        sede: _sede,
        fechaCiclo: _inventoryDateKey(),
      );
      if (mounted) Navigator.pop(context);
      _toast(
        'Se solicitó rechequeo a ${data.reportIds.length} inventarios.',
        Colors.orange,
      );
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _toast('Error solicitando rechequeo grupal: $e', Colors.redAccent);
    }
  }

  Future<void> _deleteReport(AuditoriaReport report) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('¿Cancelar reporte?'),
        content: const Text(
          'Se eliminará el documento de auditoria_reportes, igual que en la versión anterior. Úsalo solo para reportes erróneos o duplicados.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    _showLoader();
    try {
      await _auditService.eliminarReporte(report.id);
      if (mounted) Navigator.pop(context);
      if (mounted) Navigator.pop(context);
      _toast('Reporte cancelado y eliminado.', Colors.orange);
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _toast('Error al cancelar: $e', Colors.redAccent);
    }
  }

  void _openReview(AuditoriaReport report) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FractionallySizedBox(
        heightFactor: .94,
        child: ReviewReportSheet(
          report: report,
          masterStock: _masterStock,
          onExport: () => _exportReport(report),
          onDelete: () => _deleteReport(report),
          onRecheck: () => _requestRecheck(report),
          onApprove: () => _approve(report),
        ),
      ),
    );
  }

  void _showLoader() => showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(child: CircularProgressIndicator()),
  );

  void _toast(String message, Color color) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
        ),
      );
  static String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _primary,
        elevation: 0,
        titleSpacing: 20,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Centro de Control',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            Text(
              'Auditorías e inventario',
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 9, horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _accent.withValues(alpha: .18)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _sede,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: _accent,
                ),
                onChanged: (v) {
                  if (v != null) _changeSede(v);
                },
                items: const [
                  DropdownMenuItem(value: 'sanare', child: Text('Sanare')),
                  DropdownMenuItem(value: 'bojo', child: Text('Bojó')),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: _openHistory,
            tooltip: 'Historial financiero',
            icon: const Icon(Icons.history_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _auditService.streamReportes(),
        builder: (context, snapshot) {
          if (snapshot.hasError)
            return Center(
              child: Text('Error cargando auditorías: ${snapshot.error}'),
            );
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());
          final all = snapshot.data!.docs
              .map(AuditoriaReport.fromDocument)
              .toList();
          final reports = _reportsForSede(all);
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _ubicacionesService.stream(_sede),
            builder: (context, locationSnapshot) {
              final locations = locationSnapshot.hasData
                  ? locationSnapshot.data!.docs
                        .map(UbicacionInventario.fromDocument)
                        .toList()
                  : const <UbicacionInventario>[];
              return Column(
                children: [
                  _TopNavigation(
                    section: _section,
                    pending: reports.where((r) => r.pendiente).length,
                    recheck: reports.where((r) => r.enRechequeo).length,
                    approved: reports.where((r) => r.aprobado).length,
                    onSelected: (i) => setState(() => _section = i),
                  ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: KeyedSubtree(
                        key: ValueKey(_section),
                        child: _buildSection(reports, locations),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildSection(
    List<AuditoriaReport> reports,
    List<UbicacionInventario> locations,
  ) {
    final pending = reports.where((r) => r.pendiente).toList();
    final recheck = reports.where((r) => r.enRechequeo).toList();
    final approved = reports.where((r) => r.aprobado).toList();
    switch (_section) {
      case 1:
        return _auditsSection(pending, recheck, approved);
      case 2:
        return _inventorySection(reports, locations);
      case 3:
        return FinancialControlWidget(
          ventaController: _ventaCtrl,
          faltanteController: _faltanteCtrl,
          porcentaje: _porcentaje,
          ventaTeorica: _ventaTeorica,
          totalZ: _totalZ,
          diferencia: _diferencia,
          fecha: _manualDate,
          dias: _zDays,
          onVentaChanged: (v) {
            setState(() => _ventaSistema = v);
            _saveFinancialDraft();
          },
          onFaltanteChanged: (v) {
            setState(() => _faltante = v);
            _saveFinancialDraft();
          },
          onCajaChanged: _changeCaja,
          onAddDay: () {
            setState(() => _zDays.add(ReporteZDia()));
            _saveFinancialDraft();
          },
          onRemoveDay: (i) {
            setState(() => _zDays.removeAt(i));
            _saveFinancialDraft();
          },
          onDate: _selectDate,
          onHistory: _openHistory,
          onArchive: _archiveFinancial,
        );
      default:
        return _overviewSection(reports, pending, recheck, approved, locations);
    }
  }

  Widget _overviewSection(
    List<AuditoriaReport> reports,
    List<AuditoriaReport> pending,
    List<AuditoriaReport> recheck,
    List<AuditoriaReport> approved,
    List<UbicacionInventario> locations,
  ) {
    final consolidation = _consolidateInventory(reports, locations);
    final physical = consolidation.physical;
    final masterCount = _masterStock?.length ?? 0;
    return LayoutBuilder(
      builder: (_, c) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _HeroHeader(
            pending: pending.length,
            recheck: recheck.length,
            masterLoaded: _masterStock != null,
            sede: _sede,
            onReview: () => setState(() => _section = 1),
            onInventory: () => setState(() => _section = 2),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (_, inner) {
              final wide = inner.maxWidth > 850;
              final cards = [
                SummaryStatCard(
                  label: 'Pendientes de revisión',
                  value: '${pending.length}',
                  icon: Icons.pending_actions_rounded,
                  color: Colors.orange,
                  onTap: () => setState(() => _section = 1),
                ),
                SummaryStatCard(
                  label: 'En rechequeo',
                  value: '${recheck.length}',
                  icon: Icons.sync_problem_rounded,
                  color: Colors.redAccent,
                ),
                SummaryStatCard(
                  label: 'Aprobados',
                  value: '${approved.length}',
                  icon: Icons.verified_rounded,
                  color: Colors.green,
                ),
                SummaryStatCard(
                  label: 'Productos del maestro',
                  value: '$masterCount',
                  icon: Icons.table_chart_rounded,
                  color: _accent,
                  onTap: () => setState(() => _section = 2),
                ),
              ];
              return GridView.count(
                crossAxisCount: wide ? 4 : 2,
                childAspectRatio: wide ? 2.25 : 2.0,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                children: cards,
              );
            },
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ActionPanel(
                  title: 'Acción requerida',
                  icon: Icons.priority_high_rounded,
                  color: pending.isNotEmpty ? Colors.orange : Colors.green,
                  text: pending.isNotEmpty
                      ? '${pending.length} reportes esperan una decisión.'
                      : 'No hay reportes esperando decisión.',
                  button: pending.isNotEmpty
                      ? 'Revisar pendientes'
                      : 'Ver auditorías',
                  onTap: () => setState(() => _section = 1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionPanel(
                  title: 'Cuadre financiero',
                  icon: Icons.calculate_rounded,
                  color: _porcentaje <= .40 ? Colors.green : Colors.redAccent,
                  text: _ventaSistema <= 0
                      ? 'Aún no hay un control financiero cargado.'
                      : 'Merma actual: ${_porcentaje.toStringAsFixed(3)}%.',
                  button: 'Abrir cuadre Z',
                  onTap: () => setState(() => _section = 3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE7ECF2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Inventario global',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  _masterStock == null
                      ? 'Carga el Excel maestro para cruzar los conteos.'
                      : '$masterCount productos base · ${physical.length} con conteo consolidado.',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
                const SizedBox(height: 12),
                _masterStock == null
                    ? FilledButton.icon(
                        onPressed: _pickExcel,
                        icon: const Icon(Icons.upload_file_rounded),
                        label: const Text('Cargar Excel maestro'),
                      )
                    : OutlinedButton.icon(
                        onPressed: () => setState(() => _section = 2),
                        icon: const Icon(Icons.open_in_new_rounded),
                        label: const Text('Abrir monitor'),
                      ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _RecentReports(reports: reports.take(6).toList(), onTap: _openReview),
        ],
      ),
    );
  }

  Widget _auditsSection(
    List<AuditoriaReport> pending,
    List<AuditoriaReport> recheck,
    List<AuditoriaReport> approved,
  ) {
    final reports = _auditFilter == 'pendientes'
        ? pending
        : _auditFilter == 'rechequeo'
        ? recheck
        : approved;
    final empty = _auditFilter == 'pendientes'
        ? 'No hay reportes pendientes de revisión.'
        : _auditFilter == 'rechequeo'
        ? 'No hay reportes en proceso de rechequeo.'
        : 'Aún no hay reportes aprobados.';
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Auditorías',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Flujo de revisión · $_sede',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${reports.length}',
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      color: _accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _AuditFilterChip(
                      label: 'Por revisar',
                      count: pending.length,
                      active: _auditFilter == 'pendientes',
                      onTap: () => setState(() => _auditFilter = 'pendientes'),
                    ),
                    _AuditFilterChip(
                      label: 'Rechequeo',
                      count: recheck.length,
                      active: _auditFilter == 'rechequeo',
                      onTap: () => setState(() => _auditFilter = 'rechequeo'),
                    ),
                    _AuditFilterChip(
                      label: 'Aprobados',
                      count: approved.length,
                      active: _auditFilter == 'aprobados',
                      onTap: () => setState(() => _auditFilter = 'aprobados'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: reports.isEmpty
              ? AuditEmptyState(
                  title: empty,
                  icon: _auditFilter == 'rechequeo'
                      ? Icons.sync_problem_rounded
                      : _auditFilter == 'aprobados'
                      ? Icons.verified_rounded
                      : Icons.fact_check_rounded,
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(18),
                  itemCount: reports.length,
                  itemBuilder: (_, i) => AuditReportCard(
                    report: reports[i],
                    onTap: () => _openReview(reports[i]),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _inventorySection(
    List<AuditoriaReport> reports,
    List<UbicacionInventario> locations,
  ) {
    final consolidation = _consolidateInventory(reports, locations);
    return InventoryMonitorWidget(
      stock: _masterStock,
      names: _masterNames,
      physical: consolidation.physical,
      filter: _monitorFilter,
      onFilter: (v) => setState(() => _monitorFilter = v),
      onUpload: _pickExcel,
      onClear: _clearExcel,
      onExport: () => _exportGlobal(consolidation.physical),
      onManageLocations: _openLocationsManager,
      onSelectDate: _selectInventoryDate,
      onCloseInventory: () => _closeConsolidatedInventory(reports, locations),
      onRequestGroupRecheck: () =>
          _requestConsolidatedRecheck(reports, locations),
      inventoryDate: _inventarioFecha,
      locations: locations,
      completeLocations: consolidation.locationIds.length,
      pendingLocations: consolidation.pendingLocations,
      unknownLocations: consolidation.unknownLocations,
      duplicateLocations: consolidation.duplicateLocations,
      inventoryComplete: consolidation.complete,
      usedApprovedReports: true,
      fileName: _masterFileName,
    );
  }

  void _changeCaja(String payload) {
    final split = payload.split('|');
    if (split.length != 3) return;
    final index = int.tryParse(split[0]);
    if (index == null || index < 0 || index >= _zDays.length) return;
    final key = split[1];
    final value = double.tryParse(split[2].replaceAll(',', '.')) ?? 0;
    final day = _zDays[index];
    if (key == 'caja1') day.caja1 = value;
    if (key == 'caja2') day.caja2 = value;
    if (key == 'caja3') day.caja3 = value;
    if (key == 'caja4') day.caja4 = value;
    if (key == 'caja5') day.caja5 = value;
    if (key == 'caja6') day.caja6 = value;
    setState(() {});
    _saveFinancialDraft();
  }
}

class _TopNavigation extends StatelessWidget {
  final int section;
  final int pending;
  final int recheck;
  final int approved;
  final ValueChanged<int> onSelected;
  const _TopNavigation({
    required this.section,
    required this.pending,
    required this.recheck,
    required this.approved,
    required this.onSelected,
  });
  @override
  Widget build(BuildContext context) => Container(
    color: Colors.white,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _Nav(
            label: 'Resumen',
            icon: Icons.dashboard_rounded,
            active: section == 0,
            onTap: () => onSelected(0),
          ),
          _Nav(
            label: 'Auditorías',
            icon: Icons.fact_check_rounded,
            count: pending,
            active: section == 1,
            onTap: () => onSelected(1),
          ),
          _Nav(
            label: 'Inventario',
            icon: Icons.inventory_2_rounded,
            active: section == 2,
            onTap: () => onSelected(2),
          ),
          _Nav(
            label: 'Cuadre Z',
            icon: Icons.calculate_rounded,
            active: section == 3,
            onTap: () => onSelected(3),
          ),
        ],
      ),
    ),
  );
}

class _Nav extends StatelessWidget {
  final String label;
  final IconData icon;
  final int? count;
  final bool active;
  final VoidCallback onTap;

  const _Nav({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
    this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Material(
        color: active ? const Color(0xFF0F172A) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 17,
                  color: active ? Colors.white : Colors.grey.shade600,
                ),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: active ? Colors.white : Colors.grey.shade700,
                  ),
                ),
                if ((count ?? 0) > 0) ...[
                  const SizedBox(width: 7),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: active
                          ? Colors.orange
                          : Colors.orange.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        color: active ? Colors.white : Colors.orange.shade800,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  final int pending, recheck;
  final bool masterLoaded;
  final String sede;
  final VoidCallback onReview, onInventory;

  const _HeroHeader({
    required this.pending,
    required this.recheck,
    required this.masterLoaded,
    required this.sede,
    required this.onReview,
    required this.onInventory,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E3A5F)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CONTROL DE ${sede == 'sanare' ? 'SANARE' : 'BOJÓ'}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .55),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Todo bajo control.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  pending > 0
                      ? '$pending auditorías requieren atención.'
                      : 'No hay auditorías pendientes de decisión.',
                  style: TextStyle(color: Colors.white.withValues(alpha: .72)),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton(
                      onPressed: onReview,
                      child: const Text('Ver auditorías'),
                    ),
                    OutlinedButton(
                      onPressed: onInventory,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: .25),
                        ),
                      ),
                      child: Text(
                        masterLoaded
                            ? 'Monitor de inventario'
                            : 'Cargar maestro',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(25),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$pending',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Text(
                  'pendientes',
                  style: TextStyle(color: Colors.white70, fontSize: 10),
                ),
                const SizedBox(height: 6),
                Text(
                  '$recheck rechequeo',
                  style: const TextStyle(
                    color: Colors.orangeAccent,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionPanel extends StatelessWidget {
  final String title, text, button;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _ActionPanel({
    required this.title,
    required this.text,
    required this.button,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: color.withValues(alpha: .20)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          text,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 12,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: onTap,
          icon: const Icon(Icons.arrow_forward_rounded, size: 16),
          label: Text(button),
        ),
      ],
    ),
  );
}

class _RecentReports extends StatelessWidget {
  final List<AuditoriaReport> reports;
  final ValueChanged<AuditoriaReport> onTap;

  const _RecentReports({required this.reports, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7ECF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Actividad reciente',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          if (reports.isEmpty)
            const Text(
              'Sin actividad reciente.',
              style: TextStyle(color: Colors.grey),
            )
          else
            ...reports.map(
              (r) => InkWell(
                onTap: () => onTap(r),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0284C7).withValues(alpha: .08),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(
                          Icons.assignment_rounded,
                          color: Color(0xFF0284C7),
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.pasillo,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              r.usuario,
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AuditoriaStatusBadge(estado: r.estado),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AuditFilterChip extends StatelessWidget {
  final String label;
  final int count;
  final bool active;
  final VoidCallback onTap;
  const _AuditFilterChip({
    required this.label,
    required this.count,
    required this.active,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: Material(
        color: active ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: active ? Colors.white : const Color(0xFF475569),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: active ? Colors.white : const Color(0xFF0284C7),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InventoryConsolidation {
  final Map<String, double> physical;
  final List<String> pendingLocations;
  final List<String> unknownLocations;
  final List<String> duplicateLocations;
  final bool complete;
  final List<String> reportIds;
  final List<String> locationIds;
  final List<AuditoriaReport> cycleReports;
  final Map<String, List<String>> reportIdsByProduct;

  const _InventoryConsolidation({
    required this.physical,
    required this.pendingLocations,
    required this.unknownLocations,
    required this.duplicateLocations,
    required this.complete,
    required this.reportIds,
    required this.locationIds,
    required this.cycleReports,
    required this.reportIdsByProduct,
  });
}
