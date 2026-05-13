import '../models/practice_catalog.dart';
import '../models/practice_recommendation.dart';
import '../models/stress_prediction.dart';
import '../models/local_user_profile.dart';
import '../models/user_profile.dart';

class RecommendationEngine {
  const RecommendationEngine();

  List<PracticeRecommendation> recommend({
    required StressPrediction prediction,
    required UserProfile profile,
    LocalUserProfile localProfile = const LocalUserProfile.empty(),
    int limit = 3,
  }) {
    final goal = localProfile.primaryGoal.trim();
    final recommendations = PracticeCatalog.all
        .where((practice) => practice.supportedLevels.contains(prediction.level))
        .map((practice) {
          final stressFit = practice.supportedLevels.contains(prediction.level)
              ? 0.70
              : 0.0;
          final opens = profile.practiceOpens[practice.id] ?? 0;
          final completions = profile.practiceCompletions[practice.id] ?? 0;
          final starts = profile.practiceStarts[practice.id] ?? 0;
          final effectiveness = profile.practiceEffectiveness[practice.id] ?? 0.0;

          final preferenceScore =
              starts == 0 ? 0.0 : (completions / starts).clamp(0.0, 1.0);

          final popularityBoost = opens > 0 ? (opens / 10).clamp(0.0, 0.2) : 0.0;
          final featuredBoost = practice.isFeatured ? 0.05 : 0.0;
          final goalBoost = _goalBoost(goal, practice.id);

          final score = profile.hasEnoughPersonalData
              ? stressFit +
                  (0.20 * preferenceScore) +
                  (0.20 * effectiveness) +
                  popularityBoost +
                  featuredBoost +
                  goalBoost
              : stressFit + popularityBoost + featuredBoost + goalBoost;

          return PracticeRecommendation(
            practiceId: practice.id,
            score: score,
            reason: _reasonFor(
              goal: goal,
              practiceId: practice.id,
              hasEnoughPersonalData: profile.hasEnoughPersonalData,
            ),
          );
        })
        .toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    return recommendations.take(limit).toList();
  }

  double _goalBoost(String goal, String practiceId) {
    if (goal.isEmpty) {
      return 0.0;
    }

    if (goal == 'Заснуть') {
      return switch (practiceId) {
        'sleep_recovery' => 1.20,
        'ocean_sleep' => 1.10,
        'nature_sounds' => 0.95,
        'gentle_meditation' => 0.80,
        'long_audio_meditation' => 0.65,
        _ => 0.0,
      };
    }

    if (goal == 'Подготовиться к выступлению') {
      return switch (practiceId) {
        'box_breathing' => 1.15,
        'grounding_54321' => 1.05,
        'breathing_478' => 0.95,
        'short_breathing' => 0.80,
        'gentle_meditation' => 0.40,
        _ => 0.0,
      };
    }

    if (goal == 'Справиться с панической атакой') {
      return switch (practiceId) {
        'breathing_478' => 1.25,
        'box_breathing' => 1.05,
        'grounding_54321' => 0.95,
        'short_breathing' => 0.90,
        'nature_sounds' => 0.35,
        _ => 0.0,
      };
    }

    if (goal == 'Снизить тревогу') {
      return switch (practiceId) {
        'breathing_478' => 1.05,
        'box_breathing' => 0.90,
        'grounding_54321' => 0.86,
        'gentle_meditation' => 0.78,
        'nature_sounds' => 0.58,
        _ => 0.0,
      };
    }

    if (goal == 'Просто успокоиться') {
      return switch (practiceId) {
        'gentle_meditation' => 1.05,
        'nature_sounds' => 0.92,
        'ocean_sleep' => 0.78,
        'breathing_478' => 0.70,
        'box_breathing' => 0.55,
        _ => 0.0,
      };
    }

    return 0.0;
  }

  String _reasonFor({
    required String goal,
    required String practiceId,
    required bool hasEnoughPersonalData,
  }) {
    if (_goalBoost(goal, practiceId) > 0) {
      return switch (goal) {
        'Заснуть' => 'Подходит для вашей цели: мягко подготовиться ко сну',
        'Подготовиться к выступлению' =>
          'Подходит для вашей цели: выровнять дыхание и собраться',
        'Справиться с панической атакой' =>
          'Подходит для вашей цели: быстро вернуть контроль над дыханием',
        'Снизить тревогу' =>
          'Подходит для вашей цели: снизить тревожное напряжение',
        'Просто успокоиться' =>
          'Подходит для вашей цели: спокойно переключиться и выдохнуть',
        _ => 'Подходит под выбранную цель и текущее состояние',
      };
    }

    return hasEnoughPersonalData
        ? 'Подходит по уровню стресса и вашей истории выбора'
        : 'Подходит по текущему уровню стресса';
  }
}
