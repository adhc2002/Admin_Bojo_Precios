import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/auditoria_report_model.dart';
import 'auditoria_status_badge.dart';

class AuditReportCard extends StatelessWidget {
  final AuditoriaReport report;
  final VoidCallback onTap;
  const AuditReportCard({super.key, required this.report, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final date = report.fecha == null ? '--' : DateFormat('dd MMM yyyy · hh:mm a').format(report.fecha!);
    return Card(
      margin: const EdgeInsets.only(bottom: 10), elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFE7ECF2))),
      child: InkWell(borderRadius: BorderRadius.circular(18), onTap: onTap, child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Container(width: 48, height: 48, decoration: BoxDecoration(color: const Color(0xFF0284C7).withValues(alpha: .08), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.inventory_2_rounded, color: Color(0xFF0284C7))),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Expanded(child: Text(report.pasillo, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0F172A)))), AuditoriaStatusBadge(estado: report.estado)]),
            const SizedBox(height: 7),
            Text('Auditor: ${report.usuario}', style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w600, fontSize: 12)),
            const SizedBox(height: 3), Text(date, style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
          ])),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text('${report.totalProductos}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)), Text('productos', style: TextStyle(fontSize: 10, color: Colors.grey.shade500)), const SizedBox(height: 4), const Icon(Icons.chevron_right_rounded, color: Colors.grey)]),
        ]),
      )),
    );
  }
}
