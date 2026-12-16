import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// A saved CNN prediction. The original WAV audio is never stored here.
class PredictionHistoryEntry {
  final String id;
  final DateTime createdAt;
  final String source;
  final Map<String, dynamic> prediction;

  const PredictionHistoryEntry({
    required this.id,
    required this.createdAt,
    required this.source,
    required this.prediction,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'created_at': createdAt.toIso8601String(),
        'source': source,
        'prediction': prediction,
      };

  factory PredictionHistoryEntry.fromJson(Map<String, dynamic> json) {
    return PredictionHistoryEntry(
      id: json['id'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      source: json['source'] as String,
      prediction: Map<String, dynamic>.from(json['prediction'] as Map),
    );
  }
}

class HistoryService {
  static const String _storageKey = 'sonora_prediction_history_v1';
  static const int _maxEntries = 100;

  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  Future<List<PredictionHistoryEntry>> getHistory() async {
    final stored = await _preferences.getString(_storageKey);
    if (stored == null || stored.isEmpty) return [];

    final decoded = jsonDecode(stored);
    if (decoded is! List) return [];

    final entries = <PredictionHistoryEntry>[];
    for (final value in decoded) {
      if (value is! Map) continue;
      try {
        entries.add(
          PredictionHistoryEntry.fromJson(
            Map<String, dynamic>.from(value),
          ),
        );
      } catch (_) {
        // Skip an invalid entry without losing the rest of the history.
      }
    }
    return entries;
  }

  Future<void> savePrediction(
    Map<String, dynamic> prediction, {
    required String source,
  }) async {
    final entries = await getHistory();
    final now = DateTime.now();
    entries.insert(
      0,
      PredictionHistoryEntry(
        id: now.microsecondsSinceEpoch.toString(),
        createdAt: now,
        source: source,
        prediction: Map<String, dynamic>.from(prediction),
      ),
    );

    await _preferences.setString(
      _storageKey,
      jsonEncode(
        entries.take(_maxEntries).map((entry) => entry.toJson()).toList(),
      ),
    );
  }

  Future<void> clearHistory() => _preferences.remove(_storageKey);
}
