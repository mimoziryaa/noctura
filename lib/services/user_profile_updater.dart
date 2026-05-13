import '../models/manual_input_snapshot.dart';
import '../models/user_event.dart';
import '../models/user_profile.dart';

class UserProfileUpdater {
  const UserProfileUpdater();

  UserProfile rebuildFromHistory(List<UserEvent> events) {
    final dailySnapshots = _buildDailySnapshots(events);

    final practiceOpens = <String, int>{};
    final practiceStarts = <String, int>{};
    final practiceCompletions = <String, int>{};
    final practiceEffectiveness = <String, List<double>>{};

    for (final event in events) {
      final practiceId = event.practiceId;
      if (practiceId == null) {
        continue;
      }

      switch (event.type) {
        case UserEventType.practiceOpened:
          practiceOpens.update(practiceId, (value) => value + 1, ifAbsent: () => 1);
          break;
        case UserEventType.practiceStarted:
          practiceStarts.update(practiceId, (value) => value + 1, ifAbsent: () => 1);
          break;
        case UserEventType.practiceCompleted:
          practiceCompletions.update(
            practiceId,
            (value) => value + 1,
            ifAbsent: () => 1,
          );
          break;
        case UserEventType.followupPredictionCaptured:
          final probability = event.prediction == null
              ? null
              : 1.0 - (event.prediction!.stressPercent / 100.0);
          if (probability != null) {
            practiceEffectiveness.putIfAbsent(practiceId, () => []).add(probability);
          }
          break;
        case UserEventType.manualMetricsSaved:
          break;
      }
    }

    return UserProfile(
      baselineHeartRate: _robustAverage(
        dailySnapshots
            .map((snapshot) => snapshot.heartRate)
            .where((value) => value >= 45 && value <= 95)
            .toList(),
        fallback: 72,
      ),
      baselineSleepHours: _robustAverage(
        dailySnapshots
            .map((snapshot) => snapshot.sleepHours)
            .where((value) => value >= 4.5 && value <= 10)
            .toList(),
        fallback: 7,
      ),
      baselineSteps: _robustAverage(
        dailySnapshots
            .map((snapshot) => snapshot.steps)
            .where((value) => value >= 1000 && value <= 25000)
            .toList(),
        fallback: 8000,
      ),
      practiceOpens: practiceOpens,
      practiceStarts: practiceStarts,
      practiceCompletions: practiceCompletions,
      practiceEffectiveness: {
        for (final entry in practiceEffectiveness.entries)
          entry.key: _average(entry.value, fallback: 0.0),
      },
    );
  }

  double _average(List<double> values, {required double fallback}) {
    if (values.isEmpty) {
      return fallback;
    }
    final sum = values.fold<double>(0, (current, value) => current + value);
    return sum / values.length;
  }

  double _robustAverage(List<double> values, {required double fallback}) {
    if (values.isEmpty) {
      return fallback;
    }

    final sorted = [...values]..sort();

    if (sorted.length <= 2) {
      return _average(sorted, fallback: fallback);
    }

    final trimmed = sorted.sublist(1, sorted.length - 1);
    return _average(trimmed, fallback: fallback);
  }

  List<ManualInputSnapshot> _buildDailySnapshots(List<UserEvent> events) {
    final grouped = <DateTime, List<ManualInputSnapshot>>{};

    for (final event in events) {
      if (event.type != UserEventType.manualMetricsSaved ||
          event.metrics == null) {
        continue;
      }

      final day = DateTime(
        event.occurredAt.year,
        event.occurredAt.month,
        event.occurredAt.day,
      );
      grouped.putIfAbsent(day, () => []).add(event.metrics!);
    }

    final days = grouped.keys.toList()..sort();
    final recentDays = days.length > 14 ? days.sublist(days.length - 14) : days;

    return recentDays.map((day) {
      final snapshots = grouped[day]!;
      return ManualInputSnapshot(
        heartRate: _average(
          snapshots.map((snapshot) => snapshot.heartRate).toList(),
          fallback: 72,
        ),
        sleepHours: _average(
          snapshots.map((snapshot) => snapshot.sleepHours).toList(),
          fallback: 7,
        ),
        sleepQuality: _averageSleepQuality(snapshots),
        steps: _average(
          snapshots.map((snapshot) => snapshot.steps).toList(),
          fallback: 8000,
        ),
      );
    }).toList();
  }

  String _averageSleepQuality(List<ManualInputSnapshot> snapshots) {
    final averageScore = _average(
      snapshots
          .map((snapshot) => _sleepQualityScore(snapshot.sleepQuality))
          .toList(),
      fallback: 3,
    );

    if (averageScore < 1.5) {
      return 'Плохое';
    }
    if (averageScore < 2.5) {
      return 'Среднее';
    }
    if (averageScore < 3.5) {
      return 'Хорошее';
    }
    return 'Отличное';
  }

  double _sleepQualityScore(String quality) {
    switch (quality) {
      case 'Плохое':
        return 1;
      case 'Среднее':
        return 2;
      case 'Хорошее':
        return 3;
      case 'Отличное':
        return 4;
      default:
        return 3;
    }
  }
}
