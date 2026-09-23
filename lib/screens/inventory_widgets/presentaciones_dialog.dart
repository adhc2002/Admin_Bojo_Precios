import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class PresentacionesDialog extends StatefulWidget {
  const PresentacionesDialog({super.key});

  @override
  State<PresentacionesDialog> createState() => _PresentacionesDialogState();
}

class _PresentacionesDialogState extends State<PresentacionesDialog> {
  final TextEditingController _ctrl = TextEditingController();
  final Color _cardColor = const Color(0xFF1E293B);
  final Color _accentColor = const Color(0xFF10B981);

  Future<void> _agregarUnidad() async {
    String nombre = _ctrl.text.trim().toUpperCase();
    if (nombre.isEmpty) return;
    await FirebaseFirestore.instance
        .collection('configuracion_app')
        .doc('principal')
        .set({
          'unidades_disponibles': FieldValue.arrayUnion([nombre]),
        }, SetOptions(merge: true));
    _ctrl.clear();
  }

  Future<void> _eliminarUnidad(String nombre) async {
    await FirebaseFirestore.instance
        .collection('configuracion_app')
        .doc('principal')
        .update({
          'unidades_disponibles': FieldValue.arrayRemove([nombre]),
        });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: _cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
      ),
      title: Row(
        children: [
          Icon(Icons.layers_rounded, color: _accentColor),
          const SizedBox(width: 10),
          Text(
            'Unidades Maestras',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: Colors.white,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 350,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _ctrl,
              style: const TextStyle(color: Colors.white),
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                hintText: 'Ej: BULTO, PACA...',
                hintStyle: const TextStyle(color: Colors.white30),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: _accentColor),
                ),
                suffixIcon: Container(
                  margin: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _accentColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: IconButton(
                    icon: Icon(
                      Icons.add_rounded,
                      color: _accentColor,
                      size: 20,
                    ),
                    onPressed: _agregarUnidad,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              height: 250,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.02),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10),
              ),
              child: StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('configuracion_app')
                    .doc('principal')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return Center(
                      child: CircularProgressIndicator(color: _accentColor),
                    );
                  }
                  final data = snapshot.data!.data() as Map<String, dynamic>?;
                  final List unidades =
                      data?['unidades_disponibles'] ??
                      ['BULTO', 'PACA', 'CAJA'];
                  return ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    itemCount: unidades.length,
                    separatorBuilder: (c, i) =>
                        const Divider(height: 1, color: Colors.white10),
                    itemBuilder: (context, i) => ListTile(
                      title: Text(
                        unidades[i],
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Colors.white70,
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.redAccent,
                          size: 20,
                        ),
                        onPressed: () => _eliminarUnidad(unidades[i]),
                      ),
                    ),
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
          child: const Text("Cerrar", style: TextStyle(color: Colors.white54)),
        ),
      ],
    );
  }
}
