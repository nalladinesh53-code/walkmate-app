import 'package:intl/intl.dart';

class FormatUtils {
  FormatUtils._();

  static String formatKm(double meters) {
    final km = meters / 1000.0;
    if (km < 10) {
      return '${km.toStringAsFixed(2)} km';
    } else if (km < 100) {
      return '${km.toStringAsFixed(1)} km';
    } else {
      return '${km.toStringAsFixed(0)} km';
    }
  }

  static String formatMeters(double meters) {
    final formatter = NumberFormat('#,###');
    return '${formatter.format(meters.round())} m';
  }

  static String formatDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final secs = seconds % 60;

    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    } else {
      return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
  }

  static String formatSpeed(double kmh) {
    return '${kmh.toStringAsFixed(1)} km/h';
  }

  static String formatCalories(double kcal) {
    if (kcal < 1000) {
      return '${kcal.toStringAsFixed(0)} kcal';
    } else {
      final formatter = NumberFormat('#,###');
      return '${formatter.format(kcal.round())} kcal';
    }
  }

  static String timeLabel(DateTime dt) {
    return DateFormat('h:mm a').format(dt);
  }

  static String dateLabel(DateTime dt) {
    return DateFormat('EEE, d MMM').format(dt);
  }

  static String fullDateLabel(DateTime dt) {
    return DateFormat('EEEE, MMMM d, yyyy').format(dt);
  }

  static String monthYearLabel(DateTime dt) {
    return DateFormat('MMMM yyyy').format(dt);
  }

  static String shortDateLabel(DateTime dt) {
    return DateFormat('d MMM').format(dt);
  }
}