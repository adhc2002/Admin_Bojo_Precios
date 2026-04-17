// lib/screens/inventario_screen.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/product_service.dart';
import 'inventory_widgets/producto_data_source.dart';

class InventarioScreen extends StatefulWidget {
  const InventarioScreen({super.key});

  @override
  State<InventarioScreen> createState() => _InventarioScreenState();
}

class _InventarioScreenState extends State<InventarioScreen> {
  final ProductService _productService = ProductService();
  StreamSubscription<QuerySnapshot>? _subscripcion;
  List<QueryDocumentSnapshot> _todosLosProductos = [];
  bool _cargandoInicial = true;
  
  final ValueNotifier<int> _totalResultados = ValueNotifier<int>(0);
  final String _filtroCategoria = 'TODAS';
  String _busqueda = '';
  final TextEditingController _searchCtrl = TextEditingController();
  late ProductoDataSource _dataSource;

  @override
  void initState() {
    super.initState();
    _dataSource = ProductoDataSource([], context);
    _escucharProductos();
  }

  void _escucharProductos() {
    _subscripcion = _productService.getProductsStream().listen((snapshot) {
      _todosLosProductos = snapshot.docs;
      _aplicarFiltros();
      if (_cargandoInicial) setState(() => _cargandoInicial = false);
    });
  }

  void _aplicarFiltros() {
    final filtrados = _todosLosProductos.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final nombre = (data['nombre'] ?? '').toString().toLowerCase();
      final id = doc.id.toLowerCase();
      final cat = (data['categoria'] ?? 'OTROS').toString().toUpperCase();
      return (nombre.contains(_busqueda) || id.contains(_busqueda)) && 
             (_filtroCategoria == 'TODAS' || cat == _filtroCategoria);
    }).toList();
    _totalResultados.value = filtrados.length;
    _dataSource.actualizarDatos(filtrados);
  }

  @override
  Widget build(BuildContext context) {
    if (_cargandoInicial) return const Center(child: CircularProgressIndicator(color: Colors.teal));

    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- LADO IZQUIERDO: TABLA CENTRAL ---
          Expanded(
            flex: 4,
            child: Container(
              margin: const EdgeInsets.all(15),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)]),
              clipBehavior: Clip.hardEdge,
              child: Column(
                children: [
                  _buildHeader(),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Theme(
                        data: Theme.of(context).copyWith(cardTheme: const CardThemeData(elevation: 0, margin: EdgeInsets.zero)),
                        child: PaginatedDataTable(
                          header: ValueListenableBuilder<int>(
                            valueListenable: _totalResultados,
                            builder: (context, val, _) => Text('Inventario Bojo: $val productos', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                          ),
                          columns: const [
                            DataColumn(label: Text('Foto', style: TextStyle(fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('Cód / Nombre', style: TextStyle(fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('Precio', style: TextStyle(fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('Presentaciones', style: TextStyle(fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('Estado', style: TextStyle(fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('Acciones', style: TextStyle(fontWeight: FontWeight.bold))),
                          ],
                          source: _dataSource,
                          rowsPerPage: 10,
                          columnSpacing: 20,
                          horizontalMargin: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // --- LADO DERECHO: GESTOR DE UNIDADES MAESTRAS ---
          const Expanded(
            flex: 1, 
            child: Padding(
              padding: EdgeInsets.only(top: 15, right: 15, bottom: 15),
              child: _PanelUnidadesMaestras(),
            )
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.teal[50], border: Border(bottom: BorderSide(color: Colors.teal[100]!))),
      child: Row(
        children: [
          const Icon(Icons.inventory, color: Colors.teal, size: 28),
          const SizedBox(width: 10),
          const Text('Gestión de Inventario', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.teal)),
          const Spacer(),
          SizedBox(
            width: 300,
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre o código...',
                prefixIcon: const Icon(Icons.search),
                filled: true, fillColor: Colors.white,
                isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
              onChanged: (v) { _busqueda = v.toLowerCase(); _aplicarFiltros(); },
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() { _subscripcion?.cancel(); _totalResultados.dispose(); super.dispose(); }
}

// =======================================================
// PANEL DERECHO: GESTOR DE NOMBRES DE PRESENTACIONES
// =======================================================
class _PanelUnidadesMaestras extends StatefulWidget {
  const _PanelUnidadesMaestras();
  @override State<_PanelUnidadesMaestras> createState() => _PanelUnidadesMaestrasState();
}

class _PanelUnidadesMaestrasState extends State<_PanelUnidadesMaestras> {
  final TextEditingController _ctrl = TextEditingController();

  Future<void> _agregarUnidad() async {
    String nombre = _ctrl.text.trim().toUpperCase();
    if (nombre.isEmpty) return;
    
    await FirebaseFirestore.instance.collection('configuracion_app').doc('principal').set({
      'unidades_disponibles': FieldValue.arrayUnion([nombre])
    }, SetOptions(merge: true));
    _ctrl.clear();
  }

  Future<void> _eliminarUnidad(String nombre) async {
    await FirebaseFirestore.instance.collection('configuracion_app').doc('principal').update({
      'unidades_disponibles': FieldValue.arrayRemove([nombre])
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)]),
      clipBehavior: Clip.hardEdge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.blueGrey[50],
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [Icon(Icons.layers, color: Colors.blueGrey), SizedBox(width: 8), Text('Presentaciones', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))]),
                SizedBox(height: 5),
                Text('Nombres globales para usar al editar los productos (Ej: Bulto, Paca, Caja).', style: TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Expanded(child: TextField(controller: _ctrl, decoration: const InputDecoration(hintText: 'Ej: CAJA', isDense: true, border: OutlineInputBorder()), onSubmitted: (_) => _agregarUnidad())),
                const SizedBox(width: 10),
                IconButton(style: IconButton.styleFrom(backgroundColor: Colors.blueGrey, foregroundColor: Colors.white), icon: const Icon(Icons.add), onPressed: _agregarUnidad)
              ],
            ),
          ),
          const Divider(height: 0),
          Expanded(
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('configuracion_app').doc('principal').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final data = snapshot.data!.data() as Map<String, dynamic>?;
                final List unidades = data?['unidades_disponibles'] ?? ['BULTO', 'PACA', 'CAJA'];
                
                return ListView.separated(
                  itemCount: unidades.length,
                  separatorBuilder: (c, i) => const Divider(height: 1),
                  itemBuilder: (context, i) => ListTile(
                    dense: true,
                    title: Text(unidades[i], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    trailing: IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18), onPressed: () => _eliminarUnidad(unidades[i])),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}