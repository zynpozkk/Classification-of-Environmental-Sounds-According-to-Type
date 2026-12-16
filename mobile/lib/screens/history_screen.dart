import 'package:flutter/material.dart';

import '../services/history_service.dart';
import '../theme/app_theme.dart';
import 'result_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final HistoryService _historyService = HistoryService();
  late Future<List<PredictionHistoryEntry>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _historyFuture = _historyService.getHistory();
  }

  void _reloadHistory() {
    setState(() {
      _historyFuture = _historyService.getHistory();
    });
  }

  Future<void> _clearHistory() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Clear your history?',
          style: TextStyle(color: AppColors.white),
        ),
        content: const Text(
          'All saved predictions will be deleted from this device. '
          'This cannot be undone.',
          style: TextStyle(color: AppColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Clear history',
              style: TextStyle(color: AppColors.coral),
            ),
          ),
        ],
      ),
    );

    if (shouldClear != true || !mounted) return;

    try {
      await _historyService.clearHistory();
      if (!mounted) return;
      _reloadHistory();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Prediction history cleared.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not clear history: $error')),
      );
    }
  }

  Future<void> _openPrediction(PredictionHistoryEntry entry) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ResultScreen(prediction: entry.prediction),
      ),
    );
    if (mounted) _reloadHistory();
  }

  String _dateLabel(DateTime timestamp) {
    final date = timestamp.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateOnly = DateTime(date.year, date.month, date.day);
    final daysAgo = today.difference(dateOnly).inDays;

    final dayText = switch (daysAgo) {
      0 => 'Today',
      1 => 'Yesterday',
      _ => '${date.day.toString().padLeft(2, '0')}.'
          '${date.month.toString().padLeft(2, '0')}.${date.year}',
    };
    final time = '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
    return '$dayText  •  $time';
  }

  IconData _soundIcon(String label) => switch (label) {
        'trafik' => Icons.directions_car_rounded,
        'siren' => Icons.emergency_rounded,
        'korna' => Icons.campaign_rounded,
        'insaat' => Icons.construction_rounded,
        'insan' => Icons.people_alt_rounded,
        'cam_kirilmasi' => Icons.shield_outlined,
        _ => Icons.graphic_eq_rounded,
      };

  Widget _buildHistoryCard(PredictionHistoryEntry entry) {
    final prediction = entry.prediction;
    final label = prediction['label']?.toString() ?? 'unknown';
    final isUncertain = prediction['is_uncertain'] == true;
    final isAlert = prediction['alert'] == true && !isUncertain;
    final displayName = isUncertain
        ? 'Uncertain sound'
        : (prediction['label_tr']?.toString() ?? label);
    final confidence = prediction['confidence'] is num
        ? (prediction['confidence'] as num).toDouble().clamp(0.0, 1.0)
        : 0.0;
    final accent = isAlert
        ? AppColors.coral
        : isUncertain
            ? AppColors.lavender
            : AppColors.mint;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _openPrediction(entry),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Icon(_soundIcon(label), color: accent, size: 26),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _dateLabel(entry.createdAt),
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        entry.source == 'microphone'
                            ? 'Microphone recording'
                            : 'Uploaded WAV',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${(confidence * 100).toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: accent,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (isAlert) ...[
                      const SizedBox(height: 5),
                      const Text(
                        'ALERT',
                        style: TextStyle(
                          color: AppColors.coral,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 350),
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.history_rounded,
                  size: 52,
                  color: AppColors.lavender,
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Your story starts here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Analyze a sound using the microphone or upload a WAV file. '
                'Your predictions will appear here automatically.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.muted,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Sound history'),
        actions: [
          IconButton(
            tooltip: 'Refresh history',
            onPressed: _reloadHistory,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Clear history',
            onPressed: _clearHistory,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: AuroraBackdrop(
        child: SafeArea(
        child: FutureBuilder<List<PredictionHistoryEntry>>(
          future: _historyFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.mint),
              );
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Could not load your history.',
                        style: TextStyle(color: AppColors.white),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: _reloadHistory,
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final entries = snapshot.data ?? [];
            if (entries.isEmpty) return _buildEmptyState();

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                  children: [
                    const Text(
                      'YOUR SOUND JOURNEY',
                      style: TextStyle(
                        color: AppColors.mint,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2.0,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Every sound tells a story.',
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${entries.length} saved prediction${entries.length == 1 ? '' : 's'}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 24),
                    for (final entry in entries) _buildHistoryCard(entry),
                    const SizedBox(height: 14),
                    const Center(
                      child: Text(
                        'Only prediction details are saved, not audio files.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      ),
    );
  }
}
