import 'package:flutter/material.dart';
import '../bojo_admin_theme.dart';

class AdminSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double radius;

  const AdminSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? BojoAdminColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: BojoAdminColors.line),
      ),
      child: child,
    );
  }
}
