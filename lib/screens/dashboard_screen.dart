import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/bojo_admin_theme.dart';
import '../core/services/admin_metrics_service.dart';
import '../core/widgets/admin_kpi_card.dart';
import '../core/widgets/admin_surface.dart';
import '../core/widgets/admin_module_frame.dart';
import 'inventario_screen.dart';
import 'upload_excel_screen.dart';
import 'dispositivos_screen.dart';
import 'configuraciones_screen.dart';
import 'avisos_screen.dart';
import 'comentarios_screen.dart';
import 'gestion_asociados.dart';
import 'reportes_screen.dart';
import 'banner_config_screen.dart';
import 'entrenador_boshop_screen.dart';
import 'mantenimiento_db_screen.dart';
import 'monitor_actualizaciones_screen.dart';
import 'revision_auditorias_screen.dart';
import 'cuadre_caja_screen.dart';
import 'clientes_screen.dart';
import 'apartado_delivery/admin_mapa_screen.dart';
import 'banners_publicitarios_screen.dart';

class _AdminModule {
  final String title;
  final String description;
  final String group;
  final IconData icon;
  final Color accent;
  final WidgetBuilder builder;

  const _AdminModule({
    required this.title,
    required this.description,
    required this.group,
    required this.icon,
    required this.accent,
    required this.builder,
  });
}

class DashboardAdminScreen extends StatefulWidget {
  const DashboardAdminScreen({super.key});

  @override
  State<DashboardAdminScreen> createState() => _DashboardAdminScreenState();
}

class _DashboardAdminScreenState extends State<DashboardAdminScreen> {
  final _metrics = AdminMetricsService();
  final _search = TextEditingController();
  final _searchFocus = FocusNode();

  String _selectedGroup = 'Todos';
  int _selectedSection = 0;

  late final List<_AdminModule> _modules = [
    _AdminModule(
      title: 'Banners publicitarios',
      description:
          'Sube imágenes de ofertas y promociones visibles para clientes.',
      group: 'App cliente',
      icon: Icons.local_offer_rounded,
      accent: BojoAdminColors.amber,
      builder: (_) => const BannersPublicitariosScreen(),
    ),
    _AdminModule(
      title: 'Estudio del mapa',
      description:
          'Dibuja calles, rutas y lugares. Personaliza el mapa del registro y revisa propuestas.',
      group: 'App cliente',
      icon: Icons.edit_location_alt_rounded,
      accent: BojoAdminColors.green,
      builder: (_) => const AdminMapaScreen(),
    ),
    _AdminModule(
      title: 'Catálogo central',
      description: 'Productos, precios, unidades, categorías y fotografías.',
      group: 'App cliente',
      icon: Icons.inventory_2_rounded,
      accent: BojoAdminColors.green,
      builder: (_) => const InventarioScreen(),
    ),
    _AdminModule(
      title: 'Configuración de la app',
      description: 'Tema, portada, mensajes, contacto y contenido visible.',
      group: 'App cliente',
      icon: Icons.tune_rounded,
      accent: BojoAdminColors.blue,
      builder: (_) => const ConfiguracionesScreen(),
    ),
    _AdminModule(
      title: 'Banners y campañas',
      description: 'Gestiona banners, promociones y actualizaciones visibles.',
      group: 'App cliente',
      icon: Icons.view_carousel_rounded,
      accent: BojoAdminColors.amber,
      builder: (_) => const BannerConfigScreen(),
    ),
    _AdminModule(
      title: 'Comunicaciones',
      description: 'Publica avisos y notificaciones dirigidas a clientes.',
      group: 'App cliente',
      icon: Icons.campaign_rounded,
      accent: BojoAdminColors.green,
      builder: (_) => const AvisosScreen(),
    ),
    _AdminModule(
      title: 'Buzón y reseñas',
      description: 'Revisa calificaciones y comentarios de la comunidad.',
      group: 'App cliente',
      icon: Icons.star_rounded,
      accent: BojoAdminColors.amber,
      builder: (_) => const ComentariosScreen(),
    ),
    _AdminModule(
      title: 'BoShop AI',
      description: 'Entrena la inteligencia que apoya el contenido comercial.',
      group: 'App cliente',
      icon: Icons.auto_awesome_rounded,
      accent: BojoAdminColors.blue,
      builder: (_) => const EntrenadorBoshopScreen(),
    ),
    _AdminModule(
      title: 'Auditoría de inventario',
      description: 'Revisión, rechequeos, monitor cruzado y cuadre financiero.',
      group: 'Operación',
      icon: Icons.fact_check_rounded,
      accent: BojoAdminColors.red,
      builder: (_) => const RevisionAuditoriasScreen(),
    ),
    _AdminModule(
      title: 'Excel Hub',
      description: 'Carga masiva de catálogo, precios, stock y códigos.',
      group: 'Operación',
      icon: Icons.table_view_rounded,
      accent: BojoAdminColors.amber,
      builder: (_) => const UploadExcelScreen(),
    ),
    _AdminModule(
      title: 'Monitor de sync',
      description: 'Historial de actualizaciones del script y de Excel Hub.',
      group: 'Operación',
      icon: Icons.sync_rounded,
      accent: BojoAdminColors.blue,
      builder: (_) => const MonitorActualizacionesScreen(),
    ),
    _AdminModule(
      title: 'Cuadre de Caja',
      description: 'Revisión, cierre y auditoría de cajas abiertas por socios.',
      group: 'Operación',
      icon: Icons.account_balance_wallet_rounded,
      accent: BojoAdminColors.amber,
      builder: (_) => const CuadreCajaScreen(),
    ),
    _AdminModule(
      title: 'Gestión de asociados',
      description: 'Personal, funciones, delivery, pedidos, zonas y escáner.',
      group: 'Administración',
      icon: Icons.groups_rounded,
      accent: BojoAdminColors.blue,
      builder: (_) => const GestionAsociados(),
    ),
    _AdminModule(
      title: 'Aportes y códigos',
      description: 'Revisa reportes recibidos desde la app cliente.',
      group: 'Administración',
      icon: Icons.rule_rounded,
      accent: BojoAdminColors.green,
      builder: (_) => const ReportesScreen(),
    ),
    _AdminModule(
      title: 'Dispositivos',
      description: 'Monitorea instalaciones y actividad de clientes.',
      group: 'Administración',
      icon: Icons.devices_other_rounded,
      accent: BojoAdminColors.blue,
      builder: (_) => const DispositivosScreen(),
    ),
    _AdminModule(
      title: 'Directorio de clientes',
      description: 'Consulta registrados, pedidos, visitas y actividad.',
      group: 'Administración',
      icon: Icons.people_rounded,
      accent: BojoAdminColors.green,
      builder: (_) => const ClientesAdminScreen(),
    ),
    _AdminModule(
      title: 'Mantenimiento',
      description: 'Diagnóstico y saneamiento de datos de Firestore.',
      group: 'Sistema',
      icon: Icons.health_and_safety_rounded,
      accent: BojoAdminColors.red,
      builder: (_) => const MantenimientoDbScreen(),
    ),
  ];

  final _groups = const <String>[
    'App cliente',
    'Operación',
    'Administración',
    'Sistema',
  ];

  @override
  void dispose() {
    _metrics.dispose();
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
  }

  void _open(_AdminModule module) {
    // Estos módulos fueron diseñados sin AppBar. En Windows eso dejaba al
    // usuario sin un botón visible para regresar al panel.
    const modulesSinAppBar = <String>{
      'Estudio del mapa',
      'Catálogo central',
      'Banners y campañas',
      'Comunicaciones',
      'Excel Hub',
      'Monitor de sync',
      'Dispositivos',
      'Directorio de clientes',
    };
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (routeContext) {
          final page = module.builder(routeContext);
          if (!modulesSinAppBar.contains(module.title)) return page;
          return AdminModuleFrame(title: module.title, child: page);
        },
      ),
    );
  }

  _AdminModule _module(String title) {
    return _modules.firstWhere((m) => m.title == title);
  }

  List<_AdminModule> get _filteredModules {
    final query = _search.text.trim().toLowerCase();
    var list = _modules;

    if (_selectedGroup != 'Todos') {
      list = list.where((m) => m.group == _selectedGroup).toList();
    }

    if (query.isEmpty) return list;

    return list.where((m) {
      final text = '${m.title} ${m.description} ${m.group}'.toLowerCase();
      return text.contains(query);
    }).toList();
  }

  void _selectSection(int index) {
    setState(() {
      _selectedSection = index;
      _selectedGroup = index == 0 ? 'Todos' : _groups[index - 1];
    });
  }

  void _clearSearch() {
    _search.clear();
    setState(() {});
    _searchFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= 1050;
    final compactDesktop = width >= 850 && width < 1050;

    if (desktop || compactDesktop) {
      return _windowsLayout(compactDesktop: compactDesktop);
    }

    return _fallbackMobileLayout();
  }

  Widget _windowsLayout({required bool compactDesktop}) {
    return Scaffold(
      backgroundColor: BojoAdminColors.paper,
      body: SafeArea(
        child: Row(
          children: [
            _WindowsSidebar(
              compact: compactDesktop,
              onSelect: _selectSection,
              selected: _selectedSection,
            ),
            Expanded(
              child: Column(
                children: [
                  _WindowsTopbar(),
                  Expanded(child: _windowsWorkspace(compactDesktop)),
                  _WindowsStatusBar(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _windowsWorkspace(bool compactDesktop) {
    return StreamBuilder<AdminMetricsSnapshot>(
      stream: _metrics.watch(),
      builder: (context, snapshot) {
        final m = snapshot.data ?? AdminMetricsSnapshot.empty;
        return Scrollbar(
          thumbVisibility: true,
          child: SingleChildScrollView(
            primary: true,
            padding: EdgeInsets.fromLTRB(
              compactDesktop ? 22 : 30,
              24,
              compactDesktop ? 22 : 30,
              26,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1500),
                child: _selectedSection == 0
                    ? _desktopOverview(m, compactDesktop)
                    : _desktopModuleDirectory(m, compactDesktop),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _desktopOverview(AdminMetricsSnapshot m, bool compactDesktop) {
    final pending = m.pendingAudits + m.recheckAudits + m.pendingOrders;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DesktopPageHeading(
          eyebrow: 'OVERVIEW',
          title: 'Centro de Control',
          description:
              'Una consola de escritorio para operar todo lo que ve y usa el cliente.',
          trailing: _WindowAction(
            icon: Icons.refresh_rounded,
            label: 'Actualizar',
            onTap: () => _metrics.refrescar(),
          ),
        ),
        const SizedBox(height: 18),
        _WindowsHero(m: m, pending: pending),
        const SizedBox(height: 16),
        _desktopKpis(m, compactDesktop),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, c) {
            final sideBySide = c.maxWidth >= 1100;
            final left = _desktopPriority(m);
            final right = _desktopQuickLaunch();
            if (!sideBySide) {
              return Column(
                children: [left, const SizedBox(height: 14), right],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: left),
                const SizedBox(width: 14),
                Expanded(flex: 4, child: right),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        _desktopHealth(m, compactDesktop),
        const SizedBox(height: 16),
        _desktopModuleDirectory(m, compactDesktop, preview: true),
      ],
    );
  }

  Widget _desktopKpis(AdminMetricsSnapshot m, bool compactDesktop) {
    final values = [
      (
        'Productos',
        _format(m.products),
        'Catálogo activo',
        Icons.inventory_2_rounded,
        BojoAdminColors.green,
        'Catálogo central',
      ),
      (
        'Auditorías',
        _format(m.pendingAudits),
        'Pendientes',
        Icons.fact_check_rounded,
        BojoAdminColors.red,
        'Auditoría de inventario',
      ),
      (
        'Pedidos',
        _format(m.pendingOrders),
        'Atención operativa',
        Icons.shopping_bag_rounded,
        BojoAdminColors.blue,
        'Pedidos',
      ),
      (
        'Dispositivos',
        _format(m.devices),
        'Clientes registrados',
        Icons.devices_rounded,
        BojoAdminColors.amber,
        'Dispositivos',
      ),
      (
        'Notificaciones',
        _format(m.notificationsToday),
        'Enviadas hoy',
        Icons.campaign_rounded,
        BojoAdminColors.green,
        'Comunicaciones',
      ),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth >= 1250
            ? 4
            : c.maxWidth >= 880
            ? 2
            : 1;
        final width = (c.maxWidth - (columns - 1) * 12) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: values
              .map(
                (item) => SizedBox(
                  width: width,
                  child: AdminKpiCard(
                    label: item.$1,
                    value: item.$2,
                    helper: item.$3,
                    icon: item.$4,
                    accent: item.$5,
                    onTap: () => _open(_module(item.$6)),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _desktopPriority(AdminMetricsSnapshot m) {
    final items = <_PriorityItem>[
      _PriorityItem(
        'Auditorías pendientes',
        m.pendingAudits,
        Icons.fact_check_rounded,
        BojoAdminColors.red,
        'Auditoría de inventario',
      ),
      _PriorityItem(
        'Rechequeos',
        m.recheckAudits,
        Icons.replay_rounded,
        BojoAdminColors.amber,
        'Auditoría de inventario',
      ),
      _PriorityItem(
        'Pedidos por atender',
        m.pendingOrders,
        Icons.shopping_bag_rounded,
        BojoAdminColors.blue,
        'Pedidos',
      ),
    ];
    final urgent = items.any((i) => i.value > 0);

    return AdminSurface(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: (urgent ? BojoAdminColors.red : BojoAdminColors.green)
                      .withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  urgent ? Icons.priority_high_rounded : Icons.check_rounded,
                  color: urgent ? BojoAdminColors.red : BojoAdminColors.green,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'COLA OPERATIVA',
                      style: GoogleFonts.dmSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        color: BojoAdminColors.muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      urgent
                          ? 'Hay tareas que requieren atención'
                          : 'Todo bajo control',
                      style: GoogleFonts.dmSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: BojoAdminColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${items.fold<int>(0, (sum, x) => sum + x.value)}',
                style: GoogleFonts.firaCode(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: BojoAdminColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _PriorityRow(
                item: item,
                onTap: () => _open(_module(item.moduleTitle)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _desktopQuickLaunch() {
    final actions = [
      (
        'Actualizar catálogo',
        Icons.table_view_rounded,
        BojoAdminColors.amber,
        'Excel Hub',
      ),
      (
        'Editar portada',
        Icons.web_rounded,
        BojoAdminColors.blue,
        'Configuración de la app',
      ),
      (
        'Publicar aviso',
        Icons.campaign_rounded,
        BojoAdminColors.green,
        'Comunicaciones',
      ),
      (
        'Revisar reseñas',
        Icons.star_rounded,
        BojoAdminColors.amber,
        'Buzón y reseñas',
      ),
      (
        'Abrir auditoría',
        Icons.fact_check_rounded,
        BojoAdminColors.red,
        'Auditoría de inventario',
      ),
      (
        'Gestionar pedidos',
        Icons.shopping_bag_rounded,
        BojoAdminColors.blue,
        'Pedidos',
      ),
    ];

    return AdminSurface(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'COMANDOS RÁPIDOS',
            style: GoogleFonts.dmSans(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
              color: BojoAdminColors.muted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Acceso directo a las tareas de escritorio más frecuentes.',
            style: GoogleFonts.dmSans(
              color: BojoAdminColors.inkSoft,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: actions.map((item) {
              return SizedBox(
                width: 200,
                child: _WindowsCommandButton(
                  icon: item.$2,
                  label: item.$1,
                  accent: item.$3,
                  onTap: () => _open(_module(item.$4)),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _desktopHealth(AdminMetricsSnapshot m, bool compactDesktop) {
    final checks = [
      _HealthState(
        'Catálogo',
        m.products > 0,
        m.products > 0
            ? '${_format(m.products)} productos disponibles'
            : 'Sin productos registrados',
        'Catálogo central',
      ),
      _HealthState(
        'Auditoría',
        m.pendingAudits == 0 && m.recheckAudits == 0,
        m.pendingAudits + m.recheckAudits == 0
            ? 'Sin cola de revisión'
            : '${m.pendingAudits + m.recheckAudits} casos abiertos',
        'Auditoría de inventario',
      ),
      _HealthState(
        'Pedidos',
        m.pendingOrders == 0,
        m.pendingOrders == 0
            ? 'Sin pedidos por atender'
            : '${m.pendingOrders} pedidos activos',
        'Pedidos',
      ),
      _HealthState(
        'Dispositivos',
        m.devices > 0,
        m.devices > 0
            ? '${_format(m.devices)} instalaciones registradas'
            : 'Sin instalaciones detectadas',
        'Dispositivos',
      ),
    ];

    return AdminSurface(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SALUD DE LA PLATAFORMA',
                      style: GoogleFonts.dmSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        color: BojoAdminColors.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Lectura rápida del estado operativo de Mi Bojó.',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        color: BojoAdminColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.monitor_heart_rounded,
                color: BojoAdminColors.green,
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth >= 1050
                  ? 4
                  : c.maxWidth >= 700
                  ? 2
                  : 1;
              final width = (c.maxWidth - (cols - 1) * 10) / cols;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: checks
                    .map(
                      (h) => SizedBox(
                        width: width,
                        child: _HealthTile(
                          state: h,
                          onTap: () => _open(_module(h.moduleTitle)),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _desktopModuleDirectory(
    AdminMetricsSnapshot m,
    bool compactDesktop, {
    bool preview = false,
  }) {
    final modules = preview
        ? _filteredModules.take(compactDesktop ? 6 : 9).toList()
        : _filteredModules;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MÓDULOS DEL CENTRO',
                    style: GoogleFonts.dmSans(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      color: BojoAdminColors.muted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    preview
                        ? 'Accesos recientes'
                        : 'Herramientas y áreas de administración',
                    style: GoogleFonts.dmSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: BojoAdminColors.ink,
                    ),
                  ),
                ],
              ),
            ),
            if (preview)
              TextButton.icon(
                onPressed: () => _selectSection(1),
                icon: const Icon(Icons.apps_rounded, size: 18),
                label: const Text('Ver todos'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (!preview) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _GroupChip(
                label: 'Todos',
                selected: _selectedGroup == 'Todos',
                onTap: () => setState(() => _selectedGroup = 'Todos'),
              ),
              ..._groups.map(
                (g) => _GroupChip(
                  label: g,
                  selected: _selectedGroup == g,
                  onTap: () => setState(() => _selectedGroup = g),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
        ],
        if (modules.isEmpty)
          AdminSurface(child: _emptyModuleState())
        else
          LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth >= 1250
                  ? 3
                  : c.maxWidth >= 850
                  ? 2
                  : 1;
              final width = (c.maxWidth - (cols - 1) * 12) / cols;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: modules
                    .map(
                      (m) => SizedBox(
                        width: width,
                        child: _WindowsModuleCard(
                          module: m,
                          onTap: () => _open(m),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
      ],
    );
  }

  Widget _emptyModuleState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 44,
            color: BojoAdminColors.muted,
          ),
          const SizedBox(height: 10),
          Text(
            'No hay módulos que coincidan.',
            style: GoogleFonts.dmSans(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Prueba con catálogo, pedidos, auditoría, banners…',
            style: GoogleFonts.dmSans(
              color: BojoAdminColors.muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _legacyAppBar() {
    return AppBar(title: const Text('Mi Bojó · Control'));
  }

  Widget _fallbackMobileLayout() {
    return Scaffold(
      backgroundColor: BojoAdminColors.paper,
      appBar: _legacyAppBar(),
      body: StreamBuilder<AdminMetricsSnapshot>(
        stream: _metrics.watch(),
        builder: (context, snapshot) {
          final m = snapshot.data ?? AdminMetricsSnapshot.empty;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _WindowsHero(
                  m: m,
                  pending: m.pendingAudits + m.recheckAudits + m.pendingOrders,
                  compact: true,
                ),
                const SizedBox(height: 14),
                _desktopKpis(m, false),
                const SizedBox(height: 14),
                _desktopPriority(m),
                const SizedBox(height: 14),
                _desktopModuleDirectory(m, false),
              ],
            ),
          );
        },
      ),
    );
  }

  String _format(int n) => n.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (m) => '.',
  );
}

class _WindowsSidebar extends StatelessWidget {
  final bool compact;
  final int selected;
  final ValueChanged<int> onSelect;

  const _WindowsSidebar({
    required this.compact,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Inicio', Icons.dashboard_rounded),
      ('App cliente', Icons.phone_iphone_rounded),
      ('Operación', Icons.tune_rounded),
      ('Delivery', Icons.local_shipping_rounded),
      ('Administración', Icons.groups_rounded),
      ('Sistema', Icons.settings_suggest_rounded),
    ];

    return Container(
      width: compact ? 78 : 246,
      color: BojoAdminColors.ink,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 18, 14, 20),
              child: compact ? const _BrandMark() : const _BrandBlock(),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              height: 1,
              color: Colors.white.withValues(alpha: .09),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final selectedItem = selected == index;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: _SidebarItem(
                      compact: compact,
                      icon: items[index].$2,
                      label: items[index].$1,
                      selected: selectedItem,
                      onTap: () => onSelect(index),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
              child: compact
                  ? const Icon(
                      Icons.keyboard_return_rounded,
                      color: Colors.white54,
                      size: 18,
                    )
                  : Text(
                      'Windows Control Center',
                      style: GoogleFonts.dmSans(
                        color: Colors.white38,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: BojoAdminColors.green,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(Icons.eco_rounded, color: Colors.white),
    );
  }
}

class _BrandBlock extends StatelessWidget {
  const _BrandBlock();
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const _BrandMark(),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'MI BOJÓ',
              style: GoogleFonts.dmSans(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: .3,
              ),
            ),
            Text(
              'CONTROL CENTER',
              style: GoogleFonts.dmSans(
                color: Colors.white54,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final bool compact;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.compact,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: compact ? label : '',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 0 : 13,
              vertical: 11,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? Colors.white.withValues(alpha: .10)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: selected
                  ? Border.all(color: Colors.white.withValues(alpha: .06))
                  : null,
            ),
            child: compact
                ? Center(
                    child: Icon(
                      icon,
                      color: selected ? BojoAdminColors.green : Colors.white54,
                      size: 20,
                    ),
                  )
                : Row(
                    children: [
                      Icon(
                        icon,
                        color: selected
                            ? BojoAdminColors.green
                            : Colors.white54,
                        size: 19,
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          label,
                          style: GoogleFonts.dmSans(
                            color: selected ? Colors.white : Colors.white60,
                            fontWeight: selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            fontSize: 12.5,
                          ),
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

class _WindowsTopbar extends StatefulWidget {
  @override
  State<_WindowsTopbar> createState() => _WindowsTopbarState();
}

class _WindowsTopbarState extends State<_WindowsTopbar> {
  @override
  Widget build(BuildContext context) {
    final dashboard = context
        .findAncestorStateOfType<_DashboardAdminScreenState>();
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: BojoAdminColors.line)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.space_dashboard_rounded,
            size: 19,
            color: BojoAdminColors.inkSoft,
          ),
          const SizedBox(width: 10),
          Text(
            'Centro de Control',
            style: GoogleFonts.dmSans(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: BojoAdminColors.ink,
            ),
          ),
          const SizedBox(width: 6),
          Text('·', style: GoogleFonts.dmSans(color: BojoAdminColors.muted)),
          const SizedBox(width: 6),
          Text(
            'Windows',
            style: GoogleFonts.dmSans(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: BojoAdminColors.muted,
            ),
          ),
          const Spacer(),
          SizedBox(
            width: 320,
            height: 42,
            child: TextField(
              controller: dashboard?._search,
              focusNode: dashboard?._searchFocus,
              onChanged: (_) => dashboard?.setState(() {}),
              decoration: InputDecoration(
                hintText: 'Buscar en el centro de control',
                prefixIcon: const Icon(Icons.search_rounded, size: 19),
                suffixIcon: (dashboard?._search.text.isNotEmpty ?? false)
                    ? IconButton(
                        onPressed: dashboard?._clearSearch,
                        icon: const Icon(Icons.close_rounded, size: 18),
                      )
                    : const Icon(Icons.keyboard_command_key_rounded, size: 16),
                filled: true,
                fillColor: BojoAdminColors.paper,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: const BorderSide(color: BojoAdminColors.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: const BorderSide(color: BojoAdminColors.line),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            tooltip: 'Ayuda',
            onPressed: () {},
            icon: const Icon(Icons.help_outline_rounded),
          ),
          const SizedBox(width: 4),
          _AccountButton(onLogout: dashboard?._logout),
        ],
      ),
    );
  }
}

class _AccountButton extends StatelessWidget {
  final VoidCallback? onLogout;
  const _AccountButton({this.onLogout});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Cuenta',
      onSelected: (value) {
        if (value == 'logout') onLogout?.call();
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'logout', child: Text('Cerrar sesión')),
      ],
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: BojoAdminColors.mint,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(
          Icons.person_rounded,
          color: BojoAdminColors.greenDark,
          size: 19,
        ),
      ),
    );
  }
}

class _WindowsStatusBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        color: Color(0xFFF0F3F6),
        border: Border(top: BorderSide(color: BojoAdminColors.line)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_done_rounded,
            size: 14,
            color: BojoAdminColors.green,
          ),
          const SizedBox(width: 6),
          Text(
            'Conectado a Firebase',
            style: GoogleFonts.dmSans(
              fontSize: 10,
              color: BojoAdminColors.inkSoft,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          Text(
            'MI BOJÓ ADMIN',
            style: GoogleFonts.dmSans(
              fontSize: 9,
              color: BojoAdminColors.muted,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _WindowsHero extends StatelessWidget {
  final AdminMetricsSnapshot m;
  final int pending;
  final bool compact;

  const _WindowsHero({
    required this.m,
    required this.pending,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final urgent = pending > 0;
    return Container(
      padding: EdgeInsets.all(compact ? 18 : 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [BojoAdminColors.ink, BojoAdminColors.greenDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final stacked = c.maxWidth < 850;
          final title = stacked ? 26.0 : 31.0;
          final content = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'OPERACIÓN DIARIA',
                style: GoogleFonts.dmSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.8,
                  color: Colors.white54,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Todo lo que ve el cliente, bajo control.',
                style: GoogleFonts.fraunces(
                  fontSize: title,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                'Administra contenido, catálogo, auditorías, pedidos y servicios desde una consola de Windows pensada para trabajo diario.',
                style: GoogleFonts.dmSans(
                  fontSize: 12.5,
                  color: Colors.white70,
                  height: 1.5,
                ),
              ),
            ],
          );

          final status = Container(
            width: stacked ? double.infinity : 310,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .07),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: .10)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      urgent
                          ? Icons.priority_high_rounded
                          : Icons.verified_rounded,
                      color: urgent
                          ? const Color(0xFFFFD18B)
                          : const Color(0xFF8BE2A6),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      urgent ? 'Atención requerida' : 'Operación estable',
                      style: GoogleFonts.dmSans(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  urgent
                      ? '$pending elementos necesitan seguimiento.'
                      : 'No hay colas operativas críticas.',
                  style: GoogleFonts.dmSans(
                    color: Colors.white70,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _HeroCounter('Auditorías', m.pendingAudits),
                    _HeroCounter('Rechequeos', m.recheckAudits),
                    _HeroCounter('Pedidos', m.pendingOrders),
                  ],
                ),
              ],
            ),
          );

          if (stacked)
            return Column(
              children: [content, const SizedBox(height: 16), status],
            );
          return Row(
            children: [
              Expanded(child: content),
              const SizedBox(width: 24),
              status,
            ],
          );
        },
      ),
    );
  }
}

class _HeroCounter extends StatelessWidget {
  final String label;
  final int value;
  const _HeroCounter(this.label, this.value);
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        '$label  $value',
        style: GoogleFonts.dmSans(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: Colors.white70,
        ),
      ),
    );
  }
}

class _DesktopPageHeading extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String description;
  final Widget trailing;
  const _DesktopPageHeading({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.trailing,
  });
  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow,
                style: GoogleFonts.dmSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.8,
                  color: BojoAdminColors.muted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: GoogleFonts.dmSans(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: BojoAdminColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: GoogleFonts.dmSans(
                  fontSize: 12.5,
                  color: BojoAdminColors.inkSoft,
                ),
              ),
            ],
          ),
        ),
        trailing,
      ],
    );
  }
}

class _WindowAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _WindowAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 17),
      label: Text(label),
    );
  }
}

class _PriorityItem {
  final String label;
  final int value;
  final IconData icon;
  final Color accent;
  final String moduleTitle;
  const _PriorityItem(
    this.label,
    this.value,
    this.icon,
    this.accent,
    this.moduleTitle,
  );
}

class _PriorityRow extends StatelessWidget {
  final _PriorityItem item;
  final VoidCallback onTap;
  const _PriorityRow({required this.item, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: BojoAdminColors.paper,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: item.accent.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(item.icon, color: item.accent, size: 16),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.label,
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: BojoAdminColors.ink,
                  ),
                ),
              ),
              Text(
                '${item.value}',
                style: GoogleFonts.firaCode(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: item.value > 0 ? item.accent : BojoAdminColors.green,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: BojoAdminColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HealthState {
  final String title;
  final bool ok;
  final String subtitle;
  final String moduleTitle;
  const _HealthState(this.title, this.ok, this.subtitle, this.moduleTitle);
}

class _HealthTile extends StatelessWidget {
  final _HealthState state;
  final VoidCallback onTap;
  const _HealthTile({required this.state, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final color = state.ok ? BojoAdminColors.green : BojoAdminColors.amber;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: .10)),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  state.ok ? Icons.check_rounded : Icons.priority_high_rounded,
                  color: color,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.title,
                      style: GoogleFonts.dmSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: BojoAdminColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      state.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSans(
                        fontSize: 10.5,
                        color: BojoAdminColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.open_in_new_rounded,
                size: 14,
                color: BojoAdminColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WindowsCommandButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;
  const _WindowsCommandButton({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: BojoAdminColors.line),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: accent, size: 15),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.dmSans(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: BojoAdminColors.ink,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 15,
                color: BojoAdminColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _GroupChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

class _WindowsModuleCard extends StatefulWidget {
  final _AdminModule module;
  final VoidCallback onTap;
  const _WindowsModuleCard({required this.module, required this.onTap});
  @override
  State<_WindowsModuleCard> createState() => _WindowsModuleCardState();
}

class _WindowsModuleCardState extends State<_WindowsModuleCard> {
  bool hover = false;
  @override
  Widget build(BuildContext context) {
    final m = widget.module;
    return MouseRegion(
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        transform: Matrix4.translationValues(0, hover ? -2 : 0, 0),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: hover
                      ? m.accent.withValues(alpha: .30)
                      : BojoAdminColors.line,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: hover ? .06 : .025),
                    blurRadius: hover ? 14 : 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: m.accent.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(m.icon, color: m.accent, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.dmSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: BojoAdminColors.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          m.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.dmSans(
                            fontSize: 10.5,
                            height: 1.35,
                            color: BojoAdminColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: hover ? m.accent : BojoAdminColors.muted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
