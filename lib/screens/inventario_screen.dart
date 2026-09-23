import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/image_search_service.dart';
import '../services/image_service.dart';
import '../services/product_service.dart';
import 'inventory_widgets/categorias_dialog.dart';
import 'inventory_widgets/edit_product_page.dart';
import 'inventory_widgets/presentaciones_dialog.dart';

class InventarioScreen extends StatefulWidget {
  const InventarioScreen({super.key});

  @override
  State<InventarioScreen> createState() => _InventarioScreenState();
}

class _InventarioScreenState extends State<InventarioScreen> {
  // ===========================================================================
  // PALETA
  // ===========================================================================

  static const Color _bg = Color(0xFFF1F5F0);
  static const Color _paper = Color(0xFFFFFFFF);
  static const Color _paperSoft = Color(0xFFF7FAF6);
  static const Color _ink = Color(0xFF17322A);
  static const Color _muted = Color(0xFF83938D);

  static const Color _green = Color(0xFF17795A);
  static const Color _greenSoft = Color(0xFFDFF2E8);

  static const Color _orange = Color(0xFFF29B52);
  static const Color _orangeSoft = Color(0xFFFFE9D4);

  static const Color _purple = Color(0xFF7A6AC6);
  static const Color _purpleSoft = Color(0xFFECE8FF);

  static const Color _red = Color(0xFFD75B5B);
  static const Color _redSoft = Color(0xFFFDE7E7);

  static final RegExp _nonAlphaStart = RegExp(r'^[A-Z]');

  // ===========================================================================
  // SERVICES
  // ===========================================================================

  final ProductService _productService = ProductService();
  final ImageService _imageService = ImageService();
  final ImageSearchService _imageSearchService = ImageSearchService();

  // ===========================================================================
  // DATA
  // ===========================================================================

  List<DocumentSnapshot<Map<String, dynamic>>> _allProducts = [];
  List<DocumentSnapshot<Map<String, dynamic>>> _visibleProducts = [];

  bool _loading = true;
  double _limiteStockGlobal = 5;

  // ===========================================================================
  // SEARCH / FILTERS
  // ===========================================================================

  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  String _search = '';
  String _letter = 'TODOS';
  bool _onlyWithoutImage = false;

  static const List<String> _letters = [
    'TODOS',
    'A',
    'B',
    'C',
    'D',
    'E',
    'F',
    'G',
    'H',
    'I',
    'J',
    'K',
    'L',
    'M',
    'N',
    'O',
    'P',
    'Q',
    'R',
    'S',
    'T',
    'U',
    'V',
    'W',
    'X',
    'Y',
    'Z',
    '#',
  ];

  // ===========================================================================
  // PAGINATION
  // ===========================================================================

  static const int _pageSize = 18;

  int _currentPage = 0;

  // ===========================================================================
  // IMAGE UPLOAD STATE
  // ===========================================================================

  final Map<String, bool> _uploadingImage = {};

  // Cache de URLs subidas recientemente (override local)
  final Map<String, String> _imageOverrides = {};

  // ===========================================================================
  // AUTO-ASSIGN STATE
  // ===========================================================================

  bool _autoAssigning = false;
  int _autoAssignTotal = 0;
  int _autoAssignCurrent = 0;
  String _autoAssignProductName = '';
  int _autoAssignUpdated = 0;

  // ===========================================================================
  // LIFECYCLE
  // ===========================================================================

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _loadStockLimit();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // ===========================================================================
  // FIRESTORE
  // ===========================================================================

  Future<void> _loadProducts() async {
    try {
      final docs = await _productService.fetchProducts();
      if (!mounted) return;
      setState(() {
        _allProducts = docs.cast<DocumentSnapshot<Map<String, dynamic>>>();
        _loading = false;
      });
      _applyFilters();
      _precacheVisibleImages();
    } catch (error) {
      debugPrint('Inventario load error: $error');
      if (!mounted) return;
      setState(() => _loading = false);
      _snack('No se pudo cargar el inventario.', color: _red);
    }
  }

  Future<void> _loadStockLimit() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('configuracion')
          .doc('sistema')
          .get();
      final data = doc.data();
      if (data != null && data['limite_stock_global'] != null) {
        final valor = data['limite_stock_global'];
        final limite = valor is num ? valor.toDouble() : double.tryParse('$valor');
        if (limite != null && mounted) {
          setState(() => _limiteStockGlobal = limite);
        }
      }
    } catch (e) {
      debugPrint('Error cargando límite stock: $e');
    }
  }

  void _precacheVisibleImages() {
    for (final doc in _visibleProducts.take(_pageSize)) {
      final data = doc.data() as Map<String, dynamic>;
      final url = (data['imageUrl']?.toString() ?? '').trim();
      if (url.isNotEmpty) {
        precacheImage(CachedNetworkImageProvider(url), context);
      }
    }
  }

  // ===========================================================================
  // FILTERS
  // ===========================================================================

  void _applyFilters({bool resetPage = false}) {
    final query = _search.trim().toUpperCase();

    final filtered = _allProducts.where((doc) {
      final data = doc.data() as Map<String, dynamic>;

      final name = (data['nombre'] ?? '').toString().trim().toUpperCase();
      final id = doc.id.toUpperCase();

      final matchesSearch =
          query.isEmpty || name.contains(query) || id.contains(query);

      bool matchesLetter = true;

      if (_letter != 'TODOS') {
        if (_letter == '#') {
          matchesLetter = name.isNotEmpty && !_nonAlphaStart.hasMatch(name[0]);
        } else {
          matchesLetter = name.startsWith(_letter);
        }
      }

      final matchesWithoutImage =
          !_onlyWithoutImage ||
          (data['enExistencia'] == true &&
              ((_imageOverrides[doc.id] ?? data['imageUrl']?.toString() ?? '').isEmpty));

      return matchesSearch && matchesLetter && matchesWithoutImage;
    }).toList();

    filtered.sort((a, b) {
      final aData = a.data() as Map<String, dynamic>;
      final bData = b.data() as Map<String, dynamic>;

      final aName = (aData['nombre'] ?? '').toString().toLowerCase();
      final bName = (bData['nombre'] ?? '').toString().toLowerCase();

      return aName.compareTo(bName);
    });

    if (!mounted) return;

    setState(() {
      _visibleProducts = filtered;

      if (resetPage) {
        _currentPage = 0;
      } else {
        final pages = _pageCount(filtered.length);

        if (pages == 0) {
          _currentPage = 0;
        } else if (_currentPage >= pages) {
          _currentPage = pages - 1;
        }
      }
    });
  }

  // ===========================================================================
  // PAGINATION
  // ===========================================================================

  int _pageCount(int count) {
    if (count <= 0) return 0;
    return (count / _pageSize).ceil();
  }

  List<DocumentSnapshot<Map<String, dynamic>>> get _pagedProducts {
    final start = _currentPage * _pageSize;

    if (start >= _visibleProducts.length) return [];

    final end = (start + _pageSize).clamp(0, _visibleProducts.length);

    return _visibleProducts.sublist(start, end);
  }

  void _onPageChanged() {
    _precacheVisibleImages();
  }

  // ===========================================================================
  // HELPERS
  // ===========================================================================

  double _price(dynamic value) {
    if (value is num) return value.toDouble();

    if (value is String) {
      return double.tryParse(value.replaceAll(',', '.')) ?? 0;
    }

    return 0;
  }

  int _stock(dynamic value) {
    if (value is num) return value.toInt();

    if (value is String) {
      return int.tryParse(value) ?? 0;
    }

    return 0;
  }

  /// Stock real por producto: prefiere stock_sanare/stock_bojo (script Kristall),
  /// cae a stock_sede_legacy o stock simple.
  Map<String, int> _stockReal(Map<String, dynamic> data) {
    final sanare = _stock(data['stock_sanare']);
    final bojo = _stock(data['stock_bojo']);
    final legacy = _stock(data['stock']);
    final tienePorSede = data.containsKey('stock_sanare') || data.containsKey('stock_bojo');
    if (tienePorSede) {
      return {'sanare': sanare, 'bojo': bojo, 'total': sanare + bojo};
    }
    return {'sanare': 0, 'bojo': 0, 'total': legacy};
  }

  String _formatLimite(double v) {
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toString();
  }

  void _snack(String message, {Color color = _ink}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  // ===========================================================================
  // PRODUCT ACTIONS
  // ===========================================================================

  Future<void> _changeImage(String docId) async {
    if (_uploadingImage[docId] == true) return;

    try {
      debugPrint('_changeImage: Abriendo selector para docId=$docId');
      final imageFile = await _imageService.pickImage();

      if (imageFile == null) {
        debugPrint('_changeImage: Usuario cancelo seleccion');
        return;
      }
      if (!mounted) return;

      debugPrint('_changeImage: Imagen seleccionada: ${imageFile.name}');
      setState(() {
        _uploadingImage[docId] = true;
      });

      debugPrint('_changeImage: Subiendo a Cloudinary...');
      final url = await _imageService.uploadImageToCloudinary(imageFile);

      if (url == null || url.isEmpty) {
        debugPrint('_changeImage: Cloudinary devolvio URL nula o vacia');
        throw Exception('Cloudinary no devolvió una URL válida.');
      }

      debugPrint('_changeImage: URL obtenida: $url');
      debugPrint('_changeImage: Guardando en Firestore docId=$docId');
      await FirebaseFirestore.instance
          .collection('productos')
          .doc(docId)
          .update({'imageUrl': url});

      debugPrint('_changeImage: Firestore actualizado correctamente');

      _imageOverrides[docId] = url;
      _applyFilters();

      _snack('Fotografía actualizada.', color: _green);
    } catch (e, stack) {
      debugPrint('_changeImage ERROR: $e');
      debugPrint('_changeImage STACK: $stack');

      _snack('No se pudo actualizar la fotografía: $e', color: _red);
    } finally {
      if (!mounted) return;

      setState(() {
        _uploadingImage.remove(docId);
      });
    }
  }

  Future<void> _changeAvailability(String docId, bool value) async {
    try {
      await FirebaseFirestore.instance
          .collection('productos')
          .doc(docId)
          .update({'enExistencia': value});
    } catch (e) {
      debugPrint('Error actualizando disponibilidad: $e');

      _snack('No se pudo actualizar la disponibilidad.', color: _red);
    }
  }

  Future<void> _editProduct(DocumentSnapshot<Map<String, dynamic>> doc) async {
    final data = doc.data() as Map<String, dynamic>;

    await Navigator.of(context).push<bool>(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (context, animation, secondaryAnimation) {
          return EditProductPage(docId: doc.id, currentData: data);
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );

          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.15),
              end: Offset.zero,
            ).animate(curved),
            child: FadeTransition(
              opacity: Tween<double>(begin: 0.0, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );

    if (mounted) await _loadProducts();
  }

  // ===========================================================================
  // AUTO-ASSIGN IMAGES
  // ===========================================================================

  Future<void> _autoAssignImages() async {
    if (_autoAssigning) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _paper,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Row(
            children: [
              _SoftIcon(
                icon: Icons.auto_awesome_rounded,
                color: _purple,
                background: _purpleSoft,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Auto-asignar fotos',
                  style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          content: const Text(
            'El sistema buscará imágenes en Pixabay para todos los productos activos sin foto y las subirá automáticamente a Cloudinary. Esto puede tardar varios minutos.',
            style: TextStyle(color: _muted, fontSize: 13, height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar', style: TextStyle(color: _muted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _purple),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Iniciar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    setState(() {
      _autoAssigning = true;
      _autoAssignUpdated = 0;
    });

    try {
      final updated = await _imageSearchService.autoAssignImages(
        onProgress: (current, total, productName, success) {
          if (!mounted) return;
          setState(() {
            _autoAssignCurrent = current;
            _autoAssignTotal = total;
            _autoAssignProductName = productName;
            if (success) _autoAssignUpdated++;
          });
        },
      );

      if (!mounted) return;

      _snack(
        'Auto-asignación completada: $updated productos actualizados.',
        color: _green,
      );
    } catch (e) {
      debugPrint('Error en auto-asignación: $e');
      if (mounted) {
        _snack('Error durante la auto-asignación.', color: _red);
      }
    } finally {
      if (mounted) {
        setState(() => _autoAssigning = false);
      }
    }
  }

  // ===========================================================================
  // SETTINGS
  // ===========================================================================

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return _SettingsSheet(
          onStockLimit: () {
            Navigator.of(sheetContext).pop();
            _showStockLimit();
          },
          onCategories: () {
            Navigator.of(sheetContext).pop();
            showDialog<void>(
              context: context,
              builder: (_) => const CategoriasDialog(),
            );
          },
          onPresentations: () {
            Navigator.of(sheetContext).pop();
            showDialog<void>(
              context: context,
              builder: (_) => const PresentacionesDialog(),
            );
          },
          onCleanup: () {
            Navigator.of(sheetContext).pop();
            _confirmCleanup();
          },
        );
      },
    );
  }

  Future<void> _showStockLimit() async {
    final controller = TextEditingController();

    try {
      final doc = await FirebaseFirestore.instance
          .collection('configuracion')
          .doc('sistema')
          .get();

      final data = doc.data();

      if (data != null && data['limite_stock_global'] != null) {
        controller.text = data['limite_stock_global'].toString();
      }

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: _paper,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            title: Row(
              children: [
                _SoftIcon(
                  icon: Icons.shield_rounded,
                  color: _green,
                  background: _greenSoft,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Stock mínimo',
                    style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Define el nivel de seguridad por sede a partir del cual la app considera un producto agotado (stock − límite ≤ 0). El script de Kristall ya no oculta productos por umbral propio.',
                  style: TextStyle(color: _muted, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Cantidad mínima por sede',
                    labelStyle: const TextStyle(color: _muted),
                    helperText: 'Ej: 5 = se oculta en la app si la sede tiene ≤ 5',
                    helperStyle: const TextStyle(color: _muted, fontSize: 11),
                    prefixIcon: const Icon(
                      Icons.inventory_2_outlined,
                      color: _muted,
                    ),
                    filled: true,
                    fillColor: _bg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancelar', style: TextStyle(color: _muted)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  final value = int.tryParse(controller.text.trim()) ?? 5;

                  await FirebaseFirestore.instance
                      .collection('configuracion')
                      .doc('sistema')
                      .set({
                        'limite_stock_global': value,
                      }, SetOptions(merge: true));

                  if (mounted) {
                    setState(() => _limiteStockGlobal = value.toDouble());
                  }

                  if (!dialogContext.mounted) return;

                  Navigator.of(dialogContext).pop();

                  _snack(
                    'Stock mínimo guardado: $value. La app reserva ese monto por sede.',
                    color: _green,
                  );
                },
                child: const Text('Guardar'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      debugPrint('Error stock mínimo: $e');

      _snack('No se pudo cargar la configuración.', color: _red);
    } finally {
      controller.dispose();
    }
  }

  Future<void> _confirmCleanup() async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _paper,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Row(
            children: [
              _SoftIcon(
                icon: Icons.cleaning_services_rounded,
                color: _red,
                background: _redSoft,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Limpieza del catálogo',
                  style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          content: const Text(
            'Se eliminarán productos sin precio válido o cuyo nombre sea solamente numérico. Esta acción no se puede deshacer.',
            style: TextStyle(color: _muted, fontSize: 13, height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar', style: TextStyle(color: _muted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _red),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Continuar'),
            ),
          ],
        );
      },
    );

    if (accepted == true) {
      await _cleanup();
    }
  }

  Future<void> _cleanup() async {
    _snack('Revisando registros...', color: _purple);

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('productos')
          .get();

      int deleted = 0;

      WriteBatch batch = FirebaseFirestore.instance.batch();

      for (final doc in snapshot.docs) {
        final data = doc.data();

        final name = (data['nombre'] ?? '').toString().trim();
        final price = _price(data['precio']);

        final invalidPrice = price <= 0;
        final numericName = double.tryParse(name) != null;

        if (invalidPrice || numericName) {
          batch.delete(doc.reference);
          deleted++;

          if (deleted % 450 == 0) {
            await batch.commit();
            batch = FirebaseFirestore.instance.batch();
          }
        }
      }

      if (deleted % 450 != 0) {
        await batch.commit();
      }

      _snack('Limpieza completada: $deleted productos.', color: _green);
    } catch (e) {
      debugPrint('Error limpiando catálogo: $e');

      _snack('Ocurrió un error durante la limpieza.', color: _red);
    }
  }

  // ===========================================================================
  // DEACTIVATE ALL
  // ===========================================================================

  Future<void> _deactivateAll() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: Colors.orange,
              size: 24,
            ),
            const SizedBox(width: 10),
            Text(
              'Desactivar todo',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontSize: 17,
              ),
            ),
          ],
        ),
        content: Text(
          'Esto pondrá TODOS los productos como "Sin existencia". ¿Estás seguro?',
          style: GoogleFonts.inter(color: Colors.white70, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancelar',
              style: GoogleFonts.inter(color: Colors.white54),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Desactivar todo'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      _snack('Desactivando todos los productos...', color: _orange);

      final db = FirebaseFirestore.instance;
      int count = 0;
      DocumentSnapshot? lastDoc;

      while (true) {
        Query q = db.collection('productos').orderBy('nombre').limit(450);
        if (lastDoc != null) {
          q = q.startAfterDocument(lastDoc);
        }

        final snap = await q.get();
        if (snap.docs.isEmpty) break;

        var batch = db.batch();
        for (final doc in snap.docs) {
          batch.update(doc.reference, {'enExistencia': false});
          count++;
        }
        await batch.commit();

        lastDoc = snap.docs.last;

        if (snap.docs.length < 450) break;
      }

      _snack('$count productos desactivados.', color: _orange);
    } catch (e) {
      debugPrint('Error desactivando productos: $e');
      _snack('Error al desactivar productos.', color: _red);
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
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: _green),
                    )
                  : _buildInventoryArea(),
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
          _LogoSquare(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Inventario',
                  style: GoogleFonts.dmSans(
                    color: _ink,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Productos y disponibilidad',
                  style: GoogleFonts.dmSans(color: _muted, fontSize: 10.5),
                ),
              ],
            ),
          ),
          _CounterTile(
            label: 'CATÁLOGO',
            value: '${_allProducts.length}',
            color: _green,
          ),
          const SizedBox(width: 8),
          _CounterTile(
            label: 'MOSTRANDO',
            value: '${_visibleProducts.length}',
            color: _purple,
          ),
          const SizedBox(width: 8),
          ActionSquareLike(
            label: 'LÍMITE',
            value: _formatLimite(_limiteStockGlobal),
            tooltip: 'Stock mínimo por sede (tocar para editar)',
            color: _orange,
            onTap: _showStockLimit,
          ),
          const SizedBox(width: 9),
          _searchField(),
          const SizedBox(width: 8),
          _ActionSquare(
            icon: Icons.image_not_supported_outlined,
            tooltip: 'Sin imagen',
            color: _onlyWithoutImage ? _orange : _muted,
            onTap: () {
              setState(() {
                _onlyWithoutImage = !_onlyWithoutImage;
              });
              _applyFilters(resetPage: true);
            },
          ),
          const SizedBox(width: 8),
          _AutoAssignButton(
            assigning: _autoAssigning,
            current: _autoAssignCurrent,
            total: _autoAssignTotal,
            productName: _autoAssignProductName,
            updated: _autoAssignUpdated,
            onTap: _autoAssignImages,
          ),
          const SizedBox(width: 8),
          _ActionSquare(
            icon: Icons.block_rounded,
            tooltip: 'Desactivar todos',
            color: Colors.orange,
            onTap: _deactivateAll,
          ),
          const SizedBox(width: 8),
          _ActionSquare(
            icon: Icons.tune_rounded,
            tooltip: 'Configuración',
            color: _green,
            onTap: _openSettings,
          ),
        ],
      ),
    );
  }

  Widget _searchField() {
    return SizedBox(
      width: 300,
      height: 44,
      child: TextField(
        controller: _searchController,
        style: GoogleFonts.dmSans(color: _ink, fontSize: 11.5),
        decoration: InputDecoration(
          hintText: 'Buscar producto o código...',
          hintStyle: GoogleFonts.dmSans(color: _muted, fontSize: 11),
          prefixIcon: const Icon(Icons.search_rounded, color: _muted, size: 19),
          suffixIcon: _search.isEmpty
              ? null
              : IconButton(
                  onPressed: () {
                    _searchController.clear();

                    setState(() {
                      _search = '';
                    });

                    _applyFilters(resetPage: true);
                  },
                  icon: const Icon(
                    Icons.close_rounded,
                    color: _muted,
                    size: 16,
                  ),
                ),
          filled: true,
          fillColor: _paper,
          contentPadding: EdgeInsets.zero,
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
        onChanged: (value) {
          setState(() {
            _search = value;
          });

          _searchDebounce?.cancel();
          _searchDebounce = Timer(const Duration(milliseconds: 500), () {
            _applyFilters(resetPage: true);
          });
        },
      ),
    );
  }

  // ===========================================================================
  // INVENTORY AREA
  // ===========================================================================

  Widget _buildInventoryArea() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 0, 28, 22),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: 72, child: _buildLetterRail()),
          const SizedBox(width: 12),
          Expanded(child: _buildGridPanel()),
        ],
      ),
    );
  }

  // ===========================================================================
  // LETTER RAIL
  // ===========================================================================

  Widget _buildLetterRail() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: _ink,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _ink.withValues(alpha: .10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _green,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.filter_alt_rounded,
              color: Colors.white,
              size: 17,
            ),
          ),
          const SizedBox(height: 9),
          Expanded(
            child: ListView.separated(
              itemCount: _letters.length,
              physics: const BouncingScrollPhysics(),
              separatorBuilder: (_, __) => const SizedBox(height: 4),
              itemBuilder: (context, index) {
                final letter = _letters[index];
                final selected = _letter == letter;

                return _RailLetter(
                  text: letter,
                  selected: selected,
                  onTap: () {
                    if (_letter == letter) return;

                    setState(() {
                      _letter = letter;
                    });

                    _applyFilters(resetPage: true);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // GRID PANEL
  // ===========================================================================

  Widget _buildGridPanel() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        int columns;

        if (width >= 1450) {
          columns = 5;
        } else if (width >= 1150) {
          columns = 4;
        } else if (width >= 860) {
          columns = 3;
        } else if (width >= 610) {
          columns = 2;
        } else {
          columns = 1;
        }

        return Container(
          decoration: BoxDecoration(
            color: _paper,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _ink.withValues(alpha: .045)),
            boxShadow: [
              BoxShadow(
                color: _ink.withValues(alpha: .07),
                blurRadius: 24,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildGridToolbar(),
              const Divider(height: 1, color: Color(0x1017332A)),
              Expanded(
                child: _visibleProducts.isEmpty
                    ? _buildEmpty()
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                        physics: const BouncingScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.03,
                        ),
                        itemCount: _pagedProducts.length,
                        itemBuilder: (context, index) {
                          final doc = _pagedProducts[index];
                          final data = doc.data() as Map<String, dynamic>;

                          return _ProductCard(
                            key: ValueKey(doc.id),
                            doc: doc,
                            price: _price(data['precio']),
                            stock: _stockReal(data),
                            limiteGlobal: _limiteStockGlobal,
                            uploading: _uploadingImage[doc.id] == true,
                            imageOverrides: _imageOverrides,
                            onImageTap: () => _changeImage(doc.id),
                            onEdit: () => _editProduct(doc),
                            onAvailabilityChanged: (value) =>
                                _changeAvailability(doc.id, value),
                          );
                        },
                      ),
              ),
              _buildGridPagination(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGridToolbar() {
    final pages = _pageCount(_visibleProducts.length);

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 15, 15, 14),
      child: Row(
        children: [
          Text(
            _letter == 'TODOS' ? 'Todos los productos' : 'Productos · $_letter',
            style: GoogleFonts.dmSans(
              color: _ink,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 9),
          _Badge(
            text: '${_visibleProducts.length}',
            background: _greenSoft,
            foreground: _green,
          ),
          if (_search.trim().isNotEmpty) ...[
            const SizedBox(width: 6),
            Flexible(
              child: _Badge(
                text: _search.trim(),
                background: _purpleSoft,
                foreground: _purple,
                maxWidth: 180,
              ),
            ),
          ],
          const Spacer(),
          Text(
            pages == 0 ? 'Sin resultados' : '${_currentPage + 1} / $pages',
            style: GoogleFonts.dmSans(
              color: _muted,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGridPagination() {
    final pages = _pageCount(_visibleProducts.length);
    final visualPages = pages == 0 ? 1 : pages;

    final current = _currentPage.clamp(0, visualPages - 1);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 11, 18, 11),
      decoration: const BoxDecoration(
        color: _paperSoft,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Row(
        children: [
          Text(
            '${_pagedProducts.length} tarjetas visibles',
            style: GoogleFonts.dmSans(
              color: _muted,
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          _PageAction(
            icon: Icons.chevron_left_rounded,
            enabled: _currentPage > 0,
            onTap: () {
              setState(() {
                _currentPage--;
              });
              _onPageChanged();
            },
          ),
          const SizedBox(width: 6),
          Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(
              color: _paper,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _ink.withValues(alpha: .08)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: current,
                isDense: true,
                dropdownColor: _paper,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: _muted,
                  size: 14,
                ),
                style: GoogleFonts.dmSans(
                  color: _ink,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                ),
                items: List.generate(
                  visualPages,
                  (index) => DropdownMenuItem(
                    value: index,
                    child: Text('Página ${index + 1}'),
                  ),
                ),
                onChanged: pages == 0
                    ? null
                    : (value) {
                        if (value == null) return;

                        setState(() {
                          _currentPage = value;
                        });
                        _onPageChanged();
                      },
              ),
            ),
          ),
          const SizedBox(width: 6),
          _PageAction(
            icon: Icons.chevron_right_rounded,
            enabled: _currentPage < visualPages - 1,
            onTap: () {
              setState(() {
                _currentPage++;
              });
              _onPageChanged();
            },
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // EMPTY
  // ===========================================================================

  Widget _buildEmpty() {
    final filtered =
        _letter != 'TODOS' || _search.trim().isNotEmpty || _onlyWithoutImage;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: _greenSoft,
                borderRadius: BorderRadius.circular(23),
              ),
              child: Icon(
                filtered
                    ? Icons.filter_alt_off_rounded
                    : Icons.inventory_2_outlined,
                color: _green,
                size: 31,
              ),
            ),
            const SizedBox(height: 15),
            Text(
              filtered
                  ? 'No encontramos productos'
                  : 'Tu inventario está vacío',
              style: GoogleFonts.dmSans(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              filtered
                  ? 'Prueba otra letra o limpia la búsqueda.'
                  : 'Los productos aparecerán aquí cuando se registren.',
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(color: _muted, fontSize: 10.5),
            ),
            if (filtered) ...[
              const SizedBox(height: 13),
              TextButton.icon(
                onPressed: () {
                  _searchController.clear();

                  setState(() {
                    _search = '';
                    _letter = 'TODOS';
                    _onlyWithoutImage = false;
                  });

                  _applyFilters(resetPage: true);
                },
                icon: const Icon(Icons.restart_alt_rounded, size: 15),
                label: const Text('Limpiar filtros'),
                style: TextButton.styleFrom(foregroundColor: _green),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// PRODUCT CARD
// =============================================================================

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    super.key,
    required this.doc,
    required this.price,
    required this.stock,
    required this.limiteGlobal,
    required this.uploading,
    this.imageOverrides,
    required this.onImageTap,
    required this.onEdit,
    required this.onAvailabilityChanged,
  });

  final DocumentSnapshot<Map<String, dynamic>> doc;
  final double price;
  final Map<String, int> stock;
  final double limiteGlobal;
  final bool uploading;
  final Map<String, String>? imageOverrides;

  final VoidCallback onImageTap;
  final VoidCallback onEdit;
  final ValueChanged<bool> onAvailabilityChanged;

  @override
  Widget build(BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;

    final name = (data['nombre'] ?? 'Sin nombre').toString();
    final category = (data['categoria'] ?? 'OTROS').toString();
    final active = data['enExistencia'] == true;
    final imageUrl = imageOverrides?[doc.id] ?? data['imageUrl']?.toString() ?? '';

    final sanare = stock['sanare'] ?? 0;
    final bojo = stock['bojo'] ?? 0;
    final total = stock['total'] ?? 0;

    final tieneStockPorSede =
        data.containsKey('stock_sanare') || data.containsKey('stock_bojo');
    final limiteInd = (data['limite_individual'] as num?)?.toDouble();
    final limiteAplicado = limiteInd ?? limiteGlobal;
    final stockBajo = total > 0 && total <= limiteAplicado;

    final stockTexto = tieneStockPorSede
        ? 'S:$sanare · B:$bojo · T:$total'
        : 'Stock: $total';
    final limiteTexto = limiteInd != null
        ? 'Límite: ${limiteInd == limiteInd.roundToDouble() ? limiteInd.toInt() : limiteInd}'
        : 'Límite: ${limiteGlobal == limiteGlobal.roundToDouble() ? limiteGlobal.toInt() : limiteGlobal}${limiteInd == null ? ' (global)' : ''}';

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            color: _InventarioScreenState._paper,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: total == 0
                  ? _InventarioScreenState._red.withValues(alpha: .35)
                  : stockBajo
                      ? _InventarioScreenState._orange.withValues(alpha: .45)
                      : const Color(0xFF17322A).withValues(alpha: .075),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: _CardImage(
                    url: imageUrl,
                    uploading: uploading,
                    onTap: onImageTap,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    color: _InventarioScreenState._ink,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Flexible(child: _CardCategory(text: category)),
                    const SizedBox(width: 5),
                    Text(
                      'Bs. ${price.toStringAsFixed(2)}',
                      style: GoogleFonts.dmSans(
                        color: _InventarioScreenState._green,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Icon(
                      total == 0
                          ? Icons.remove_shopping_cart_outlined
                          : stockBajo
                              ? Icons.warning_amber_rounded
                              : Icons.inventory_2_outlined,
                      size: 11,
                      color: total == 0
                          ? _InventarioScreenState._red
                          : stockBajo
                              ? _InventarioScreenState._orange
                              : _InventarioScreenState._muted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        stockTexto,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.dmSans(
                          color: total == 0
                              ? _InventarioScreenState._red
                              : stockBajo
                                  ? _InventarioScreenState._orange
                                  : _InventarioScreenState._muted,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(
                      limiteInd != null
                          ? Icons.person_outline
                          : Icons.public,
                      size: 10,
                      color: stockBajo
                          ? _InventarioScreenState._orange
                          : _InventarioScreenState._muted,
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        limiteTexto,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.dmSans(
                          color: stockBajo
                              ? _InventarioScreenState._orange
                              : _InventarioScreenState._muted,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    _AvailabilityDot(active: active),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        active ? 'Disponible' : 'Oculto',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.dmSans(
                          color: active
                              ? _InventarioScreenState._green
                              : _InventarioScreenState._red,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Transform.scale(
                      scale: .63,
                      alignment: Alignment.centerRight,
                      child: Switch(
                        value: active,
                        onChanged: onAvailabilityChanged,
                        activeThumbColor: _InventarioScreenState._green,
                        activeTrackColor: _InventarioScreenState._greenSoft,
                        inactiveThumbColor: _InventarioScreenState._muted,
                        inactiveTrackColor: Colors.black12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// AUTO-ASSIGN BUTTON
// =============================================================================

class _AutoAssignButton extends StatelessWidget {
  const _AutoAssignButton({
    required this.assigning,
    required this.current,
    required this.total,
    required this.productName,
    required this.updated,
    required this.onTap,
  });

  final bool assigning;
  final int current;
  final int total;
  final String productName;
  final int updated;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: assigning
          ? 'Procesando $current/$total: $productName\n$updated actualizados'
          : 'Auto-asignar fotos',
      child: Material(
        color: assigning
            ? _InventarioScreenState._purple.withValues(alpha: .15)
            : _InventarioScreenState._purple.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: assigning ? null : onTap,
          borderRadius: BorderRadius.circular(13),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: assigning
                  ? _InventarioScreenState._purple.withValues(alpha: .15)
                  : _InventarioScreenState._purple.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: _InventarioScreenState._purple.withValues(alpha: .17),
              ),
            ),
            child: assigning
                ? Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          value: total > 0 ? current / total : 0,
                          color: _InventarioScreenState._purple,
                          backgroundColor: _InventarioScreenState._purple
                              .withValues(alpha: .2),
                        ),
                      ),
                      Text(
                        '$current',
                        style: GoogleFonts.dmSans(
                          color: _InventarioScreenState._purple,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  )
                : const Icon(
                    Icons.auto_awesome_rounded,
                    color: _InventarioScreenState._purple,
                    size: 19,
                  ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// CARD IMAGE
// =============================================================================

class _CardImage extends StatelessWidget {
  const _CardImage({
    required this.url,
    required this.uploading,
    required this.onTap,
  });

  final String url;
  final bool uploading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Cambiar imagen',
      child: InkWell(
        onTap: uploading ? null : onTap,
        borderRadius: BorderRadius.circular(15),
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Container(
                  color: _InventarioScreenState._bg,
                  child: url.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 35,
                                height: 35,
                                decoration: BoxDecoration(
                                  color: _InventarioScreenState._greenSoft,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: const Icon(
                                  Icons.add_a_photo_outlined,
                                  color: _InventarioScreenState._green,
                                  size: 17,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'Añadir foto',
                                style: GoogleFonts.dmSans(
                                  color: _InventarioScreenState._muted,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        )
                      : CachedNetworkImage(
                          imageUrl: url,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => const Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: _InventarioScreenState._green,
                            ),
                          ),
                          errorWidget: (_, __, ___) => const Center(
                            child: Icon(
                              Icons.image_not_supported_outlined,
                              color: _InventarioScreenState._muted,
                              size: 21,
                            ),
                          ),
                        ),
                ),
              ),
            ),
            Positioned(
              top: 7,
              right: 7,
              child: Container(
                width: 27,
                height: 27,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .91),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  Icons.more_horiz_rounded,
                  color: _InventarioScreenState._ink,
                  size: 16,
                ),
              ),
            ),
            if (uploading)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .52),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Center(
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// CATEGORY
// =============================================================================

class _CardCategory extends StatelessWidget {
  const _CardCategory({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: _InventarioScreenState._purpleSoft,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.dmSans(
          color: _InventarioScreenState._purple,
          fontSize: 7.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

// =============================================================================
// AVAILABILITY DOT
// =============================================================================

class _AvailabilityDot extends StatelessWidget {
  const _AvailabilityDot({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active
        ? _InventarioScreenState._green
        : _InventarioScreenState._red;

    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

// =============================================================================
// LETTER RAIL
// =============================================================================

class _RailLetter extends StatelessWidget {
  const _RailLetter({
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? _InventarioScreenState._green
          : Colors.white.withValues(alpha: .055),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? _InventarioScreenState._green
                  : Colors.white.withValues(alpha: .07),
            ),
          ),
          child: Text(
            text,
            style: GoogleFonts.dmSans(
              color: selected ? Colors.white : Colors.white60,
              fontSize: 8.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// COUNTER TILE
// =============================================================================

class _CounterTile extends StatelessWidget {
  const _CounterTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      width: 74,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: _InventarioScreenState._paper,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: _InventarioScreenState._ink.withValues(alpha: .045),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: GoogleFonts.dmSans(
              color: color,
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.dmSans(
              color: _InventarioScreenState._muted,
              fontSize: 6.5,
              fontWeight: FontWeight.w900,
              letterSpacing: .6,
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// ACTION SQUARE LIKE (counter tappable)
// =============================================================================

class ActionSquareLike extends StatelessWidget {
  const ActionSquareLike({
    super.key,
    required this.label,
    required this.value,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: color.withValues(alpha: .17)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: GoogleFonts.dmSans(
                    color: color,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    color: _InventarioScreenState._muted,
                    fontSize: 6.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .6,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// ACTION SQUARE
// =============================================================================

class _ActionSquare extends StatelessWidget {
  const _ActionSquare({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: color.withValues(alpha: .17)),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// LOGO
// =============================================================================

class _LogoSquare extends StatelessWidget {
  const _LogoSquare();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: _InventarioScreenState._green,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(Icons.grid_view_rounded, color: Colors.white, size: 21),
    );
  }
}

// =============================================================================
// BADGE
// =============================================================================

class _Badge extends StatelessWidget {
  const _Badge({
    required this.text,
    required this.background,
    required this.foreground,
    this.maxWidth,
  });

  final String text;
  final Color background;
  final Color foreground;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth ?? 110),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.dmSans(
            color: foreground,
            fontSize: 7.8,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// PAGE ACTION
// =============================================================================

class _PageAction extends StatelessWidget {
  const _PageAction({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = enabled
        ? _InventarioScreenState._green
        : _InventarioScreenState._muted;

    return Material(
      color: enabled ? _InventarioScreenState._greenSoft : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(9)),
          child: Icon(
            icon,
            color: color.withValues(alpha: enabled ? 1 : .25),
            size: 16,
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// SOFT ICON
// =============================================================================

class _SoftIcon extends StatelessWidget {
  const _SoftIcon({
    required this.icon,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: color, size: 18),
    );
  }
}

// =============================================================================
// SETTINGS SHEET
// =============================================================================

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet({
    required this.onStockLimit,
    required this.onCategories,
    required this.onPresentations,
    required this.onCleanup,
  });

  final VoidCallback onStockLimit;
  final VoidCallback onCategories;
  final VoidCallback onPresentations;
  final VoidCallback onCleanup;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
          decoration: BoxDecoration(
            color: _InventarioScreenState._ink,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .22),
                blurRadius: 28,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const _LogoSquare(),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Configuración',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Ajustes independientes del catálogo.',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 9.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _SettingTile(
                icon: Icons.shield_outlined,
                title: 'Stock mínimo',
                subtitle: 'Límite global de seguridad',
                color: _InventarioScreenState._green,
                background: _InventarioScreenState._greenSoft,
                onTap: onStockLimit,
              ),
              const SizedBox(height: 7),
              _SettingTile(
                icon: Icons.category_outlined,
                title: 'Pasillos y categorías',
                subtitle: 'Clasificación de productos',
                color: _InventarioScreenState._purple,
                background: _InventarioScreenState._purpleSoft,
                onTap: onCategories,
              ),
              const SizedBox(height: 7),
              _SettingTile(
                icon: Icons.layers_outlined,
                title: 'Unidades y presentaciones',
                subtitle: 'Formatos de venta',
                color: _InventarioScreenState._orange,
                background: _InventarioScreenState._orangeSoft,
                onTap: onPresentations,
              ),
              const SizedBox(height: 7),
              _SettingTile(
                icon: Icons.cleaning_services_outlined,
                title: 'Limpieza del catálogo',
                subtitle: 'Eliminar registros inválidos',
                color: _InventarioScreenState._red,
                background: _InventarioScreenState._redSoft,
                onTap: onCleanup,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// SETTING TILE
// =============================================================================

class _SettingTile extends StatelessWidget {
  const _SettingTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.background,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: .035),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: .055)),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: color, size: 17),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.dmSans(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.dmSans(
                        color: Colors.white,
                        fontSize: 8.8,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Colors.white,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
