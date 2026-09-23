import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/reporte_z_model.dart';

class FinancialDraft {
  final double ventaSistema;
  final double faltante;
  final List<ReporteZDia> reportes;
  const FinancialDraft({required this.ventaSistema, required this.faltante, required this.reportes});
}

class FinancialLocalService {
  String _prefix(String sede) => 'auditoria_z_$sede';

  Future<void> save(String sede, double ventaSistema, double faltante, List<ReporteZDia> reportes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('${_prefix(sede)}_venta', ventaSistema.toString());
    await prefs.setString('${_prefix(sede)}_faltante', faltante.toString());
    await prefs.setString('${_prefix(sede)}_reportes', jsonEncode(reportes.map((e) => e.toMap()).toList()));
    await prefs.setString('ventaSistema', ventaSistema.toString());
    await prefs.setString('faltante', faltante.toString());
    await prefs.setString('reportesZ', jsonEncode(reportes.map((e) => e.toMap()).toList()));
  }

  Future<FinancialDraft> load(String sede) async {
    final prefs = await SharedPreferences.getInstance();
    final ventaRaw = prefs.getString('${_prefix(sede)}_venta') ?? (sede == 'sanare' ? prefs.getString('ventaSistema') : null) ?? '';
    final faltanteRaw = prefs.getString('${_prefix(sede)}_faltante') ?? (sede == 'sanare' ? prefs.getString('faltante') : null) ?? '';
    final zRaw = prefs.getString('${_prefix(sede)}_reportes') ?? (sede == 'sanare' ? prefs.getString('reportesZ') : null);
    final reportes = <ReporteZDia>[];
    if (zRaw != null) {
      try {
        final decoded = jsonDecode(zRaw) as List;
        reportes.addAll(decoded.map((e) => ReporteZDia.fromMap(Map<dynamic, dynamic>.from(e))));
      } catch (_) {}
    }
    if (reportes.isEmpty) reportes.add(ReporteZDia());
    return FinancialDraft(
      ventaSistema: double.tryParse(ventaRaw.replaceAll(',', '.')) ?? 0,
      faltante: double.tryParse(faltanteRaw.replaceAll(',', '.')) ?? 0,
      reportes: reportes,
    );
  }

  Future<void> clear(String sede) async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in ['${_prefix(sede)}_venta', '${_prefix(sede)}_faltante', '${_prefix(sede)}_reportes', if (sede == 'sanare') 'ventaSistema', if (sede == 'sanare') 'faltante', if (sede == 'sanare') 'reportesZ']) {
      await prefs.remove(key);
    }
  }
}
