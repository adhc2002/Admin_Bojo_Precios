import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ReportesScreen extends StatefulWidget {
  const ReportesScreen({super.key});

  @override
  State<ReportesScreen> createState() => _ReportesScreenState();
}

class _ReportesScreenState extends State<ReportesScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final Color _bgDeep = const Color(0xFF020617);
  final Color _cardColor = const Color(0xFF0F172A);
  final Color _accentColor = Colors.orange;

  // --- 1. FUNCIÓN: APROBAR LA VINCULACIÓN DIRECTA QUE HIZO EL CLIENTE ---
  Future<void> _aprobarVinculacionDirecta(
    String reporteId,
    String codigoNuevo,
    String productoId,
  ) async {
    try {
      await _db.collection('productos').doc(productoId).update({
        'codigos_adicionales': FieldValue.arrayUnion([codigoNuevo]),
      });
      await _db.collection('reportes_codigos').doc(reporteId).delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Código aprobado y vinculado al producto'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  // --- 2. FUNCIÓN: VINCULAR MANUALMENTE (CUANDO EL CLIENTE SOLO SUGIRIÓ EL NOMBRE) ---
  Future<void> _vincularManual(
    String reporteId,
    String codigoNuevo,
    String productoId,
  ) async {
    try {
      await _db.collection('productos').doc(productoId).update({
        'codigos_adicionales': FieldValue.arrayUnion([codigoNuevo]),
      });
      await _db.collection('reportes_codigos').doc(reporteId).delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Producto vinculado exitosamente'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _ignorarReporte(String reporteId) async {
    await _db.collection('reportes_codigos').doc(reporteId).delete();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🗑️ Reporte descartado'),
          backgroundColor: Colors.blueGrey,
        ),
      );
    }
  }

  // --- DIÁLOGO PARA BUSCAR EL PRODUCTO Y VINCULARLO ---
  void _mostrarBuscadorVinculacion(
    String reporteId,
    String codigoReportado,
    String sugerencia,
  ) {
    String searchName = sugerencia.toLowerCase();
    TextEditingController searchCtrl = TextEditingController(text: sugerencia);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            backgroundColor: _cardColor,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Buscar producto para vincular',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Código: $codigoReportado',
                  style: const TextStyle(color: Colors.orange, fontSize: 13),
                ),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              height: 400,
              child: Column(
                children: [
                  TextField(
                    controller: searchCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Buscar en el catálogo...',
                      hintStyle: const TextStyle(color: Colors.white24),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: Colors.orange,
                      ),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.05),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (val) =>
                        setModalState(() => searchName = val.toLowerCase()),
                  ),
                  const SizedBox(height: 15),
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: _db.collection('productos').snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        var filteredDocs = snapshot.data!.docs.where((doc) {
                          String nombre =
                              (doc.data() as Map<String, dynamic>)['nombre']
                                  .toString()
                                  .toLowerCase();
                          return searchName.isEmpty ||
                              nombre.contains(searchName);
                        }).toList();

                        if (filteredDocs.isEmpty) {
                          return const Center(
                            child: Text(
                              'No hay coincidencias',
                              style: TextStyle(color: Colors.white38),
                            ),
                          );
                        }

                        return ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          itemCount: filteredDocs.length,
                          itemBuilder: (context, i) {
                            var pData =
                                filteredDocs[i].data() as Map<String, dynamic>;
                            return ListTile(
                              title: Text(
                                pData['nombre'],
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                'ID Actual: ${pData['id']}',
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 11,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.add_link,
                                color: Colors.greenAccent,
                              ),
                              onTap: () {
                                Navigator.pop(context);
                                _vincularManual(
                                  reporteId,
                                  codigoReportado,
                                  filteredDocs[i].id,
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Cancelar',
                  style: TextStyle(color: Colors.white54),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgDeep,
      appBar: AppBar(
        title: const Text(
          'Nuevos Códigos (Aportes)',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: _cardColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(30.0),
        child: Container(
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          child: StreamBuilder<QuerySnapshot>(
            stream: _db
                .collection('reportes_codigos')
                .orderBy('fecha', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(color: _accentColor),
                );
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(
                  child: Text(
                    'No hay códigos pendientes por revisar.',
                    style: TextStyle(color: Colors.white54, fontSize: 16),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: snapshot.data!.docs.length,
                separatorBuilder: (c, i) =>
                    const Divider(color: Colors.white10),
                itemBuilder: (context, index) {
                  var doc = snapshot.data!.docs[index];
                  var data = doc.data() as Map<String, dynamic>;

                  // LECTURA EXACTA DE LAS LLAVES QUE MANDA TU ESCÁNER
                  String codigo = data['codigo'] ?? '???';
                  String nombreSugerido = data['nombre_sugerido'] ?? '';
                  String tipoReporte = data['tipo'] ?? 'NUEVO_PRODUCTO';
                  String productoId = data['producto_id'] ?? '';

                  bool esVinculacionDirecta = tipoReporte == 'VINCULAR_CODIGO';

                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 10,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: esVinculacionDirecta
                          ? Colors.green.withValues(alpha: 0.1)
                          : _accentColor.withValues(alpha: 0.1),
                      child: Icon(
                        esVinculacionDirecta
                            ? Icons.check_circle_outline
                            : Icons.volunteer_activism,
                        color: esVinculacionDirecta
                            ? Colors.greenAccent
                            : _accentColor,
                      ),
                    ),
                    title: Text(
                      'CÓDIGO: $codigo',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 5),
                        if (esVinculacionDirecta)
                          Text(
                            '📍 El cliente lo vinculó con: "$nombreSugerido"',
                            style: const TextStyle(
                              color: Colors.greenAccent,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        else
                          Text(
                            '📝 Sugirió nombre: "$nombreSugerido"',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // BOTÓN DE ACCIÓN INTELIGENTE (Dependiendo de lo que hizo el cliente)
                        if (esVinculacionDirecta && productoId.isNotEmpty)
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.withValues(
                                alpha: 0.2,
                              ),
                              foregroundColor: Colors.greenAccent,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () => _aprobarVinculacionDirecta(
                              doc.id,
                              codigo,
                              productoId,
                            ),
                            icon: const Icon(Icons.check, size: 16),
                            label: const Text(
                              'APROBAR',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                        else
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blueAccent.withValues(
                                alpha: 0.2,
                              ),
                              foregroundColor: Colors.blueAccent,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () => _mostrarBuscadorVinculacion(
                              doc.id,
                              codigo,
                              nombreSugerido,
                            ),
                            icon: const Icon(Icons.search, size: 16),
                            label: const Text(
                              'BUSCAR',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                        const SizedBox(width: 10),

                        // BOTÓN DE DESCARTAR
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                          tooltip: 'Ignorar',
                          onPressed: () => _ignorarReporte(doc.id),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
