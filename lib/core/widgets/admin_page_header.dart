import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../bojo_admin_theme.dart';

class AdminPageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? trailing;

  const AdminPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: BojoAdminColors.mint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: BojoAdminColors.greenDark),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.fraunces(fontSize: 24, fontWeight: FontWeight.w700, color: BojoAdminColors.ink)),
                const SizedBox(height: 3),
                Text(subtitle, style: GoogleFonts.dmSans(fontSize: 13, color: BojoAdminColors.muted)),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            trailing!,
          ],
        ],
      ),
    );
  }
}
