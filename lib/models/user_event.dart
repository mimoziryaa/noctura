import 'manual_input_snapshot.dart';
import 'stress_prediction.dart';

enum UserEventType {
  manualMetricsSaved,
  practiceOpened,
  practiceStarted,
  practiceCompleted,
  followupPredictionCaptured,
}

class UserEvent {
  final UserEventType type;
  final DateTime occurredAt;
  final String? practiceId;
  final ManualInputSnapshot? metrics;
  final StressPrediction? prediction;

  const UserEvent({
    required this.type,
    required this.occurredAt,
    this.practiceId,
    this.metrics,
    this.prediction,
  });

  factory UserEvent.fromJson(Map<String, dynamic> json) {
    final metricsJson = json['metrics'];
    final predictionJson = json['prediction'];

    return UserEvent(
      type: _typeFromName(json['type'] as String?),
      occurredAt: DateTime.tryParse(json['occurredAt'] as String? ?? '') ??
          DateTime.now(),
      practiceId: json['practiceId'] as String?,
      metrics: metricsJson is Map<String, dynamic>
          ? ManualInputSnapshot.fromJson(metricsJson)
          : null,
      prediction: predictionJson is Map<String, dynamic>
          ? StressPrediction.fromJson(predictionJson)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type.name,
      'occurredAt': occurredAt.toIso8601String(),
      'practiceId': practiceId,
      'metrics': metrics?.toJson(),
      'prediction': prediction?.toJson(),
    };
  }

  static UserEventType _typeFromName(String? name) {
    switch (name) {
      case 'practiceOpened':
        return UserEventType.practiceOpened;
      case 'practiceStarted':
        return UserEventType.practiceStarted;
      case 'practiceCompleted':
        return UserEventType.practiceCompleted;
      case 'followupPredictionCaptured':
        return UserEventType.followupPredictionCaptured;
      case 'manualMetricsSaved':
      default:
        return UserEventType.manualMetricsSaved;
    }
  }
}
