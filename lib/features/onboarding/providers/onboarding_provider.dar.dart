// lib/features/onboarding/providers/onboarding_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/dao/user_dao.dart';
import '../../../core/database/models/user_profile.dart';

class OnboardingState {
  final String name;
  final int age;
  final double weightKg;
  final double heightCm;
  final String gender;
  final double dailyGoalKm;

  const OnboardingState({
    this.name = '',
    this.age = 25,
    this.weightKg = 70.0,
    this.heightCm = 170.0,
    this.gender = 'male',
    this.dailyGoalKm = 5.0,
  });

  OnboardingState copyWith({
    String? name,
    int? age,
    double? weightKg,
    double? heightCm,
    String? gender,
    double? dailyGoalKm,
  }) {
    return OnboardingState(
      name: name ?? this.name,
      age: age ?? this.age,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      gender: gender ?? this.gender,
      dailyGoalKm: dailyGoalKm ?? this.dailyGoalKm,
    );
  }
}

class OnboardingNotifier extends StateNotifier<OnboardingState> {
  OnboardingNotifier() : super(const OnboardingState());

  void setName(String name) {
    state = state.copyWith(name: name);
  }

  void setAge(int age) {
    state = state.copyWith(age: age);
  }

  void setWeight(double weight) {
    state = state.copyWith(weightKg: weight);
  }

  void setHeight(double height) {
    state = state.copyWith(heightCm: height);
  }

  void setGender(String gender) {
    state = state.copyWith(gender: gender);
  }

  void setGoal(double goal) {
    state = state.copyWith(dailyGoalKm: goal);
  }

  Future<int> saveToDatabase() async {
    final profile = UserProfile(
      name: state.name.trim(),
      age: state.age,
      weightKg: state.weightKg,
      heightCm: state.heightCm,
      gender: state.gender,
      dailyGoalKm: state.dailyGoalKm,
      wakeHour: 6,
      createdAt: DateTime.now(),
    );

    final userId = await UserDao.insertUser(profile);
    return userId;
  }
}

final onboardingProvider =
StateNotifierProvider<OnboardingNotifier, OnboardingState>((ref) {
  return OnboardingNotifier();
});