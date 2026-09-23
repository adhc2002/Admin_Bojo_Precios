import 'package:flutter/material.dart';
import '../models/auditoria_report_model.dart';

class ReviewReportSheet extends StatelessWidget {
  final AuditoriaReport report;
  final Map<String, double>? masterStock;
  final VoidCallback onExport;
  final VoidCallback onDelete;
  final VoidCallback onRecheck;
  final VoidCallback onApprove;

  const ReviewReportSheet({
    super.key,
    required this.report,
    required this.masterStock,
    required this.onExport,
    required this.onDelete,
    required this.onRecheck,
    required this.onApprove,
  });

  @override
  Widget build(BuildContext context) {
    final canAction = report.pendiente;

    return SafeArea(
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFD7DDE5),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 17, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          report.pasillo,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${report.usuario} · ${report.totalProductos} productos',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: onDelete,
                    tooltip: 'Cancelar reporte',
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.redAccent,
                    ),
                  ),
                  IconButton(
                    onPressed: onExport,
                    tooltip: 'Exportar',
                    icon: const Icon(
                      Icons.download_rounded,
                      color: Colors.green,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                itemCount: report.items.length,
                itemBuilder: (_, i) {
                  final item = report.items[i];
                  final id = item['id_producto'].toString();
                  final finalQty = report.cantidadFinal(id, item);
                  final system = masterStock?[id];
                  final dif = system == null ? null : finalQty - system;
                  final ok = dif == 0;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 9),
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: system == null
                          ? const Color(0xFFF8FAFC)
                          : ok
                          ? Colors.green.shade50
                          : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: system == null
                            ? const Color(0xFFE7ECF2)
                            : ok
                            ? Colors.green.shade200
                            : Colors.red.shade200,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['nombre']?.toString() ?? 'Producto',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'ID: $id',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _Val(
                          label: 'Sistema',
                          value: system == null ? '—' : _fmt(system),
                        ),
                        _Val(
                          label: report.esRechequeado ? 'Final' : 'Físico',
                          value: _fmt(finalQty),
                        ),
                        if (dif == null)
                          const SizedBox(width: 10)
                        else
                          Container(
                            margin: const EdgeInsets.only(left: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: (ok ? Colors.green : Colors.red)
                                  .withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              dif > 0 ? '+${_fmt(dif)}' : _fmt(dif),
                              style: TextStyle(
                                color: ok
                                    ? Colors.green.shade700
                                    : Colors.redAccent,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
            if (canAction)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .06),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onRecheck,
                        icon: const Icon(Icons.sync_problem_rounded),
                        label: const Text('PEDIR RECHEQUEO'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.green.shade600,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: onApprove,
                        icon: const Icon(Icons.check_circle_rounded),
                        label: const Text('APROBAR REPORTE'),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}

class _Val extends StatelessWidget {
  final String label, value;

  const _Val({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Container(
    width: 72,
    margin: const EdgeInsets.only(left: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label, style: TextStyle(fontSize: 9, color: Colors.grey.shade500)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
      ],
    ),
  );
}
