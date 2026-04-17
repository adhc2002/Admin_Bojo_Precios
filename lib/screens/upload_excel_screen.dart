// lib/screens/upload_excel_screen.dart

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart' hide Border; 
import 'package:cloud_firestore/cloud_firestore.dart';

class UploadExcelScreen extends StatefulWidget {
  const UploadExcelScreen({super.key});

  @override
  State<UploadExcelScreen> createState() => _UploadExcelScreenState();
}

class _UploadExcelScreenState extends State<UploadExcelScreen> {
  bool _estaCargando = false;
  String _mensajeEstado = 'Esperando archivo .xlsx...';
  
  int _productosProcesados = 0;
  int _productosFallidos = 0;
  final List<String> _logErrores = []; 
  
  // 0: Completo, 1: Precios(Cod), 2: Precios(Nombre), 3: Ligar Códigos, 4: Sincronizar Stock
  int _modoSeleccionado = 0; 

 Future<void> _seleccionarYSubirExcel() async {
    FilePickerResult? resultado = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      withData: true, 
    );

    if (resultado != null && resultado.files.single.bytes != null) {
      setState(() {
        _estaCargando = true;
        _mensajeEstado = 'Analizando archivo y base de datos...';
        _productosProcesados = 0;
        _productosFallidos = 0;
        _logErrores.clear();
      });

      try {
        var bytes = resultado.files.single.bytes!;
        var excel = Excel.decodeBytes(bytes);
        var hoja = excel.tables[excel.tables.keys.first]!;
        
        var db = FirebaseFirestore.instance;
        var batch = db.batch(); 
        int contadorLote = 0;

        // --- LÓGICA ESPECIAL MODO 4: SINCRONIZAR STOCK (LIMPIEZA TOTAL) ---
        if (_modoSeleccionado == 4) {
          setState(() => _mensajeEstado = 'Paso 1: Identificando productos en Excel...');
          
          Set<String> nombresEnExcel = {};
          for (int i = 1; i < hoja.rows.length; i++) {
            var fila = hoja.rows[i];
            if (fila.isNotEmpty && fila[0] != null) {
              nombresEnExcel.add(fila[0]!.value.toString().trim().toLowerCase());
            }
          }

          setState(() => _mensajeEstado = 'Paso 2: Sincronizando existencias...');
          
          var snapshot = await db.collection('productos').get();
          
          for (var doc in snapshot.docs) {
            var data = doc.data();
            String nombreDB = (data['nombre'] ?? '').toString().trim().toLowerCase();

            bool debeEstarActivo = nombresEnExcel.contains(nombreDB);
            
            batch.update(doc.reference, {'enExistencia': debeEstarActivo});
            _productosProcesados++;
            contadorLote++;

            if (contadorLote >= 200) {
              await batch.commit();
              batch = db.batch();
              contadorLote = 0;
            }
          }
        } 
        
        // --- MODOS TRADICIONALES (0, 1, 2, 3) ---
        else {
          for (int i = 1; i < hoja.rows.length; i++) {
            var fila = hoja.rows[i];
            if (fila.isEmpty || fila[0] == null) continue;

            if (_modoSeleccionado == 0) {
              String idPrincipal = fila[0]!.value.toString().trim();
              if (idPrincipal.isEmpty) continue; 
              Map<String, dynamic> datos = {};
              if (fila.length > 1 && fila[1]?.value != null) datos['nombre'] = fila[1]!.value.toString().trim();
              if (fila.length > 2 && fila[2]?.value != null) {
                String pRaw = fila[2]!.value.toString().replaceAll(',', '.');
                datos['precio'] = double.tryParse(pRaw) ?? 0.0;
              }
              if (fila.length > 3 && fila[3]?.value != null) {
                datos['unidad'] = fila[3]!.value.toString().trim();
                datos['seVendePorPeso'] = datos['unidad'].toString().toLowerCase().contains('kg');
              }
              if (fila.length > 4 && fila[4]?.value != null) datos['categoria'] = fila[4]!.value.toString().trim().toUpperCase();
              if (fila.length > 5 && fila[5]?.value != null) {
                String cRaw = fila[5]!.value.toString().trim();
                datos['codigos_adicionales'] = cRaw.split('/').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
              }
              batch.set(db.collection('productos').doc(idPrincipal), datos, SetOptions(merge: true));
              _productosProcesados++;
              contadorLote++;
            }
            
            else if (_modoSeleccionado == 1) {
              String id = fila[0]!.value.toString().trim();
              String pRaw = (fila.length > 1 ? fila[1]?.value : '0').toString().replaceAll(',', '.');
              batch.set(db.collection('productos').doc(id), {'precio': double.tryParse(pRaw) ?? 0.0}, SetOptions(merge: true));
              _productosProcesados++;
              contadorLote++;
            }

            else if (_modoSeleccionado == 2) {
              String nombre = fila[0]!.value.toString().trim();
              String pRaw = (fila.length > 1 ? fila[1]?.value : '0').toString().replaceAll(',', '.');
              var query = await db.collection('productos').where('nombre', isEqualTo: nombre).limit(1).get();
              if (query.docs.isNotEmpty) {
                batch.set(query.docs.first.reference, {'precio': double.tryParse(pRaw) ?? 0.0}, SetOptions(merge: true));
                _productosProcesados++;
                contadorLote++;
              } else {
                _productosFallidos++;
                _logErrores.add('No encontrado: "$nombre"');
              }
            }

            else if (_modoSeleccionado == 3) {
              String id = fila[0]!.value.toString().trim();
              String nuevoCod = (fila.length > 1 ? fila[1]?.value : '').toString().trim();
              if (nuevoCod.isNotEmpty) {
                batch.set(db.collection('productos').doc(id), {'codigos_adicionales': FieldValue.arrayUnion([nuevoCod])}, SetOptions(merge: true));
                _productosProcesados++;
                contadorLote++;
              }
            }

            if (contadorLote >= 200) {
              await batch.commit();
              batch = db.batch(); 
              contadorLote = 0;
            }
          }
        }

        if (contadorLote > 0) await batch.commit();

        // --- RELOJ GLOBAL PARA LA APP DEL CLIENTE (¡AHORA SÍ CON _app!) ---
        await db.collection('configuracion').doc('sistema').set({
          'ultima_actualizacion_excel': FieldValue.serverTimestamp()
        }, SetOptions(merge: true));

        // Registro de historial en el Libro de Actas
        String modoTxt = ["Catálogo", "Precios/Cód", "Precios/Nombre", "Ligar Códigos", "Sincronizar Stock"][_modoSeleccionado];
        await db.collection('historial_actualizaciones').add({
          'fecha': FieldValue.serverTimestamp(),
          'modo': modoTxt,
          'procesados': _productosProcesados,
          'fallidos': _productosFallidos,
        });

        setState(() {
          _estaCargando = false;
          _mensajeEstado = 'Proceso Finalizado';
        });

      } catch (e) {
        setState(() { _estaCargando = false; _mensajeEstado = '❌ Error: $e'; });
      }
    }
  }

  Widget _obtenerInstrucciones() {
    switch (_modoSeleccionado) {
      case 0: return const Text('Col A: Código | B: Nombre | C: Precio | D: Unidad | E: Categoría | F: Extras');
      case 1: return const Text('Col A: Código | B: Nuevo Precio');
      case 2: return const Text('Col A: Nombre Exacto | B: Nuevo Precio');
      case 3: return const Text('Col A: Cód Principal | B: Cód Nuevo');
      case 4: return const Text('Col A: Lista de Nombres de productos en existencia', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold));
      default: return const SizedBox();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: Colors.teal[50], borderRadius: const BorderRadius.vertical(top: Radius.circular(10)), border: Border(bottom: BorderSide(color: Colors.teal[100]!))),
            child: const Row(
              children: [
                Icon(Icons.sync_alt, size: 40, color: Colors.teal),
                SizedBox(width: 15),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sincronización Inteligente Bojo', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    Text('Actualiza precios, códigos o existencias masivamente.', style: TextStyle(color: Colors.blueGrey)),
                  ],
                )
              ],
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('1. Tipo de actualización', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 15),
                        Wrap(
                          spacing: 15, runSpacing: 15,
                          children: [
                            _ModuloBoton(titulo: 'Catálogo', icono: Icons.table_view, activo: _modoSeleccionado == 0, colorActivo: Colors.teal, onTap: () => setState(() => _modoSeleccionado = 0)),
                            _ModuloBoton(titulo: 'Precios (Cód)', icono: Icons.price_check, activo: _modoSeleccionado == 1, colorActivo: Colors.indigo, onTap: () => setState(() => _modoSeleccionado = 1)),
                            _ModuloBoton(titulo: 'Precios (Nom)', icono: Icons.spellcheck, activo: _modoSeleccionado == 2, colorActivo: Colors.deepOrange, onTap: () => setState(() => _modoSeleccionado = 2)),
                            _ModuloBoton(titulo: 'Ligar Códs', icono: Icons.qr_code_scanner, activo: _modoSeleccionado == 3, colorActivo: Colors.purple, onTap: () => setState(() => _modoSeleccionado = 3)),
                            _ModuloBoton(titulo: 'Sinc. Stock', icono: Icons.inventory_2, activo: _modoSeleccionado == 4, colorActivo: Colors.red, onTap: () => setState(() => _modoSeleccionado = 4)),
                          ],
                        ),
                        const SizedBox(height: 30),
                        const Text('2. Instrucciones del Excel', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.grey[300]!)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_modoSeleccionado == 4) 
                                const Text('⚠️ ATENCIÓN: Este modo pondrá TODOS los productos de la base de datos en "Agotado", y SOLAMENTE activará los nombres que encuentre en tu Excel.', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13)),
                              const SizedBox(height: 10),
                              _obtenerInstrucciones(),
                            ],
                          ),
                        ),
                        const SizedBox(height: 30),
                        SizedBox(
                          height: 60, width: double.infinity,
                          child: ElevatedButton.icon(
                            icon: _estaCargando ? const CircularProgressIndicator(color: Colors.white) : const Icon(Icons.upload_file),
                            label: Text(_estaCargando ? 'Procesando...' : 'Seleccionar Excel'),
                            style: ElevatedButton.styleFrom(backgroundColor: _estaCargando ? Colors.grey : Colors.teal, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                            onPressed: _estaCargando ? null : _seleccionarYSubirExcel,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(width: 1, color: Colors.grey[200]),
                Expanded(
                  flex: 2,
                  child: DefaultTabController(
                    length: 2,
                    child: Column(
                      children: [
                        const TabBar(tabs: [Tab(text: 'Actual'), Tab(text: 'Historial')], labelColor: Colors.teal),
                        Expanded(
                          child: TabBarView(
                            children: [
                              _buildPanelAuditoria(),
                              _buildPanelHistorial(),
                            ],
                          ),
                        )
                      ],
                    ),
                  ),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanelAuditoria() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(_mensajeEstado, style: const TextStyle(fontWeight: FontWeight.bold)),
          const Divider(height: 30),
          Row(
            children: [
              Expanded(child: _TarjetaResumen(titulo: 'Éxito', valor: _productosProcesados.toString(), color: Colors.green, icono: Icons.check_circle)),
              const SizedBox(width: 10),
              Expanded(child: _TarjetaResumen(titulo: 'Fallos', valor: _productosFallidos.toString(), color: Colors.red, icono: Icons.error)),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ListView(
              children: _logErrores.map((e) => Text('• $e', style: const TextStyle(color: Colors.red, fontSize: 12))).toList(),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildPanelHistorial() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('historial_actualizaciones').orderBy('fecha', descending: true).limit(20).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        return ListView.builder(
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var d = snapshot.data!.docs[index].data() as Map<String, dynamic>;
            return ListTile(
              title: Text(d['modo'] ?? 'Desconocido', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              subtitle: Text('Procesados: ${d['procesados']}'),
              trailing: const Icon(Icons.history, size: 16),
            );
          },
        );
      },
    );
  }
}

class _ModuloBoton extends StatelessWidget {
  final String titulo; final IconData icono; final bool activo; final Color colorActivo; final VoidCallback onTap;
  const _ModuloBoton({required this.titulo, required this.icono, required this.activo, required this.colorActivo, required this.onTap});
  @override Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 110, height: 100,
        decoration: BoxDecoration(color: activo ? colorActivo : Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: activo ? colorActivo : Colors.grey[300]!)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icono, color: activo ? Colors.white : Colors.grey), const SizedBox(height: 5), Text(titulo, textAlign: TextAlign.center, style: TextStyle(color: activo ? Colors.white : Colors.black, fontSize: 11, fontWeight: FontWeight.bold))]),
      ),
    );
  }
}

class _TarjetaResumen extends StatelessWidget {
  final String titulo; final String valor; final Color color; final IconData icono;
  const _TarjetaResumen({required this.titulo, required this.valor, required this.color, required this.icono});
  @override Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
      child: Column(children: [Icon(icono, color: color), Text(valor, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 20)), Text(titulo, style: TextStyle(color: color, fontSize: 10))]),
    );
  }
}