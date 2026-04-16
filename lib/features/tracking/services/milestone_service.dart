// lib/features/tracking/services/milestone_service.dart

class MilestoneEvent {
  final double distanceM;
  final bool isVoice;
  final bool isChime;
  final MilestoneType type;

  const MilestoneEvent._({
    required this.distanceM,
    required this.isVoice,
    required this.isChime,
    required this.type,
  });

  factory MilestoneEvent.chime(double meters) => MilestoneEvent._(
    distanceM: meters,
    isVoice: false,
    isChime: true,
    type: MilestoneType.checkpoint,
  );

  factory MilestoneEvent.voice(double km) => MilestoneEvent._(
    distanceM: km * 1000,
    isVoice: true,
    isChime: false,
    type: MilestoneType.kilometer,
  );

  factory MilestoneEvent.halfwayGoal(double goalKm) => MilestoneEvent._(
    distanceM: (goalKm * 1000) / 2,
    isVoice: true,
    isChime: true,
    type: MilestoneType.halfway,
  );

  factory MilestoneEvent.goalReached(double goalKm) => MilestoneEvent._(
    distanceM: goalKm * 1000,
    isVoice: true,
    isChime: true,
    type: MilestoneType.goalReached,
  );

  String get label {
    switch (type) {
      case MilestoneType.kilometer:
        return '🎉 ${(distanceM / 1000).toStringAsFixed(0)} km reached!';
      case MilestoneType.checkpoint:
        final meters = distanceM.toInt();
        if (meters >= 1000) {
          return '📍 ${(distanceM / 1000).toStringAsFixed(1)} km checkpoint';
        }
        return '📍 $meters m checkpoint';
      case MilestoneType.halfway:
        return '🏃 Halfway there!';
      case MilestoneType.goalReached:
        return '🏆 Daily goal reached!';
    }
  }

  String get shortLabel {
    switch (type) {
      case MilestoneType.kilometer:
        return '${(distanceM / 1000).toStringAsFixed(0)} km';
      case MilestoneType.checkpoint:
        final meters = distanceM.toInt();
        if (meters >= 1000) {
          return '${(distanceM / 1000).toStringAsFixed(1)} km';
        }
        return '$meters m';
      case MilestoneType.halfway:
        return 'Halfway';
      case MilestoneType.goalReached:
        return 'Goal!';
    }
  }
}

enum MilestoneType {
  checkpoint,
  kilometer,
  halfway,
  goalReached,
}

class MilestoneService {
  double _lastAnnouncedKm = 0;
  double _lastChimedM = 0;
  bool _halfwayAnnounced = false;
  bool _goalAnnounced = false;
  double? _dailyGoalKm;

  void setDailyGoal(double goalKm) {
    _dailyGoalKm = goalKm;
  }

  MilestoneEvent? checkMilestone(double distanceM) {
    if (_dailyGoalKm != null && !_goalAnnounced) {
      final goalM = _dailyGoalKm! * 1000;
      if (distanceM >= goalM) {
        _goalAnnounced = true;
        return MilestoneEvent.goalReached(_dailyGoalKm!);
      }

      if (!_halfwayAnnounced && distanceM >= goalM / 2) {
        _halfwayAnnounced = true;
        return MilestoneEvent.halfwayGoal(_dailyGoalKm!);
      }
    }

    final currentKm = (distanceM / 1000).floor().toDouble();
    if (currentKm > _lastAnnouncedKm && currentKm > 0) {
      _lastAnnouncedKm = currentKm;
      return MilestoneEvent.voice(currentKm);
    }

    if (distanceM - _lastChimedM >= 500) {
      _lastChimedM = (distanceM / 500).floor() * 500;
      if (_lastChimedM > 0 && (_lastChimedM % 1000) != 0) {
        return MilestoneEvent.chime(_lastChimedM);
      }
    }

    return null;
  }

  MilestoneEvent? checkMilestoneWithGoal(double distanceM, double dailyGoalKm) {
    _dailyGoalKm = dailyGoalKm;
    return checkMilestone(distanceM);
  }

  void reset() {
    _lastAnnouncedKm = 0;
    _lastChimedM = 0;
    _halfwayAnnounced = false;
    _goalAnnounced = false;
    _dailyGoalKm = null;
  }

  double get lastAnnouncedKm => _lastAnnouncedKm;
  double get lastChimedM => _lastChimedM;
}

class MilestoneAudioService {
  MilestoneAudioService._();

  static Future<void> playChime() async {
    // Will be implemented with audioplayers in Phase 4
  }

  static Future<void> playVoiceAnnouncement(String text) async {
    // Will be implemented with TTS or pre-recorded audio in Phase 4
  }

  static Future<void> playMilestone(MilestoneEvent event) async {
    if (event.isChime) {
      await playChime();
    }
    if (event.isVoice) {
      await playVoiceAnnouncement(event.label);
    }
  }
}