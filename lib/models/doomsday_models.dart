class CountdownParts {
  final int months;
  final int days;
  final int hours;
  final int minutes;
  final int seconds;

  const CountdownParts({
    required this.months,
    required this.days,
    required this.hours,
    required this.minutes,
    required this.seconds,
  });

  static const zero = CountdownParts(
    months: 0,
    days: 0,
    hours: 0,
    minutes: 0,
    seconds: 0,
  );
}

class DustParticle {
  final double x;
  final double y;
  final double radius;
  final double speedY;
  final double driftX;
  final double phase;
  final double baseAlpha;
  final bool isSilver;
  final bool hasGlow;

  const DustParticle({
    required this.x,
    required this.y,
    required this.radius,
    required this.speedY,
    required this.driftX,
    required this.phase,
    required this.baseAlpha,
    required this.isSilver,
    required this.hasGlow,
  });
}
