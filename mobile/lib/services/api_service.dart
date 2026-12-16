import 'dart:convert';

import 'package:cross_file/cross_file.dart';
import 'package:http/http.dart' as http;
import 'dart:typed_data';

class ApiService {
  // Chrome preview and FastAPI running on the same computer.
  static const String baseUrl = 'http://127.0.0.1:8000';

  
  Future<Map<String, dynamic>> predict(String audioPath) async {
    final audio = XFile(audioPath);
    final bytes = await audio.readAsBytes();

    return predictBytes(
      bytes,
      filename: 'sonora_recording.wav',
    );
  }

  Future<Map<String, dynamic>> predictBytes(
    Uint8List bytes, {
    String filename = 'uploaded_audio.wav',
  }) async {
    if (bytes.isEmpty) {
      throw Exception('The audio file is empty.');
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/predict/'),
    );

    request.files.add(
      http.MultipartFile.fromBytes(
        'audio',
        bytes,
        filename: filename,
      ),
    );

    final streamedResponse = await request.send().timeout(
      const Duration(seconds: 36),
    );

    final response = await http.Response.fromStream(streamedResponse);

    Map<String, dynamic> data;

    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw Exception('Invalid response from the server.');
    }

    if (response.statusCode != 200) {
      final detail = data['detail'];
      throw Exception(
        detail is String ? detail : 'Audio analysis failed.',
      );
    }

    return data;
  }

}
