
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ResultScreen extends StatelessWidget {
  final Map<String, dynamic> prediction;
  final bool fromRecording;

  const ResultScreen({
    super.key,
    required this.prediction,
    this.fromRecording = false,
  });

  void _recordAnotherSound(BuildContext context) {
    if (fromRecording) {
      // Return to the existing recording screen.
      Navigator.of(context).pop();
    } else {
      // Uploaded audio came from Home.
      // Replace the result with a new recording screen.
      Navigator.of(context).pushReplacementNamed('/record');
    }
  }

  void _goHome(BuildContext context) {
    Navigator.of(context).popUntil(
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final label = prediction['label']?.toString() ?? 'unknown';
    final labelTr = prediction['label_tr']?.toString() ?? label;

    final confidence = prediction['confidence'] is num
        ? ((prediction['confidence'] as num).toDouble())
            .clamp(0.0, 1.0)
        : 0.0;

    final isUncertain = prediction['is_uncertain'] == true;
    final hasAlert = prediction['alert'] == true;
    final alertType = prediction['alert_type']?.toString() ?? '';

    final processingMs = prediction['processing_ms'];

    final accent = hasAlert
        ? AppColors.coral
        : isUncertain
            ? AppColors.lavender
            : AppColors.mint;

    final icon = isUncertain
        ? Icons.help_outline_rounded
        : switch (label) {
            'trafik' => Icons.directions_car_rounded,
            'siren' => Icons.emergency_rounded,
            'korna' => Icons.campaign_rounded,
            'insaat' => Icons.construction_rounded,
            'insan' => Icons.people_rounded,
            'cam_kirilmasi' => Icons.shield_outlined,
            _ => Icons.graphic_eq_rounded,
          };

    final title = isUncertain ? 'Uncertain sound' : labelTr;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Analysis result'),
      ),
      body: AuroraBackdrop(
        child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Center(
                  child: Text(
                    'SONORA SOUND INTELLIGENCE',
                    style: TextStyle(
                      color: AppColors.mint,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2.0,
                    ),
                  ),
                ),
                const SizedBox(height: 25),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 32,
                  ),
                  decoration: BoxDecoration(
                    gradient: AppGradients.panel,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.40),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.11),
                        blurRadius: 35,
                        offset: const Offset(0, 15),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          icon,
                          color: accent,
                          size: 46,
                        ),
                      ),
                      const SizedBox(height: 22),

                      Text(
                        isUncertain
                            ? 'RESULT UNCERTAIN'
                            : hasAlert
                                ? 'IMPORTANT SOUND DETECTED'
                                : 'SOUND RECOGNIZED',
                        style: TextStyle(
                          color: accent,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.6,
                        ),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 29,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      const SizedBox(height: 30),

                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: confidence),
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) {
                          return SizedBox(
                            width: 160,
                            height: 160,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox.expand(
                                  child: CircularProgressIndicator(
                                    value: value,
                                    strokeWidth: 12,
                                    strokeCap: StrokeCap.round,
                                    backgroundColor:
                                        AppColors.surfaceLight,
                                    color: accent,
                                  ),
                                ),
                                Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '${(value * 100).toStringAsFixed(1)}%',
                                      style: const TextStyle(
                                        color: AppColors.white,
                                        fontSize: 32,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const Text(
                                      'MODEL CONFIDENCE',
                                      style: TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 10,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 25),

                      Text(
                        isUncertain
                            ? 'SONORA could not confidently recognize '
                              'this sound. Try recording again.'
                            : 'This is the most likely sound category '
                              'identified by the AI model.',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                          height: 1.6,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                if (hasAlert && !isUncertain) ...[
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(19),
                    decoration: BoxDecoration(
                      color: AppColors.coral.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.coral.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.notifications_active_rounded,
                          color: AppColors.coral,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Sound alert',
                                style: TextStyle(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                alertType == 'siren'
                                    ? 'Possible siren detected. '
                                      'Please be aware of your surroundings.'
                                    : 'Possible glass-breaking sound '
                                      'detected. Please check your surroundings.',
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                if (processingMs is num) ...[
                  const SizedBox(height: 18),
                  Center(
                    child: Text(
                      'Server processing: '
                      '${processingMs.toStringAsFixed(0)} ms',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 28),

                // Start another recording without stacking result screens.
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _recordAnotherSound(context),
                    icon: const Icon(Icons.mic_rounded),
                    label: const Text('Record another sound'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.mint,
                      foregroundColor: AppColors.background,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _goHome(context),
                    icon: const Icon(Icons.home_rounded),
                    label: const Text('Back to Home'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.white,
                      side: const BorderSide(
                        color: AppColors.lavender,
                        width: 1.2,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                const Center(
                  child: Text(
                    'AI predictions are estimates, '
                    'not emergency confirmations.',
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
        ),
      ),
      ),
    );
  }
}
