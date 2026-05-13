import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/stress_analysis.dart';
import '../models/stress_prediction.dart';
import '../screens/manual_input_screen.dart';

class StressApiService {
  final String baseUrl;

  const StressApiService({
    this.baseUrl = 'http://10.0.2.2:8000',
  });

  Future<StressPrediction> predictStress({
    required ManualInputData data,
    required double baselineHeartRate,
  }) async {
    final uri = Uri.parse('$baseUrl/predict-stress/manual');

    final response = await http
        .post(
          uri,
          headers: const {
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'heartRate': data.heartRate,
            'sleepHours': data.sleepHours,
            'sleepQuality': data.sleepQuality,
            'steps': data.steps,
            'baselineHeartRate': baselineHeartRate,
          }),
        )
        .timeout(const Duration(seconds: 4));

    if (response.statusCode != 200) {
      throw Exception('Stress API error: ${response.statusCode}');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;

    return StressPrediction(
      stressPercent: (json['stressPercent'] as num).round(),
      level: _parseStressLevel(json['level'] as String),
      lowProbability: (json['lowProbability'] as num).toDouble(),
      mediumProbability: (json['mediumProbability'] as num).toDouble(),
      highProbability: (json['highProbability'] as num).toDouble(),
      createdAt: DateTime.now(),
    );
  }

  StressLevel _parseStressLevel(String value) {
    switch (value) {
      case 'low':
        return StressLevel.low;
      case 'medium':
        return StressLevel.medium;
      case 'high':
        return StressLevel.high;
      default:
        return StressLevel.medium;
    }
  }
}
