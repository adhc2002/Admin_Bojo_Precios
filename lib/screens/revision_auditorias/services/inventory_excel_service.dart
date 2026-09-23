import 'package:excel/excel.dart' hide Border;
import 'package:file_picker/file_picker.dart';

class ExcelInventoryData {
  final Map<String, double> stock;
  final Map<String, String> names;
  final String fileName;
  const ExcelInventoryData({required this.stock, required this.names, required this.fileName});
}

class InventoryExcelService {
  String safeValue(Data? cell) {
    if (cell == null || cell.value == null) return '';
    final value = cell.value;
    var result = value.toString();
    try {
      final dynamic dynamicValue = value;
      if (dynamicValue.value != null) result = dynamicValue.value.toString();
    } catch (_) {}
    if (result.toLowerCase().contains('e+')) {
      final parsed = double.tryParse(result);
      if (parsed != null) result = parsed.toInt().toString();
    }
    if (result.endsWith('.0')) result = result.substring(0, result.length - 2);
    return result.trim();
  }

  Future<ExcelInventoryData?> pickMaster() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'xls'],
      withData: true,
    );
    if (result == null || result.files.single.bytes == null) return null;
    final bytes = result.files.single.bytes!;
    final excel = Excel.decodeBytes(bytes);
    if (excel.tables.isEmpty) throw Exception('El Excel no contiene hojas.');
    final sheet = excel.tables[excel.tables.keys.first]!;
    final stock = <String, double>{};
    final names = <String, String>{};
    for (var i = 1; i < sheet.rows.length; i++) {
      final row = sheet.rows[i];
      if (row.isEmpty) continue;
      final id = safeValue(row.isNotEmpty ? row[0] : null).replaceAll('/', '-');
      if (id.isEmpty || id.toLowerCase() == 'nan' || id.toLowerCase() == 'null') continue;
      final name = row.length > 1 ? safeValue(row[1]) : '';
      final raw = row.length > 2 ? safeValue(row[2]).replaceAll(',', '.') : '0';
      stock[id] = double.tryParse(raw) ?? 0;
      names[id] = name;
    }
    return ExcelInventoryData(stock: stock, names: names, fileName: result.files.single.name);
  }

  List<int>? exportGlobal(Map<String, double> stock, Map<String, String> names, Map<String, double> physical) {
    final excel = Excel.createExcel();
    final sheet = excel['Auditoria Global'];
    sheet.appendRow([TextCellValue('Código'), TextCellValue('Nombre'), TextCellValue('Stock Sistema'), TextCellValue('Stock Físico'), TextCellValue('Diferencia'), TextCellValue('Estado')]);
    final ids = {...stock.keys, ...physical.keys}.toList();
    for (final id in ids) {
      final sistema = stock[id] ?? 0;
      final fisico = physical[id] ?? 0;
      final dif = fisico - sistema;
      var estado = 'Cuadra Perfecto';
      if (dif > 0) estado = 'Sobrante';
      else if (dif < 0 && fisico > 0) estado = 'Faltante';
      else if (fisico == 0 && sistema > 0) estado = 'No Auditado / Faltante Total';
      sheet.appendRow([TextCellValue(id), TextCellValue(names[id] ?? 'Desconocido'), DoubleCellValue(sistema), DoubleCellValue(fisico), DoubleCellValue(dif), TextCellValue(estado)]);
    }
    return excel.save();
  }

  List<int>? exportReport(Map<String, dynamic> reporte) {
    final excel = Excel.createExcel();
    final sheet = excel['Conteo Físico Socio'];
    sheet.appendRow([TextCellValue('Código'), TextCellValue('Nombre'), TextCellValue('Físico Contado'), TextCellValue('Rechequeo'), TextCellValue('Físico Final')]);
    final items = reporte['items'] as List? ?? const [];
    final recheq = reporte['items_rechequeados'] as List? ?? const [];
    final esRecheq = reporte['estado'] == 'rechequeo_finalizado';
    for (final item in items) {
      final id = item['id_producto'].toString();
      final original = ((item['cantidad'] ?? 0) as num).toDouble();
      double? rc;
      if (esRecheq) {
        for (final r in recheq) { if (r['id_producto'] == id) { rc = ((r['cantidad'] ?? 0) as num).toDouble(); break; } }
      }
      sheet.appendRow([TextCellValue(id), TextCellValue(item['nombre']?.toString() ?? 'Desconocido'), DoubleCellValue(original), TextCellValue(rc?.toString() ?? '--'), DoubleCellValue(rc ?? original)]);
    }
    return excel.save();
  }
}
