class PredictionResult {
  final String label;
  final double confidence;

  const PredictionResult({required this.label, required this.confidence});

  factory PredictionResult.fromJson(Map<String, dynamic> json) {
    return PredictionResult(
      label: json['label'] as String,
      confidence: (json['confidence'] as num).toDouble(),
    );
  }
}
