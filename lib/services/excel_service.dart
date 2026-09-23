import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:cloud_firestore/cloud_firestore.dart';

class ExcelService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // EL FILTRO ANTIBASURA: Extrae el valor real sin importar cómo venga de Excel
  String _obtenerValor(Data? celda) {
    if (celda == null || celda.value == null) return '';
    final val = celda.value;
    String resultado = '';

    try {
      String tipo = val.runtimeType.toString();

      if (tipo.contains('Double')) {
        double numVal = (val as dynamic).value;
        if (numVal == numVal.toInt()) {
          resultado = numVal.toInt().toString(); // Evita el .0 en los códigos
        } else {
          resultado = numVal.toString();
        }
      }
      else if (tipo.contains('Int') ||
          tipo.contains('Text') ||
          tipo.contains('Bool')) {
        resultado = (val as dynamic).value.toString();
      } else {
        resultado = val.toString();
      }
    } catch (_) {
      resultado = val.toString();
    }

    // SALVAVIDAS: Si Excel lo mandó como notación científica (Ej: 7.597885e+12)
    if (resultado.toLowerCase().contains('e+')) {
      double? parsed = double.tryParse(resultado);
      if (parsed != null) resultado = parsed.toInt().toString();
    }

    // SALVAVIDAS: Si termina en .0 (Ej: 7591049001903.0)
    if (resultado.endsWith('.0')) {
      resultado = resultado.substring(0, resultado.length - 2);
    }

    return resultado.trim();
  }

  Future<Map<String, dynamic>> procesarExcelModular({
    required String modo,
    required bool upNombre,
    required bool upPrecio,
    required bool upUnidad,
    required bool upCategoria,
    String sede = 'sanare',
    Function(double)? onProgress,
  }) async {
    try {
      FilePickerResult? resultado = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
        withData: true,
      );

      if (resultado == null || resultado.files.single.bytes == null) {
        return {
          'exito': false,
          'mensaje': 'Operación cancelada por el usuario.',
          'errores': [],
        };
      }

      var excel = Excel.decodeBytes(resultado.files.single.bytes!);
      var hoja = excel.tables[excel.tables.keys.first]!;
      var batch = _db.batch();

      int contadorLote = 0;
      int procesados = 0;
      int totalFilas = hoja.rows.length - 1;
      List<String> errores = [];
      List<Map<String, dynamic>> productosModificados = [];

      if (totalFilas <= 0) {
        return {
          'exito': false,
          'mensaje': 'El archivo Excel está vacío.',
          'errores': [],
        };
      }

      // =======================================================================
      // MODO STOCK
      // =======================================================================
      if (modo == 'STOCK') {
        Set<String> codigosProcesados = {};
        String campoStock = 'stock_$sede';

        for (int i = 1; i < hoja.rows.length; i++) {
          var fila = hoja.rows[i];
          if (fila.isEmpty) continue;

          // Extraemos el ID limpio. Si la fila está vacía (como la del total), la salta.
          String id = _obtenerValor(
            fila.isNotEmpty ? fila[0] : null,
          ).replaceAll('/', '-');
          if (id.isEmpty ||
              id.toLowerCase() == 'nan' ||
              id.toLowerCase() == 'null')
            continue;

          codigosProcesados.add(id);

          double stockReal = 0.0;
          if (fila.length > 1) {
            String stockRaw = _obtenerValor(fila[1]).replaceAll(',', '.');
            stockReal = double.tryParse(stockRaw) ?? 0.0;
          }

          double? limiteIndividual;
          if (fila.length > 2) {
            String limiteRaw = _obtenerValor(fila[2]).replaceAll(',', '.');
            if (limiteRaw.isNotEmpty) {
              limiteIndividual = double.tryParse(limiteRaw);
            }
          }

          Map<String, dynamic> datosStock = {campoStock: stockReal};
          if (limiteIndividual != null) {
            datosStock['limite_individual'] = limiteIndividual;
          } else {
            datosStock['limite_individual'] = FieldValue.delete();
          }

          batch.set(
            _db.collection('productos').doc(id),
            datosStock,
            SetOptions(merge: true),
          );

          procesados++;
          contadorLote++;

          if (productosModificados.length < 100) {
            productosModificados.add({'id': id, 'nombre': 'Stock: $stockReal'});
          }

          if (onProgress != null) onProgress(i / totalFilas);

          // Ejecución por lotes con TIMEOUT
          if (contadorLote >= 200) {
            await batch.commit().timeout(const Duration(seconds: 15));
            batch = _db.batch();
            contadorLote = 0;
          }
        }
        if (contadorLote > 0)
          await batch.commit().timeout(const Duration(seconds: 15));

        // BARRIDO DE SEGURIDAD (Apagar fantasmas)
        var snapshot = await _db
            .collection('productos')
            .get()
            .timeout(const Duration(seconds: 15));
        var batchApagado = _db.batch();
        int contadorApagado = 0;

        for (var doc in snapshot.docs) {
          if (!codigosProcesados.contains(doc.id)) {
            batchApagado.update(doc.reference, {campoStock: 0});
            contadorApagado++;
            if (contadorApagado >= 400) {
              await batchApagado.commit().timeout(const Duration(seconds: 15));
              batchApagado = _db.batch();
              contadorApagado = 0;
            }
          }
        }
        if (contadorApagado > 0)
          await batchApagado.commit().timeout(const Duration(seconds: 15));
      }
      // =======================================================================
      // OTROS MODOS (CATALOGO, PRECIOS)
      // =======================================================================
      else {
        for (int i = 1; i < hoja.rows.length; i++) {
          var fila = hoja.rows[i];
          if (fila.isEmpty) continue;

          String id = _obtenerValor(
            fila.isNotEmpty ? fila[0] : null,
          ).replaceAll('/', '-');
          if (id.isEmpty ||
              id.toLowerCase() == 'nan' ||
              id.toLowerCase() == 'null')
            continue;

          Map<String, dynamic> datos = {};

          if (modo == 'CODIGOS') {
            String codNuevo = _obtenerValor(fila.length > 1 ? fila[1] : null);
            if (codNuevo.isNotEmpty) {
              datos['codigos_adicionales'] = FieldValue.arrayUnion([codNuevo]);
            } else {
              errores.add('Fila $i: Código en blanco para $id');
            }
          } else {
            if (upNombre && fila.length > 1) {
              String nombre = _obtenerValor(fila[1]);
              if (nombre.isNotEmpty) datos['nombre'] = nombre;
            }

            if (upPrecio) {
              int idx = (fila.length == 2) ? 1 : 2;
              if (fila.length > idx) {
                String pRaw = _obtenerValor(fila[idx]).replaceAll(',', '.');
                if (pRaw.isNotEmpty) {
                  double? precio = double.tryParse(pRaw);
                  if (precio != null)
                    datos['precio'] = precio;
                  else
                    errores.add('Fila $i: Precio inválido en ID: $id');
                }
              }
            }

            if (upUnidad && fila.length > 3) {
              String uni = _obtenerValor(fila[3]);
              if (uni.isNotEmpty) datos['unidad'] = uni;
            }

            if (upCategoria && fila.length > 4) {
              String cat = _obtenerValor(fila[4]).toUpperCase();
              if (cat.isNotEmpty) datos['categoria'] = cat;
            }

            // Col F (índice 5): por peso → SI/NO (caraotas, queso, pollo, avena...)
            if (fila.length > 5) {
              final porPesoRaw = _obtenerValor(fila[5])
                  .toLowerCase()
                  .replaceAll(RegExp(r'\s+'), '');
              if (porPesoRaw.isNotEmpty) {
                const positivos = {
                  'si',
                  'sí',
                  's',
                  '1',
                  'true',
                  'peso',
                  'kg',
                  'balanza',
                };
                const negativos = {
                  'no',
                  'n',
                  '0',
                  'false',
                  'unidad',
                  'und',
                };
                if (positivos.contains(porPesoRaw)) {
                  datos['seVendePorPeso'] = true;
                } else if (negativos.contains(porPesoRaw)) {
                  datos['seVendePorPeso'] = false;
                }
              }
            }

            // Col G (índice 6): paso de cantidad (1, 0.5, 0.25, 0.1...)
            if (fila.length > 6) {
              final pasoRaw = _obtenerValor(fila[6]).replaceAll(',', '.');
              if (pasoRaw.isNotEmpty) {
                final pasoVal = double.tryParse(pasoRaw);
                if (pasoVal != null && pasoVal > 0) {
                  datos['paso'] = pasoVal;
                } else {
                  errores.add('Fila $i: Paso inválido en ID: $id');
                }
              }
            }
          }

          if (datos.isNotEmpty) {
            batch.set(
              _db.collection('productos').doc(id),
              datos,
              SetOptions(merge: true),
            );
            procesados++;
            contadorLote++;
            if (productosModificados.length < 100)
              productosModificados.add({
                'id': id,
                'nombre': datos['nombre'] ?? 'Actualizado',
              });
          }

          if (onProgress != null) onProgress(i / totalFilas);

          if (contadorLote >= 200) {
            await batch.commit().timeout(const Duration(seconds: 15));
            batch = _db.batch();
            contadorLote = 0;
          }
        }
        if (contadorLote > 0)
          await batch.commit().timeout(const Duration(seconds: 15));
      }

      await _db
          .collection('historial_actualizaciones')
          .add({
            'fecha': FieldValue.serverTimestamp(),
            'modo': modo,
            'origen': 'excel',
            'sede_afectada': sede,
            'procesados': procesados,
            'errores': errores.length,
            'modificados': productosModificados,
            'estado': 'ok',
          })
          .timeout(const Duration(seconds: 10));

      if (onProgress != null) onProgress(1.0);
      return {
        'exito': true,
        'mensaje': '✅ ¡Éxito! $procesados productos procesados.',
        'errores': errores,
      };
    } on TimeoutException {
      return {
        'exito': false,
        'mensaje':
            '❌ Error: La base de datos tardó mucho en responder. Revisa tu conexión.',
        'errores': ['TimeoutException: Superó los 15 segundos permitidos.'],
      };
    } catch (e) {
      return {
        'exito': false,
        'mensaje': '❌ Archivo corrupto o no se pudo leer. Proceso abortado.',
        'errores': [e.toString()],
      };
    }
  }

  Future<Map<String, dynamic>> subirBaseAuditoria() async {
    return {};
  }

  Future<Map<String, dynamic>> exportarAuditoria() async {
    return {};
  }
}
