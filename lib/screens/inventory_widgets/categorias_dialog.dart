import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/app_config_service.dart';

class CategoriasDialog extends StatefulWidget {
  const CategoriasDialog({super.key});
  @override
  State<CategoriasDialog> createState() => _CategoriasDialogState();
}

class _CategoriasDialogState extends State<CategoriasDialog> {
  final AppConfigService _configService = AppConfigService();
  final TextEditingController _catCtrl = TextEditingController();
  List<String> _categorias = [];

  final Color _cardColor = const Color(0xFF1E293B);
  final Color _accentColor = const Color(0xFF10B981);

  @override
  void initState() {
    super.initState();
    _cargarCategorias();
  }

  Future<void> _cargarCategorias() async {
    final doc = await _configService.getConfigData();
    if (doc.exists && doc.data() != null) {
      final data = doc.data() as Map<String, dynamic>;
      setState(
        () =>
            _categorias = List<String>.from(data['categorias_guardadas'] ?? []),
      );
    }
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
          Icon(Icons.category_rounded, color: _accentColor),
          const SizedBox(width: 10),
          Text(
            'Pasillos / Categorías',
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
              controller: _catCtrl,
              style: const TextStyle(color: Colors.white),
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                hintText: 'Nuevo Pasillo...',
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
                    onPressed: () {
                      if (_catCtrl.text.isNotEmpty) {
                        setState(
                          () => _categorias.add(
                            _catCtrl.text.trim().toUpperCase(),
                          ),
                        );
                        _catCtrl.clear();
                      }
                    },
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
              child: _categorias.isEmpty
                  ? const Center(
                      child: Text(
                        'Sin pasillos configurados',
                        style: TextStyle(color: Colors.white30),
                      ),
                    )
                  : ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      itemCount: _categorias.length,
                      separatorBuilder: (c, i) =>
                          const Divider(height: 1, color: Colors.white10),
                      itemBuilder: (context, i) => ListTile(
                        title: Text(
                          _categorias[i],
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
                          onPressed: () => setState(
                            () => _categorias.remove(_categorias[i]),
                          ),
                        ),
                      ),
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
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _accentColor,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () async {
            await _configService.saveCategoriasGuardadas(_categorias);
            if (mounted) Navigator.pop(context);
          },
          child: const Text(
            'Guardar Todo',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
