// lib/screens/reportes_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ReportesScreen extends StatefulWidget {
  const ReportesScreen({super.key});

  @override
  State<ReportesScreen> createState() => _ReportesScreenState();
}

class _ReportesScreenState extends State<ReportesScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- 1. IGNORAR REPORTE ---
  Future<void> _ignorarReporte(String reporteId) async {
    await _db.collection('reportes_codigos').doc(reporteId).delete();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('🗑️ Reporte descartado'), backgroundColor: Colors.blueGrey));
  }

  // --- 2. CREAR PRODUCTO NUEVO ---
  void _mostrarDialogoCrearNuevo(String reporteId, String codigo, String nombreSugerido) {
    TextEditingController nombreCtrl = TextEditingController(text: nombreSugerido);
    TextEditingController precioCtrl = TextEditingController();
    TextEditingController categoriaCtrl = TextEditingController(text: 'General');
    TextEditingController unidadCtrl = TextEditingController(text: 'Und');

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(children: [Icon(Icons.add_box, color: Colors.teal), SizedBox(width: 8), Text('Crear Producto Nuevo')]),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                color: Colors.grey[100],
                child: Text('Código principal: $codigo', style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
              ),
              const SizedBox(height: 15),
              TextField(controller: nombreCtrl, decoration: const InputDecoration(labelText: 'Nombre del Producto', border: OutlineInputBorder())),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: TextField(controller: precioCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Precio (Bs)', prefixText: 'Bs. ', border: OutlineInputBorder()))),
                  const SizedBox(width: 10),
                  Expanded(child: TextField(controller: unidadCtrl, decoration: const InputDecoration(labelText: 'Unidad (Ej: Und, 1 Kg)', border: OutlineInputBorder()))),
                ],
              ),
              const SizedBox(height: 10),
              TextField(controller: categoriaCtrl, decoration: const InputDecoration(labelText: 'Categoría', border: OutlineInputBorder())),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
            onPressed: () async {
              if (nombreCtrl.text.isEmpty || precioCtrl.text.isEmpty) return;

              await _db.collection('productos').doc(codigo).set({
                'nombre': nombreCtrl.text.trim(),
                'precio': double.tryParse(precioCtrl.text.trim()) ?? 0.0,
                'unidad': unidadCtrl.text.trim(),
                'categoria': categoriaCtrl.text.trim(),
                'enExistencia': true,
                'seVendePorPeso': unidadCtrl.text.toLowerCase().contains('kg'),
                'codigos_adicionales': [], // <-- Inicializamos la lista por si acaso
              });

              await _db.collection('reportes_codigos').doc(reporteId).delete();

              if (!context.mounted) return; {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Producto creado con éxito'), backgroundColor: Colors.teal));
              }
            },
            child: const Text('Guardar Producto'),
          )
        ],
      ),
    );
  }

  // --- 3. VINCULAR MANUALMENTE A UN PRODUCTO EXISTENTE ---
  void _mostrarDialogoVincular(String reporteId, String codigo) {
    TextEditingController buscarCtrl = TextEditingController();
    List<QueryDocumentSnapshot> todosLosProductos = []; 
    List<QueryDocumentSnapshot> resultados = [];
    bool descargandoDeFirebase = true;

    void filtrarLocalmente(String texto, StateSetter setModalState) {
      if (texto.isEmpty) {
        setModalState(() => resultados = List.from(todosLosProductos.take(50)));
        return;
      }
      String queryLower = texto.trim().toLowerCase();
      var filtrados = todosLosProductos.where((doc) {
        var data = doc.data() as Map<String, dynamic>;
        String nombre = (data['nombre'] ?? '').toString().toLowerCase();
        return nombre.contains(queryLower); 
      }).toList();

      setModalState(() => resultados = filtrados.take(100).toList());
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          if (todosLosProductos.isEmpty && descargandoDeFirebase) {
            _db.collection('productos').orderBy('nombre').get().then((snapshot) {
              todosLosProductos = snapshot.docs;
              setModalState(() {
                descargandoDeFirebase = false;
                resultados = List.from(todosLosProductos.take(50));
              });
            });
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                const Icon(Icons.link, color: Colors.purple),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Vincular Producto Manual', style: TextStyle(fontSize: 18)),
                      Text('Código reportado: $codigo', style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.normal)),
                    ],
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 500, height: 500, 
              child: Column(
                children: [
                  TextField(
                    controller: buscarCtrl,
                    onChanged: (val) => filtrarLocalmente(val, setModalState),
                    decoration: InputDecoration(
                      hintText: 'Buscar (Ej: pan, queso)...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: buscarCtrl.text.isNotEmpty 
                        ? IconButton(icon: const Icon(Icons.clear), onPressed: () { buscarCtrl.clear(); filtrarLocalmente('', setModalState); })
                        : null,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 15),
                  Expanded(
                    child: descargandoDeFirebase 
                      ? const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [CircularProgressIndicator(color: Colors.purple), SizedBox(height: 10), Text('Cargando inventario...', style: TextStyle(color: Colors.grey))]))
                      : resultados.isEmpty
                        ? const Center(child: Text('No se encontraron productos coincidentes.'))
                        : ListView.separated(
                            itemCount: resultados.length,
                            separatorBuilder: (c, i) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              var doc = resultados[index];
                              var data = doc.data() as Map<String, dynamic>;
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                                leading: Container(
                                  width: 40, height: 40,
                                  decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(8)),
                                  child: data['imageUrl'] != null && data['imageUrl'].toString().isNotEmpty
                                    ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(data['imageUrl'], fit: BoxFit.cover))
                                    : const Icon(Icons.inventory_2, color: Colors.grey),
                                ),
                                title: Text(data['nombre'] ?? 'Sin Nombre', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                subtitle: Text('Bs. ${(data['precio'] ?? 0).toStringAsFixed(2)}', style: const TextStyle(fontSize: 11)),
                                trailing: ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white),
                                  onPressed: () async {
                                    // LA MAGIA: FieldValue.arrayUnion agrega el código sin borrar los que ya tiene
                                    await _db.collection('productos').doc(doc.id).set({
                                      'codigos_adicionales': FieldValue.arrayUnion([codigo])
                                    }, SetOptions(merge: true));
                                    
                                    await _db.collection('reportes_codigos').doc(reporteId).delete();
                                    
                                    if (!context.mounted) return; {
                                      Navigator.pop(context);
                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('✅ $codigo vinculado a ${data['nombre']}'), backgroundColor: Colors.purple));
                                    }
                                  },
                                  child: const Text('Vincular', style: TextStyle(fontSize: 11)),
                                ),
                              );
                            },
                          ),
                  )
                ],
              ),
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar', style: TextStyle(color: Colors.grey)))],
          );
        }
      ),
    );
  }

  // --- 4. APROBAR VINCULACIÓN DIRECTA DEL CLIENTE ---
  Future<void> _aprobarVinculacionDirecta(String reporteId, String productoId, String codigo, String nombre) async {
    try {
      await _db.collection('productos').doc(productoId).set({
        'codigos_adicionales': FieldValue.arrayUnion([codigo])
      }, SetOptions(merge: true));
      
      await _db.collection('reportes_codigos').doc(reporteId).delete();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('✅ $codigo agregado a $nombre exitosamente.'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error al aprobar vinculación'), backgroundColor: Colors.red));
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
            decoration: BoxDecoration(color: Colors.orange[50], borderRadius: const BorderRadius.vertical(top: Radius.circular(10)), border: Border(bottom: BorderSide(color: Colors.orange[200]!))),
            child: Row(
              children: [
                Icon(Icons.rule_folder, size: 40, color: Colors.orange[800]),
                const SizedBox(width: 15),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Aportes Comunitarios y Códigos', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87)),
                    Text('Revisa los códigos no registrados y las sugerencias de los clientes.', style: TextStyle(color: Colors.blueGrey)),
                  ],
                )
              ],
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _db.collection('reportes_codigos').snapshots(), // Escucha todos los reportes
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Colors.orange));
                
                var reportes = snapshot.data!.docs.where((doc) {
                  var d = doc.data() as Map<String, dynamic>;
                  return d['revisado'] == false || d['revisado'] == null;
                }).toList();

                if (reportes.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_outline, size: 80, color: Colors.green[200]),
                        const SizedBox(height: 15),
                        const Text('¡Todo al día!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                        const Text('No hay aportes pendientes por revisar.', style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  );
                }

                reportes.sort((a, b) {
                  var dataA = a.data() as Map<String, dynamic>;
                  var dataB = b.data() as Map<String, dynamic>;
                  Timestamp? timeA = dataA['fecha'];
                  Timestamp? timeB = dataB['fecha'];
                  if (timeA == null || timeB == null) return 0;
                  return timeB.compareTo(timeA); 
                });

                return ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: reportes.length,
                  itemBuilder: (context, index) {
                    var doc = reportes[index]; 
                    var data = doc.data() as Map<String, dynamic>;
                    
                    String codigo = data['codigo'] ?? 'Desconocido';
                    String nombreSugerido = data['nombre_sugerido'] ?? 'Sin sugerencia';
                    String tipo = data['tipo'] ?? 'DESCONOCIDO';
                    String productoId = data['producto_id'] ?? '';
                    
                    String fechaStr = 'Reciente';
                    if (data['fecha'] != null) {
                      Timestamp ts = data['fecha'];
                      DateTime d = ts.toDate();
                      fechaStr = '${d.day}/${d.month}/${d.year} - ${d.hour}:${d.minute.toString().padLeft(2, '0')}';
                    }

                    // DEPENDIENDO DEL TIPO, MOSTRAMOS BOTONES DISTINTOS
                    bool esVinculacionDirecta = tipo == 'VINCULAR_CODIGO' && productoId.isNotEmpty;

                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: esVinculacionDirecta ? Colors.green[200]! : Colors.orange[100]!)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: esVinculacionDirecta ? Colors.green[50] : Colors.orange[50], borderRadius: BorderRadius.circular(10)),
                              child: Icon(esVinculacionDirecta ? Icons.link : Icons.new_releases_outlined, color: esVinculacionDirecta ? Colors.green[700] : Colors.orange[800], size: 30),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    esVinculacionDirecta ? 'Sugerencia de vínculo: ${nombreSugerido.toUpperCase()}' : 'Producto Nuevo: ${nombreSugerido.toUpperCase()}', 
                                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Text('Cód: $codigo', style: TextStyle(color: Colors.grey[800], fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1)),
                                      const SizedBox(width: 15),
                                      Icon(Icons.access_time, size: 12, color: Colors.grey[500]),
                                      const SizedBox(width: 4),
                                      Text(fechaStr, style: TextStyle(color: Colors.grey[600], fontSize: 11)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            
                            // BOTONERA INTELIGENTE
                            Row(
                              children: [
                                if (esVinculacionDirecta)
                                  Tooltip(
                                    message: 'El cliente dice que este código pertenece a $nombreSugerido',
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green[700], foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                                      onPressed: () => _aprobarVinculacionDirecta(doc.id, productoId, codigo, nombreSugerido),
                                      icon: const Icon(Icons.check, size: 18),
                                      label: const Text('Aprobar Vinculación'),
                                    ),
                                  )
                                else ...[
                                  Tooltip(
                                    message: 'Crear como producto nuevo',
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                                      onPressed: () => _mostrarDialogoCrearNuevo(doc.id, codigo, nombreSugerido),
                                      child: const Text('Crear Nuevo'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Tooltip(
                                    message: 'Vincular a producto existente (Manual)',
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                                      onPressed: () => _mostrarDialogoVincular(doc.id, codigo),
                                      child: const Text('Vincular'),
                                    ),
                                  ),
                                ],
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                  tooltip: 'Ignorar / Eliminar',
                                  onPressed: () => _ignorarReporte(doc.id),
                                )
                              ],
                            )
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}