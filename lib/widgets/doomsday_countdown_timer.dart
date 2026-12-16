import 'package:flutter/material.dart';

import '../models/doomsday_models.dart';

class DoomsdayCountdownTimer extends StatelessWidget {
  const DoomsdayCountdownTimer({
    super.key,
    required this.reelWidth,
    required this.parts,
    required this.isFinished,
    required this.opacity,
    required this.scale,
  });

  final double reelWidth;
  final CountdownParts parts;
  final bool isFinished;
  final Animation<double> opacity;
  final Animation<double> scale;

  String _twoDigits(int value) => value.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final months = parts.months;
    final days = parts.days;
    final hours = parts.hours;
    final minutes = parts.minutes;
    final seconds = parts.seconds;

    final titleFontSize = reelWidth * 0.044;
    final digitFontSize = reelWidth * 0.082;
    final labelFontSize = reelWidth * 0.022;
    final dotSize = digitFontSize * 0.14;
    final unitWidth = reelWidth * 0.148;

    return FadeTransition(
      key: const ValueKey('countdown_stage_fade'),
      opacity: opacity,
      child: ScaleTransition(
        scale: scale,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: reelWidth * 0.04),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 800),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.96, end: 1.0).animate(animation),
                  child: child,
                ),
              );
            },
            child: isFinished
                ? FittedBox(
                    key: const ValueKey('doomsday_here'),
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: reelWidth * 0.03),
                      child: Text(
                        'DOOMSDAY IS HERE',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: reelWidth * 0.064,
                          fontWeight: FontWeight.w700,
                          letterSpacing: reelWidth * 0.014,
                          color: Colors.white,
                          shadows: const [
                            Shadow(
                              color: Color(0xBB000000),
                              blurRadius: 16,
                            ),
                            Shadow(
                              color: Color(0x55297A3C),
                              blurRadius: 24,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : Column(
                    key: const ValueKey('doomsday_countdown'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'DOOMSDAY IS COMING',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: titleFontSize,
                            fontWeight: FontWeight.w700,
                            letterSpacing: reelWidth * 0.011,
                            color: Colors.white,
                            shadows: const [
                              Shadow(
                                color: Color(0xAA000000),
                                blurRadius: 14,
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: reelWidth * 0.045),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildTimeColumn(
                              value: _twoDigits(months),
                              label: months == 1 ? 'MONTH' : 'MONTHS',
                              unitWidth: unitWidth,
                              digitFontSize: digitFontSize,
                              labelFontSize: labelFontSize,
                            ),
                            _buildColonSeparator(digitFontSize, dotSize),
                            _buildTimeColumn(
                              value: _twoDigits(days),
                              label: days == 1 ? 'DAY' : 'DAYS',
                              unitWidth: unitWidth,
                              digitFontSize: digitFontSize,
                              labelFontSize: labelFontSize,
                            ),
                            _buildColonSeparator(digitFontSize, dotSize),
                            _buildTimeColumn(
                              value: _twoDigits(hours),
                              label: 'HOURS',
                              unitWidth: unitWidth,
                              digitFontSize: digitFontSize,
                              labelFontSize: labelFontSize,
                            ),
                            _buildColonSeparator(digitFontSize, dotSize),
                            _buildTimeColumn(
                              value: _twoDigits(minutes),
                              label: 'MINUTES',
                              unitWidth: unitWidth,
                              digitFontSize: digitFontSize,
                              labelFontSize: labelFontSize,
                            ),
                            _buildColonSeparator(digitFontSize, dotSize),
                            _buildTimeColumn(
                              value: _twoDigits(seconds),
                              label: 'SECONDS',
                              unitWidth: unitWidth,
                              digitFontSize: digitFontSize,
                              labelFontSize: labelFontSize,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildTimeColumn({
    required String value,
    required String label,
    required double unitWidth,
    required double digitFontSize,
    required double labelFontSize,
  }) {
    return SizedBox(
      width: unitWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: digitFontSize,
              fontWeight: FontWeight.w600,
              height: 1.0,
              letterSpacing: digitFontSize * 0.14,
              color: Colors.white,
              fontFeatures: const [FontFeature.tabularFigures()],
              shadows: const [
                Shadow(
                  color: Color(0x99000000),
                  blurRadius: 12,
                ),
                Shadow(
                  color: Color(0x441B5E2A),
                  blurRadius: 18,
                ),
              ],
            ),
          ),
          SizedBox(height: digitFontSize * 0.34),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: labelFontSize,
              fontWeight: FontWeight.w700,
              letterSpacing: labelFontSize * 0.16,
              color: Colors.white.withValues(alpha: 0.94),
              shadows: const [
                Shadow(
                  color: Color(0x99000000),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColonSeparator(double digitFontSize, double dotSize) {
    final dot = Container(
      width: dotSize,
      height: dotSize,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 8,
          ),
        ],
      ),
    );

    return SizedBox(
      height: digitFontSize,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: digitFontSize * 0.08),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            dot,
            SizedBox(height: digitFontSize * 0.24),
            dot,
          ],
        ),
      ),
    );
  }
}
