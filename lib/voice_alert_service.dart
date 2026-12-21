import 'dart:io';
import 'database_helper.dart';

import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';

class VoiceAlertService {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  final Map<String, String> _recordings = {};
  bool _isLoaded = false;

  String? _recordingPath;
  String? _activeAlertType;

  bool get isRecording => _recordingPath != null;

  bool hasRecording(String alertType) {
    return _recordings.containsKey(alertType);
  }
  // CHARGER LES MESSAGES VOCAUX DEPUIS SQLITE
Future<void> loadVoiceAlerts() async {
  if (_isLoaded) return;

  final voiceAlerts = await _databaseHelper.getVoiceAlerts();

  for (final alert in voiceAlerts) {
    final alertType = alert['alert_type'] as String;
    final filePath = alert['file_path'] as String;

    if (await File(filePath).exists()) {
      _recordings[alertType] = filePath;
    }
  }

  _isLoaded = true;
}

  Future<void> startRecording(String alertType) async {
    if (await _recorder.isRecording()) {
      throw Exception('Un enregistrement est déjà en cours.');
    }

    final hasPermission = await _recorder.hasPermission();

    if (!hasPermission) {
      throw Exception('Permission microphone refusée.');
    }

    final directory = await getApplicationDocumentsDirectory();

    final filePath =
        '${directory.path}/voice_${alertType}_${DateTime.now().millisecondsSinceEpoch}.m4a';

    const config = RecordConfig(
      encoder: AudioEncoder.aacLc,
      bitRate: 128000,
      sampleRate: 44100,
    );

    await _recorder.start(config, path: filePath);

    _recordingPath = filePath;
    _activeAlertType = alertType;
  }

  Future<String?> stopRecording() async {
    final path = await _recorder.stop();

    if (path != null && _activeAlertType != null) {
      final alertType = _activeAlertType!;

      _recordings[alertType] = path;

      await _databaseHelper.saveVoiceAlert(
        alertType: alertType,
        filePath: path,
      );
    }

    _recordingPath = null;
    _activeAlertType = null;

    return path;
  }

  Future<void> playRecording(String alertType) async {
    final path = _recordings[alertType];

    if (path == null || !await File(path).exists()) {
      throw Exception('Aucun message enregistré pour cette alerte.');
    }

    await _player.stop();
    await _player.play(DeviceFileSource(path));
  }

  Future<void> dispose() async {
    await _recorder.dispose();
    await _player.dispose();
  }
}
