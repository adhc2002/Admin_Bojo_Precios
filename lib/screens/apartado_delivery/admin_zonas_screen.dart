import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminZonasScreen extends StatefulWidget {
  const AdminZonasScreen({super.key});

  @override
  State<AdminZonasScreen> createState() => _AdminZonasScreenState();
}

class _AdminZonasScreenState extends State<AdminZonasScreen> {
  final Color _colorPrimario = const Color(0xFF2E7D32);
  final Color _colorSecundario = const Color(0xFFEF6C00);
  final Color _bgColor = const Color(0xFFF4F7F4);

  void _mostrarModalZona({DocumentSnapshot? doc}) {
    final bool esEdicion = doc != null;
    final data = esEdicion ? doc.data() as Map<String, dynamic> : {};

    final nombreCtrl = TextEditingController(text: data['nombre'] ?? '');
    final costoCtrl = TextEditingController(
      text: esEdicion ? data['costo_usd'].toString() : '',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.only(
          top: 25,
          left: 25,
          right: 25,
          bottom: MediaQuery.of(context).viewInsets.bottom + 25,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(35)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 50,
                height: 6,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 25),
            Text(
              esEdicion ? 'Editar Zona' : 'Nueva Zona de Delivery',
              style: GoogleFonts.philosopher(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F172A),
              ),
            ),
            Text(
              'Define el sector y el costo del flete en dólares.',
              style: GoogleFonts.dmSans(
                color: Colors.grey.shade600,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 25),

            TextField(
              controller: nombreCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: 'Nombre de la Zona (Ej: Casco Central)',
                prefixIcon: Icon(Icons.map_rounded, color: _colorSecundario),
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: costoCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                hintText: 'Costo en Dólares (\$)',
                prefixIcon: Icon(
                  Icons.attach_money_rounded,
                  color: _colorPrimario,
                ),
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F172A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () async {
                  if (nombreCtrl.text.isEmpty || costoCtrl.text.isEmpty) return;
                  double costo = double.tryParse(costoCtrl.text) ?? 0.0;

                  Map<String, dynamic> datos = {
                    'nombre': nombreCtrl.text.trim(),
                    'costo_usd': costo,
                    'activo': true,
                  };

                  if (esEdicion)
                    await FirebaseFirestore.instance
                        .collection('delivery_zonas')
                        .doc(doc.id)
                        .update(datos);
                  else
                    await FirebaseFirestore.instance
                        .collection('delivery_zonas')
                        .add(datos);

                  if (mounted) Navigator.pop(context);
                },
                child: Text(
                  'GUARDAR ZONA',
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleEstado(String docId, bool estadoActual) async {
    await FirebaseFirestore.instance
        .collection('delivery_zonas')
        .doc(docId)
        .update({'activo': !estadoActual});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
        title: Text(
          'Zonas de Delivery',
          style: GoogleFonts.philosopher(
            color: const Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _mostrarModalZona(),
        backgroundColor: const Color(0xFF0F172A),
        icon: const Icon(Icons.add_location_alt_rounded, color: Colors.white),
        label: Text(
          'Nueva Zona',
          style: GoogleFonts.dmSans(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('delivery_zonas')
            .orderBy('nombre')
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());
          final zonas = snapshot.data!.docs;
          if (zonas.isEmpty)
            return Center(
              child: Text(
                'No hay zonas configuradas.',
                style: GoogleFonts.dmSans(color: Colors.grey),
              ),
            );

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: zonas.length,
            itemBuilder: (context, index) {
              final doc = zonas[index];
              final data = doc.data() as Map<String, dynamic>;
              bool activo = data['activo'] ?? true;

              return Container(
                margin: const EdgeInsets.only(bottom: 15),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: activo
                        ? _colorSecundario.withOpacity(0.5)
                        : Colors.grey.shade300,
                    width: activo ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: activo
                            ? _colorSecundario.withOpacity(0.1)
                            : Colors.grey.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.map_rounded,
                        color: activo ? _colorSecundario : Colors.grey,
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            data['nombre'],
                            style: GoogleFonts.philosopher(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            'Flete: \$${(data['costo_usd'] as num).toStringAsFixed(2)}',
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              color: _colorPrimario,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_rounded, color: Colors.grey),
                      onPressed: () => _mostrarModalZona(doc: doc),
                    ),
                    Switch.adaptive(
                      value: activo,
                      activeColor: _colorSecundario,
                      onChanged: (v) => _toggleEstado(doc.id, activo),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
