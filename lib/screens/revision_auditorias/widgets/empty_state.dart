import 'package:flutter/material.dart';

class AuditEmptyState extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback? action;
  final String? actionLabel;
  const AuditEmptyState({super.key, required this.title, this.subtitle, this.icon = Icons.check_circle_outline_rounded, this.action, this.actionLabel});

  @override
  Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(40), child: Column(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 76, height: 76, decoration: BoxDecoration(color: const Color(0xFF0284C7).withValues(alpha: .07), shape: BoxShape.circle), child: Icon(icon, size: 34, color: const Color(0xFF0284C7))),
    const SizedBox(height: 18), Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
    if (subtitle != null) ...[const SizedBox(height: 7), Text(subtitle!, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade600, height: 1.4))],
    if (action != null) ...[const SizedBox(height: 18), FilledButton.icon(onPressed: action, icon: const Icon(Icons.upload_file_rounded), label: Text(actionLabel ?? 'Continuar'))],
  ])));
}
