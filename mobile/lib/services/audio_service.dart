
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

class AudioService {
  final AudioRecorder _recorder = AudioRecorder();

  Future<void> startRecording() async {
    final permitted = await _recorder.hasPermission();

    if (!permitted) {
      throw Exception('Microphone permission was denied.');
    }

    final supported =
        await _recorder.isEncoderSupported(AudioEncoder.wav);

    if (!supported) {
      throw Exception('WAV recording is not supported on this device.');
    }

    String outputPath = 'sonora_recording.wav';

    if (!kIsWeb) {
      final directory = await getTemporaryDirectory();
      outputPath = '${directory.path}/sonora_recording.wav';
    }

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 22050,
        numChannels: 1,
      ),
      path: outputPath,
    );
  }

  Future<String> stopRecording() async {
    final path = await _recorder.stop();

    if (path == null) {
      throw Exception('No audio recording was produced.');
    }

    return path;
  }

  Future<void> cancelRecording() async {
    await _recorder.cancel();
  }

  Future<void> dispose() async {
    await _recorder.dispose();
  }
}
