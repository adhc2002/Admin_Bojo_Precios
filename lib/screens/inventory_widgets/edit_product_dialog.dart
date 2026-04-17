// lib/screens/inventory_widgets/edit_product_dialog.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';



class EditProductDialog extends StatefulWidget {
  final String docId;
  final Map<String, dynamic> currentData;
  const EditProductDialog({super.key, required this.docId, required this.currentData});

  @override
  State<EditProductDialog> createState() => _EditProductDialogState();
}

class _EditProductDialogState extends State<EditProductDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _precioCtrl;
  late TextEditingController _unidadCtrl;
  late TextEditingController _categoriaCtrl;
  
  bool _seVendePorPeso = false;
  List<Map<String, dynamic>> _unidadesAlternas = [];
  List<String> _codigosAlternos = [];

  @override
  void initState() {
    super.initState();
    _precioCtrl = TextEditingController(text: widget.currentData['precio'].toString());
    _unidadCtrl = TextEditingController(text: widget.currentData['unidad'] ?? 'Und');
    _categoriaCtrl = TextEditingController(text: widget.currentData['categoria'] ?? 'GENERAL');
    _seVendePorPeso = widget.currentData['seVendePorPeso'] ?? false;
    
    if (widget.currentData['unidades_alternas'] != null) {
      _unidadesAlternas = List<Map<String, dynamic>>.from(widget.currentData['unidades_alternas']);
    }
    if (widget.currentData['codigos_adicionales'] != null) {
      _codigosAlternos = List<String>.from(widget.currentData['codigos_adicionales']);
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    
    await FirebaseFirestore.instance.collection('productos').doc(widget.docId).update({
      'precio': double.tryParse(_precioCtrl.text) ?? 0.0,
      'unidad': _unidadCtrl.text.trim(),
      'categoria': _categoriaCtrl.text.trim(),
      'seVendePorPeso': _seVendePorPeso,
      'unidades_alternas': _unidadesAlternas,
      'codigos_adicionales': _codigosAlternos,
    });
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: AlertDialog(
        contentPadding: EdgeInsets.zero,
        title: Text('Ajustes: ${widget.currentData['nombre']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 550, height: 500,
          child: Column(
            children: [
              const TabBar(
                labelColor: Colors.teal, unselectedLabelColor: Colors.grey,
                tabs: [Tab(text: 'General'), Tab(text: 'Presentaciones'), Tab(text: 'Códigos')],
              ),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: TabBarView(
                    children: [
                      // TAB 1: GENERAL (Ya no tiene nombre ni foto, eso se edita in-line)
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(child: TextFormField(controller: _precioCtrl, decoration: const InputDecoration(labelText: 'Precio Solidario (Bs)', prefixText: 'Bs. ', border: OutlineInputBorder()))),
                                const SizedBox(width: 15),
                                Expanded(child: TextFormField(controller: _categoriaCtrl, decoration: const InputDecoration(labelText: 'Categoría', border: OutlineInputBorder()))),
                              ],
                            ),
                            const SizedBox(height: 20),
                            TextFormField(controller: _unidadCtrl, decoration: const InputDecoration(labelText: 'Unidad Base (Ej: 1 Kg, Und)', border: OutlineInputBorder(), helperText: '¿Cómo se vende este producto 1 por 1?')),
                            const SizedBox(height: 20),
                            SwitchListTile(
                              title: const Text('Se vende por peso', style: TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: const Text('Permite cobrar 0.5 Kg en la caja.'),
                              value: _seVendePorPeso,
                              activeThumbColor: Colors.teal,
                              onChanged: (v) => setState(() => _seVendePorPeso = v),
                            )
                          ],
                        ),
                      ),
                      
                      // TAB 2: PRESENTACIONES (Cajas y Bultos)
                      _buildPresentacionesTab(),

                      // TAB 3: CÓDIGOS DE BARRA
                      _buildCodigosTab(),
                    ],
                  ),
                ),
              )
            ],
          ),
        ),
        actionsPadding: const EdgeInsets.all(15),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar', style: TextStyle(color: Colors.grey))),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
            onPressed: _guardar, icon: const Icon(Icons.save), label: const Text('Guardar Ajustes')
          ),
        ],
      ),
    );
  }

  // LÓGICA DE LA PESTAÑA PRESENTACIONES
  Widget _buildPresentacionesTab() {
    String? unidadSeleccionada;
    TextEditingController factorCtrl = TextEditingController();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Define equivalencias para venta al mayor.', style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 15),
          
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('configuracion_app').doc('principal').snapshots(),
            builder: (context, snapshot) {
              List<String> opciones = ['BULTO', 'CAJA']; // Por defecto
              if (snapshot.hasData && snapshot.data!.data() != null) {
                opciones = List<String>.from((snapshot.data!.data() as Map)['unidades_disponibles'] ?? opciones);
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      decoration: const InputDecoration(labelText: 'Presentación', border: OutlineInputBorder(), isDense: true),
                      items: opciones.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                      onChanged: (v) => unidadSeleccionada = v,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 1,
                    child: TextField(controller: factorCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Cant', hintText: 'Ej: 12', border: OutlineInputBorder(), isDense: true)),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
                    onPressed: () {
                      if (unidadSeleccionada != null && factorCtrl.text.isNotEmpty) {
                        setState(() => _unidadesAlternas.add({'nombre': unidadSeleccionada, 'factor': double.parse(factorCtrl.text)}));
                        factorCtrl.clear();
                      }
                    }, 
                    child: const Icon(Icons.add)
                  ),
                ],
              );
            }
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Container(
              decoration: BoxDecoration(border: Border.all(color: Colors.grey[300]!), borderRadius: BorderRadius.circular(10)),
              child: ListView.separated(
                itemCount: _unidadesAlternas.length,
                separatorBuilder: (c, i) => const Divider(height: 1),
                itemBuilder: (c, i) => ListTile(
                  leading: const Icon(Icons.layers, color: Colors.blueGrey),
                  title: Text('1 ${_unidadesAlternas[i]['nombre']}'),
                  subtitle: Text('Equivale a: ${_unidadesAlternas[i]['factor']} ${_unidadCtrl.text}'),
                  trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => setState(() => _unidadesAlternas.removeAt(i))),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  // LÓGICA DE LA PESTAÑA CÓDIGOS
  Widget _buildCodigosTab() {
    TextEditingController codCtrl = TextEditingController();
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Código Principal: ${widget.docId}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(child: TextField(controller: codCtrl, decoration: const InputDecoration(hintText: 'Escanear código nuevo...', border: OutlineInputBorder(), isDense: true, prefixIcon: Icon(Icons.qr_code)))),
              const SizedBox(width: 10),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: () { if (codCtrl.text.isNotEmpty) setState(() => _codigosAlternos.add(codCtrl.text)); codCtrl.clear(); }, 
                child: const Text('Añadir')
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: _codigosAlternos.map((codigo) => Chip(
              label: Text(codigo), deleteIcon: const Icon(Icons.cancel, color: Colors.red),
              onDeleted: () => setState(() => _codigosAlternos.remove(codigo)),
            )).toList(),
          )
        ],
      ),
    );
  }
}