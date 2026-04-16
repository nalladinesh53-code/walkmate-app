class UserProfile {
  final int? id;
  final String name;
  final int age;
  final double weightKg;
  final double heightCm;
  final String gender;
  final double dailyGoalKm;
  final int wakeHour;
  final DateTime createdAt;

  const UserProfile({
    this.id,
    required this.name,
    required this.age,
    required this.weightKg,
    required this.heightCm,
    required this.gender,
    this.dailyGoalKm = 5.0,
    this.wakeHour = 6,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    'name': name,
    'age': age,
    'weight_kg': weightKg,
    'height_cm': heightCm,
    'gender': gender,
    'daily_goal_km': dailyGoalKm,
    'wake_hour': wakeHour,
    'created_at': createdAt.toIso8601String(),
  };

  factory UserProfile.fromMap(Map<String, dynamic> m) => UserProfile(
    id: m['id'] as int?,
    name: m['name'] as String,
    age: m['age'] as int,
    weightKg: (m['weight_kg'] as num).toDouble(),
    heightCm: (m['height_cm'] as num).toDouble(),
    gender: m['gender'] as String,
    dailyGoalKm: (m['daily_goal_km'] as num).toDouble(),
    wakeHour: m['wake_hour'] as int,
    createdAt: DateTime.parse(m['created_at'] as String),
  );

  UserProfile copyWith({
    int? id,
    String? name,
    int? age,
    double? weightKg,
    double? heightCm,
    String? gender,
    double? dailyGoalKm,
    int? wakeHour,
    DateTime? createdAt,
  }) =>
      UserProfile(
        id: id ?? this.id,
        name: name ?? this.name,
        age: age ?? this.age,
        weightKg: weightKg ?? this.weightKg,
        heightCm: heightCm ?? this.heightCm,
        gender: gender ?? this.gender,
        dailyGoalKm: dailyGoalKm ?? this.dailyGoalKm,
        wakeHour: wakeHour ?? this.wakeHour,
        createdAt: createdAt ?? this.createdAt,
      );
}