import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/image_service.dart';

class EditProductDialog extends StatefulWidget {
  final String docId;
  final Map<String, dynamic> currentData;
  const EditProductDialog({
    super.key,
    required this.docId,
    required this.currentData,
  });

  @override
  State<EditProductDialog> createState() => _EditProductDialogState();
}

class _EditProductDialogState extends State<EditProductDialog> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nombreCtrl;
  late TextEditingController _imageCtrl;
  late TextEditingController _precioCtrl;
  late TextEditingController _unidadCtrl;
  late TextEditingController _categoriaCtrl;

  bool _seVendePorPeso = false;
  late TextEditingController _pasoCtrl;
  late TextEditingController _limiteIndividualCtrl;
  List<Map<String, dynamic>> _unidadesAlternas = [];
  List<String> _codigosAlternos = [];
  bool _subiendoImagen = false;
  late TextEditingController _factorCtrl;
  late TextEditingController _codCtrl;
  String? _unidadPresentacion;

  final Color _primaryColor = const Color(0xFF10B981);
  final Color _cardColor = const Color(0xFF1E293B);
  final ImageService _imageService = ImageService();

  @override
  void initState() {
    super.initState();
    _factorCtrl = TextEditingController();
    _codCtrl = TextEditingController();
    _nombreCtrl = TextEditingController(
      text: widget.currentData['nombre'] ?? '',
    );
    _imageCtrl = TextEditingController(
      text: widget.currentData['imageUrl'] ?? '',
    );
    _precioCtrl = TextEditingController(
      text: widget.currentData['precio'].toString(),
    );
    _unidadCtrl = TextEditingController(
      text: widget.currentData['unidad'] ?? 'Und',
    );
    _categoriaCtrl = TextEditingController(
      text: widget.currentData['categoria'] ?? 'GENERAL',
    );
    _seVendePorPeso = widget.currentData['seVendePorPeso'] ?? false;
    final pasoGuardado = (widget.currentData['paso'] as num?)?.toDouble();
    final uInit = (_unidadCtrl.text).toLowerCase().trim();
    final esGramosInit =
        uInit == 'g' || uInit == 'gr' || uInit == 'gramo' || uInit == 'gramos';
    _pasoCtrl = TextEditingController(
      text: pasoGuardado != null && pasoGuardado > 0
          ? (pasoGuardado == pasoGuardado.roundToDouble()
                ? pasoGuardado.toInt().toString()
                : pasoGuardado.toString())
          : ((_seVendePorPeso || esGramosInit)
                ? (esGramosInit ? '50' : '0.5')
                : '1'),
    );

    final limiteInd = (widget.currentData['limite_individual'] as num?)?.toDouble();
    _limiteIndividualCtrl = TextEditingController(
      text: limiteInd != null
          ? (limiteInd == limiteInd.roundToDouble()
                ? limiteInd.toInt().toString()
                : limiteInd.toString())
          : '',
    );

    if (widget.currentData['unidades_alternas'] != null) {
      _unidadesAlternas = List<Map<String, dynamic>>.from(
        widget.currentData['unidades_alternas'],
      );
    }
    if (widget.currentData['codigos_adicionales'] != null) {
      _codigosAlternos = List<String>.from(
        widget.currentData['codigos_adicionales'],
      );
    }
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _imageCtrl.dispose();
    _precioCtrl.dispose();
    _unidadCtrl.dispose();
    _categoriaCtrl.dispose();
    _pasoCtrl.dispose();
    _limiteIndividualCtrl.dispose();
    _factorCtrl.dispose();
    _codCtrl.dispose();
    super.dispose();
  }

  double get _pasoActual {
    final valor = double.tryParse(_pasoCtrl.text.trim().replaceAll(',', '.'));
    if (valor == null || valor <= 0) {
      final u = _unidadCtrl.text.toLowerCase().trim();
      final esGramos =
          u == 'g' || u == 'gr' || u == 'gramo' || u == 'gramos';
      if (esGramos) return 50.0;
      return _seVendePorPeso ? 0.5 : 1.0;
    }
    return valor;
  }

  void _mostrarError(String mensaje) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: Colors.red,
      ),
    );
  }

  Future<void> _subirImagen() async {
    if (_subiendoImagen) return;

    try {
      final image = await _imageService.pickImage();
      if (image == null) return;

      setState(() => _subiendoImagen = true);

      final url = await _imageService.uploadImageToCloudinary(image);
      if (url == null || url.isEmpty) throw Exception('Cloudinary no devolvió URL');

      setState(() {
        _imageCtrl.text = url;
        _subiendoImagen = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Imagen subida correctamente'), backgroundColor: Color(0xFF10B981)),
        );
      }
    } catch (e) {
      setState(() => _subiendoImagen = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final limiteRaw = _limiteIndividualCtrl.text.trim().replaceAll(',', '.');
      final limiteVal = double.tryParse(limiteRaw);
      final update = <String, dynamic>{
        'nombre': _nombreCtrl.text.trim(),
        'imageUrl': _imageCtrl.text.trim(),
        'precio': double.tryParse(_precioCtrl.text.trim().replaceAll(',', '.')) ?? 0.0,
        'unidad': _unidadCtrl.text.trim(),
        'categoria': _categoriaCtrl.text.trim(),
        'seVendePorPeso': _seVendePorPeso,
        'paso': _pasoActual,
        'unidades_alternas': _unidadesAlternas,
        'codigos_adicionales': _codigosAlternos,
      };

      if (limiteRaw.isEmpty || limiteVal == null || limiteVal < 0) {
        update['limite_individual'] = FieldValue.delete();
      } else {
        update['limite_individual'] = limiteVal;
      }

      await FirebaseFirestore.instance
          .collection('productos')
          .doc(widget.docId)
          .update(update);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Error guardando producto (dialog): $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo guardar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  InputDecoration _inputDecoration(
    String label, {
    String? prefix,
    IconData? icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white54),
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white24),
      prefixIcon: icon != null
          ? Icon(icon, size: 18, color: Colors.white54)
          : null,
      prefixText: prefix,
      prefixStyle: const TextStyle(color: Colors.white),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.05),
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _primaryColor),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        contentPadding: EdgeInsets.zero,
        titlePadding: const EdgeInsets.fromLTRB(25, 25, 25, 10),
        title: Text(
          'Editar Producto',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
        content: SizedBox(
          width: 550,
          height: 550,
          child: Column(
            children: [
              TabBar(
                labelColor: _primaryColor,
                unselectedLabelColor: Colors.white54,
                indicatorColor: _primaryColor,
                dividerColor: Colors.white10,
                tabs: const [
                  Tab(text: 'General'),
                  Tab(text: 'Presentaciones'),
                  Tab(text: 'Códigos'),
                ],
              ),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: TabBarView(
                    children: [
                      // --- TAB 1: GENERAL ---
                      Padding(
                        padding: const EdgeInsets.all(25),
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 70,
                                    height: 70,
                                    decoration: BoxDecoration(
                                      color: Colors.black26,
                                      borderRadius: BorderRadius.circular(15),
                                      border: Border.all(color: Colors.white10),
                                      image: _imageCtrl.text.isNotEmpty
                                          ? DecorationImage(
                                              image: NetworkImage(
                                                _imageCtrl.text,
                                              ),
                                              fit: BoxFit.cover,
                                            )
                                          : null,
                                    ),
                                    child: _imageCtrl.text.isEmpty
                                        ? const Icon(
                                            Icons.inventory_2,
                                            color: Colors.white24,
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 15),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: _primaryColor
                                            .withValues(alpha: 0.1),
                                        foregroundColor: _primaryColor,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      onPressed: _subiendoImagen ? null : _subirImagen,
                                      icon: _subiendoImagen
                                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF10B981)))
                                          : const Icon(Icons.cloud_upload_rounded),
                                      label: Text(_subiendoImagen ? 'Subiendo...' : 'Subir Nueva Foto'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              TextFormField(
                                controller: _nombreCtrl,
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                                decoration: _inputDecoration(
                                  'Nombre del Producto',
                                  icon: Icons.shopping_bag_outlined,
                                ),
                              ),
                              const SizedBox(height: 15),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      controller: _precioCtrl,
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                      keyboardType: TextInputType.number,
                                      decoration: _inputDecoration(
                                        'Precio',
                                        prefix: 'Bs. ',
                                        icon: Icons.payments_outlined,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 15),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _unidadCtrl,
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                      decoration: _inputDecoration(
                                        'Unidad Base',
                                        hint: 'Ej: Kg, g, Und, Paquete',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 15),
                              StreamBuilder<DocumentSnapshot>(
                                stream: FirebaseFirestore.instance
                                    .collection('configuracion_app')
                                    .doc('principal')
                                    .snapshots(),
                                builder: (context, snapshot) {
                                  List<String> opciones = ['GENERAL'];
                                  if (snapshot.hasData &&
                                      snapshot.data!.exists) {
                                    opciones = List<String>.from(
                                      snapshot.data!.get(
                                            'categorias_guardadas',
                                          ) ??
                                          opciones,
                                    );
                                  }
                                  String catActual = _categoriaCtrl.text
                                      .trim()
                                      .toUpperCase();
                                  if (catActual.isNotEmpty &&
                                      !opciones.contains(catActual)) {
                                    opciones.add(catActual);
                                  }
                                  opciones.sort();

                                  return DropdownButtonFormField<String>(
                                    initialValue: opciones.contains(catActual)
                                        ? catActual
                                        : opciones.first,
                                    dropdownColor: _cardColor,
                                    style: const TextStyle(color: Colors.white),
                                    decoration: _inputDecoration(
                                      'Pasillo / Categoría',
                                      icon: Icons.category_outlined,
                                    ),
                                    items: opciones
                                        .map(
                                          (c) => DropdownMenuItem(
                                            value: c,
                                            child: Text(
                                              c,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (val) => setState(
                                      () => _categoriaCtrl.text = val!,
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 15),
                              Container(
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.white10),
                                  borderRadius: BorderRadius.circular(12),
                                  color: Colors.white.withValues(alpha: 0.02),
                                ),
                                child: SwitchListTile(
                                  title: Text(
                                    'Se vende por peso',
                                    style: GoogleFonts.inter(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: Colors.white70,
                                    ),
                                  ),
                                  subtitle: Text(
                                    _seVendePorPeso
                                        ? 'Caraotas pesas, queso, pollo, avena, lentejas...'
                                        : 'Venta por unidad o fracción',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      color: Colors.white38,
                                    ),
                                  ),
                                  value: _seVendePorPeso,
                                  activeThumbColor: _primaryColor,
                                  inactiveThumbColor: Colors.white38,
                                  inactiveTrackColor: Colors.black26,
                                  onChanged: (v) => setState(() {
                                    _seVendePorPeso = v;
                                    final u = _unidadCtrl.text.toLowerCase().trim();
                                    final esGramos = u == 'g' || u == 'gr' || u == 'gramo' || u == 'gramos';
                                    final actual = _pasoCtrl.text.trim();
                                    if (actual.isEmpty || actual == '0.5' || actual == '1' || actual == '50') {
                                      if (v) {
                                        _pasoCtrl.text = esGramos ? '50' : '0.5';
                                      } else {
                                        _pasoCtrl.text = '1';
                                      }
                                    }
                                  }),
                                ),
                              ),
                              const SizedBox(height: 15),
                              TextFormField(
                                controller: _pasoCtrl,
                                style: const TextStyle(color: Colors.white),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: _inputDecoration(
                                  'Paso de cantidad (+/-)',
                                  hint: '1 · 0.5 · 50 (gramos) · 0.25 (papel entre 4)',
                                  icon: Icons.add_rounded,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '0.25 = vender 1 papel si el paquete trae 4. '
                                '50 = paso en gramos. 0.1/0.5 = productos a granel en kg.',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: Colors.white30,
                                ),
                              ),
                              const SizedBox(height: 15),
                              TextFormField(
                                controller: _limiteIndividualCtrl,
                                style: const TextStyle(color: Colors.white),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: _inputDecoration(
                                  'Límite stock individual',
                                  hint: 'Vacío = usa el límite global',
                                  icon: Icons.inventory_2_outlined,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Reserva esta cantidad por sede. Vacío = usa LÍMITE global del header.',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: Colors.white30,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // --- TAB 2: PRESENTACIONES ---
                      _buildPresentacionesTab(),

                      // --- TAB 3: CÓDIGOS ADICIONALES ---
                      _buildCodigosTab(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actionsPadding: const EdgeInsets.symmetric(
          horizontal: 25,
          vertical: 15,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancelar',
              style: GoogleFonts.inter(color: Colors.white54),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: _guardar,
            child: const Text(
              'Guardar Ajustes',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPresentacionesTab() {
    return Padding(
      padding: const EdgeInsets.all(25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Define equivalencias para venta al mayor.',
            style: GoogleFonts.inter(color: Colors.white54, fontSize: 13),
          ),
          const SizedBox(height: 20),

          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('configuracion_app')
                .doc('principal')
                .snapshots(),
            builder: (context, snapshot) {
              List<String> opciones = ['BULTO', 'CAJA'];
              if (snapshot.hasData && snapshot.data!.data() != null) {
                opciones = List<String>.from(
                  (snapshot.data!.data() as Map)['unidades_disponibles'] ??
                      opciones,
                );
              }
              String? unidadActual = _unidadPresentacion;
              if (unidadActual != null && !opciones.contains(unidadActual)) {
                opciones = [...opciones, unidadActual];
              }
              final dropdownValue =
                  (unidadActual != null && opciones.contains(unidadActual))
                  ? unidadActual
                  : null;

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      value: dropdownValue,
                      decoration: _inputDecoration('Presentación'),
                      dropdownColor: _cardColor,
                      style: const TextStyle(color: Colors.white),
                      items: opciones
                          .map(
                            (e) => DropdownMenuItem(value: e, child: Text(e)),
                          )
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _unidadPresentacion = v),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    flex: 1,
                    child: TextField(
                      controller: _factorCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Colors.white),
                      decoration: _inputDecoration('Cant', hint: 'Ej: 12'),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: _primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: IconButton(
                      icon: Icon(Icons.add_rounded, color: _primaryColor),
                      onPressed: () {
                        final unidad = _unidadPresentacion;
                        final factor = double.tryParse(
                          _factorCtrl.text.trim().replaceAll(',', '.'),
                        );
                        if (unidad == null) {
                          _mostrarError('Selecciona una presentación.');
                          return;
                        }
                        if (factor == null || factor <= 0) {
                          _mostrarError('Ingresa una cantidad válida (ej: 12).');
                          return;
                        }
                        setState(() {
                          _unidadesAlternas.add({
                            'nombre': unidad,
                            'factor': factor,
                          });
                          _unidadPresentacion = null;
                          _factorCtrl.clear();
                        });
                      },
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.02),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10),
              ),
              child: _unidadesAlternas.isEmpty
                  ? Center(
                      child: Text(
                        'Sin presentaciones extras',
                        style: GoogleFonts.inter(color: Colors.white30),
                      ),
                    )
                  : ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      itemCount: _unidadesAlternas.length,
                      separatorBuilder: (c, i) =>
                          const Divider(height: 1, color: Colors.white10),
                      itemBuilder: (c, i) => ListTile(
                        leading: const Icon(
                          Icons.layers_rounded,
                          color: Colors.white38,
                        ),
                        title: Text(
                          '1 ${_unidadesAlternas[i]['nombre']}',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Colors.white,
                          ),
                        ),
                        subtitle: Text(
                          'Equivale a: ${_unidadesAlternas[i]['factor']} ${_unidadCtrl.text}',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: Colors.white54,
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.redAccent,
                            size: 20,
                          ),
                          onPressed: () =>
                              setState(() => _unidadesAlternas.removeAt(i)),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCodigosTab() {
    return Padding(
      padding: const EdgeInsets.all(25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.qr_code_scanner_rounded,
                  color: Colors.white54,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Cód Principal: ${widget.docId}',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _codCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDecoration('Escanear nuevo código...'),
                ),
              ),
              const SizedBox(width: 15),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryColor.withValues(alpha: 0.1),
                  foregroundColor: _primaryColor,
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                onPressed: () {
                  final texto = _codCtrl.text.trim();
                  if (texto.isEmpty) {
                    _mostrarError('Escribe un código para añadir.');
                    return;
                  }
                  if (_codigosAlternos.contains(texto)) {
                    _mostrarError('Ese código ya está en la lista.');
                    return;
                  }
                  setState(() {
                    _codigosAlternos.add(texto);
                    _codCtrl.clear();
                  });
                },
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(
                  'Añadir',
                  style: GoogleFonts.inter(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _codigosAlternos
                    .map(
                      (codigo) => Chip(
                        label: Text(
                          codigo,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        backgroundColor: Colors.white.withValues(alpha: 0.1),
                        side: BorderSide.none,
                        deleteIconColor: Colors.redAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        onDeleted: () =>
                            setState(() => _codigosAlternos.remove(codigo)),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
