class UserProfile {
  final double baselineHeartRate;
  final double baselineSleepHours;
  final double baselineSteps;
  final Map<String, int> practiceOpens;
  final Map<String, int> practiceStarts;
  final Map<String, int> practiceCompletions;
  final Map<String, double> practiceEffectiveness;

  const UserProfile({
    required this.baselineHeartRate,
    required this.baselineSleepHours,
    required this.baselineSteps,
    required this.practiceOpens,
    required this.practiceStarts,
    required this.practiceCompletions,
    required this.practiceEffectiveness,
  });

  const UserProfile.initial()
      : baselineHeartRate = 72,
        baselineSleepHours = 7,
        baselineSteps = 8000,
        practiceOpens = const {},
        practiceStarts = const {},
        practiceCompletions = const {},
        practiceEffectiveness = const {};

  bool get hasEnoughPersonalData {
    final completedSessions = practiceCompletions.values.fold<int>(
      0,
      (sum, count) => sum + count,
    );
    final measuredOutcomes = practiceEffectiveness.length;
    return completedSessions >= 5 && measuredOutcomes >= 3;
  }
}