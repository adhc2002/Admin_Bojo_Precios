import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Error propio de las llamadas invocables cuando no pasa por el plugin.
class FuncionException implements Exception {
  final String code;
  final String message;
  final dynamic details;

  const FuncionException(this.code, this.message, {this.details});

  @override
  String toString() => message;
}

const _projectId = 'productores-bojo';
const _region = 'us-central1';

/// `cloud_functions` no tiene implementación nativa en Windows: la llamada
/// pigeon al host falla con "Unable to establish connection on channel".
/// En ese caso se invoca la misma Callable por HTTPS, que es el protocolo
/// oficial de Firebase y conserva la autenticación y las reglas del backend.
Future<T?> llamarFuncion<T>(String nombre, [Map<String, dynamic>? datos]) async {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
    return _llamarPorHttps<T>(nombre, datos);
  }

  try {
    final respuesta = await FirebaseFunctions.instance
        .httpsCallable(nombre)
        .call(datos);
    return respuesta.data as T?;
  } on FirebaseFunctionsException catch (error) {
    // Sin implementación nativa el plugin falla antes de salir de la app.
    if (!_esErrorDeCanal(error)) rethrow;
    return _llamarPorHttps<T>(nombre, datos);
  }
}

bool _esErrorDeCanal(FirebaseFunctionsException error) =>
    error.code == 'unknown' &&
    (error.message?.contains('Unable to establish connection on channel') ??
        false);

Future<T?> _llamarPorHttps<T>(
  String nombre,
  Map<String, dynamic>? datos,
) async {
  final usuario = FirebaseAuth.instance.currentUser;
  if (usuario == null) {
    throw const FuncionException(
      'unauthenticated',
      'Inicia sesión como administrador.',
    );
  }

  final token = await usuario.getIdToken();
  if (token == null || token.isEmpty) {
    throw const FuncionException(
      'unauthenticated',
      'La sesión expiró. Cierra sesión y vuelve a entrar.',
    );
  }

  final uri = Uri.parse(
    'https://$_region-$_projectId.cloudfunctions.net/$nombre',
  );

  http.Response respuesta;
  try {
    respuesta = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'data': datos ?? <String, dynamic>{}}),
        )
        .timeout(const Duration(seconds: 60));
  } on Exception catch (error) {
    throw FuncionException(
      'unavailable',
      'Sin conexión con el servidor: $error',
    );
  }

  final cuerpo = _decodificar(respuesta.body);

  if (respuesta.statusCode == 200) {
    final resultado = cuerpo is Map ? cuerpo['result'] : cuerpo;
    if (resultado is Map) return Map<String, dynamic>.from(resultado) as T?;
    return resultado as T?;
  }

  final error = cuerpo is Map && cuerpo['error'] is Map
      ? cuerpo['error'] as Map
      : const <String, dynamic>{};

  throw FuncionException(
    error['status']?.toString() ?? 'unknown',
    error['message']?.toString() ??
        'El servidor respondió ${respuesta.statusCode}.',
    details: error,
  );
}

dynamic _decodificar(String cuerpo) {
  if (cuerpo.trim().isEmpty) return null;
  try {
    return jsonDecode(cuerpo);
  } on FormatException {
    return null;
  }
}
