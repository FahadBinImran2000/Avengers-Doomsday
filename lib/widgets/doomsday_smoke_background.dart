import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/doomsday_models.dart';

Uint8List generateDoomsdaySmokePixels((int, int) dims) {
  final w = dims.$1;
  final h = dims.$2;
  final out = Uint8List(w * h * 4);

  double hash2(int ix, int iy) {
    var n = ix * 374761393 + iy * 668265263;
    n = (n ^ (n >> 13)) * 1274126177;
    return ((n ^ (n >> 16)) & 0x7FFFFFFF) / 2147483647.0;
  }

  double periodicNoise(double x, double y, int periodX, int periodY) {
    final ix = x.floor();
    final iy = y.floor();
    final fx = x - ix;
    final fy = y - iy;
    final ux = fx * fx * (3.0 - 2.0 * fx);
    final uy = fy * fy * (3.0 - 2.0 * fy);

    final ix0 = ((ix % periodX) + periodX) % periodX;
    final iy0 = ((iy % periodY) + periodY) % periodY;
    final ix1 = (ix0 + 1) % periodX;
    final iy1 = (iy0 + 1) % periodY;

    final a = hash2(ix0, iy0);
    final b = hash2(ix1, iy0);
    final c = hash2(ix0, iy1);
    final d = hash2(ix1, iy1);

    return a + (b - a) * ux + (c - a) * uy + (a - b - c + d) * ux * uy;
  }

  double periodicFbm(double x, double y, int basePx, int basePy) {
    var val = 0.0;
    var amp = 0.5;
    var scale = 1;
    for (var i = 0; i < 5; i++) {
      val += amp *
          periodicNoise(
            x * scale,
            y * scale,
            basePx * scale,
            basePy * scale,
          );
      scale *= 2;
      amp *= 0.5;
    }
    return val;
  }

  const basePx = 3;
  const basePy = 5;

  for (var py = 0; py < h; py++) {
    final ny = py / h;
    for (var px = 0; px < w; px++) {
      final nx = px / w;

      final sx = nx * basePx;
      final sy = ny * basePy;

      final qx = periodicFbm(sx, sy, basePx, basePy);
      final qy = periodicFbm(sx + 1.3, sy + 2.7, basePx, basePy);
      final rx =
          periodicFbm(sx + 1.4 * qx + 0.7, sy + 1.4 * qy + 3.1, basePx, basePy);
      final ry =
          periodicFbm(sx + 1.4 * qx + 2.2, sy + 1.4 * qy + 1.4, basePx, basePy);
      final f = periodicFbm(sx + 1.5 * rx, sy + 1.5 * ry, basePx, basePy);

      final density = ((f - 0.30) * 1.75).clamp(0.0, 1.0);
      final ridge = math.pow(density, 1.45).toDouble();
      final core = math.pow(density, 2.7).toDouble();

      final r = (2 + ridge * 24 + core * 36).round().clamp(0, 255);
      final g = (4 + ridge * 78 + core * 68).round().clamp(0, 255);
      final b = (2 + ridge * 26 + core * 28).round().clamp(0, 255);

      final idx = (py * w + px) * 4;
      out[idx] = r;
      out[idx + 1] = g;
      out[idx + 2] = b;
      out[idx + 3] = 255;
    }
  }
  return out;
}

class DoomsdaySmokePainter extends CustomPainter {
  const DoomsdaySmokePainter({
    required this.smokeImage,
    required this.ambientProgress,
    required this.atmosphereOpacity,
    required this.glowStrength,
  });

  final ui.Image? smokeImage;
  final double ambientProgress;
  final double atmosphereOpacity;
  final double glowStrength;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    final basePaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0.0, 0.0),
        radius: 0.90,
        colors: [
          Color(0xFF061608),
          Color(0xFF020803),
          Color(0xFF010301),
        ],
        stops: [0.0, 0.50, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);

    if (atmosphereOpacity <= 0) return;

    final img = smokeImage;
    if (img != null) {
      final sx = size.width / img.width;
      final sy = size.height / img.height;

      final m1 = Matrix4.diagonal3Values(sx, sy, 1.0)
        ..setTranslationRaw(0.0, -ambientProgress * size.height, 0.0);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = ui.ImageShader(
            img,
            TileMode.repeated,
            TileMode.repeated,
            m1.storage,
            filterQuality: FilterQuality.high,
          )
          ..color = Colors.white.withValues(alpha: 0.92 * atmosphereOpacity),
      );

      final m2 = Matrix4.diagonal3Values(-sx, sy, 1.0)
        ..setTranslationRaw(
          size.width * (0.45 - ambientProgress),
          -ambientProgress * size.height * 2.0,
          0.0,
        );
      canvas.drawRect(
        rect,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = ui.ImageShader(
            img,
            TileMode.repeated,
            TileMode.repeated,
            m2.storage,
            filterQuality: FilterQuality.high,
          )
          ..color = Colors.white.withValues(alpha: 0.56 * atmosphereOpacity),
      );

      final shadowMaskPaint = Paint()
        ..blendMode = BlendMode.multiply
        ..shader = RadialGradient(
          center: const Alignment(0.0, 0.05),
          radius: 1.05,
          colors: [
            Colors.white,
            const Color(0xFFAAD0AF),
            const Color(0xFF38523C),
            const Color(0xFF0A110B),
          ],
          stops: const [0.0, 0.48, 0.82, 1.0],
        ).createShader(rect);
      canvas.drawRect(rect, shadowMaskPaint);
    }

    if (glowStrength > 0) {
      final glowPaint = Paint()
        ..blendMode = BlendMode.screen
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 0.62,
          colors: [
            const Color(0xFF287537)
                .withValues(alpha: (0.28 * glowStrength).clamp(0.0, 0.38)),
            const Color(0xFF103818)
                .withValues(alpha: (0.14 * glowStrength).clamp(0.0, 0.20)),
            Colors.transparent,
          ],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(rect);
      canvas.drawRect(rect, glowPaint);
    }

    final vignettePaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.95,
        colors: [
          Colors.transparent,
          const Color(0xFF010301).withValues(alpha: 0.40),
          const Color(0xFF000100).withValues(alpha: 0.90),
        ],
        stops: const [0.40, 0.78, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, vignettePaint);
  }

  @override
  bool shouldRepaint(covariant DoomsdaySmokePainter oldDelegate) {
    return oldDelegate.smokeImage != smokeImage ||
        oldDelegate.ambientProgress != ambientProgress ||
        oldDelegate.atmosphereOpacity != atmosphereOpacity ||
        oldDelegate.glowStrength != glowStrength;
  }
}

class DoomsdayParticlesPainter extends CustomPainter {
  const DoomsdayParticlesPainter({
    required this.particles,
    required this.ambientProgress,
    required this.visibility,
  });

  final List<DustParticle> particles;
  final double ambientProgress;
  final double visibility;

  @override
  void paint(Canvas canvas, Size size) {
    if (visibility <= 0.01) return;

    final twoPi = ambientProgress * 2 * math.pi;
    final dotPaint = Paint()..style = PaintingStyle.fill;
    final haloPaint = Paint()..style = PaintingStyle.fill;

    for (final p in particles) {
      final yNorm = (p.y - ambientProgress * p.speedY) % 1.0;
      final xNorm = (p.x + p.driftX * math.sin(twoPi + p.phase)) % 1.0;

      final edgeFade = math.sin(yNorm * math.pi).clamp(0.0, 1.0);
      final twinkle = 0.65 + 0.35 * math.sin(twoPi * 2 + p.phase);
      final alpha =
          (p.baseAlpha * edgeFade * twinkle * visibility).clamp(0.0, 0.55);
      if (alpha < 0.01) continue;

      final color = p.isSilver
          ? const Color(0xFFC2D0C5)
          : const Color(0xFF6EC27A);

      final pos = Offset(xNorm * size.width, yNorm * size.height);
      if (p.hasGlow) {
        haloPaint.color = color.withValues(alpha: alpha * 0.24);
        canvas.drawCircle(pos, p.radius * 2.5, haloPaint);
      }
      dotPaint.color = color.withValues(alpha: alpha);
      canvas.drawCircle(pos, p.radius, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant DoomsdayParticlesPainter oldDelegate) {
    return oldDelegate.ambientProgress != ambientProgress ||
        oldDelegate.visibility != visibility;
  }
}
