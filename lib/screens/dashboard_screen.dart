// lib/screens/dashboard_screen.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Importación de tus pantallas y widgets de configuración
import 'inventario_screen.dart';
import 'upload_excel_screen.dart';
import 'comentarios_screen.dart';
import 'reportes_screen.dart';
import 'app_config_widgets/acerca_config_widget.dart';
import 'app_config_widgets/tema_config_widget.dart';
import 'app_config_widgets/mensaje_config_widget.dart';
import 'app_config_widgets/fotos_config_widget.dart';
import 'app_config_widgets/fondos_config_widget.dart';
import 'app_config_widgets/contacto_config_widget.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Llave global para controlar el menú lateral en celulares
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int _indiceSeleccionado = 0;
  int _subTabConfigSeleccionada = 0; // Controla la sub-pestaña horizontal

  // Paleta de colores Premium
  final Color _bgAdmin = const Color(0xFFF0F2F5);
  final Color _sidebarColor = const Color(0xFF111827);
  final Color _accentColor = const Color(0xFF10B981);

  final List<String> _titulosPantallas = [
    'Centro de Control',
    'Gestión de Inventario',
    'Carga de Datos (Excel)',
    'Reportes de Seguridad',
    'Interacción con Clientes'
  ];

  // Obtener la tasa del BCV en tiempo real
  Future<double> _getTasaReal() async {
    try {
      final response = await http.get(Uri.parse('https://ve.dolarapi.com/v1/dolares/oficial'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return (data['promedio'] ?? 0).toDouble();
      }
    } catch (e) {
      debugPrint("Error obteniendo tasa: $e");
    }
    return 0.0;
  }

  // Diálogo funcional de cierre de sesión
  void _mostrarDialogoCerrarSesion() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Icons.logout_rounded, color: Colors.red[300]),
            const SizedBox(width: 10),
            const Text('¿Cerrar sesión?'),
          ],
        ),
        content: const Text('¿Estás seguro de que deseas salir del panel de administración de Mi Bojo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
            ),
            onPressed: () {
              Navigator.pop(context);
              // Lógica para ir al Login
            },
            child: const Text('Sí, salir', style: TextStyle(fontWeight: FontWeight.bold)),
          )
        ],
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    // Detectar tamaño de pantalla (Magia Responsiva)
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isDesktop = screenWidth >= 900; // Si es mayor a 900px, es PC
    

    final List<Widget> pantallas = [
      _buildDashboardPrincipal(screenWidth, isDesktop),
      const InventarioScreen(),
      const UploadExcelScreen(),
      const ReportesScreen(),
      const ComentariosScreen(),
    ];

    return Scaffold(
      key: _scaffoldKey, // Asignamos la llave para poder abrir el Drawer
      backgroundColor: _bgAdmin,
      // Si estamos en celular/tablet, habilitamos el menú deslizable (Drawer)
      drawer: isDesktop ? null : Drawer(child: _buildSidebar(isMobile: true)),
      body: Row(
        children: [
          // Si estamos en PC, el menú es estático a la izquierda
          if (isDesktop) _buildSidebar(isMobile: false),

          // CONTENIDO PRINCIPAL
          Expanded(
            child: Column(
              children: [
                _buildTopBar(isDesktop),
                Expanded(
                  child: Padding(
                    // Menos padding en celular para aprovechar espacio
                    padding: EdgeInsets.all(isDesktop ? 40.0 : 20.0),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(begin: const Offset(0.02, 0), end: Offset.zero).animate(animation),
                          child: child,
                        ),
                      ),
                      child: KeyedSubtree(
                        key: ValueKey<int>(_indiceSeleccionado),
                        child: pantallas[_indiceSeleccionado],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardPrincipal(double screenWidth, bool isDesktop) {
    final List<Map<String, dynamic>> tabsConfig = [
      {'nombre': 'Tema y Estética', 'icono': Icons.palette_rounded, 'widget': const TemaConfigWidget()},
      {'nombre': 'Cartelera / Flyers', 'icono': Icons.photo_library_rounded, 'widget': const FotosConfigWidget()},
      {'nombre': 'Fondos por Horario', 'icono': Icons.access_time_filled_rounded, 'widget': const FondosConfigWidget()},
      {'nombre': 'Mensaje del Día', 'icono': Icons.waving_hand_rounded, 'widget': const MensajeConfigWidget()},
      {'nombre': 'Soporte WhatsApp', 'icono': Icons.support_agent_rounded, 'widget': const ContactoConfigWidget()},
      {'nombre': 'Acerca de Nosotros', 'icono': Icons.info_outline_rounded, 'widget': const AcercaConfigWidget()},
    ];

    // Cálculos para la cuadrícula responsiva de estadísticas
    int gridCols = isDesktop ? 4 : (screenWidth >= 650 ? 2 : 1);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Resumen Operativo", style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
          const SizedBox(height: 20),
          
          // MÉTRICAS EN TIEMPO REAL (Grid Responsivo)
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: gridCols,
              crossAxisSpacing: 20,
              mainAxisSpacing: 20,
              mainAxisExtent: 110, // Altura fija de las tarjetas
            ),
            children: [
              FutureBuilder<double>(
                future: _getTasaReal(),
                builder: (context, snapshot) => _statCard(
                  "Tasa BCV", 
                  snapshot.connectionState == ConnectionState.waiting ? "Cargando..." : "Bs. ${snapshot.data?.toStringAsFixed(2)}", 
                  Icons.currency_exchange, Colors.blue
                ),
              ),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('productos').snapshots(),
                builder: (context, snapshot) => _statCard(
                  "Productos", "${snapshot.data?.docs.length ?? 0}", Icons.inventory_2, Colors.orange
                ),
              ),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('reportes_codigos').where('revisado', isEqualTo: false).snapshots(),
                builder: (context, snapshot) => _statCard(
                  "Incidencias", "${snapshot.data?.docs.length ?? 0} Ptes.", Icons.warning_amber_rounded, Colors.red
                ),
              ),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('comentarios').snapshots(),
                builder: (context, snapshot) => _statCard(
                  "Comentarios", "${snapshot.data?.docs.length ?? 0} Tot.", Icons.chat_bubble_outline, Colors.teal
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 50),
          
          // PESTAÑAS DE CONFIGURACIÓN HORIZONTALES
          Text("Personalización de la App", style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
          const SizedBox(height: 20),
          
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: List.generate(tabsConfig.length, (index) {
                final bool seleccionado = _subTabConfigSeleccionada == index;
                return Padding(
                  padding: const EdgeInsets.only(right: 12.0),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => setState(() => _subTabConfigSeleccionada = index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: seleccionado ? _accentColor : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: seleccionado ? _accentColor : Colors.grey[300]!, width: 1.5),
                        boxShadow: seleccionado ? [BoxShadow(color: _accentColor.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))] : [],
                      ),
                      child: Row(
                        children: [
                          Icon(tabsConfig[index]['icono'], color: seleccionado ? Colors.white : Colors.grey[600], size: 18),
                          const SizedBox(width: 8),
                          Text(
                            tabsConfig[index]['nombre'],
                            style: GoogleFonts.inter(color: seleccionado ? Colors.white : Colors.grey[700], fontWeight: seleccionado ? FontWeight.bold : FontWeight.w600, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          
          const SizedBox(height: 30),
          
          // MOSTRAR WIDGET SELECCIONADO
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(position: Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero).animate(animation), child: child),
            ),
            child: KeyedSubtree(
              key: ValueKey<int>(_subTabConfigSeleccionada),
              child: tabsConfig[_subTabConfigSeleccionada]['widget'],
            ),
          ),
          
          const SizedBox(height: 50),
        ],
      ),
    );
  }

  Widget _buildSidebar({required bool isMobile}) {
    return Container(
      width: 270,
      decoration: BoxDecoration(
        color: _sidebarColor,
        boxShadow: isMobile ? [] : [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 20)],
      ),
      child: Column(
        children: [
          const SizedBox(height: 50),
          // LOGO CABECERA
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            margin: const EdgeInsets.symmetric(horizontal: 15),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(15)),
            child: Row(
              children: [
                const Icon(Icons.hub_rounded, color: Colors.tealAccent, size: 30),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('MI BOJO', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1)),
                    const Text('ADMIN PANEL V2.0', style: TextStyle(color: Colors.tealAccent, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              children: [
                _botonMenu(0, Icons.dashboard_customize_rounded, 'Dashboard', isMobile),
                _botonMenu(1, Icons.shelves, 'Inventario', isMobile),
                _botonMenu(2, Icons.cloud_upload_rounded, 'Actualizar Stock', isMobile),
                _botonMenu(3, Icons.security_update_warning_rounded, 'Incidencias QR', isMobile),
                _botonMenu(4, Icons.forum_rounded, 'Feedback', isMobile),
              ],
            ),
          ),
          _buildAdminProfile(),
        ],
      ),
    );
  }

  Widget _buildTopBar(bool isDesktop) {
    return Container(
      height: isDesktop ? 90 : 75, // Más pequeña en celular
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 40 : 15),
      decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB)))),
      child: Row(
        children: [
          // Si NO es escritorio, mostramos el botón de hamburguesa
          if (!isDesktop) ...[
            IconButton(
              icon: const Icon(Icons.menu_rounded, color: Color(0xFF111827), size: 28),
              onPressed: () => _scaffoldKey.currentState?.openDrawer(), // Abre el menú lateral
            ),
            const SizedBox(width: 10),
          ],
          
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _titulosPantallas[_indiceSeleccionado], 
                  style: GoogleFonts.inter(fontSize: isDesktop ? 26 : 18, fontWeight: FontWeight.w800, color: const Color(0xFF111827)),
                  overflow: TextOverflow.ellipsis,
                ),
                if (isDesktop) // Ocultar subtítulo en celular para ahorrar espacio
                  const Text("Gestión administrativa en Sanare, Lara.", style: TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
          
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('reportes_codigos').where('revisado', isEqualTo: false).snapshots(),
            builder: (context, snapshot) {
              int pendientes = snapshot.data?.docs.length ?? 0;
              return IconButton(
                tooltip: 'Ver reportes',
                onPressed: () => setState(() => _indiceSeleccionado = 3),
                icon: Badge(
                  label: Text("$pendientes"),
                  isLabelVisible: pendientes > 0,
                  child: Icon(Icons.notifications_none_rounded, color: Colors.grey[600], size: isDesktop ? 28 : 24),
                ),
              );
            }
          )
        ],
      ),
    );
  }

  // Tarjeta Estadística sin 'Expanded' para que funcione en Grid
  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(15)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w500)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value, style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w900, color: const Color(0xFF1F2937))),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _botonMenu(int indice, IconData icono, String titulo, bool isMobile) {
    final bool seleccionado = _indiceSeleccionado == indice;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
      child: InkWell(
        onTap: () {
          setState(() => _indiceSeleccionado = indice);
          if (isMobile) Navigator.pop(context); // Cierra el menú en celular tras elegir
        },
        borderRadius: BorderRadius.circular(15),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          decoration: BoxDecoration(
            color: seleccionado ? _accentColor.withValues(alpha: 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(15),
            border: seleccionado ? Border.all(color: _accentColor.withValues(alpha: 0.3)) : null,
          ),
          child: Row(
            children: [
              Icon(icono, color: seleccionado ? _accentColor : Colors.white30, size: 22),
              const SizedBox(width: 15),
              Text(
                titulo,
                style: TextStyle(color: seleccionado ? Colors.white : Colors.white54, fontWeight: seleccionado ? FontWeight.w700 : FontWeight.w500, fontSize: 15),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAdminProfile() {
    return Container(
      margin: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.03), borderRadius: BorderRadius.circular(20)),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _mostrarDialogoCerrarSesion,
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Colors.teal, 
                  child: Text('AH', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold))
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Alex Hernandez', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                      Text('Bojo Sanare', style: TextStyle(color: Colors.white54, fontSize: 10)),
                    ],
                  ),
                ),
                Icon(Icons.power_settings_new_rounded, color: Colors.red[300], size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}