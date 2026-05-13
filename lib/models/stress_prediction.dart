import 'stress_analysis.dart';

class StressPrediction {
  final int stressPercent;
  final StressLevel level;
  final double lowProbability;
  final double mediumProbability;
  final double highProbability;
  final DateTime createdAt;

  const StressPrediction({
    required this.stressPercent,
    required this.level,
    required this.lowProbability,
    required this.mediumProbability,
    required this.highProbability,
    required this.createdAt,
  });

  factory StressPrediction.fromJson(Map<String, dynamic> json) {
    return StressPrediction(
      stressPercent: (json['stressPercent'] as num?)?.round() ?? 48,
      level: _levelFromName(json['level'] as String?),
      lowProbability: (json['lowProbability'] as num?)?.toDouble() ?? 0.22,
      mediumProbability:
          (json['mediumProbability'] as num?)?.toDouble() ?? 0.56,
      highProbability: (json['highProbability'] as num?)?.toDouble() ?? 0.22,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'stressPercent': stressPercent,
      'level': level.name,
      'lowProbability': lowProbability,
      'mediumProbability': mediumProbability,
      'highProbability': highProbability,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  StressAnalysis toAnalysis(List<String> recommendedPracticeIds) {
    return StressAnalysis(
      stressPercent: stressPercent,
      level: level,
      recommendedPracticeIds: recommendedPracticeIds,
    );
  }

  static StressLevel _levelFromName(String? name) {
    switch (name) {
      case 'low':
        return StressLevel.low;
      case 'high':
        return StressLevel.high;
      case 'medium':
      default:
        return StressLevel.medium;
    }
  }
}
