class CalorieUtils {
  CalorieUtils._();

  static double metForSpeed(double speedKmh) {
    if (speedKmh < 3.0) {
      return 2.0;
    } else if (speedKmh < 4.5) {
      return 2.8;
    } else if (speedKmh < 6.0) {
      return 3.5;
    } else if (speedKmh < 7.5) {
      return 4.3;
    } else if (speedKmh < 9.0) {
      return 5.0;
    } else {
      return 6.5;
    }
  }

  static double calculateKcal({
    required double speedKmh,
    required double weightKg,
    required int durationSeconds,
    double elevationGainM = 0,
  }) {
    final baseMet = metForSpeed(speedKmh);

    double elevationBonus = 0;
    if (durationSeconds > 0 && speedKmh > 0) {
      final distanceM = (speedKmh / 3.6) * durationSeconds;
      if (distanceM > 0) {
        final gradePercent = (elevationGainM / distanceM) * 100;
        elevationBonus = (gradePercent / 5) * 0.5;
      }
    }

    final effectiveMet = baseMet + elevationBonus;
    final hours = durationSeconds / 3600.0;
    final calories = effectiveMet * weightKg * hours;

    return calories;
  }
}