import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_animate/flutter_animate.dart';

class EntrenadorBoshopScreen extends StatefulWidget {
  const EntrenadorBoshopScreen({super.key});

  @override
  State<EntrenadorBoshopScreen> createState() => _EntrenadorBoshopScreenState();
}

class _EntrenadorBoshopScreenState extends State<EntrenadorBoshopScreen> {
  final TextEditingController _chatCtrl = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, dynamic>> _mensajes = [];
  bool _pensando = false;
  String _memoriaActualBoShop = "";

  final TextEditingController _adnCtrl = TextEditingController();
  bool _guardandoADN = false;

  final Color _colorPrimario = const Color(0xFF2E7D32);
  final Color _colorSecundario = const Color(0xFFEF6C00);

  @override
  void initState() {
    super.initState();
    _cargarCerebroCompleto();
  }

  Future<void> _cargarCerebroCompleto() async {
    try {
      var doc = await FirebaseFirestore.instance
          .collection('configuracion_app')
          .doc('boshop')
          .get();
      if (doc.exists) {
        setState(() {
          _memoriaActualBoShop = doc.data()?['instrucciones_extra'] ?? '';
          _adnCtrl.text = doc.data()?['prompt_principal'] ?? '';
        });
      }
      _agregarMensaje(
        'boshop',
        '¡Hola Creador! 🧠 Mi memoria está lista. Puedes entrenarme para esta semana o modificar mi ADN en la otra pestaña.',
      );
    } catch (e) {
      _agregarMensaje('boshop', 'Error conectando con la base de datos.');
    }
  }

  void _agregarMensaje(String emisor, String texto) {
    setState(() => _mensajes.add({'emisor': emisor, 'texto': texto}));
    _bajarScroll();
  }

  Future<void> _guardarADN() async {
    setState(() => _guardandoADN = true);
    try {
      await FirebaseFirestore.instance
          .collection('configuracion_app')
          .doc('boshop')
          .set({
            'prompt_principal': _adnCtrl.text.trim(),
          }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '✅ ADN de BoShop actualizado correctamente.',
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: Color(0xFF2E7D32),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Error al guardar: $e')),
        );
      }
    }
    setState(() => _guardandoADN = false);
  }

  Future<void> _enviarInstruccionAdmin() async {
    if (_chatCtrl.text.trim().isEmpty) return;

    String mensajeJefe = _chatCtrl.text.trim();
    _agregarMensaje('admin', mensajeJefe);
    _chatCtrl.clear();
    setState(() => _pensando = true);

    try {
      final systemInstruction =
          '''
Eres "BoShop", hablando en privado con tu Administrador.
Tu ADN y personalidad ya están guardados en otro lado. Esta sala es SOLO para tu memoria de CORTO PLAZO (Novedades de la semana, turnos rotativos, productos agotados, etc).

[TU MEMORIA A CORTO PLAZO ACTUAL:]
$_memoriaActualBoShop

[NUEVA ORDEN DEL ADMINISTRADOR:]
"$mensajeJefe"

MISIÓN:
1. Respóndele al Administrador confirmando qué aprendiste.
2. Genera el NUEVO BLOQUE DE MEMORIA A CORTO PLAZO fusionando lo viejo (si sigue siendo relevante) con lo nuevo. 
   - Reemplaza turnos viejos por los nuevos.
   - Si algo se agotó, anótalo.

FORMATO ESTRICTO:
[RESPUESTA]
Lo que le dirás al admin.
[MEMORIA]
Tu nueva memoria a corto plazo en viñetas claras.
''';

      String respuestaBruta = '';
      final List<Map<String, String>> finalMsgs = [
        {'role': 'user', 'content': systemInstruction},
      ];

      final modelosOR = [
        'nvidia/nemotron-3-ultra-550b-a55b:free',
        'google/gemma-4-31b-it:free',
        'nvidia/nemotron-3.5-lightning:free',
        'thinkingmachines/inkling:free',
        'inclusionai/ling-3.0-flash-vl:free',
      ];

      for (final modelo in modelosOR) {
        for (int intento = 0; intento < 2; intento++) {
          try {
            debugPrint("🧠 [OR] $modelo (intento ${intento + 1}/2)...");
            final response = await http
                .post(
                  Uri.parse('https://openrouter.ai/api/v1/chat/completions'),
                  headers: {
                    'Authorization': 'Bearer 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',
                    'Content-Type': 'application/json',
                    'HTTP-Referer': 'https://mibojo.admin',
                    'X-Title': 'BoShop Admin',
                  },
                  body: jsonEncode({
                    'model': modelo,
                    'messages': finalMsgs,
                    'temperature': 0.7,
                    'max_tokens': 2048,
                  }),
                )
                .timeout(const Duration(seconds: 45));

            if (response.statusCode == 200) {
              final data = jsonDecode(response.body);
              respuestaBruta = data['choices'][0]['message']['content'] ?? '';
              if (respuestaBruta.isEmpty && data['choices'][0]['message']['reasoning'] != null) {
                respuestaBruta = data['choices'][0]['message']['reasoning'] ?? '';
              }
              break;
            } else if (response.statusCode == 429) {
              debugPrint("⏳ 429 en $modelo. Esperando 8s...");
              await Future.delayed(const Duration(seconds: 8));
            } else {
              debugPrint("⚠️ $modelo falló (${response.statusCode})");
              break;
            }
          } catch (e) {
            debugPrint("⚠️ $modelo error: $e");
            break;
          }
        }
        if (respuestaBruta.isNotEmpty) break;
      }

      if (respuestaBruta.isEmpty) {
        debugPrint("🔄 Probando Groq...");
        final modelosGroq = ['llama-3.3-70b-versatile', 'llama-3.1-8b-instant', 'gemma2-9b-it'];
        for (final modelo in modelosGroq) {
          for (int intento = 0; intento < 2; intento++) {
            try {
              debugPrint("🤖 [Groq] $modelo (intento ${intento + 1}/2)...");
              final response = await http
                  .post(
                    Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
                    headers: {
                      'Authorization': 'Bearer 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',
                      'Content-Type': 'application/json',
                    },
                    body: jsonEncode({
                      'model': modelo,
                      'messages': finalMsgs,
                      'temperature': 0.7,
                      'max_tokens': 2048,
                    }),
                  )
                  .timeout(const Duration(seconds: 45));

              if (response.statusCode == 200) {
                final data = jsonDecode(response.body);
                respuestaBruta = data['choices'][0]['message']['content'] ?? '';
                break;
              } else if (response.statusCode == 429) {
                debugPrint("⏳ Groq 429. Esperando 10s...");
                await Future.delayed(const Duration(seconds: 10));
              } else {
                break;
              }
            } catch (e) {
              debugPrint("⚠️ Groq $modelo error: $e");
              break;
            }
          }
          if (respuestaBruta.isNotEmpty) break;
        }
      }

      if (respuestaBruta.isEmpty) {
        _agregarMensaje('boshop', 'Estoy saturado de consultas. Intenta de nuevo en unos segundos.');
        setState(() => _pensando = false);
        return;
      }

      RegExp regexRespuesta = RegExp(
        r'\[RESPUESTA\](.*?)\[MEMORIA\]',
        dotAll: true,
      );
      RegExp regexMemoria = RegExp(r'\[MEMORIA\](.*)', dotAll: true);

      var matchRespuesta = regexRespuesta.firstMatch(respuestaBruta);
      var matchMemoria = regexMemoria.firstMatch(respuestaBruta);

      if (matchRespuesta != null && matchMemoria != null) {
        String textoParaElAdmin =
            matchRespuesta.group(1)?.trim() ?? 'Memoria actualizada.';
        String nuevaMemoriaDescargada = matchMemoria.group(1)?.trim() ?? '';

        await FirebaseFirestore.instance
            .collection('configuracion_app')
            .doc('boshop')
            .set({
              'instrucciones_extra': nuevaMemoriaDescargada,
            }, SetOptions(merge: true));

        _memoriaActualBoShop = nuevaMemoriaDescargada;
        _agregarMensaje('boshop', textoParaElAdmin);
      } else {
        _agregarMensaje(
          'boshop',
          'Entendí, pero hubo un error guardando el formato en mi base de datos.',
        );
      }
    } catch (e) {
      _agregarMensaje('boshop', 'Falló la conexión. Error: $e');
    }
    setState(() => _pensando = false);
  }

  void _bajarScroll() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        appBar: AppBar(
          title: const Text(
            'Cerebro BoShop 🧠',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
          backgroundColor: const Color(0xFF020617),
          iconTheme: const IconThemeData(color: Colors.white),
          bottom: const TabBar(
            indicatorColor: Colors.greenAccent,
            labelColor: Colors.greenAccent,
            unselectedLabelColor: Colors.white54,
            tabs: [
              Tab(icon: Icon(Icons.chat_rounded), text: 'Novedades (Semana)'),
              Tab(icon: Icon(Icons.fingerprint_rounded), text: 'ADN Principal'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  color: _colorPrimario.withValues(alpha: 0.2),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.calendar_month,
                        color: Colors.greenAccent,
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Dile a la IA quién está de turno esta semana, qué productos se agotaron o qué recomendar.',
                          style: TextStyle(
                            color: Colors.greenAccent,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(20),
                    itemCount: _mensajes.length + 1,
                    itemBuilder: (context, index) {
                      if (index == _mensajes.length) {
                        if (!_pensando) return const SizedBox();
                        return const Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: EdgeInsets.only(bottom: 20),
                            child: Text(
                              'BoShop actualizando memoria...',
                              style: TextStyle(
                                color: Colors.white54,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ).animate().fadeIn();
                      }
                      var msg = _mensajes[index];
                      bool esAdmin = msg['emisor'] == 'admin';
                      return Align(
                        alignment: esAdmin
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: EdgeInsets.only(
                            bottom: 15,
                            left: esAdmin ? 50 : 0,
                            right: esAdmin ? 0 : 50,
                          ),
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: esAdmin
                                ? _colorPrimario
                                : const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(15),
                            border: esAdmin
                                ? null
                                : Border.all(color: Colors.white12),
                          ),
                          child: Text(
                            msg['texto'],
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ).animate().fadeIn().slideY(begin: 0.1, end: 0);
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 10,
                  ),
                  color: const Color(0xFF020617),
                  child: SafeArea(
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _chatCtrl,
                            style: const TextStyle(color: Colors.white),
                            textCapitalization: TextCapitalization.sentences,
                            maxLines: null,
                            decoration: InputDecoration(
                              hintText:
                                  'Ej: Esta semana Nabor está en charcutería...',
                              hintStyle: const TextStyle(color: Colors.white30),
                              filled: true,
                              fillColor: const Color(0xFF1E293B),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 15,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(25),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        InkWell(
                          onTap: _enviarInstruccionAdmin,
                          child: Container(
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: _colorSecundario,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Personalidad y Modelo de Trabajo',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Edita este texto para definir cómo se comporta BoShop, qué es CECOSESOLA y cómo funcionan los puestos fijos.',
                    style: TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: TextField(
                        controller: _adnCtrl,
                        maxLines: null,
                        expands: true,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          height: 1.5,
                        ),
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.all(20),
                          border: InputBorder.none,
                          hintText: 'Escribe el ADN de BoShop aquí...',
                          hintStyle: TextStyle(color: Colors.white24),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _colorPrimario,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      onPressed: _guardandoADN ? null : _guardarADN,
                      icon: _guardandoADN
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.save_rounded),
                      label: Text(
                        _guardandoADN
                            ? 'GUARDANDO...'
                            : 'GUARDAR ADN DE BOSHOP',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
