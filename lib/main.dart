import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'core/bojo_admin_theme.dart';
import 'screens/dashboard_screen.dart';
import 'screens/admin_login_screen.dart';
import 'screens/apartado_delivery/admin_mapa_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const AdminApp());
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mi Bojó · Control',
      debugShowCheckedModeBanner: false,
      theme: BojoAdminTheme.light(),
      home: const _AdminAuthGate(),
    );
  }
}

class _AdminAuthGate extends StatelessWidget {
  const _AdminAuthGate();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, auth) {
        if (auth.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final user = auth.data;
        if (user == null) return const AdminLoginScreen();
        return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          key: ValueKey(user.uid),
          future: FirebaseFirestore.instance
              .collection('asociados')
              .doc(user.uid)
              .get(),
          builder: (context, profile) {
            if (profile.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            final data = profile.data?.data();
            if (profile.hasError ||
                data?['rol'] != 'admin' ||
                data?['activo'] != true) {
              FirebaseAuth.instance.signOut();
              return const AdminLoginScreen();
            }
            // El admin web también expone el editor de mapa directamente.
            // Esto permite abrirlo desde el WebView del ejecutable Windows.
            if (Uri.base.fragment.toLowerCase() == 'mapa') {
              return const AdminMapaScreen();
            }
            return const DashboardAdminScreen();
          },
        );
      },
    );
  }
}
