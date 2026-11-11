import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/image_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_animate/flutter_animate.dart';

class BannerConfigScreen extends StatefulWidget {
  const BannerConfigScreen({super.key});

  @override
  State<BannerConfigScreen> createState() => _BannerConfigScreenState();
}

class _BannerConfigScreenState extends State<BannerConfigScreen>
    with SingleTickerProviderStateMixin {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final ImageService _imageService = ImageService();

  // PALETA DE COLORES
  final Color _colorAcento = const Color(0xFF00E676);
  final Color _colorAcentoSecundario = const Color(0xFF00B0FF);

  // Controladores
  final TextEditingController _tituloCtrl = TextEditingController();
  final TextEditingController _mensajeCtrl = TextEditingController();
  final TextEditingController _apkUrlCtrl = TextEditingController();
  final TextEditingController _versionCtrl = TextEditingController(
    text: '1.0.0',
  );
  final TextEditingController _mensajePerfilCtrl = TextEditingController(
    text: 'Actualiza tus datos para seguir disfrutando de Mi Bojó.',
  );

  String _imageUrl = '';
  XFile? _imagenSeleccionada;

  // Estados
  bool _activo = false;
  bool _esActualizacion = false;
  bool _obligatorio = false;
  bool _actualizacionPerfilActiva = false;
  bool _actualizacionPerfilObligatoria = false;
  bool _cargando = true;
  bool _guardando = false;
  bool _subiendoImagen = false;
  bool _subiendoApk = false;
  double _progresoApk = 0.0;

  late AnimationController _bgAnimController;

  final List<String> _emojisRapidos = [
    '🛒',
    '🚀',
    '🎁',
    '✅',
    '🔥',
    '🍎',
    '🥑',
    '🥦',
    ' Ref ',
    ' Bs ',
  ];

  @override
  void initState() {
    super.initState();
    _bgAnimController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat(reverse: true);
    _cargarConfiguracionActual();
    _tituloCtrl.addListener(() => setState(() {}));
    _mensajeCtrl.addListener(() => setState(() {}));
    _apkUrlCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _bgAnimController.dispose();
    _tituloCtrl.dispose();
    _mensajeCtrl.dispose();
    _apkUrlCtrl.dispose();
    _versionCtrl.dispose();
    _mensajePerfilCtrl.dispose();

    super.dispose();
  }

  Future<void> _cargarConfiguracionActual() async {
    try {
      var doc = await _db
          .collection('configuracion_app')
          .doc('banner_emergente')
          .get();
      if (doc.exists && doc.data() != null) {
        var data = doc.data()!;
        setState(() {
          _activo = data['activo'] ?? false;
          _esActualizacion = data['es_actualizacion'] ?? false;
          _obligatorio = data['obligatorio'] ?? false;
          _tituloCtrl.text = data['titulo'] ?? '';
          _mensajeCtrl.text = data['mensaje'] ?? '';
          _imageUrl = data['imageUrl'] ?? '';
          _apkUrlCtrl.text = data['apk_url'] ?? '';
          _versionCtrl.text = data['version_requerida'] ?? '1.0.0';
          _actualizacionPerfilActiva =
              data['perfil_actualizacion_activa'] == true;
          _actualizacionPerfilObligatoria =
              data['perfil_actualizacion_obligatoria'] == true;
          _mensajePerfilCtrl.text =
              data['perfil_actualizacion_mensaje'] ?? _mensajePerfilCtrl.text;
        });
      }
    } catch (e) {
      debugPrint("Error cargando: $e");
    } finally {
      setState(() => _cargando = false);
    }
  }

  Future<void> _seleccionarYSubirImagen() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() {
        _imagenSeleccionada = image;
        _subiendoImagen = true;
      });
      try {
        String? urlSubida = await _imageService.uploadImageToCloudinary(image);
        if (urlSubida != null && urlSubida.isNotEmpty) {
          setState(() => _imageUrl = urlSubida);
          _mostrarNotificacion(
            '📸 Imagen cargada a la velocidad de la luz',
            true,
          );
        }
      } catch (e) {
        _mostrarNotificacion('❌ Error al subir imagen: $e', false);
      } finally {
        setState(() => _subiendoImagen = false);
      }
    }
  }

  Future<void> _seleccionarYSubirAPK() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['apk'],
      withData: kIsWeb,
    );
    if (result != null) {
      setState(() {
        _subiendoApk = true;
        _progresoApk = 0.0;
      });
      String fileName =
          'bojo_update_v${DateTime.now().millisecondsSinceEpoch}.apk';
      Reference ref = FirebaseStorage.instance.ref().child(
        'actualizaciones/$fileName',
      );
      UploadTask uploadTask;

      try {
        final metadata = SettableMetadata(
          contentType: 'application/vnd.android.package-archive',
        );
        if (kIsWeb) {
          uploadTask = ref.putData(result.files.single.bytes!, metadata);
        } else {
          uploadTask = ref.putFile(File(result.files.single.path!), metadata);
        }

        uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
          if (mounted) {
            setState(
              () => _progresoApk =
                  snapshot.bytesTransferred / snapshot.totalBytes,
            );
          }
        });

        await uploadTask.whenComplete(() {});
        String downloadUrl = await ref.getDownloadURL();

        if (mounted) {
          setState(() => _apkUrlCtrl.text = downloadUrl);
          _mostrarNotificacion('✅ APK alojado en servidores seguros', true);
        }
      } catch (e) {
        _mostrarNotificacion('❌ Falló la subida satelital: $e', false);
      } finally {
        if (mounted) {
          setState(() => _subiendoApk = false);
        }
      }
    }
  }

  void _inyectarEmoji(String emoji) {
    final text = _mensajeCtrl.text;
    final selection = _mensajeCtrl.selection;
    if (selection.isValid) {
      _mensajeCtrl.text = text.replaceRange(
        selection.start,
        selection.end,
        emoji,
      );
      _mensajeCtrl.selection = TextSelection.collapsed(
        offset: selection.start + emoji.length,
      );
    } else {
      _mensajeCtrl.text += emoji;
    }
  }

  Future<void> _guardarConfiguracion() async {
    setState(() => _guardando = true);
    try {
      String urlLimpia = _apkUrlCtrl.text.trim();

      if (urlLimpia.contains('drive.google.com')) {
        final regExp = RegExp(r'\/d\/([a-zA-Z0-9-_]+)');
        final match = regExp.firstMatch(urlLimpia);
        if (match != null) {
          // Corregido el "if sin llaves"
          urlLimpia =
              'https://docs.google.com/uc?export=download&id=${match.group(1)}';
        }
      } else if (urlLimpia.contains('mediafire.com')) {
        urlLimpia = urlLimpia.split('?')[0];
      }

      await _db.collection('configuracion_app').doc('banner_emergente').set({
        'activo': _activo,
        'es_actualizacion': _esActualizacion,
        'obligatorio': _obligatorio,
        'titulo': _tituloCtrl.text.trim(),
        'mensaje': _mensajeCtrl.text.trim(),
        'imageUrl': _imageUrl,
        'apk_url': urlLimpia,
        'version_requerida': _versionCtrl.text.trim(),
        'perfil_actualizacion_activa': _actualizacionPerfilActiva,
        'perfil_actualizacion_obligatoria': _actualizacionPerfilObligatoria,
        'perfil_actualizacion_mensaje': _mensajePerfilCtrl.text.trim(),
        'perfil_campos_obligatorios': [
          'nombre',
          'usuario',
          'celular',
          'zona_id',
          'direccion',
          'referencia_entrega',
          'latitud',
        ],
        'ultima_modificacion': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      _mostrarNotificacion(
        '🚀 ¡SISTEMAS ACTUALIZADOS EN TODOS LOS DISPOSITIVOS!',
        true,
      );
    } catch (e) {
      _mostrarNotificacion('❌ Error en el núcleo: $e', false);
    } finally {
      setState(() => _guardando = false);
    }
  }

  void _mostrarNotificacion(String mensaje, bool exito) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          mensaje,
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        // Corregido a withValues(alpha: X)
        backgroundColor: exito
            ? _colorAcento.withValues(alpha: 0.9)
            : Colors.redAccent.withValues(alpha: 0.9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        margin: const EdgeInsets.all(20),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Scaffold(
        backgroundColor: Color(0xFF09090B),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF00E676)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF09090B),
      body: Stack(
        children: [
          // 🌌 FONDO ANIMADO AL ESTILO APPLE / VERCEL
          AnimatedBuilder(
            animation: _bgAnimController,
            builder: (context, child) {
              return Stack(
                children: [
                  Positioned(
                    top: -200 + (_bgAnimController.value * 100),
                    left: -200,
                    // CORREGIDO: Uso de ImageFiltered en vez de BoxDecoration.filter
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 100, sigmaY: 100),
                      child: Container(
                        width: 600,
                        height: 600,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _colorAcentoSecundario.withValues(alpha: 0.15),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -200 - (_bgAnimController.value * 100),
                    right: -100,
                    // CORREGIDO: Uso de ImageFiltered en vez de BoxDecoration.filter
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 120, sigmaY: 120),
                      child: Container(
                        width: 500,
                        height: 500,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _colorAcento.withValues(alpha: 0.15),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          // 💻 INTERFAZ PRINCIPAL
          Row(
            children: [
              // COLUMNA IZQUIERDA: PANEL DE CONTROL GLASSMORPHISM
              Expanded(
                flex: 4,
                child: SafeArea(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Centro de Mando OTA',
                          style: GoogleFonts.poppins(
                            fontSize: 35,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: -1,
                          ),
                        ),
                        Text(
                          'Despliega banners y actualizaciones en tiempo real.',
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            color: Colors.white54,
                          ),
                        ),
                        const SizedBox(height: 40),

                        // 1. MASTER SWITCH
                        _buildGlassCard(
                          child: SwitchListTile(
                            // CORREGIDO: activeThumbColor en lugar de activeColor
                            activeThumbColor: _colorAcento,
                            activeTrackColor: _colorAcento.withValues(
                              alpha: 0.5,
                            ),
                            inactiveTrackColor: Colors.white10,
                            title: Text(
                              'Transmisión Global en Vivo',
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              'Enciende el banner en todos los teléfonos al instante.',
                              style: GoogleFonts.inter(
                                color: Colors.white54,
                                fontSize: 13,
                              ),
                            ),
                            value: _activo,
                            onChanged: (val) => setState(() => _activo = val),
                          ),
                        ).animate().fade().slideY(begin: 0.1),
                        const SizedBox(height: 25),

                        // 2. EDICIÓN DE TEXTO
                        _buildGlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.edit_note_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Redacción del Aviso',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              _buildNeonTextField(
                                'Título Impactante',
                                _tituloCtrl,
                                Icons.title,
                              ),
                              const SizedBox(height: 20),
                              _buildNeonTextField(
                                'Mensaje para el pueblo...',
                                _mensajeCtrl,
                                Icons.chat_bubble_outline_rounded,
                                maxLines: 4,
                              ),
                              const SizedBox(height: 15),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: _emojisRapidos
                                    .map(
                                      (emoji) => InkWell(
                                        onTap: () => _inyectarEmoji(emoji),
                                        borderRadius: BorderRadius.circular(10),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.05,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            border: Border.all(
                                              color: Colors.white10,
                                            ),
                                          ),
                                          child: Text(
                                            emoji,
                                            style: const TextStyle(
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ),
                        ).animate().fade().slideY(begin: 0.1, delay: 100.ms),
                        const SizedBox(height: 25),

                        // 3. IMAGEN
                        _buildGlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.wallpaper_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Identidad Visual',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  Expanded(
                                    child: InkWell(
                                      onTap: _subiendoImagen
                                          ? null
                                          : _seleccionarYSubirImagen,
                                      borderRadius: BorderRadius.circular(15),
                                      child: Container(
                                        height: 60,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              _colorAcentoSecundario.withValues(
                                                alpha: 0.8,
                                              ),
                                              Colors.blue.shade700,
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: _colorAcentoSecundario
                                                  .withValues(alpha: 0.3),
                                              blurRadius: 15,
                                              offset: const Offset(0, 5),
                                            ),
                                          ],
                                        ),
                                        child: Center(
                                          child: _subiendoImagen
                                              ? const CircularProgressIndicator(
                                                  color: Colors.white,
                                                )
                                              : Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    const Icon(
                                                      Icons
                                                          .cloud_upload_rounded,
                                                      color: Colors.white,
                                                    ),
                                                    const SizedBox(width: 10),
                                                    Text(
                                                      'SUBIR ARTE VISUAL',
                                                      style:
                                                          GoogleFonts.poppins(
                                                            color: Colors.white,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                          ),
                                                    ),
                                                  ],
                                                ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 20),
                                  if (_imageUrl.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: Colors.green.withValues(
                                          alpha: 0.1,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.check_circle_rounded,
                                        color: Colors.greenAccent,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ).animate().fade().slideY(begin: 0.1, delay: 200.ms),
                        const SizedBox(height: 25),

                        _buildGlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.assignment_ind_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Actualización de datos del cliente',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Pide completar nombre, usuario y datos de entrega. La foto se mantiene opcional.',
                                style: GoogleFonts.inter(
                                  color: Colors.white54,
                                  fontSize: 12,
                                ),
                              ),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                activeThumbColor: _colorAcentoSecundario,
                                title: Text(
                                  'Pedir actualización de datos',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                value: _actualizacionPerfilActiva,
                                onChanged: (v) => setState(
                                  () => _actualizacionPerfilActiva = v,
                                ),
                              ),
                              if (_actualizacionPerfilActiva) ...[
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  activeThumbColor: _colorAcentoSecundario,
                                  title: Text(
                                    'No permitir omitirla',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  value: _actualizacionPerfilObligatoria,
                                  onChanged: (v) => setState(
                                    () => _actualizacionPerfilObligatoria = v,
                                  ),
                                ),
                                _buildNeonTextField(
                                  'Mensaje para el cliente',
                                  _mensajePerfilCtrl,
                                  Icons.edit_note_rounded,
                                ),
                              ],
                            ],
                          ),
                        ).animate().fade().slideY(begin: 0.1, delay: 180.ms),
                        const SizedBox(height: 25),

                        // 4. MÓDULO OTA (EL MEGA ACTUALIZADOR)
                        _buildGlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.system_update_alt_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Módulo de Actualización (APK)',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 15),
                              SwitchListTile(
                                activeThumbColor: _colorAcentoSecundario,
                                activeTrackColor: _colorAcentoSecundario
                                    .withValues(alpha: 0.5),
                                inactiveTrackColor: Colors.white10,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  'Forzar Modo Instalador',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                subtitle: Text(
                                  'Habilita el botón de descarga y la barrita nativa en el celular.',
                                  style: GoogleFonts.inter(
                                    color: Colors.white54,
                                    fontSize: 12,
                                  ),
                                ),
                                value: _esActualizacion,
                                onChanged: (val) =>
                                    setState(() => _esActualizacion = val),
                              ),
                              if (_esActualizacion) ...[
                                const SizedBox(height: 20),
                                // AVISO INTELIGENTE PARA DRIVE Y MEDIAFIRE
                                _buildNeonTextField(
                                  'Versión exigida (Ej: 1.0.1)',
                                  _versionCtrl,
                                  Icons.numbers_rounded,
                                ),
                                const SizedBox(height: 15),
                                Container(
                                  padding: const EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    color: Colors.blueAccent.withValues(
                                      alpha: 0.1,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.blueAccent.withValues(
                                        alpha: 0.3,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.auto_awesome_rounded,
                                        color: Colors.lightBlueAccent,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'Pegar link de Google Drive (Lo convertiremos automático) o el Enlace Directo de MediaFire (Click derecho al botón de Download).',
                                          style: GoogleFonts.inter(
                                            color: Colors.lightBlueAccent,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 15),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildNeonTextField(
                                        'Pega tu enlace aquí...',
                                        _apkUrlCtrl,
                                        Icons.link_rounded,
                                      ),
                                    ),
                                    const Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 15,
                                      ),
                                      child: Text(
                                        'Ó',
                                        style: TextStyle(
                                          color: Colors.white54,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                      onTap: _subiendoApk
                                          ? null
                                          : _seleccionarYSubirAPK,
                                      borderRadius: BorderRadius.circular(15),
                                      child: Container(
                                        height: 55,
                                        width: 55,
                                        decoration: BoxDecoration(
                                          color: Colors.white10,
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
                                          border: Border.all(
                                            color: Colors.white24,
                                          ),
                                        ),
                                        child: _subiendoApk
                                            ? const Padding(
                                                padding: EdgeInsets.all(15),
                                                child:
                                                    CircularProgressIndicator(
                                                      color: Colors.white,
                                                      strokeWidth: 2,
                                                    ),
                                              )
                                            : const Icon(
                                                Icons.upload_file_rounded,
                                                color: Colors.white,
                                              ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (_subiendoApk) ...[
                                  const SizedBox(height: 15),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: LinearProgressIndicator(
                                      value: _progresoApk,
                                      backgroundColor: Colors.white10,
                                      color: _colorAcentoSecundario,
                                      minHeight: 6,
                                    ),
                                  ),
                                ],
                              ],
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 15),
                                child: Divider(color: Colors.white10),
                              ),
                              SwitchListTile(
                                activeThumbColor: Colors.redAccent,
                                activeTrackColor: Colors.redAccent.withValues(
                                  alpha: 0.5,
                                ),
                                inactiveTrackColor: Colors.white10,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  'Bloqueo Estricto (No se puede cerrar)',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                value: _obligatorio,
                                onChanged: (val) =>
                                    setState(() => _obligatorio = val),
                              ),
                            ],
                          ),
                        ).animate().fade().slideY(begin: 0.1, delay: 300.ms),
                        const SizedBox(height: 40),

                        // BOTÓN DE DESPEGUE
                        SizedBox(
                          width: double.infinity,
                          height: 70,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _colorAcento,
                              foregroundColor: Colors.black,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              elevation: 20,
                              shadowColor: _colorAcento.withValues(alpha: 0.5),
                            ),
                            onPressed:
                                _guardando || _subiendoApk || _subiendoImagen
                                ? null
                                : _guardarConfiguracion,
                            child: _guardando
                                ? const CircularProgressIndicator(
                                    color: Colors.black,
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.rocket_launch_rounded,
                                        size: 24,
                                      ),
                                      const SizedBox(width: 15),
                                      Text(
                                        'LANZAR A PRODUCCIÓN',
                                        style: GoogleFonts.poppins(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ).animate().fade().slideY(begin: 0.1, delay: 400.ms),
                      ],
                    ),
                  ),
                ),
              ),

              // COLUMNA DERECHA: 📱 EL SIMULADOR DE ALTA GAMA
              Expanded(
                flex: 3,
                child: Container(
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(
                        color: Colors.white.withValues(alpha: 0.05),
                      ),
                    ),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'LIVE PREVIEW',
                            style: GoogleFonts.poppins(
                              color: _colorAcento,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 3,
                            ),
                          ),
                        ),
                        const SizedBox(height: 30),

                        // EL TELÉFONO "IPHONE/ANDROID FLAGSHIP"
                        Container(
                          width: 320,
                          height: 650,
                          decoration: BoxDecoration(
                            color: const Color(0xFF020617),
                            borderRadius: BorderRadius.circular(50),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.15),
                              width: 2,
                            ), // Borde metálico
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.5),
                                blurRadius: 40,
                                spreadRadius: 10,
                                offset: const Offset(0, 20),
                              ),
                              BoxShadow(
                                color: _colorAcentoSecundario.withValues(
                                  alpha: 0.1,
                                ),
                                blurRadius: 60,
                                spreadRadius: -10,
                              ),
                            ],
                          ),
                          child: Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(48),
                                child: Container(
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFF0F172A),
                                        Color(0xFF020617),
                                      ],
                                    ),
                                  ),
                                  child: Stack(
                                    children: [
                                      // EL BANNER EN SÍ
                                      Center(
                                        child: AnimatedOpacity(
                                          duration: const Duration(
                                            milliseconds: 400,
                                          ),
                                          opacity: _activo ? 1.0 : 0.0,
                                          child: AnimatedScale(
                                            duration: const Duration(
                                              milliseconds: 400,
                                            ),
                                            scale: _activo ? 1.0 : 0.8,
                                            curve: Curves.easeOutBack,
                                            child: Container(
                                              width: 280,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF1E293B),
                                                borderRadius:
                                                    BorderRadius.circular(30),
                                                border: Border.all(
                                                  color: Colors.white10,
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withValues(alpha: 0.5),
                                                    blurRadius: 30,
                                                    offset: const Offset(0, 15),
                                                  ),
                                                ],
                                              ),
                                              clipBehavior: Clip.hardEdge,
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  if (_imageUrl.isNotEmpty)
                                                    Container(
                                                      height: 140,
                                                      width: double.infinity,
                                                      color: Colors.black12,
                                                      child: CachedNetworkImage(
                                                        imageUrl: _imageUrl,
                                                        fit: BoxFit.cover,
                                                      ),
                                                    )
                                                  else if (_imagenSeleccionada !=
                                                      null)
                                                    Image.file(
                                                      File(
                                                        _imagenSeleccionada!
                                                            .path,
                                                      ),
                                                      height: 140,
                                                      width: double.infinity,
                                                      fit: BoxFit.cover,
                                                    ),

                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.all(
                                                          25.0,
                                                        ),
                                                    child: Column(
                                                      children: [
                                                        Text(
                                                          _tituloCtrl
                                                                  .text
                                                                  .isEmpty
                                                              ? 'Aviso Importante'
                                                              : _tituloCtrl
                                                                    .text,
                                                          textAlign:
                                                              TextAlign.center,
                                                          style:
                                                              GoogleFonts.poppins(
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 18,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                height: 1.1,
                                                              ),
                                                        ),
                                                        const SizedBox(
                                                          height: 12,
                                                        ),
                                                        Text(
                                                          _mensajeCtrl
                                                                  .text
                                                                  .isEmpty
                                                              ? 'Escribe el contenido a mostrar...'
                                                              : _mensajeCtrl
                                                                    .text,
                                                          textAlign:
                                                              TextAlign.center,
                                                          style:
                                                              GoogleFonts.inter(
                                                                color: Colors
                                                                    .white70,
                                                                fontSize: 12,
                                                              ),
                                                        ),
                                                        const SizedBox(
                                                          height: 25,
                                                        ),

                                                        SizedBox(
                                                          width:
                                                              double.infinity,
                                                          height: 45,
                                                          child: ElevatedButton(
                                                            style: ElevatedButton.styleFrom(
                                                              backgroundColor:
                                                                  _esActualizacion
                                                                  ? _colorAcento
                                                                  : Colors
                                                                        .white10,
                                                              foregroundColor:
                                                                  _esActualizacion
                                                                  ? Colors.black
                                                                  : Colors
                                                                        .white,
                                                              shape: RoundedRectangleBorder(
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                      12,
                                                                    ),
                                                              ),
                                                              elevation: 0,
                                                            ),
                                                            onPressed: () {},
                                                            child: Text(
                                                              _esActualizacion
                                                                  ? 'DESCARGAR E INSTALAR'
                                                                  : 'ENTENDIDO',
                                                              style: GoogleFonts.poppins(
                                                                fontSize: 12,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                        if (!_obligatorio) ...[
                                                          const SizedBox(
                                                            height: 10,
                                                          ),
                                                          Text(
                                                            'Cerrar aviso',
                                                            style:
                                                                GoogleFonts.inter(
                                                                  color: Colors
                                                                      .white38,
                                                                  fontSize: 11,
                                                                ),
                                                          ),
                                                        ],
                                                      ],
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
                                ),
                              ),
                              // Notch dinámico (Isla de cámaras)
                              Align(
                                alignment: Alignment.topCenter,
                                child: Container(
                                  margin: const EdgeInsets.only(top: 10),
                                  width: 90,
                                  height: 25,
                                  decoration: BoxDecoration(
                                    color: Colors.black,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ).animate().scale(
                          delay: 500.ms,
                          duration: 600.ms,
                          curve: Curves.easeOutBack,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // WIDGET AUXILIAR: TARJETA GLASSMORPHISM
  Widget _buildGlassCard({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: child,
        ),
      ),
    );
  }

  // WIDGET AUXILIAR: INPUTS NEON/GLASS
  Widget _buildNeonTextField(
    String label,
    TextEditingController ctrl,
    IconData icon, {
    int maxLines = 1,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: TextField(
        controller: ctrl,
        maxLines: maxLines,
        style: GoogleFonts.inter(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: label,
          hintStyle: GoogleFonts.inter(color: Colors.white24, fontSize: 13),
          prefixIcon: Icon(icon, color: _colorAcentoSecundario, size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
        ),
      ),
    );
  }
}
