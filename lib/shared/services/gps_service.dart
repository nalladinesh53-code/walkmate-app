// lib/shared/services/gps_service.dart (FINAL FIXED)

import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../../core/utils/distance_utils.dart';

class TrackingPoint {
  final double lat;
  final double lon;
  final double altM;
  final double speedMs;
  final DateTime timestamp;

  const TrackingPoint({
    required this.lat,
    required this.lon,
    required this.altM,
    required this.speedMs,
    required this.timestamp,
  });

  Map<String, double> toJson() => {
    'lat': lat,
    'lon': lon,
    'alt': altM,
  };
}

class TrackingUpdate {
  final double distanceM;
  final double elevationGainM;
  final double speedKmh;
  final double smoothedSpeedKmh;
  final bool isPaused;
  final List<TrackingPoint> points;
  final String? error;

  const TrackingUpdate({
    required this.distanceM,
    required this.elevationGainM,
    required this.speedKmh,
    required this.smoothedSpeedKmh,
    required this.isPaused,
    required this.points,
    this.error,
  });

  factory TrackingUpdate.error(String message) => TrackingUpdate(
    distanceM: 0,
    elevationGainM: 0,
    speedKmh: 0,
    smoothedSpeedKmh: 0,
    isPaused: false,
    points: const [],
    error: message,
  );
}

class GpsService {
  final List<TrackingPoint> _points = [];
  double _totalDistanceM = 0;
  double _elevationGainM = 0;
  DateTime? _lastMoveTime;
  final List<double> _speedBuffer = [];
  StreamSubscription<Position>? _subscription;
  bool _isTracking = false;

  static const LocationSettings _locationSettings = LocationSettings(
    accuracy: LocationAccuracy.bestForNavigation,
    distanceFilter: 3,
  );

  List<TrackingPoint> get points => List.unmodifiable(_points);
  double get totalDistanceM => _totalDistanceM;
  double get elevationGainM => _elevationGainM;
  bool get isTracking => _isTracking;

  List<Map<String, double>> get routeJson =>
      _points.map((p) => p.toJson()).toList();

  void _reset() {
    _points.clear();
    _totalDistanceM = 0;
    _elevationGainM = 0;
    _lastMoveTime = null;
    _speedBuffer.clear();
    _isTracking = false;
  }

  Stream<TrackingUpdate> startTracking() async* {
    _reset();
    _isTracking = true;

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      yield TrackingUpdate.error('Location services disabled');
      return;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        yield TrackingUpdate.error('Location permission denied');
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      yield TrackingUpdate.error('Location permanently denied');
      return;
    }

    final controller = StreamController<TrackingUpdate>();

    _subscription = Geolocator.getPositionStream(
      locationSettings: _locationSettings,
    ).listen(
          (position) {
        try {
          final point = TrackingPoint(
            lat: position.latitude,
            lon: position.longitude,
            altM: position.altitude,
            speedMs: position.speed,
            timestamp: DateTime.now(),
          );

          if (_points.isNotEmpty) {
            final prev = _points.last;

            final dist = DistanceUtils.haversineMeters(
              prev.lat,
              prev.lon,
              point.lat,
              point.lon,
            );

            final elapsed = point.timestamp.difference(prev.timestamp);

            if (DistanceUtils.isValidPoint(distanceM: dist, elapsed: elapsed)) {
              _totalDistanceM += dist;

              if (point.altM > prev.altM) {
                _elevationGainM += (point.altM - prev.altM);
              }

              final double speedKmh = position.speed * 3.6;

              // ✅ FIX HERE
              _speedBuffer.add(speedKmh.clamp(0, 15).toDouble());

              if (_speedBuffer.length > 5) {
                _speedBuffer.removeAt(0);
              }

              final double smoothed = _speedBuffer.isNotEmpty
                  ? _speedBuffer.reduce((a, b) => a + b) / _speedBuffer.length
                  : 0.0;

              _points.add(point);

              controller.add(TrackingUpdate(
                distanceM: _totalDistanceM,
                elevationGainM: _elevationGainM,
                speedKmh: speedKmh,
                smoothedSpeedKmh: smoothed,
                isPaused: false,
                points: List.unmodifiable(_points),
              ));
            }
          } else {
            _points.add(point);
          }
        } catch (e) {
          controller.add(TrackingUpdate.error('GPS processing error'));
        }
      },
      onError: (e) {
        controller.add(TrackingUpdate.error('GPS error: $e'));
      },
    );

    yield* controller.stream;

    await controller.close();
  }

  void stopTracking() {
    _subscription?.cancel();
    _subscription = null;
    _isTracking = false;
  }

  void dispose() {
    stopTracking();
    _reset();
  }
}