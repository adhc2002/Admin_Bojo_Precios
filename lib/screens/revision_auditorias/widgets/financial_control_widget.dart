import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/reporte_z_model.dart';

class FinancialControlWidget extends StatelessWidget {
  final TextEditingController ventaController;
  final TextEditingController faltanteController;
  final double porcentaje;
  final double ventaTeorica;
  final double totalZ;
  final double diferencia;
  final DateTime? fecha;
  final List<ReporteZDia> dias;
  final ValueChanged<double> onVentaChanged;
  final ValueChanged<double> onFaltanteChanged;
  final ValueChanged<String> onCajaChanged;
  final VoidCallback onAddDay;
  final ValueChanged<int> onRemoveDay;
  final VoidCallback onDate;
  final VoidCallback onHistory;
  final VoidCallback onArchive;
  const FinancialControlWidget({super.key, required this.ventaController, required this.faltanteController, required this.porcentaje, required this.ventaTeorica, required this.totalZ, required this.diferencia, required this.fecha, required this.dias, required this.onVentaChanged, required this.onFaltanteChanged, required this.onCajaChanged, required this.onAddDay, required this.onRemoveDay, required this.onDate, required this.onHistory, required this.onArchive});

  @override
  Widget build(BuildContext context) {
    final ok = porcentaje <= .40;
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 1050;
      final summary = _summary(ok);
      final z = _zPanel(context);
      return SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(children: [
        Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Cuadre financiero', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))), const SizedBox(height: 4), Text('Conciliación de venta teórica contra reportes Z.', style: TextStyle(color: Colors.grey.shade600))])), OutlinedButton.icon(onPressed: onHistory, icon: const Icon(Icons.history_rounded), label: const Text('Historial'))]),
        const SizedBox(height: 18),
        if (wide) Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 4, child: summary), const SizedBox(width: 16), Expanded(flex: 6, child: z)]) else Column(children: [summary, const SizedBox(height: 16), z]),
      ]));
    });
  }

  Widget _summary(bool ok) => Column(children: [
    _Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Fecha a auditar', style: TextStyle(fontWeight: FontWeight.w800)), const SizedBox(height: 5), Row(children: [Expanded(child: Text(fecha == null ? 'Cierre de hoy · automático' : DateFormat('dd MMM yyyy').format(fecha!), style: TextStyle(color: Colors.grey.shade600))), OutlinedButton.icon(onPressed: onDate, icon: const Icon(Icons.calendar_month_rounded, size: 16), label: const Text('Cambiar'))])])),
    const SizedBox(height: 12),
    _Panel(child: Column(children: [_MoneyField(label: 'Venta depositada (sistema)', controller: ventaController, onChanged: onVentaChanged), const SizedBox(height: 14), _MoneyField(label: 'Faltante valorizado (auditoría)', controller: faltanteController, danger: true, onChanged: onFaltanteChanged)])),
    const SizedBox(height: 12),
    Container(width: double.infinity, padding: const EdgeInsets.all(22), decoration: BoxDecoration(color: ok ? Colors.green.shade50 : Colors.red.shade50, borderRadius: BorderRadius.circular(18), border: Border.all(color: ok ? Colors.green.shade200 : Colors.red.shade200)), child: Column(children: [Text('MERMA / FALTANTE', style: TextStyle(fontWeight: FontWeight.w800, color: ok ? Colors.green.shade800 : Colors.red.shade800)), const SizedBox(height: 5), Text('${porcentaje.toStringAsFixed(3)}%', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: ok ? Colors.green.shade700 : Colors.redAccent)), const SizedBox(height: 7), Text(ok ? 'Dentro del límite · máximo 0.40%' : 'Supera el límite permitido', style: TextStyle(fontWeight: FontWeight.w700, color: ok ? Colors.green.shade700 : Colors.redAccent))])),
    const SizedBox(height: 12),
    Container(width: double.infinity, padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(18)), child: Column(children: [Text('VENTA TEÓRICA TOTAL', style: TextStyle(color: Colors.white.withValues(alpha: .55), fontSize: 11, fontWeight: FontWeight.w700)), const SizedBox(height: 7), Text('Bs. ${ventaTeorica.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900))])),
  ]);

  Widget _zPanel(BuildContext context) => _Panel(child: Column(children: [Row(children: [const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Reportes Z', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)), SizedBox(height: 3), Text('Cortes diarios de las cajas', style: TextStyle(fontSize: 12, color: Colors.grey))])), FilledButton.icon(onPressed: onAddDay, icon: const Icon(Icons.add_rounded, size: 17), label: const Text('Agregar día'))]), const SizedBox(height: 15), ...dias.asMap().entries.map((entry) => _DayCard(index: entry.key, dia: entry.value, onRemove: () => onRemoveDay(entry.key), onChanged: onCajaChanged)), const SizedBox(height: 10), Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(16)), child: Column(children: [Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [_Result('TOTAL Z', totalZ, Colors.white), _Result('VENTA TEÓRICA', ventaTeorica, Colors.amber), _Result('DIFERENCIA', diferencia, diferencia >= 0 ? Colors.greenAccent : Colors.redAccent)]), const SizedBox(height: 14), SizedBox(width: double.infinity, child: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0284C7), padding: const EdgeInsets.symmetric(vertical: 14)), onPressed: onArchive, icon: const Icon(Icons.lock_outline_rounded), label: const Text('CERRAR Y ARCHIVAR CONTROL')))]))]));
}

class _Panel extends StatelessWidget { final Widget child; const _Panel({required this.child}); @override Widget build(BuildContext context) => Container(width: double.infinity, padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE7ECF2))), child: child); }
class _MoneyField extends StatelessWidget { final String label; final TextEditingController controller; final bool danger; final ValueChanged<double> onChanged; const _MoneyField({required this.label, required this.controller, this.danger = false, required this.onChanged}); @override Widget build(BuildContext context) => TextField(controller: controller, keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (v) => onChanged(double.tryParse(v.replaceAll(',', '.')) ?? 0), style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: danger ? Colors.redAccent : const Color(0xFF0F172A)), decoration: InputDecoration(labelText: label, prefixText: 'Bs. ', filled: true, fillColor: const Color(0xFFF8FAFC), border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none))); }
class _DayCard extends StatelessWidget { final int index; final ReporteZDia dia; final VoidCallback onRemove; final ValueChanged<String> onChanged; const _DayCard({required this.index, required this.dia, required this.onRemove, required this.onChanged}); @override Widget build(BuildContext context) { final values = [dia.caja1, dia.caja2, dia.caja3, dia.caja4, dia.caja5, dia.caja6]; final keys = ['caja1','caja2','caja3','caja4','caja5','caja6']; return Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color(0xFFE7ECF2))), child: Column(children: [Row(children: [Expanded(child: Text('DÍA ${index + 1}', style: const TextStyle(fontWeight: FontWeight.w800))), Text('Bs. ${dia.total.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w800)), if (index > 0) IconButton(onPressed: onRemove, icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20))]), GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: 6, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 2.4), itemBuilder: (_, i) => _CajaField(label: i == 5 ? 'Caja 6 · Verd.' : 'Caja ${i + 1} · Vív.', value: values[i], fieldKey: keys[i], onChanged: onChanged, verdura: i == 5, dayIndex: index))])); } }
class _CajaField extends StatelessWidget { final String label, fieldKey; final double value; final bool verdura; final ValueChanged<String> onChanged; final int dayIndex; const _CajaField({required this.label, required this.value, required this.fieldKey, required this.onChanged, required this.verdura, required this.dayIndex}); @override Widget build(BuildContext context) => TextFormField(initialValue: value == 0 ? '' : value.toString(), keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (v) => onChanged('$dayIndex|$fieldKey|$v'), decoration: InputDecoration(labelText: label, prefixText: 'Bs. ', filled: true, fillColor: verdura ? Colors.green.shade50 : Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6)), style: const TextStyle(fontWeight: FontWeight.w800)); }
class _Result extends StatelessWidget { final String label; final double value; final Color color; const _Result(this.label, this.value, this.color); @override Widget build(BuildContext context) => Expanded(child: Column(children: [Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54, fontSize: 9, fontWeight: FontWeight.w700)), const SizedBox(height: 4), Text('Bs. ${value.toStringAsFixed(2)}', style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w900))])); }
