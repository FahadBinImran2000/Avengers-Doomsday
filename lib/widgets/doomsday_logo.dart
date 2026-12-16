import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'animated_svg_logo.dart';

class DoomsdayLogo extends StatelessWidget {
  const DoomsdayLogo({
    super.key,
    required this.reelWidth,
    required this.assetPath,
    required this.introController,
    required this.ambientController,
    required this.fadeIn,
    required this.fadeOut,
    required this.scaleIn,
    required this.scaleOut,
    required this.pathProgress,
    required this.shineProgress,
    required this.onReady,
  });

  final double reelWidth;
  final String assetPath;
  final AnimationController introController;
  final AnimationController ambientController;
  final Animation<double> fadeIn;
  final Animation<double> fadeOut;
  final Animation<double> scaleIn;
  final Animation<double> scaleOut;
  final Animation<double> pathProgress;
  final Animation<double> shineProgress;
  final VoidCallback onReady;

  @override
  Widget build(BuildContext context) {
    final logoWidth = reelWidth * 0.84;

    return FadeTransition(
      opacity: fadeIn,
      child: FadeTransition(
        opacity: fadeOut,
        child: ScaleTransition(
          scale: scaleIn,
          child: ScaleTransition(
            scale: scaleOut,
            child: AnimatedBuilder(
              animation: Listenable.merge([introController, ambientController]),
              builder: (context, child) {
                final shine = shineProgress.value;
                final breath = 0.88 +
                    0.12 * math.sin(2 * math.pi * ambientController.value);

                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: logoWidth * 1.24,
                      height: logoWidth * 0.68,
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          radius: 0.70,
                          colors: [
                            const Color(0xFF1A5E2A)
                                .withValues(alpha: 0.44 * breath),
                            const Color(0xFF0A2C13)
                                .withValues(alpha: 0.20 * breath),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.50, 1.0],
                        ),
                      ),
                    ),
                    ShaderMask(
                      blendMode: BlendMode.srcATop,
                      shaderCallback: (bounds) =>
                          _buildMetallicShineShader(bounds, shine),
                      child: child,
                    ),
                  ],
                );
              },
              child: AnimatedSvgLogo(
                assetPath: assetPath,
                progress: pathProgress,
                width: logoWidth,
                onReady: onReady,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Shader _buildMetallicShineShader(Rect bounds, double shine) {
    if (shine <= -0.50 || shine >= 1.50) {
      return const LinearGradient(
        colors: [Colors.transparent, Colors.transparent],
      ).createShader(bounds);
    }

    final center = (shine - 0.5) * 2.0;
    return LinearGradient(
      begin: Alignment(center - 0.42, -0.25),
      end: Alignment(center + 0.42, 0.25),
      colors: const [
        Colors.transparent,
        Color(0x209ED3AC),
        Color(0x90F1F8F3),
        Color(0x209ED3AC),
        Colors.transparent,
      ],
      stops: const [0.0, 0.28, 0.50, 0.72, 1.0],
    ).createShader(bounds);
  }
}
