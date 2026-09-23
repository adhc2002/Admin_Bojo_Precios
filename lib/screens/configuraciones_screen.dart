import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/bojo_admin_theme.dart';
import '../core/widgets/admin_surface.dart';
import 'app_config_widgets/info_cooperativa_config_widget.dart';
import 'app_config_widgets/tema_config_simplified.dart';
import 'app_config_widgets/mensaje_config_widget.dart';
import 'app_config_widgets/fotos_config_widget.dart';
import 'app_config_widgets/contacto_config_widget.dart';

class ConfiguracionesScreen extends StatefulWidget {
  const ConfiguracionesScreen({super.key});

  @override
  State<ConfiguracionesScreen> createState() => _ConfiguracionesScreenState();
}

class _ConfiguracionesScreenState extends State<ConfiguracionesScreen> {
  int _selected = 0;

  final List<_ConfigTab> _tabs = const [
    _ConfigTab('Información', 'Cooperativa', Icons.business_rounded, InfoCooperativaWidget()),
    _ConfigTab('Cartelera', 'Anuncios y flyers', Icons.photo_library_rounded, FotosConfigWidget()),
    _ConfigTab('Mensaje', 'Mensaje del día', Icons.waving_hand_rounded, MensajeConfigWidget()),
    _ConfigTab('Contacto', 'Soporte WhatsApp', Icons.support_agent_rounded, ContactoConfigWidget()),
    _ConfigTab('Tema', 'Colores y estilo', Icons.palette_rounded, TemaConfigSimplified()),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BojoAdminColors.paper,
      appBar: AppBar(
        title: const Text('Configuración de la app cliente'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Chip(
              avatar: const Icon(Icons.visibility_rounded, size: 16),
              label: const Text('Vista administrativa'),
              backgroundColor: BojoAdminColors.mint,
              side: BorderSide.none,
            ),
          ),
        ],
      ),
      body: LayoutBuilder(builder: (context, c) {
        final desktop = c.maxWidth >= 900;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
              child: AdminSurface(
                padding: const EdgeInsets.all(18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Lo que el cliente ve', style: GoogleFonts.fraunces(fontSize: 24, fontWeight: FontWeight.w700, color: BojoAdminColors.ink)),
                  const SizedBox(height: 5),
                  Text('Ajusta contenido, estética y canales de comunicación sin entrar en el código.', style: GoogleFonts.dmSans(color: BojoAdminColors.muted, fontSize: 13)),
                  const SizedBox(height: 16),
                  if (desktop)
                    Row(children: _tabs.asMap().entries.map((e) => Expanded(child: Padding(padding: const EdgeInsets.only(right: 7), child: _tabButton(e.key, e.value)))).toList())
                  else
                    SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: _tabs.asMap().entries.map((e) => Padding(padding: const EdgeInsets.only(right: 8), child: SizedBox(width: 145, child: _tabButton(e.key, e.value)))).toList())),
                ]),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: AnimatedSwitcher(duration: const Duration(milliseconds: 220), child: KeyedSubtree(key: ValueKey(_selected), child: _tabs[_selected].widget)),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _tabButton(int index, _ConfigTab tab) {
    final selected = _selected == index;
    return InkWell(
      onTap: () => setState(() => _selected = index),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? BojoAdminColors.mint : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? BojoAdminColors.green.withValues(alpha: .35) : BojoAdminColors.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(tab.icon, size: 19, color: selected ? BojoAdminColors.greenDark : BojoAdminColors.muted),
          const SizedBox(height: 7),
          Text(tab.title, style: GoogleFonts.dmSans(fontWeight: FontWeight.w800, color: BojoAdminColors.ink, fontSize: 12)),
          const SizedBox(height: 2),
          Text(tab.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.dmSans(fontSize: 10, color: BojoAdminColors.muted)),
        ]),
      ),
    );
  }
}

class _ConfigTab {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget widget;
  const _ConfigTab(this.title, this.subtitle, this.icon, this.widget);
}
