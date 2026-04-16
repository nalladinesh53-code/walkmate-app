class WalkSession {
  final String id;
  final int userId;
  final DateTime startTime;
  final DateTime? endTime;
  final double distanceM;
  final int durationS;
  final double caloriesKcal;
  final double avgSpeedKmh;
  final double maxSpeedKmh;
  final double elevationGainM;
  final String? routePoints;
  final bool isComplete;

  const WalkSession({
    required this.id,
    required this.userId,
    required this.startTime,
    this.endTime,
    this.distanceM = 0,
    this.durationS = 0,
    this.caloriesKcal = 0,
    this.avgSpeedKmh = 0,
    this.maxSpeedKmh = 0,
    this.elevationGainM = 0,
    this.routePoints,
    this.isComplete = false,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'user_id': userId,
    'start_time': startTime.toIso8601String(),
    'end_time': endTime?.toIso8601String(),
    'distance_m': distanceM,
    'duration_s': durationS,
    'calories_kcal': caloriesKcal,
    'avg_speed_kmh': avgSpeedKmh,
    'max_speed_kmh': maxSpeedKmh,
    'elevation_gain_m': elevationGainM,
    'route_points': routePoints,
    'is_complete': isComplete ? 1 : 0,
  };

  factory WalkSession.fromMap(Map<String, dynamic> m) => WalkSession(
    id: m['id'] as String,
    userId: m['user_id'] as int,
    startTime: DateTime.parse(m['start_time'] as String),
    endTime: m['end_time'] != null
        ? DateTime.parse(m['end_time'] as String)
        : null,
    distanceM: (m['distance_m'] as num).toDouble(),
    durationS: (m['duration_s'] as num).toInt(),
    caloriesKcal: (m['calories_kcal'] as num).toDouble(),
    avgSpeedKmh: (m['avg_speed_kmh'] as num).toDouble(),
    maxSpeedKmh: (m['max_speed_kmh'] as num).toDouble(),
    elevationGainM: (m['elevation_gain_m'] as num).toDouble(),
    routePoints: m['route_points'] as String?,
    isComplete: m['is_complete'] == 1,
  );

  WalkSession copyWith({
    String? id,
    int? userId,
    DateTime? startTime,
    DateTime? endTime,
    double? distanceM,
    int? durationS,
    double? caloriesKcal,
    double? avgSpeedKmh,
    double? maxSpeedKmh,
    double? elevationGainM,
    String? routePoints,
    bool? isComplete,
  }) =>
      WalkSession(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        startTime: startTime ?? this.startTime,
        endTime: endTime ?? this.endTime,
        distanceM: distanceM ?? this.distanceM,
        durationS: durationS ?? this.durationS,
        caloriesKcal: caloriesKcal ?? this.caloriesKcal,
        avgSpeedKmh: avgSpeedKmh ?? this.avgSpeedKmh,
        maxSpeedKmh: maxSpeedKmh ?? this.maxSpeedKmh,
        elevationGainM: elevationGainM ?? this.elevationGainM,
        routePoints: routePoints ?? this.routePoints,
        isComplete: isComplete ?? this.isComplete,
      );
}