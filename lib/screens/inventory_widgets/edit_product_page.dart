import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class EditProductPage extends StatefulWidget {
  final String docId;
  final Map<String, dynamic> currentData;

  const EditProductPage({
    super.key,
    required this.docId,
    required this.currentData,
  });

  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  // ===========================================================================
  // PALETA (misma que inventario_screen)
  // ===========================================================================

  static const Color _bg = Color(0xFFF1F5F0);
  static const Color _paper = Color(0xFFFFFFFF);
  static const Color _paperSoft = Color(0xFFF7FAF6);
  static const Color _ink = Color(0xFF17322A);
  static const Color _muted = Color(0xFF83938D);

  static const Color _green = Color(0xFF17795A);
  static const Color _greenSoft = Color(0xFFDFF2E8);

  static const Color _purple = Color(0xFF7A6AC6);
  static const Color _purpleSoft = Color(0xFFECE8FF);

  static const Color _red = Color(0xFFD75B5B);
  static const Color _redSoft = Color(0xFFFDE7E7);

  // ===========================================================================
  // FORM
  // ===========================================================================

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

  bool _saving = false;
  int _currentTab = 0;
  TabController? _tabController;

  late TextEditingController _factorCtrl;
  late TextEditingController _codCtrl;
  String? _unidadPresentacion;

  // ===========================================================================
  // LIFECYCLE
  // ===========================================================================

  @override
  void initState() {
    super.initState();
    _factorCtrl = TextEditingController();
    _codCtrl = TextEditingController();
    _nombreCtrl = TextEditingController(text: widget.currentData['nombre'] ?? '');
    _imageCtrl = TextEditingController(text: widget.currentData['imageUrl'] ?? '');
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
          ? _formatPaso(pasoGuardado)
          : ((_seVendePorPeso || esGramosInit)
                ? (esGramosInit ? '50' : '0.5')
                : '1'),
    );

    final limiteInd = (widget.currentData['limite_individual'] as num?)?.toDouble();
    _limiteIndividualCtrl = TextEditingController(
      text: limiteInd != null ? _formatPaso(limiteInd) : '',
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
    _tabController?.removeListener(_syncTabFromController);
    _tabController = null;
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

  void _syncTabFromController() {
    final controller = _tabController;
    if (controller == null) return;
    final index = controller.index;
    if (index != _currentTab) {
      setState(() => _currentTab = index);
    }
  }

  void _goToTab(int index) {
    if (_currentTab != index) {
      setState(() => _currentTab = index);
    }
    final controller = _tabController;
    if (controller != null && controller.length > index && controller.index != index) {
      controller.animateTo(index);
    }
  }

  String _formatPaso(double v) {
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toString();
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

  // ===========================================================================
  // SAVE
  // ===========================================================================

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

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
        // Vacío = usar límite global del sistema
        update['limite_individual'] = FieldValue.delete();
      } else {
        update['limite_individual'] = limiteVal;
      }

      await FirebaseFirestore.instance
          .collection('productos')
          .doc(widget.docId)
          .update(update);

      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Producto guardado.',
                style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              backgroundColor: _green,
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.all(18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          );
        Navigator.pop(context, true);
      }
    } catch (e) {
      debugPrint('Error guardando producto: $e');
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'No se pudo guardar.',
                style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              backgroundColor: _red,
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.all(18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ===========================================================================
  // BUILD
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 4),
            _buildImagePreview(),
            const SizedBox(height: 4),
            Expanded(
              child: DefaultTabController(
                length: 3,
                initialIndex: _currentTab,
                child: Builder(
                  builder: (tabContext) {
                    final controller = DefaultTabController.of(tabContext);
                    if (!identical(_tabController, controller)) {
                      _tabController?.removeListener(_syncTabFromController);
                      _tabController = controller;
                      _tabController?.addListener(_syncTabFromController);
                    }
                    return Column(
                      children: [
                        _buildTabBar(),
                        Expanded(
                          child: Form(
                            key: _formKey,
                            child: TabBarView(
                              children: [
                                _buildGeneralTab(),
                                _buildPresentacionesTab(),
                                _buildCodigosTab(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // HEADER
  // ===========================================================================

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 22, 28, 16),
      child: Row(
        children: [
          Material(
            color: _greenSoft,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _greenSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: _green,
                  size: 21,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Editar Producto',
                  style: GoogleFonts.dmSans(
                    color: _ink,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.docId,
                  style: GoogleFonts.dmSans(color: _muted, fontSize: 10.5),
                ),
              ],
            ),
          ),
          _SaveButton(
            saving: _saving,
            onTap: _guardar,
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // IMAGE PREVIEW
  // ===========================================================================

  Widget _buildImagePreview() {
    final url = _imageCtrl.text.trim();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          color: _paper,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _ink.withValues(alpha: .045)),
          boxShadow: [
            BoxShadow(
              color: _ink.withValues(alpha: .04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              if (url.isNotEmpty)
                Positioned.fill(
                  child: CachedNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => const Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _green,
                      ),
                    ),
                    errorWidget: (_, __, ___) => Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.image_not_supported_outlined,
                            color: _muted.withValues(alpha: .5),
                            size: 28,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Error al cargar',
                            style: GoogleFonts.dmSans(
                              color: _muted,
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _greenSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.add_a_photo_outlined,
                          color: _green,
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Sin imagen',
                        style: GoogleFonts.dmSans(
                          color: _muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .45),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    url.isEmpty ? 'SIN FOTO' : 'VISTA PREVIA',
                    style: GoogleFonts.dmSans(
                      color: Colors.white,
                      fontSize: 7.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .6,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // TAB BAR
  // ===========================================================================

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 28),
      decoration: BoxDecoration(
        color: _paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _ink.withValues(alpha: .045)),
      ),
      child: Row(
        children: [
          _TabChip(
            label: 'General',
            icon: Icons.shopping_bag_outlined,
            selected: _currentTab == 0,
            onTap: () => _goToTab(0),
          ),
          _TabChip(
            label: 'Presentaciones',
            icon: Icons.layers_outlined,
            selected: _currentTab == 1,
            onTap: () => _goToTab(1),
          ),
          _TabChip(
            label: 'Códigos',
            icon: Icons.qr_code_scanner_rounded,
            selected: _currentTab == 2,
            onTap: () => _goToTab(2),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // TAB 1: GENERAL
  // ===========================================================================

  Widget _buildGeneralTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 18, 28, 28),
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          _buildField(
            controller: _nombreCtrl,
            label: 'Nombre del Producto',
            icon: Icons.shopping_bag_outlined,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildField(
                  controller: _precioCtrl,
                  label: 'Precio',
                  icon: Icons.payments_outlined,
                  prefix: 'Bs. ',
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildField(
                  controller: _unidadCtrl,
                  label: 'Unidad Base',
                  icon: Icons.straighten_rounded,
                  hint: 'Ej: Kg, g, Und, Paquete',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildCategoryDropdown(),
          const SizedBox(height: 14),
          _buildField(
            controller: _imageCtrl,
            label: 'URL de Imagen',
            icon: Icons.link_rounded,
            hint: 'Pega el enlace de la foto',
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 14),
          _buildWeightToggle(),
          const SizedBox(height: 14),
          _buildPasoField(),
          const SizedBox(height: 14),
          _buildLimiteIndividualField(),
        ],
      ),
    );
  }

  // ===========================================================================
  // TAB 2: PRESENTACIONES
  // ===========================================================================

  Widget _buildPresentacionesTab() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 18, 28, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Define equivalencias para venta al mayor.',
            style: GoogleFonts.dmSans(color: _muted, fontSize: 12),
          ),
          const SizedBox(height: 16),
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
                    child: _buildDropdown(
                      options: opciones,
                      hint: 'Presentación',
                      value: dropdownValue,
                      onChanged: (v) =>
                          setState(() => _unidadPresentacion = v),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 1,
                    child: _buildField(
                      controller: _factorCtrl,
                      label: 'Cant',
                      hint: 'Ej: 12',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Material(
                    color: _greenSoft,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: () {
                        final unidad = _unidadPresentacion;
                        final factor = double.tryParse(
                          _factorCtrl.text.trim().replaceAll(',', '.'),
                        );
                        if (unidad == null) {
                          _snackError('Selecciona una presentación.');
                          return;
                        }
                        if (factor == null || factor <= 0) {
                          _snackError('Ingresa una cantidad válida (ej: 12).');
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
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _greenSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          color: _green,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: _paper,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _ink.withValues(alpha: .045)),
              ),
              child: _unidadesAlternas.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.layers_outlined,
                            color: _muted.withValues(alpha: .3),
                            size: 32,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Sin presentaciones',
                            style: GoogleFonts.dmSans(
                              color: _muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(8),
                      physics: const BouncingScrollPhysics(),
                      itemCount: _unidadesAlternas.length,
                      separatorBuilder: (c, i) => const SizedBox(height: 4),
                      itemBuilder: (c, i) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: _paperSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: _purpleSoft,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: const Icon(
                                Icons.layers_rounded,
                                color: _purple,
                                size: 15,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '1 ${_unidadesAlternas[i]['nombre']}',
                                    style: GoogleFonts.dmSans(
                                      color: _ink,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'Equivale a: ${_unidadesAlternas[i]['factor']} ${_unidadCtrl.text}',
                                    style: GoogleFonts.dmSans(
                                      color: _muted,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: () => setState(
                                () => _unidadesAlternas.removeAt(i),
                              ),
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: _redSoft,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  color: _red,
                                  size: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // TAB 3: CODIGOS
  // ===========================================================================

  Widget _buildCodigosTab() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 18, 28, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _paperSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _ink.withValues(alpha: .045)),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _greenSoft,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.qr_code_scanner_rounded,
                    color: _green,
                    size: 15,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Código Principal',
                        style: GoogleFonts.dmSans(
                          color: _muted,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        widget.docId,
                        style: GoogleFonts.dmSans(
                          color: _ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildField(
                  controller: _codCtrl,
                  label: 'Nuevo código...',
                  icon: Icons.qr_code_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Material(
                color: _greenSoft,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () {
                    final texto = _codCtrl.text.trim();
                    if (texto.isEmpty) {
                      _snackError('Escribe un código para añadir.');
                      return;
                    }
                    if (_codigosAlternos.contains(texto)) {
                      _snackError('Ese código ya está en la lista.');
                      return;
                    }
                    setState(() {
                      _codigosAlternos.add(texto);
                      _codCtrl.clear();
                    });
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: _greenSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add_rounded, color: _green, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'Añadir',
                          style: GoogleFonts.dmSans(
                            color: _green,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: _paper,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _ink.withValues(alpha: .045)),
              ),
              child: _codigosAlternos.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.qr_code_rounded,
                            color: _muted.withValues(alpha: .3),
                            size: 32,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Sin códigos adicionales',
                            style: GoogleFonts.dmSans(
                              color: _muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _codigosAlternos
                            .map(
                              (codigo) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _paperSoft,
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(
                                    color: _ink.withValues(alpha: .06),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      codigo,
                                      style: GoogleFonts.dmSans(
                                        color: _ink,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    GestureDetector(
                                      onTap: () => setState(
                                        () => _codigosAlternos.remove(codigo),
                                      ),
                                      child: Icon(
                                        Icons.close_rounded,
                                        color: _red,
                                        size: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // SHARED WIDGETS
  // ===========================================================================

  void _snackError(String mensaje) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            mensaje,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: _red,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    IconData? icon,
    String? hint,
    String? prefix,
    TextInputType? keyboardType,
    ValueChanged<String>? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      onChanged: onChanged,
      style: GoogleFonts.dmSans(
        color: _ink,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixText: prefix,
        labelStyle: GoogleFonts.dmSans(color: _muted, fontSize: 11),
        hintStyle: GoogleFonts.dmSans(color: _muted.withValues(alpha: .5), fontSize: 11),
        prefixStyle: GoogleFonts.dmSans(
          color: _ink,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        prefixIcon: icon != null
            ? Icon(icon, color: _muted, size: 17)
            : null,
        filled: true,
        fillColor: _paper,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0x1417332A)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0x1417332A)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: _green, width: 1.2),
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('configuracion_app')
          .doc('principal')
          .snapshots(),
      builder: (context, snapshot) {
        List<String> opciones = ['GENERAL'];
        if (snapshot.hasData && snapshot.data!.exists) {
          opciones = List<String>.from(
            snapshot.data!.get('categorias_guardadas') ?? opciones,
          );
        }
        String catActual = _categoriaCtrl.text.trim().toUpperCase();
        if (catActual.isNotEmpty && !opciones.contains(catActual)) {
          opciones.add(catActual);
        }
        opciones.sort();

        return DropdownButtonFormField<String>(
          value: opciones.contains(catActual) ? catActual : opciones.first,
          dropdownColor: _paper,
          style: GoogleFonts.dmSans(
            color: _ink,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          decoration: InputDecoration(
            labelText: 'Pasillo / Categoría',
            labelStyle: GoogleFonts.dmSans(color: _muted, fontSize: 11),
            prefixIcon: const Icon(Icons.category_outlined, color: _muted, size: 17),
            filled: true,
            fillColor: _paper,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: Color(0x1417332A)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: Color(0x1417332A)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: _green, width: 1.2),
            ),
          ),
          items: opciones
              .map(
                (c) => DropdownMenuItem(
                  value: c,
                  child: Text(c, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (val) => setState(() => _categoriaCtrl.text = val!),
        );
      },
    );
  }

  Widget _buildDropdown({
    required List<String> options,
    required String hint,
    String? value,
    ValueChanged<String?>? onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      dropdownColor: _paper,
      style: GoogleFonts.dmSans(
        color: _ink,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.dmSans(color: _muted, fontSize: 11),
        filled: true,
        fillColor: _paper,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0x1417332A)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0x1417332A)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: _green, width: 1.2),
        ),
      ),
      items: options
          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildWeightToggle() {
    return Container(
      decoration: BoxDecoration(
        color: _paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _ink.withValues(alpha: .045)),
      ),
      child: SwitchListTile(
        title: Text(
          'Se vende por peso',
          style: GoogleFonts.dmSans(
            color: _ink,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          _seVendePorPeso
              ? 'Balanza: caraotas pesas, queso, pollo, avena, lentejas, arroz, etc.'
              : 'Se cuenta por unidad (paquetes, botellas, unidades...)',
          style: GoogleFonts.dmSans(
            color: _seVendePorPeso ? _green : _muted,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        value: _seVendePorPeso,
        activeColor: _green,
        activeTrackColor: _greenSoft,
        inactiveThumbColor: _muted,
        inactiveTrackColor: _ink.withValues(alpha: .08),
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
    );
  }

  Widget _buildPasoField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildField(
          controller: _pasoCtrl,
          label: 'Paso de cantidad (incremento +/-)',
          icon: Icons.add_rounded,
          hint: '1 = enteros · 0.5 = medio kg · 50 = gramos · 0.25 = 1 de 4 (papel)',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        const SizedBox(height: 6),
        Text(
          'Ejemplos: papel x4 la bolsa → paso 0.25 (vendes 1 hoja poniendo 0.25). '
          'Pollo/queso a granel → paso 0.1 o 0.5. Producto normal → 1.',
          style: GoogleFonts.dmSans(
            color: _muted,
            fontSize: 10,
            height: 1.35,
          ),
        ),
      ],
    );
  }

  Widget _buildLimiteIndividualField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildField(
          controller: _limiteIndividualCtrl,
          label: 'Límite de stock individual (por producto)',
          icon: Icons.inventory_2_outlined,
          hint: 'Vacío = usa el límite global del sistema',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        const SizedBox(height: 6),
        Text(
          'Reserva esta cantidad de stock para este producto en cada sede '
          '(no se puede vender hasta que baje del límite). '
          'Deja vacío para que aplique el límite global (header LÍMITE).',
          style: GoogleFonts.dmSans(
            color: _muted,
            fontSize: 10,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// SAVE BUTTON
// =============================================================================

class _SaveButton extends StatelessWidget {
  const _SaveButton({
    required this.saving,
    required this.onTap,
  });

  final bool saving;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: saving ? _EditProductPageState._muted.withValues(alpha: .3) : _EditProductPageState._green,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: saving ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: saving ? _EditProductPageState._muted.withValues(alpha: .3) : _EditProductPageState._green,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (saving)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              else
                const Icon(Icons.check_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(
                saving ? 'Guardando...' : 'Guardar',
                style: GoogleFonts.dmSans(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// TAB CHIP
// =============================================================================

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 42,
          margin: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: selected ? _EditProductPageState._green : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: selected ? Colors.white : _EditProductPageState._muted,
                size: 15,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.dmSans(
                  color: selected ? Colors.white : _EditProductPageState._muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
