// lib/main.dart (Proyecto bojo_admin)

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

// Importaremos la pantalla principal del panel en el siguiente paso
import 'screens/dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Encendemos Firebase usando las credenciales generadas
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const AdminApp());
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Admin - Productores Bojo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        // Un tema más sobrio y oscuro para diferenciarlo de la app de clientes
        primarySwatch: Colors.blueGrey,
        scaffoldBackgroundColor: const Color(0xFFF4F6F8), // Un gris muy claro de fondo
        useMaterial3: true,
      ),
      home: const DashboardScreen(),
    );
  }
}