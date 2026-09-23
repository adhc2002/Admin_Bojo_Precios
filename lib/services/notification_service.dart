import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;

class NotificationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  
  static const String _topicPrecios = 'precios_bojo';
  static const String _canalAndroid = 'bojo_alertas_urgentes';

  Future<String?> _loadAsset(String path) async {
    try {
      if (kIsWeb) {
        final response = await http.get(Uri.parse('assets/$path'));
        if (response.statusCode == 200) return response.body;
        final response2 = await http.get(Uri.parse('assets/assets/$path'));
        if (response2.statusCode == 200) return response2.body;
        return null;
      }
      return await rootBundle.loadString('assets/$path');
    } catch (_) {
      return null;
    }
  }

  Future<String?> _getProjectId() async {
    final jsonString = await _loadAsset('llave_firebase.json');
    if (jsonString == null) return null;
    final Map<String, dynamic> credentials = jsonDecode(jsonString);
    return credentials['project_id'];
  }

  Future<ServiceAccountCredentials?> _getCredentials() async {
    final jsonString = await _loadAsset('llave_firebase.json');
    if (jsonString == null) return null;
    return ServiceAccountCredentials.fromJson(jsonDecode(jsonString));
  }

  Future<http.Client?> _getAuthenticatedClient() async {
    final credentials = await _getCredentials();
    if (credentials == null) return null;
    
    final scopes = ['https://www.googleapis.com/auth/firebase.messaging'];
    return await clientViaServiceAccount(credentials, scopes);
  }

  Future<bool> enviarATopic({
    required String titulo,
    required String cuerpo,
    String? analyticsLabel,
  }) async {
    final projectId = await _getProjectId();
    if (projectId == null) return false;

    final client = await _getAuthenticatedClient();
    if (client == null) return false;

    try {
      final url = 'https://fcm.googleapis.com/v1/projects/$projectId/messages:send';
      
      final payload = _buildPayload(
        topic: _topicPrecios,
        titulo: titulo,
        cuerpo: cuerpo,
        analyticsLabel: analyticsLabel ?? 'aviso_oficial_bojo',
      );

      final response = await client.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error enviarATopic: $e');
      return false;
    } finally {
      client.close();
    }
  }

  Future<bool> enviarATokens({
    required List<String> tokens,
    required String titulo,
    required String cuerpo,
    String? analyticsLabel,
  }) async {
    final projectId = await _getProjectId();
    if (projectId == null || tokens.isEmpty) return false;

    final client = await _getAuthenticatedClient();
    if (client == null) return false;

    try {
      final url = 'https://fcm.googleapis.com/v1/projects/$projectId/messages:send';
      
      for (final token in tokens) {
        final payload = _buildPayload(
          token: token,
          titulo: titulo,
          cuerpo: cuerpo,
          analyticsLabel: analyticsLabel ?? 'aviso_oficial_bojo',
        );

        final response = await client.post(
          Uri.parse(url),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        );

        if (response.statusCode != 200) {
          debugPrint('Error enviando a token: ${response.body}');
        }
      }

      return true;
    } catch (e) {
      debugPrint('Error enviarATokens: $e');
      return false;
    } finally {
      client.close();
    }
  }

  Future<bool> enviarAPorRol({
    required String rol,
    required String titulo,
    required String cuerpo,
    String? analyticsLabel,
  }) async {
    try {
      final tokens = await _obtenerTokensPorRol(rol);
      if (tokens.isEmpty) return false;
      
      return await enviarATokens(
        tokens: tokens,
        titulo: titulo,
        cuerpo: cuerpo,
        analyticsLabel: analyticsLabel,
      );
    } catch (e) {
      debugPrint('Error enviarAPorRol: $e');
      return false;
    }
  }

  Future<bool> enviarATodos({
    required String titulo,
    required String cuerpo,
    String? analyticsLabel,
  }) async {
    return await enviarATopic(
      titulo: titulo,
      cuerpo: cuerpo,
      analyticsLabel: analyticsLabel,
    );
  }

  Future<List<String>> _obtenerTokensPorRol(String rol) async {
    try {
      final snap = await _db
          .collection('dispositivos')
          .where('activo', isEqualTo: true)
          .where('usuario_tipo', isEqualTo: rol)
          .get();

      return snap.docs
          .map((d) => (d.data()['fcm_token'] ?? '') as String)
          .where((t) => t.isNotEmpty)
          .toList();
    } catch (e) {
      debugPrint('Error _obtenerTokensPorRol: $e');
      return [];
    }
  }

  Future<List<String>> obtenerTodosLosTokens() async {
    try {
      final snap = await _db
          .collection('dispositivos')
          .where('activo', isEqualTo: true)
          .get();

      return snap.docs
          .map((d) => (d.data()['fcm_token'] ?? '') as String)
          .where((t) => t.isNotEmpty)
          .toList();
    } catch (e) {
      debugPrint('Error obtenerTodosLosTokens: $e');
      return [];
    }
  }

  Future<int> contarDispositivosActivos() async {
    try {
      final result = await _db.collection('dispositivos').where('activo', isEqualTo: true).count().get();
      return result.count ?? 0;
    } catch (_) {
      final snap = await _db.collection('dispositivos').where('activo', isEqualTo: true).get();
      return snap.docs.length;
    }
  }

  Map<String, dynamic> _buildPayload({
    String? topic,
    String? token,
    required String titulo,
    required String cuerpo,
    required String analyticsLabel,
  }) {
    final targeting = topic != null
        ? {'topic': topic}
        : {'token': token};

    return {
      'message': {
        ...targeting,
        'notification': {
          'title': titulo,
          'body': cuerpo,
        },
        'fcm_options': {'analytics_label': analyticsLabel},
        'android': {
          'priority': 'high',
          'notification': {
            'channel_id': _canalAndroid,
            'sound': 'default',
            'default_vibrate_timings': true,
            'notification_priority': 'PRIORITY_MAX',
          },
        },
        'apns': {
          'payload': {
            'aps': {'sound': 'default'},
          },
        },
      },
    };
  }

  Future<void> guardarHistorial({
    required String titulo,
    required String mensaje,
    required String categoria,
    String? audiencia,
  }) async {
    try {
      await _db.collection('historial_avisos').add({
        'titulo': titulo,
        'mensaje': mensaje,
        'categoria': categoria,
        'audiencia': audiencia ?? 'topic',
        'fecha': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error guardarHistorial: $e');
    }
  }

  Future<List<Map<String, dynamic>>> obtenerHistorial({int limite = 50}) async {
    try {
      final snap = await _db
          .collection('historial_avisos')
          .orderBy('fecha', descending: true)
          .limit(limite)
          .get();

      return snap.docs.map((d) => {
        'id': d.id,
        ...d.data(),
      }).toList();
    } catch (e) {
      debugPrint('Error obtenerHistorial: $e');
      return [];
    }
  }
}
