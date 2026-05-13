enum StressLevel {
  low,
  medium,
  high,
}

class StressAnalysis {
  final int stressPercent;
  final StressLevel level;
  final List<String> recommendedPracticeIds;

  const StressAnalysis({
    required this.stressPercent,
    required this.level,
    required this.recommendedPracticeIds,
  });
}
