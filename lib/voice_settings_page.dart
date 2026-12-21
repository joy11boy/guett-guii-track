import 'package:flutter/material.dart';

import 'voice_alert_service.dart';

class VoiceSettingsPage extends StatefulWidget {
  final VoiceAlertService voiceService;

  const VoiceSettingsPage({super.key, required this.voiceService});

  @override
  State<VoiceSettingsPage> createState() => _VoiceSettingsPageState();
}

class _VoiceSettingsPageState extends State<VoiceSettingsPage> {
  bool isRecording = false;
  String? activeType;
  String? errorMessage;

  final List<Map<String, String>> alertTypes = [
    {
      'id': 'sortie_zone',
      'title': 'Sortie de zone',
      'description': 'Lorsque votre animal quitte sa zone autorisée.',
    },
    {
      'id': 'retour_zone',
      'title': 'Retour dans la zone',
      'description': 'Lorsque votre animal revient dans sa zone.',
    },
    {
      'id': 'batterie_faible',
      'title': 'Batterie faible',
      'description': 'Lorsque la batterie devient faible.',
    },
  ];

  @override
  void initState() {
    super.initState();
    loadSavedRecordings();
  }

  Future<void> loadSavedRecordings() async {
    try {
      await widget.voiceService.loadVoiceAlerts();

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          errorMessage = e.toString();
        });
      }
    }
  }

  Future<void> startRecording(String type) async {
    try {
      await widget.voiceService.startRecording(type);

      setState(() {
        isRecording = true;
        activeType = type;
        errorMessage = null;
      });
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
      });
    }
  }

  Future<void> stopRecording() async {
    try {
      await widget.voiceService.stopRecording();

      setState(() {
        isRecording = false;
        activeType = null;
      });
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
      });
    }
  }

  Future<void> playRecording(String type) async {
    try {
      await widget.voiceService.playRecording(type);
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF16803C);
    const darkGreen = Color(0xFF14532D);
    const background = Color(0xFFF4F8F5);
    const cardColor = Colors.white;
    const muted = Color(0xFF718078);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Alertes vocales',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: darkGreen,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: Opacity(
                  opacity: 0.50,
                  child: Image.asset(
                    'assets/images/logo.png',
                    width: 450,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),

          ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Personnalisation des messages vocaux',
                style: TextStyle(
                  color: green,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),

              const Text(
                'Enregistrez vos propres messages en wolof pour chaque événement.',
                style: TextStyle(color: muted),
              ),
              const SizedBox(height: 25),

              if (errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: Text(
                    errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),

              ...alertTypes.map((alert) {
                final type = alert['id']!;
                final isActive = activeType == type;

                return Card(
                  color: cardColor,
                  elevation: 2,
                  margin: const EdgeInsets.only(bottom: 15),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          alert['title']!,
                          style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),

                        Text(
                          alert['description']!,
                          style: const TextStyle(color: muted),
                        ),
                        const SizedBox(height: 16),

                        if (isActive)
                          ElevatedButton.icon(
                            onPressed: stopRecording,
                            icon: const Icon(Icons.stop),
                            label: const Text('Arrêter'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                            ),
                          )
                        else
                          ElevatedButton.icon(
                            onPressed: isRecording
                                ? null
                                : () => startRecording(type),
                            icon: const Icon(Icons.mic),
                            label: const Text('Enregistrer'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: green,
                              foregroundColor: Colors.white,
                            ),
                          ),

                        const SizedBox(height: 8),

                        OutlinedButton.icon(
                          onPressed: widget.voiceService.hasRecording(type)
                              ? () => playRecording(type)
                              : null,
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Écouter'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: green,
                            side: const BorderSide(color: green),
                          ),
                        ),

                        if (widget.voiceService.hasRecording(type))
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Text(
                              '✓ Message enregistré',
                              style: TextStyle(color: green),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }
}
