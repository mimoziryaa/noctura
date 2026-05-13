class ManualInputSnapshot {
  final double heartRate;
  final double sleepHours;
  final String sleepQuality;
  final double steps;

  const ManualInputSnapshot({
    required this.heartRate,
    required this.sleepHours,
    required this.sleepQuality,
    required this.steps,
  });

  factory ManualInputSnapshot.fromJson(Map<String, dynamic> json) {
    return ManualInputSnapshot(
      heartRate: (json['heartRate'] as num?)?.toDouble() ?? 72,
      sleepHours: (json['sleepHours'] as num?)?.toDouble() ?? 7,
      sleepQuality: json['sleepQuality'] as String? ?? 'Хорошее',
      steps: (json['steps'] as num?)?.toDouble() ?? 8000,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'heartRate': heartRate,
      'sleepHours': sleepHours,
      'sleepQuality': sleepQuality,
      'steps': steps,
    };
  }
}
