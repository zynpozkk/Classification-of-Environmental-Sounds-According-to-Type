
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'recording_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature will be connected in the next step.'),
        backgroundColor: AppColors.surfaceLight,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 20,
              ),
              children: [
                _buildHeader(),
                const SizedBox(height: 42),
                _buildIntro(),
                const SizedBox(height: 30),
                _buildListeningCard(),
                const SizedBox(height: 20),
                _buildQuickActions(),
                const SizedBox(height: 36),
                _buildCategorySection(),
                const SizedBox(height: 32),
                Center(
                  child: Text(
                    'POWERED BY AI  •  MADE TO LISTEN',
                    style: TextStyle(
                      color: AppColors.muted.withValues(alpha: 0.55),
                      letterSpacing: 2,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.graphic_eq_rounded,
            color: AppColors.mint,
            size: 27,
          ),
        ),
        const SizedBox(width: 12),
        const Text(
          'sonora.',
          style: TextStyle(
            color: AppColors.white,
            fontSize: 27,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.2,
          ),
        ),
        const Spacer(),
        IconButton(
          tooltip: 'Prediction history',
          onPressed: () => _showComingSoon('History'),
          icon: const Icon(
            Icons.history_rounded,
            color: AppColors.white,
            size: 27,
          ),
        ),
      ],
    );
  }

  Widget _buildIntro() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'SOUND INTELLIGENCE',
          style: TextStyle(
            color: AppColors.mint,
            fontSize: 11,
            letterSpacing: 2.4,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Every sound\ntells a story.',
          style: TextStyle(
            color: AppColors.white,
            fontSize: 37,
            height: 1.12,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.4,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Discover what is happening around you '
          'with intelligent sound recognition.',
          style: TextStyle(
            color: AppColors.muted,
            fontSize: 15,
            height: 1.6,
          ),
        ),
      ],
    );
  }

  Widget _buildListeningCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: AppColors.lavender.withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.mint,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'READY TO LISTEN',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 10,
                  letterSpacing: 1.7,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.lavender,
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 24),

          SizedBox(
            height: 112,
            width: double.infinity,
            child: AnimatedBuilder(
              animation: _waveController,
              builder: (context, child) {
                return CustomPaint(
                  painter: _WaveformPainter(
                    progress: _waveController.value,
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.mint.withValues(alpha: 0.25),
                width: 2,
              ),
            ),
            child: Material(
              color: AppColors.mint,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                    builder: (context) => const RecordingScreen(),
                    ),
                  );
                },
                customBorder: const CircleBorder(),
                child: const SizedBox(
                  width: 88,
                  height: 88,
                  child: Icon(
                    Icons.mic_rounded,
                    size: 39,
                    color: AppColors.background,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 18),
          const Text(
            'Start listening',
            style: TextStyle(
              color: AppColors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tap the microphone to recognize a sound',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _ActionCard(
            icon: Icons.upload_file_rounded,
            label: 'Upload audio',
            color: AppColors.mint,
            onTap: () => _showComingSoon('Audio upload'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionCard(
            icon: Icons.history_rounded,
            label: 'History',
            color: AppColors.lavender,
            onTap: () => _showComingSoon('History'),
          ),
        ),
      ],
    );
  }

  Widget _buildCategorySection() {
    const categories = [
      _SoundCategory('Traffic', Icons.directions_car_rounded),
      _SoundCategory('Siren', Icons.emergency_rounded),
      _SoundCategory('Horn', Icons.campaign_rounded),
      _SoundCategory('Construction', Icons.construction_rounded),
      _SoundCategory('Human', Icons.people_alt_rounded),
      _SoundCategory('Glass break', Icons.broken_image_rounded),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'SOUNDS WE RECOGNIZE',
          style: TextStyle(
            color: AppColors.muted,
            letterSpacing: 1.6,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 17),
        LayoutBuilder(
          builder: (context, constraints) {
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: categories.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: constraints.maxWidth < 350 ? 2 : 3,
                crossAxisSpacing: 11,
                mainAxisSpacing: 11,
                childAspectRatio: 1.16,
              ),
              itemBuilder: (context, index) {
                final item = categories[index];
                return Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.05),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        item.icon,
                        color: index == 1 || index == 5
                            ? AppColors.coral
                            : AppColors.mint,
                        size: 28,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        item.name,
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _SoundCategory {
  final String name;
  final IconData icon;

  const _SoundCategory(this.name, this.icon);
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceLight,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        borderRadius: BorderRadius.circular(19),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 19,
            horizontal: 12,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 21),
              const SizedBox(width: 9),
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final double progress;

  _WaveformPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    const bars = 43;
    final spacing = size.width / bars;
    final centerY = size.height / 2;

    for (var i = 0; i < bars; i++) {
      final x = (i + 0.5) * spacing;
      final normalized = i / (bars - 1);
      final envelope = math.pow(
        math.sin(normalized * math.pi),
        1.3,
      ).toDouble();

      final oscillation = math.sin(
        i * 0.83 + progress * math.pi * 2,
      ).abs();

      final height = 7 + envelope * (24 + 68 * oscillation);
      final paint = Paint()
        ..color = i % 5 == 0
            ? AppColors.lavender
            : AppColors.mint.withValues(
                alpha: 0.55 + 0.45 * oscillation,
              )
        ..strokeCap = StrokeCap.round
        ..strokeWidth = math.max(2.5, spacing * 0.46);

      canvas.drawLine(
        Offset(x, centerY - height / 2),
        Offset(x, centerY + height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
