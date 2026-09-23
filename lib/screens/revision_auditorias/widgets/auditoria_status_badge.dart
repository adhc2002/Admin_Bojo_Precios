import 'package:flutter/material.dart';

class AuditoriaStatusBadge extends StatelessWidget {
  final String estado;
  const AuditoriaStatusBadge({super.key, required this.estado});

  @override
  Widget build(BuildContext context) {
    final config = switch (estado) {
      'aprobado' => ('APROBADO', Colors.green, Icons.check_circle_rounded),
      'rechequeo' || 'con_fallas' => ('RECHEQUEO', Colors.orange, Icons.sync_problem_rounded),
      'rechequeo_finalizado' => ('RECHEQUEADO', Colors.deepPurple, Icons.fact_check_rounded),
      'cancelado' => ('CANCELADO', Colors.grey, Icons.block_rounded),
      _ => ('POR REVISAR', Colors.blue, Icons.pending_actions_rounded),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: config.$2.withValues(alpha: .10), borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(config.$3, size: 13, color: config.$2),
        const SizedBox(width: 5),
        Text(config.$1, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: config.$2)),
      ]),
    );
  }
}
