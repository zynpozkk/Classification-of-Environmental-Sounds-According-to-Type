import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/audio_service.dart';
import '../services/api_service.dart';
import 'result_screen.dart';
import '../services/history_service.dart';

enum CaptureState { idle, recording, complete }

class RecordingScreen extends StatefulWidget {
  const RecordingScreen({super.key});

  @override
  State<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends State<RecordingScreen>
    with SingleTickerProviderStateMixin {
  static const sampleDuration = Duration(seconds: 4);

  late final AnimationController _pulseController;
  Timer? _timer;

  CaptureState _captureState = CaptureState.idle;
  int _elapsedMilliseconds = 0;
  final AudioService _audioService = AudioService();
  String? _recordedAudioPath;
  bool _isBusy = false;

  double get _progress =>
      (_elapsedMilliseconds / sampleDuration.inMilliseconds)
          .clamp(0.0, 1.0);

  int get _remainingSeconds =>
      ((sampleDuration.inMilliseconds - _elapsedMilliseconds) / 1000)
          .ceil()
          .clamp(0, 4);

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    _audioService.dispose();
    super.dispose();
  }


  Future<void> _startPreview() async {
    if (_isBusy || _captureState == CaptureState.recording) {
      return;
    }

    _isBusy = true;
    _timer?.cancel();

    try {
      await _audioService.startRecording();

      if (!mounted) {
        await _audioService.cancelRecording();
        return;
      }

      setState(() {
        _captureState = CaptureState.recording;
        _elapsedMilliseconds = 0;
        _recordedAudioPath = null;
      });

      _timer = Timer.periodic(
        const Duration(milliseconds: 100),
        (timer) {
          if (!mounted) {
            timer.cancel();
            return;
          }

          final next = _elapsedMilliseconds + 100;

          if (next >= sampleDuration.inMilliseconds) {
            timer.cancel();
            setState(() {
              _elapsedMilliseconds = sampleDuration.inMilliseconds;
            });
            _stopPreview();
          } else {
            setState(() {
              _elapsedMilliseconds = next;
            });
          }
        },
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Recording failed: $error'),
        ),
      );
    } finally {
      _isBusy = false;
    }
  }


  Future<void> _goBack() async {
    if (_isBusy) return;

    // Stop microphone capture before leaving the recording screen.
    if (_captureState == CaptureState.recording) {
      _timer?.cancel();
      _isBusy = true;
      try {
        await _audioService.cancelRecording();
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not cancel recording: $error')),
        );
        return;
      } finally {
        _isBusy = false;
      }
    }

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  void _resetPreview() {
    _timer?.cancel();

    setState(() {
      _elapsedMilliseconds = 0;
      _captureState = CaptureState.idle;
      _recordedAudioPath = null;
    });
  }


  Future<void> _stopPreview() async {
    if (_isBusy || _captureState != CaptureState.recording) {
      return;
    }

    _isBusy = true;
    _timer?.cancel();

    try {
      final path = await _audioService.stopRecording();

      if (!mounted) return;

      setState(() {
        _recordedAudioPath = path;
        _captureState = CaptureState.complete;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Audio recorded successfully!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _recordedAudioPath = null;
        _captureState = CaptureState.idle;
        _elapsedMilliseconds = 0;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save recording: $error'),
        ),
      );
    } finally {
      _isBusy = false;
    }
  }



  Future<void> _showIntegrationMessage() async {
    final path = _recordedAudioPath;

    if (path == null || _isBusy) {
      return;
    }

    setState(() => _isBusy = true);

    try {
      final prediction = await ApiService().predict(path);

      if (!mounted) return;

      // Save only the result, not the recorded audio.
      try {
        await HistoryService().savePrediction(
          prediction,
          source: 'microphone',
        );
      } catch (error) {
        debugPrint('SONORA: Could not save recording history: $error');
      }

      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            prediction: prediction,
            fromRecording: true,
          ),
        ),
      );

      if (mounted) {
        _resetPreview();
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Analysis error: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }


  String get _statusText {
    switch (_captureState) {
      case CaptureState.idle:
        return 'Ready to record';
      case CaptureState.recording:
        return 'Recording your sound';
      case CaptureState.complete:
        return 'Recording complete';
    }
  }

  String get _description {
    switch (_captureState) {
      case CaptureState.idle:
        return 'Tap the microphone to capture four seconds of audio.';
      case CaptureState.recording:
        return 'Stay close to the sound you want SONORA to recognize.';
      case CaptureState.complete:
        return 'Your WAV audio is ready for AI analysis.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRecording = _captureState == CaptureState.recording;
    final isComplete = _captureState == CaptureState.complete;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: _isBusy ? null : _goBack,
        ),
        title: const Text(
          'Sound capture',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: AuroraBackdrop(
        child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
              children: [
                const Center(
                  child: Text(
                    'SONORA LISTENING STUDIO',
                    style: TextStyle(
                      color: AppColors.mint,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2.1,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Capture a moment.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 32,
                    height: 1.18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Four seconds are all it takes to '
                  'explore a sound.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 14,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 36),

                Container(
                  padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
                  decoration: BoxDecoration(
                    gradient: AppGradients.panel,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: AppColors.lavender.withValues(alpha: 0.38),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.lavender.withValues(alpha: 0.11),
                        blurRadius: 35,
                        offset: const Offset(0, 15),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            isRecording
                                ? Icons.fiber_manual_record_rounded
                                : Icons.graphic_eq_rounded,
                            color: isRecording
                                ? AppColors.coral
                                : AppColors.mint,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isRecording
                                ? 'CAPTURE PREVIEW'
                                : 'SOUND STUDIO',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                              letterSpacing: 1.6,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          const Icon(
                            Icons.auto_awesome_rounded,
                            size: 20,
                            color: AppColors.lavender,
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, child) {
                          return CustomPaint(
                            painter: _PulseRingPainter(
                              progress: _pulseController.value,
                              active: isRecording,
                            ),
                            child: SizedBox(
                              width: 230,
                              height: 230,
                              child: Center(
                                child: Material(
                                  color: isRecording
                                      ? AppColors.coral
                                      : AppColors.mint,
                                  shape: const CircleBorder(),
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: isRecording
                                        ? _stopPreview
                                        : _startPreview,
                                    child: SizedBox(
                                      width: 98,
                                      height: 98,
                                      child: Icon(
                                        isRecording
                                            ? Icons.stop_rounded
                                            : Icons.mic_rounded,
                                        color: AppColors.background,
                                        size: 44,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 12),

                      Text(
                        '00:${_remainingSeconds.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 39,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                          fontFeatures: [
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: LinearProgressIndicator(
                          value: isComplete ? 1 : _progress,
                          minHeight: 7,
                          backgroundColor: AppColors.surfaceLight,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isRecording
                                ? AppColors.coral
                                : AppColors.mint,
                          ),
                        ),
                      ),

                      const SizedBox(height: 26),

                      Text(
                        _statusText,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        _description,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                if (isComplete) ...[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _showIntegrationMessage,
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: const Text('Analyze sound'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.mint,
                        foregroundColor: AppColors.background,
                        padding: const EdgeInsets.symmetric(
                          vertical: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: _resetPreview,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Try again'),
                  ),
                ] else ...[
                  Center(
                    child: Text(
                      isRecording
                          ? 'Tap the microphone to stop the preview'
                          : 'Tap the microphone to begin',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 22),

                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.muted,
                      size: 16,
                    ),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Your recording is processed only when you choose to analyze it',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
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

class _PulseRingPainter extends CustomPainter {
  final double progress;
  final bool active;

  _PulseRingPainter({
    required this.progress,
    required this.active,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(
      size.width / 2,
      size.height / 2,
    );

    for (var i = 0; i < 3; i++) {
      final phase = (progress + i / 3) % 1.0;
      final radius = 63 + phase * 49;
      final opacity = active
          ? (1 - phase) * 0.48
          : 0.12 + 0.08 * math.sin(progress * math.pi * 2).abs();

      final paint = Paint()
        ..color = (active ? AppColors.coral : AppColors.mint)
            .withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = active ? 2.5 : 1.5;

      canvas.drawCircle(center, radius, paint);
    }

    final glowPaint = Paint()
      ..color = (active ? AppColors.coral : AppColors.mint)
          .withValues(alpha: 0.055)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, 62, glowPaint);
  }

  @override
  bool shouldRepaint(covariant _PulseRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.active != active;
  }
}
