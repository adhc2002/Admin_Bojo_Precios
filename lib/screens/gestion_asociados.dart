import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'asociados_personal_section.dart';
import 'apartado_delivery/admin_pedidos_screen.dart';
import 'apartado_delivery/admin_scanner_screen.dart';
import 'apartado_delivery/admin_zonas_screen.dart';
import 'delivery_operativa_section.dart';

class GestionAsociados extends StatefulWidget {
  const GestionAsociados({super.key});

  @override
  State<GestionAsociados> createState() => _GestionAsociadosState();
}

class _GestionAsociadosState extends State<GestionAsociados>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  static const _sections = <({String label, IconData icon})>[
    (label: 'Personal', icon: Icons.groups_rounded),
    (label: 'Delivery', icon: Icons.motorcycle_rounded),
    (label: 'Pedidos', icon: Icons.shopping_bag_rounded),
    (label: 'Zonas', icon: Icons.location_on_rounded),
    (label: 'Escáner', icon: Icons.qr_code_scanner_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _sections.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isCompact = width < 900;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        titleSpacing: 24,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Gestión de Asociados',
              style: GoogleFonts.philosopher(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F172A),
              ),
            ),
            Text(
              'Personal, delivery y operación en un solo centro de control',
              style: GoogleFonts.dmSans(
                fontSize: 12,
                color: const Color(0xFF64748B),
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(isCompact ? 54 : 60),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              labelColor: const Color(0xFF0F172A),
              unselectedLabelColor: const Color(0xFF64748B),
              indicatorColor: const Color(0xFF2563EB),
              indicatorWeight: 3,
              tabs: [
                for (final section in _sections)
                  Tab(
                    icon: Icon(section.icon, size: 18),
                    text: section.label,
                  ),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          AsociadosPersonalSection(),
          DeliveryOperativaSection(),
          AdminPedidosScreen(),
          AdminZonasScreen(),
          AdminScannerScreen(),
        ],
      ),
    );
  }
}
