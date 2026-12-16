import 'dart:math' as math;

import 'package:flutter/material.dart';

/// SONORA - Midnight Aurora design system.
/// Visual changes only: audio, API, routing and history logic are unchanged.
class AppColors {
  static const background = Color(0xFF0A1024);
  static const surface = Color(0xFF17213F);
  static const surfaceLight = Color(0xFF273359);
  static const mint = Color(0xFF79E9DA);
  static const lavender = Color(0xFFAF92FA);
  static const cyan = Color(0xFF75C9F7);
  static const coral = Color(0xFFFF7894);
  static const white = Color(0xFFF7FAFF);
  static const muted = Color(0xFFADB7D2);
}

class AppGradients {
  static const background = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0A1024), Color(0xFF151936), Color(0xFF080F21)],
    stops: [0.0, 0.56, 1.0],
  );

  static const panel = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF202C52), Color(0xFF17213D), Color(0xFF141C37)],
    stops: [0.0, 0.50, 1.0],
  );

  static const logo = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2A4869), Color(0xFF37245F)],
  );

  static const primaryAction = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF79E9DA), Color(0xFF7ACBF5)],
  );
}

/// Organic aurora ribbons behind the SONORA screens.
/// Purely decorative: the gesture layer and the app functionality are untouched.
class AuroraBackdrop extends StatelessWidget {
  final Widget child;

  const AuroraBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(gradient: AppGradients.background),
        ),
        const IgnorePointer(
          child: CustomPaint(painter: _AuroraRibbonsPainter()),
        ),
        child,
      ],
    );
  }
}

/// Layered, softly glowing, S-curved ribbons.
/// The two harmonics make the ribbons swirl instead of looking like a grid.
class _AuroraRibbonsPainter extends CustomPainter {
  const _AuroraRibbonsPainter();

  Path _ribbonPath({
    required double width,
    required double baseY,
    required double amplitude,
    required double phase,
    required double cycles,
    required bool fromBottom,
  }) {
    final path = Path();
    final step = math.max(3.0, width / 260);
    bool first = true;

    for (double x = -20; x <= width + 20 + step; x += step) {
      final t = x / math.max(width, 1.0);
      final envelope = 0.64 + 0.36 * math.sin(math.pi * t).abs();
      final primary = math.sin(2 * math.pi * cycles * t + phase);
      final detail = 0.35 * math.sin(2 * math.pi * (cycles * 1.85) * t - phase * 0.7);
      final drift = 14.0 * math.cos(2 * math.pi * 0.7 * t + phase * 0.5);
      final displacement = amplitude * envelope * (primary + detail) + drift;
      final y = fromBottom ? baseY - displacement : baseY + displacement;

      if (first) {
        path.moveTo(x, y);
        first = false;
      } else {
        path.lineTo(x, y);
      }
    }

    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // The glow stays behind content and is deliberately faint.
    final upperShader = const LinearGradient(
      colors: [
        Color(0x0079E9DA),
        Color(0x7B79E9DA),
        Color(0x758FB6FF),
        Color(0x77AF92FA),
        Color(0x00AF92FA),
      ],
      stops: [0.0, 0.22, 0.51, 0.78, 1.0],
    ).createShader(Rect.fromLTWH(0, 0, size.width, math.max(1.0, size.height)));

    final bottomShader = const LinearGradient(
      colors: [
        Color(0x0079E9DA),
        Color(0x5379E9DA),
        Color(0x5AAF92FA),
        Color(0x568FB6FF),
        Color(0x00AF92FA),
      ],
      stops: [0.0, 0.2, 0.5, 0.78, 1.0],
    ).createShader(Rect.fromLTWH(0, 0, size.width, math.max(1.0, size.height)));

    final topBase = size.height < 480 ? 45.0 : 57.0;
    // Create soft luminous cores beneath the fine ribbons.
    for (var i = 0; i < 3; i++) {
      final path = _ribbonPath(
        width: size.width,
        baseY: topBase + i * 20.0,
        amplitude: 36.0 + i * 3,
        phase: 0.35 + i * 0.22,
        cycles: 1.55,
        fromBottom: false,
      );
      canvas.drawPath(
        path,
        Paint()
          ..shader = upperShader
          ..style = PaintingStyle.stroke
          ..strokeWidth = 15
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18)
          ..isAntiAlias = true,
      );
    }

    for (var i = 0; i < 11; i++) {
      final path = _ribbonPath(
        width: size.width,
        baseY: topBase + i * 7.0,
        amplitude: 42.0 + i * 0.7,
        phase: 0.25 + i * 0.095,
        cycles: 1.55,
        fromBottom: false,
      );
      canvas.drawPath(
        path,
        Paint()
          ..shader = upperShader
          ..style = PaintingStyle.stroke
          ..strokeWidth = i % 4 == 0 ? 1.45 : 0.8
          ..strokeCap = StrokeCap.round
          ..isAntiAlias = true,
      );
    }

    final bottomBase = size.height - (size.height < 550 ? 65.0 : 85.0);
    for (var i = 0; i < 3; i++) {
      final path = _ribbonPath(
        width: size.width,
        baseY: bottomBase + i * 18,
        amplitude: 31.0 + i * 4,
        phase: 2.3 + i * 0.2,
        cycles: 1.4,
        fromBottom: true,
      );
      canvas.drawPath(
        path,
        Paint()
          ..shader = bottomShader
          ..style = PaintingStyle.stroke
          ..strokeWidth = 13
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 17)
          ..isAntiAlias = true,
      );
    }

    for (var i = 0; i < 8; i++) {
      final path = _ribbonPath(
        width: size.width,
        baseY: bottomBase + i * 6.8,
        amplitude: 37.0 + i,
        phase: 2.2 + i * 0.10,
        cycles: 1.4,
        fromBottom: true,
      );
      canvas.drawPath(
        path,
        Paint()
          ..shader = bottomShader
          ..style = PaintingStyle.stroke
          ..strokeWidth = i % 3 == 0 ? 1.3 : 0.75
          ..strokeCap = StrokeCap.round
          ..isAntiAlias = true,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class AppTheme {
  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.mint,
          secondary: AppColors.lavender,
          surface: AppColors.surface,
          error: AppColors.coral,
          onPrimary: AppColors.background,
          onSecondary: AppColors.background,
          onSurface: AppColors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: AppColors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: AppColors.surfaceLight,
          contentTextStyle: const TextStyle(color: AppColors.white),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: AppColors.mint),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.mint,
            foregroundColor: AppColors.background,
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
      );
}
