import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class NoiseRecorderScreen extends StatefulWidget {
  const NoiseRecorderScreen({super.key});

  @override
  State<NoiseRecorderScreen> createState() => _NoiseRecorderScreenState();
}

class _NoiseRecorderScreenState extends State<NoiseRecorderScreen> {
  final recorder = FlutterSoundRecorder();
  final player = FlutterSoundPlayer();

  bool isRecording = false;
  bool isRecorded = false;
  bool isPlaying = false;
  String? filePath;
  int countdown = 30;
  Timer? countdownTimer;
  bool _isUploading = false;

  List<String> selectedTags = [];
  bool hasEvent = false;
  String? _infoMessage;
  final ScrollController _scrollController = ScrollController();

  final List<String> availableTags = [
    'Zona industria',
    'Zona comercial',
    'Zona escolar',
    'Zona residencial',
    'Zona recreativa (plaza, cancha deportiva, etc.)',
    'Zona de servicios (Hospital, comisaría, etc.)',
    'Zona rural',
    'Avenida principal',
    'Aeropuerto',
  ];

  @override
  void initState() {
    super.initState();
    _initAudio();
  }

  Future<void> _initAudio() async {
    await Permission.microphone.request();
    await Permission.storage.request();
    await recorder.openRecorder();
    await player.openPlayer();
  }

  Future<void> _startRecording() async {
    final dir = await getApplicationDocumentsDirectory();
    filePath = '${dir.path}/recording_${DateTime.now().millisecondsSinceEpoch}.aac';

    await recorder.startRecorder(
      toFile: filePath,
      codec: Codec.aacADTS,
    );

    setState(() {
      isRecording = true;
      countdown = 30;
    });

    countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        countdown--;
        if (countdown == 0) {
          timer.cancel();
          _stopRecording();
        }
      });
    });
  }

  Future<void> _stopRecording() async {
    await recorder.stopRecorder();
    final file = File(filePath!);
    final exists = await file.exists();

    setState(() {
      isRecording = false;
      isRecorded = exists;
    });

    if (!exists) {
      _showTemporaryMessage('⚠️ La grabación no se guardó correctamente');
    }
  }

  Future<void> _togglePlayback() async {
    if (isPlaying) {
      await player.stopPlayer();
    } else {
      await player.startPlayer(
        fromURI: filePath,
        codec: Codec.aacADTS,
        whenFinished: () {
          setState(() => isPlaying = false);
        },
      );
    }

    setState(() => isPlaying = !isPlaying);
  }

  Future<void> _submitData() async {
    if (filePath == null) return;

    final file = File(filePath!);
    if (!await file.exists()) {
      _showTemporaryMessage('⚠️ Archivo de audio no encontrado');
      return;
    }

    setState(() => _isUploading = true);

    try {
      final position = await Geolocator.getCurrentPosition();
      final bytes = await file.readAsBytes();
      final base64Audio = base64Encode(bytes);

      final response = await http.post(
        Uri.parse("https://murmullo-1-production.up.railway.app/process_audio/"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"audio_base64": base64Audio}),
      );

      if (response.statusCode != 200) {
        throw Exception("Error del backend: ${response.body}");
      }

      final result = jsonDecode(response.body);
      final averageDb = result["average_db"];
      final peakDb = result["peak_db"];

      final user = FirebaseAuth.instance.currentUser;
      final email = user?.email ?? 'desconocido';

      await FirebaseFirestore.instance.collection('noise_records').add({
        'audio_base64': base64Audio,
        'timestamp': FieldValue.serverTimestamp(),
        'location': GeoPoint(position.latitude, position.longitude),
        'tags': selectedTags,
        'hasEvent': hasEvent,
        'codec': 'aac',
        'user_email': email,
        'average_db': averageDb,
        'peak_db': peakDb,
        'duration_sec': result["duration_sec"],
      });

      if (context.mounted) {
        setState(() => _isUploading = false);

        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Medición de ruido"),
            content: Text(
              "Nivel promedio: ${averageDb.toStringAsFixed(1)} dB\n"
                  "Nivel máximo: ${peakDb.toStringAsFixed(1)} dB",
            ),
            actions: [
              TextButton(
                child: const Text("OK"),
                onPressed: () {
                  Navigator.of(ctx).pop(); // Cierra el diálogo
                  Navigator.of(context).pop(); // Regresa a map_screen.dart
                },
              ),
            ],
          ),
        );
      }
    } catch (e) {
      print('❌ Error al procesar: $e');
      _showTemporaryMessage("❌ Error: $e");
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _showTemporaryMessage(String message) {
    setState(() {
      _infoMessage = message;
    });
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _infoMessage = null;
        });
      }
    });
  }

  @override
  void dispose() {
    countdownTimer?.cancel();
    recorder.closeRecorder();
    player.closePlayer();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Center(
          child: Text(
            'Grabar ruido',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        backgroundColor: Colors.green.shade600,
      ),
      body: Stack(
        children: [
          Scrollbar(
            thumbVisibility: true,
            controller: _scrollController,
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  if (_infoMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _infoMessage!,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  if (isRecording)
                    Center(
                      child: Text(
                        '🎙️ Grabando... ($countdown segundos restantes)',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                      ),
                    )
                  else if (isRecorded)
                    const Center(
                      child: Text(
                        '✅ Grabación completa',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                      ),
                    ),
                  const SizedBox(height: 10),
                  if (!isRecording && !isRecorded)
                    Center(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.mic),
                        label: const Text('Grabar ruido'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _startRecording,
                      ),
                    ),
                  const SizedBox(height: 10),
                  if (isRecorded)
                    Center(
                      child: ElevatedButton.icon(
                        icon: Icon(isPlaying ? Icons.stop : Icons.play_arrow),
                        label: Text(isPlaying ? 'Detener reproducción' : 'Reproducir grabación'),
                        onPressed: _togglePlayback,
                      ),
                    ),
                  const SizedBox(height: 20),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Características del entorno:'),
                  ),
                  ...availableTags.map((tag) => CheckboxListTile(
                    title: Text(tag),
                    value: selectedTags.contains(tag),
                    onChanged: (bool? value) {
                      setState(() {
                        if (value == true) {
                          selectedTags.add(tag);
                        } else {
                          selectedTags.remove(tag);
                        }
                      });
                    },
                  )),
                  const Divider(height: 30, thickness: 1.5, color: Colors.grey),
                  CheckboxListTile(
                    title: const Text('¿Evento inoportuno presente?'),
                    value: hasEvent,
                    onChanged: (value) {
                      setState(() {
                        hasEvent = value ?? false;
                      });
                    },
                  ),
                  const Padding(
                    padding: EdgeInsets.only(left: 16.0, right: 16.0, bottom: 8.0),
                    child: Text(
                      "Corresponde a un evento no usual que perturbe el ambiente como un concierto, mitin político, etc.",
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.black54,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.cloud_upload),
                      label: const Text('Enviar'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _submitData,
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
          if (_isUploading)
            Stack(
              children: [
                Opacity(
                  opacity: 0.6,
                  child: ModalBarrier(dismissible: false, color: Colors.black),
                ),
                const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: Colors.white),
                      SizedBox(height: 10),
                      Text(
                        "Procesando grabación...",
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
