// lib/screens/comentarios_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ComentariosScreen extends StatelessWidget {
  const ComentariosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: Colors.blueGrey[50], borderRadius: const BorderRadius.vertical(top: Radius.circular(10)), border: Border(bottom: BorderSide(color: Colors.blueGrey[100]!))),
            child: const Row(
              children: [
                Icon(Icons.mark_email_unread, size: 40, color: Colors.blueGrey),
                SizedBox(width: 15),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Buzón de Comentarios', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87)),
                    Text('Sugerencias y mensajes de tus clientes en Sanare.', style: TextStyle(color: Colors.blueGrey)),
                  ],
                )
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              // Asumimos que los clientes guardan sus mensajes en la colección 'comentarios_clientes'
              stream: FirebaseFirestore.instance.collection('comentarios_clientes').orderBy('fecha', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No hay comentarios aún.', style: TextStyle(color: Colors.grey, fontSize: 16)));
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: snapshot.data!.docs.length,
                  separatorBuilder: (c, i) => const Divider(),
                  itemBuilder: (context, index) {
                    var doc = snapshot.data!.docs[index];
                    var data = doc.data() as Map<String, dynamic>;
                    
                    Timestamp? ts = data['fecha'];
                    String fechaStr = ts != null ? "${ts.toDate().day}/${ts.toDate().month}/${ts.toDate().year}" : 'Sin fecha';

                    return ListTile(
                      leading: CircleAvatar(backgroundColor: Colors.teal[100], child: const Icon(Icons.person, color: Colors.teal)),
                      title: Text(data['nombre'] ?? 'Anónimo', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(data['mensaje'] ?? 'Sin mensaje', style: const TextStyle(fontSize: 14, color: Colors.black87)),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(fechaStr, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                            onPressed: () => FirebaseFirestore.instance.collection('comentarios_clientes').doc(doc.id).delete(),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          )
                        ],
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