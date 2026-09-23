import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/bojo_admin_theme.dart';
import '../core/widgets/admin_surface.dart';
import '../core/widgets/admin_kpi_card.dart';
import '../services/notification_service.dart';

enum AudienciaEnvio { topic, tokens, rol }

class AvisosScreen extends StatefulWidget {
  const AvisosScreen({super.key});

  @override
  State<AvisosScreen> createState() => _AvisosScreenState();
}

class _AvisosScreenState extends State<AvisosScreen> {
  final TextEditingController _tituloController = TextEditingController();
  final TextEditingController _mensajeController = TextEditingController();
  final NotificationService _notificationService = NotificationService();

  String _categoriaSeleccionada = 'Actualización de Precios';
  final List<String> _categorias = [
    'Actualización de Precios',
    'Descuentos Especiales',
    'Recordatorio',
    'Información General',
  ];

  AudienciaEnvio _audiencia = AudienciaEnvio.topic;
  String _rolSeleccionado = 'cliente';
  final List<String> _roles = ['cliente', 'socio'];

  bool _enviando = false;
  int _dispositivosActivos = 0;
  List<Map<String, dynamic>> _historial = [];

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    final dispositivos = await _notificationService.contarDispositivosActivos();
    final historial = await _notificationService.obtenerHistorial(limite: 10);
    if (mounted) {
      setState(() {
        _dispositivosActivos = dispositivos;
        _historial = historial;
      });
    }
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _mensajeController.dispose();
    super.dispose();
  }

  Future<void> _enviarAviso() async {
    if (_tituloController.text.isEmpty || _mensajeController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Completa el título y el mensaje'),
          backgroundColor: BojoAdminColors.red,
        ),
      );
      return;
    }

    setState(() => _enviando = true);

    bool exito = false;

    switch (_audiencia) {
      case AudienciaEnvio.topic:
        exito = await _notificationService.enviarATodos(
          titulo: _tituloController.text,
          cuerpo: _mensajeController.text,
          analyticsLabel: 'aviso_${_categoriaSeleccionada.toLowerCase().replaceAll(' ', '_')}',
        );
        break;
      case AudienciaEnvio.tokens:
        final tokens = await _notificationService.obtenerTodosLosTokens();
        exito = await _notificationService.enviarATokens(
          tokens: tokens,
          titulo: _tituloController.text,
          cuerpo: _mensajeController.text,
          analyticsLabel: 'aviso_${_categoriaSeleccionada.toLowerCase().replaceAll(' ', '_')}',
        );
        break;
      case AudienciaEnvio.rol:
        exito = await _notificationService.enviarAPorRol(
          rol: _rolSeleccionado,
          titulo: _tituloController.text,
          cuerpo: _mensajeController.text,
          analyticsLabel: 'aviso_${_categoriaSeleccionada.toLowerCase().replaceAll(' ', '_')}',
        );
        break;
    }

    if (exito) {
      await _notificationService.guardarHistorial(
        titulo: _tituloController.text,
        mensaje: _mensajeController.text,
        categoria: _categoriaSeleccionada,
        audiencia: _audiencia.name,
      );
      
      _tituloController.clear();
      _mensajeController.clear();
      
      await _cargarDatos();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notificación enviada exitosamente'),
            backgroundColor: BojoAdminColors.green,
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al enviar la notificación'),
            backgroundColor: BojoAdminColors.red,
          ),
        );
      }
    }

    setState(() => _enviando = false);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 900;

    return Scaffold(
      backgroundColor: BojoAdminColors.paper,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(compact ? 16 : 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(compact),
                  const SizedBox(height: 24),
                  _buildKpis(compact),
                  const SizedBox(height: 24),
                  if (compact) ...[
                    _buildFormulario(),
                    const SizedBox(height: 24),
                    _buildHistorial(),
                  ] else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 6, child: _buildFormulario()),
                        const SizedBox(width: 20),
                        Expanded(flex: 4, child: _buildHistorial()),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool compact) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: BojoAdminColors.green.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.campaign_rounded,
            color: BojoAdminColors.green,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'COMUNICACIONES PUSH',
                style: GoogleFonts.dmSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.8,
                  color: BojoAdminColors.muted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Comunicaciones',
                style: GoogleFonts.fraunces(
                  fontSize: compact ? 22 : 28,
                  fontWeight: FontWeight.w700,
                  color: BojoAdminColors.ink,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKpis(bool compact) {
    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth >= 800 ? 3 : 1;
        final width = (c.maxWidth - (columns - 1) * 12) / columns;
        
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: width,
              child: AdminKpiCard(
                label: 'Dispositivos',
                value: '$_dispositivosActivos',
                helper: 'Dispositivos activos',
                icon: Icons.devices_rounded,
                accent: BojoAdminColors.blue,
              ),
            ),
            SizedBox(
              width: width,
              child: AdminKpiCard(
                label: 'Enviados Hoy',
                value: '${_historial.where((h) => _esDeHoy(h['fecha'])).length}',
                helper: 'Notificaciones enviadas',
                icon: Icons.send_rounded,
                accent: BojoAdminColors.green,
              ),
            ),
            SizedBox(
              width: width,
              child: AdminKpiCard(
                label: 'Historial',
                value: '${_historial.length}',
                helper: 'Avisos recientes',
                icon: Icons.history_rounded,
                accent: BojoAdminColors.amber,
              ),
            ),
          ],
        );
      },
    );
  }

  bool _esDeHoy(dynamic fecha) {
    if (fecha == null) return false;
    final DateTime fechaNotif = fecha is Timestamp ? fecha.toDate() : fecha as DateTime;
    final ahora = DateTime.now();
    return fechaNotif.year == ahora.year &&
        fechaNotif.month == ahora.month &&
        fechaNotif.day == ahora.day;
  }

  Widget _buildFormulario() {
    return AdminSurface(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.edit_note_rounded,
                color: BojoAdminColors.green,
                size: 22,
              ),
              const SizedBox(width: 10),
              Text(
                'NUEVO AVISO',
                style: GoogleFonts.dmSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  color: BojoAdminColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildAudienciaSelector(),
          const SizedBox(height: 20),
          _buildCategoriaSelector(),
          const SizedBox(height: 20),
          _buildTextField(
            controller: _tituloController,
            label: 'Título de la notificación',
            icon: Icons.title_rounded,
          ),
          const SizedBox(height: 16),
          _buildTextField(
            controller: _mensajeController,
            label: 'Mensaje a mostrar',
            icon: Icons.message_rounded,
            maxLines: 4,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: _enviando ? null : _enviarAviso,
              icon: _enviando
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.send_rounded),
              label: Text(
                _enviando ? 'PROCESANDO...' : 'ENVIAR NOTIFICACIÓN',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudienciaSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'AUDIENCIA',
          style: GoogleFonts.dmSans(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            color: BojoAdminColors.muted,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _AudienciaChip(
              label: 'Todos los dispositivos',
              icon: Icons.public_rounded,
              selected: _audiencia == AudienciaEnvio.topic,
              onTap: () => setState(() => _audiencia = AudienciaEnvio.topic),
            ),
            _AudienciaChip(
              label: 'Por tokens individuales',
              icon: Icons.device_hub_rounded,
              selected: _audiencia == AudienciaEnvio.tokens,
              onTap: () => setState(() => _audiencia = AudienciaEnvio.tokens),
            ),
            _AudienciaChip(
              label: 'Por rol',
              icon: Icons.group_rounded,
              selected: _audiencia == AudienciaEnvio.rol,
              onTap: () => setState(() => _audiencia = AudienciaEnvio.rol),
            ),
          ],
        ),
        if (_audiencia == AudienciaEnvio.rol) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: BojoAdminColors.line),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _rolSeleccionado,
                isExpanded: true,
                dropdownColor: Colors.white,
                style: GoogleFonts.dmSans(
                  color: BojoAdminColors.ink,
                  fontSize: 14,
                ),
                items: _roles.map((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value[0].toUpperCase() + value.substring(1)),
                  );
                }).toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _rolSeleccionado = v);
                },
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCategoriaSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'CATEGORÍA',
          style: GoogleFonts.dmSans(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            color: BojoAdminColors.muted,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: BojoAdminColors.line),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _categoriaSeleccionada,
              isExpanded: true,
              dropdownColor: Colors.white,
              style: GoogleFonts.dmSans(
                color: BojoAdminColors.ink,
                fontSize: 14,
              ),
              items: _categorias.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (v) {
                if (v != null) setState(() => _categoriaSeleccionada = v);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: GoogleFonts.dmSans(color: BojoAdminColors.ink),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        labelStyle: GoogleFonts.dmSans(color: BojoAdminColors.muted),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: BojoAdminColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: BojoAdminColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: BojoAdminColors.green, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildHistorial() {
    return AdminSurface(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.history_rounded,
                color: BojoAdminColors.amber,
                size: 22,
              ),
              const SizedBox(width: 10),
              Text(
                'HISTORIAL RECIENTE',
                style: GoogleFonts.dmSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  color: BojoAdminColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_historial.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.inbox_rounded,
                      size: 48,
                      color: BojoAdminColors.muted.withValues(alpha: 0.3),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Sin avisos enviados',
                      style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.w700,
                        color: BojoAdminColors.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Los avisos enviados aparecerán aquí',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        color: BojoAdminColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...(_historial.map((aviso) => _HistorialTile(aviso: aviso))),
        ],
      ),
    );
  }
}

class _AudienciaChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _AudienciaChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? BojoAdminColors.green.withValues(alpha: 0.10)
                : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? BojoAdminColors.green : BojoAdminColors.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? BojoAdminColors.green : BojoAdminColors.muted,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? BojoAdminColors.green : BojoAdminColors.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistorialTile extends StatelessWidget {
  final Map<String, dynamic> aviso;

  const _HistorialTile({required this.aviso});

  @override
  Widget build(BuildContext context) {
    final fecha = aviso['fecha'] as Timestamp?;
    final fechaTexto = fecha != null
        ? '${fecha.toDate().day}/${fecha.toDate().month}/${fecha.toDate().year}'
        : 'Sin fecha';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BojoAdminColors.paper,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BojoAdminColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: BojoAdminColors.green.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  aviso['categoria'] ?? 'General',
                  style: GoogleFonts.dmSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: BojoAdminColors.green,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                fechaTexto,
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  color: BojoAdminColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            aviso['titulo'] ?? '',
            style: GoogleFonts.dmSans(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: BojoAdminColors.ink,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            aviso['mensaje'] ?? '',
            style: GoogleFonts.dmSans(
              fontSize: 12,
              color: BojoAdminColors.inkSoft,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.people_rounded,
                size: 14,
                color: BojoAdminColors.muted,
              ),
              const SizedBox(width: 4),
              Text(
                _audienciaLabel(aviso['audiencia']),
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  color: BojoAdminColors.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _audienciaLabel(String? audiencia) {
    switch (audiencia) {
      case 'topic':
        return 'Todos los dispositivos';
      case 'tokens':
        return 'Tokens individuales';
      case 'rol':
        return 'Por rol';
      default:
        return 'Desconocido';
    }
  }
}
