import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/doomsday_models.dart';
import '../widgets/doomsday_countdown_timer.dart';
import '../widgets/doomsday_logo.dart';
import '../widgets/doomsday_smoke_background.dart';

class DoomsdayScreen extends StatefulWidget {
  const DoomsdayScreen({
    super.key,
    this.releaseDate,
    this.nowProvider,
  });

  static final DateTime defaultReleaseDate = DateTime(2026, 12, 18);

  final DateTime? releaseDate;
  final DateTime Function()? nowProvider;

  @override
  State<DoomsdayScreen> createState() => _DoomsdayScreenState();
}

class _DoomsdayScreenState extends State<DoomsdayScreen>
    with TickerProviderStateMixin {
  static const String _logoAsset = 'assets/images/avengers_doomsday_logo.svg';
  static const Duration _introDuration = Duration(milliseconds: 7000);
  static const Duration _ambientDuration = Duration(seconds: 14);

  late final AnimationController _introController;
  late final AnimationController _ambientController;

  late final Animation<double> _atmosphereOpacity;
  late final Animation<double> _openingGlow;

  late final Animation<double> _logoFadeIn;
  late final Animation<double> _logoPathProgress;
  late final Animation<double> _logoFadeOut;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoExitScale;
  late final Animation<double> _shineProgress;

  late final Animation<double> _countdownOpacity;
  late final Animation<double> _countdownScale;

  Timer? _countdownTimer;
  CountdownParts _parts = CountdownParts.zero;
  bool _isFinished = false;
  late final List<DustParticle> _particles;
  ui.Image? _smokeImage;
  bool _logoReady = false;
  bool _waitingForLogo = false;
  bool _disposed = false;

  DateTime get _targetDate =>
      widget.releaseDate ?? DoomsdayScreen.defaultReleaseDate;

  DateTime get _now => (widget.nowProvider ?? DateTime.now)();

  @override
  void initState() {
    super.initState();

    _particles = _generateParticles(28);
    _recalculateRemaining();
    _initSmokeTexture();

    _introController = AnimationController(
      duration: _introDuration,
      vsync: this,
    );

    _ambientController = AnimationController(
      duration: _ambientDuration,
      vsync: this,
    )..repeat();

    _atmosphereOpacity = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.0, 0.135, curve: Curves.easeIn),
    );
    _openingGlow = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.02, 0.19, curve: Curves.easeOutCubic),
      ),
    );

    _logoFadeIn = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.143, 0.195, curve: Curves.easeOut),
    );
    _logoPathProgress = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.143, 0.414, curve: Curves.easeInOutCubic),
    );
    _logoScale = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.143, 0.486, curve: Curves.easeOutQuart),
      ),
    );
    _shineProgress = Tween<double>(begin: -0.55, end: 1.55).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.357, 0.486, curve: Curves.easeInOutSine),
      ),
    );

    _logoFadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.614, 0.743, curve: Curves.easeInOutCubic),
      ),
    );
    _logoExitScale = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.614, 0.743, curve: Curves.easeInCubic),
      ),
    );

    _countdownOpacity = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.793, 0.979, curve: Curves.easeOutCubic),
    );
    _countdownScale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.793, 1.000, curve: Curves.easeOutQuart),
      ),
    );

    _introController.addListener(_handleIntroProgress);
    _introController.forward();

    if (!_isFinished) {
      _countdownTimer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => _updateCountdown(),
      );
    }
  }

  Future<void> _initSmokeTexture() async {
    const texW = 240;
    const texH = 426;
    final pixels = await compute(generateDoomsdaySmokePixels, (texW, texH));
    if (_disposed) return;

    ui.decodeImageFromPixels(
      pixels,
      texW,
      texH,
      ui.PixelFormat.rgba8888,
      (image) {
        if (_disposed) {
          image.dispose();
          return;
        }
        setState(() {
          _smokeImage = image;
        });
      },
    );
  }

  void _recalculateRemaining() {
    final now = _now;
    _isFinished = !now.isBefore(_targetDate);
    _parts = _computeCalendarRemaining(now, _targetDate);
    if (_isFinished) {
      _countdownTimer?.cancel();
      _countdownTimer = null;
    }
  }

  CountdownParts _computeCalendarRemaining(DateTime now, DateTime target) {
    if (!now.isBefore(target)) {
      return CountdownParts.zero;
    }

    DateTime addMonthsClamped(DateTime dt, int add) {
      final totalMonths = dt.year * 12 + (dt.month - 1) + add;
      final y = totalMonths ~/ 12;
      final m = (totalMonths % 12) + 1;
      final lastDay = DateTime(y, m + 1, 0).day;
      final d = math.min(dt.day, lastDay);
      return DateTime(y, m, d, dt.hour, dt.minute, dt.second, dt.millisecond);
    }

    var months = 0;
    while (true) {
      final next = addMonthsClamped(now, months + 1);
      if (next.isAfter(target)) break;
      months++;
    }

    final anchor = addMonthsClamped(now, months);
    final rem = target.difference(anchor);
    return CountdownParts(
      months: months,
      days: rem.inDays,
      hours: rem.inHours % 24,
      minutes: rem.inMinutes % 60,
      seconds: rem.inSeconds % 60,
    );
  }

  void _updateCountdown() {
    if (!mounted) return;
    setState(_recalculateRemaining);
  }

  void _handleIntroProgress() {
    if (!_logoReady && _introController.value >= 0.141) {
      _waitingForLogo = true;
      _introController.stop();
    }
  }

  void _onLogoReady() {
    if (_disposed) return;
    _logoReady = true;
    if (_waitingForLogo) {
      _waitingForLogo = false;
      _introController.forward();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _countdownTimer?.cancel();
    _introController.removeListener(_handleIntroProgress);
    _introController.dispose();
    _ambientController.dispose();
    _smokeImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF010301),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final maxW = constraints.maxWidth;
            final maxH = constraints.maxHeight;
            final reelWidth = math.min(maxW, maxH * (9.0 / 16.0));
            final reelHeight = math.min(maxH, reelWidth * (16.0 / 9.0));

            return Stack(
              fit: StackFit.expand,
              children: [
                AnimatedBuilder(
                  animation:
                      Listenable.merge([_introController, _ambientController]),
                  builder: (context, child) {
                    final logoPresence =
                        _logoFadeIn.value * _logoFadeOut.value;
                    final glowStrength =
                        0.45 * _openingGlow.value + 0.50 * logoPresence;
                    return CustomPaint(
                      painter: DoomsdaySmokePainter(
                        smokeImage: _smokeImage,
                        ambientProgress: _ambientController.value,
                        atmosphereOpacity: _atmosphereOpacity.value,
                        glowStrength: glowStrength,
                      ),
                      foregroundPainter: DoomsdayParticlesPainter(
                        particles: _particles,
                        ambientProgress: _ambientController.value,
                        visibility: _atmosphereOpacity.value,
                      ),
                    );
                  },
                ),
                Center(
                  child: SizedBox(
                    width: reelWidth,
                    height: reelHeight,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        DoomsdayLogo(
                          reelWidth: reelWidth,
                          assetPath: _logoAsset,
                          introController: _introController,
                          ambientController: _ambientController,
                          fadeIn: _logoFadeIn,
                          fadeOut: _logoFadeOut,
                          scaleIn: _logoScale,
                          scaleOut: _logoExitScale,
                          pathProgress: _logoPathProgress,
                          shineProgress: _shineProgress,
                          onReady: _onLogoReady,
                        ),
                        DoomsdayCountdownTimer(
                          reelWidth: reelWidth,
                          parts: _parts,
                          isFinished: _isFinished,
                          opacity: _countdownOpacity,
                          scale: _countdownScale,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<DustParticle> _generateParticles(int count) {
    final rng = math.Random(20261218);
    return List.generate(count, (index) {
      return DustParticle(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        radius: index < 5
            ? 1.0 + rng.nextDouble() * 0.6
            : 0.5 + rng.nextDouble() * 0.85,
        speedY: 0.08 + rng.nextDouble() * 0.14,
        driftX: (rng.nextDouble() - 0.5) * 0.06,
        phase: rng.nextDouble() * 2 * math.pi,
        baseAlpha: index < 5
            ? 0.28 + rng.nextDouble() * 0.22
            : 0.09 + rng.nextDouble() * 0.18,
        isSilver: index % 3 == 0,
        hasGlow: index < 5,
      );
    });
  }
}
