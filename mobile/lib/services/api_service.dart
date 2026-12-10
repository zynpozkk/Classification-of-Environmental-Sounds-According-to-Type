import '../models/prediction_result.dart';

class ApiService {
  final String baseUrl;

  ApiService({required this.baseUrl});

  Future<PredictionResult> predict(String audioPath) async {
    // TODO: Upload audio and parse the prediction response.
    throw UnimplementedError();
  }
}
