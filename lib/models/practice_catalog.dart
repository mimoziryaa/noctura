import 'stress_analysis.dart';

enum PracticeKind {
  breathing,
  meditation,
  sound,
}

enum PracticeAlbum {
  sleep,
  calm,
  focus,
}

enum BreathingPhaseType {
  inhale,
  hold,
  exhale,
}

class BreathingPhase {
  final BreathingPhaseType type;
  final int seconds;

  const BreathingPhase({
    required this.type,
    required this.seconds,
  });
}

class PracticeDefinition {
  final String id;
  final String title;
  final String subtitle;
  final PracticeKind kind;
  final List<PracticeAlbum> albums;
  final List<StressLevel> supportedLevels;
  final bool isFeatured;
  final int minutes;
  final List<String> steps;
  final String imageHint;
  final String soundTitle;
  final List<BreathingPhase> breathingPattern;

  const PracticeDefinition({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.kind,
    required this.albums,
    required this.supportedLevels,
    required this.minutes,
    required this.steps,
    required this.imageHint,
    required this.soundTitle,
    this.breathingPattern = const [],
    this.isFeatured = false,
  });
}

class PracticeAlbumDefinition {
  final PracticeAlbum album;
  final String title;
  final String subtitle;
  final String iconAsset;

  const PracticeAlbumDefinition({
    required this.album,
    required this.title,
    required this.subtitle,
    required this.iconAsset,
  });
}

class PracticeCatalog {
  static const breathing478 = PracticeDefinition(
    id: 'breathing_478',
    title: 'Дыхание 4-7-8',
    subtitle: 'Быстро снижает напряжение через длинный выдох',
    kind: PracticeKind.breathing,
    albums: [PracticeAlbum.calm, PracticeAlbum.sleep],
    supportedLevels: [StressLevel.high, StressLevel.medium],
    minutes: 5,
    imageHint: 'Вдох 4 сек → пауза 7 сек → выдох 8 сек',
    soundTitle: 'Тихий воздух',
    breathingPattern: [
      BreathingPhase(type: BreathingPhaseType.inhale, seconds: 4),
      BreathingPhase(type: BreathingPhaseType.hold, seconds: 7),
      BreathingPhase(type: BreathingPhaseType.exhale, seconds: 8),
    ],
    steps: [
      'Сядьте удобно и расслабьте плечи.',
      'Вдохните через нос на 4 счёта.',
      'Задержите дыхание на 7 счётов.',
      'Медленно выдохните на 8 счётов.',
      'Повторите цикл 4-6 раз.',
    ],
    isFeatured: true,
  );

  static const boxBreathing = PracticeDefinition(
    id: 'box_breathing',
    title: 'Box Breathing',
    subtitle: 'Ровный ритм для концентрации и контроля',
    kind: PracticeKind.breathing,
    albums: [PracticeAlbum.focus, PracticeAlbum.calm],
    supportedLevels: [StressLevel.medium, StressLevel.high],
    minutes: 6,
    imageHint: '4 стороны: вдох, пауза, выдох, пауза',
    soundTitle: 'Мягкий метроном',
    breathingPattern: [
      BreathingPhase(type: BreathingPhaseType.inhale, seconds: 4),
      BreathingPhase(type: BreathingPhaseType.hold, seconds: 4),
      BreathingPhase(type: BreathingPhaseType.exhale, seconds: 4),
      BreathingPhase(type: BreathingPhaseType.hold, seconds: 4),
    ],
    steps: [
      'Представьте квадрат.',
      'Вдохните на 4 счёта по первой стороне.',
      'Задержите дыхание на 4 счёта.',
      'Выдохните на 4 счёта.',
      'Снова пауза на 4 счёта и повтор.',
    ],
    isFeatured: true,
  );

  static const natureSounds = PracticeDefinition(
    id: 'nature_sounds',
    title: 'Звуки природы',
    subtitle: 'Фоновый плеер для мягкого восстановления',
    kind: PracticeKind.sound,
    albums: [PracticeAlbum.sleep, PracticeAlbum.calm],
    supportedLevels: [StressLevel.low, StressLevel.medium],
    minutes: 8,
    imageHint: 'Лес, дождь и спокойный вечер',
    soundTitle: 'Дождь и лес',
    steps: [
      'Выберите комфортную громкость.',
      'Положите телефон рядом, но не держите в руках.',
      'Сфокусируйтесь на самом дальнем звуке.',
      'Если мысли отвлекают, мягко вернитесь к звуку.',
    ],
    isFeatured: true,
  );

  static const gentleMeditation = PracticeDefinition(
    id: 'gentle_meditation',
    title: 'Нежное спокойствие',
    subtitle: 'Медитация с простыми телесными подсказками',
    kind: PracticeKind.meditation,
    albums: [PracticeAlbum.calm, PracticeAlbum.sleep],
    supportedLevels: [StressLevel.low, StressLevel.medium],
    minutes: 10,
    imageHint: 'Ладонь на груди, внимание к дыханию',
    soundTitle: 'Тёплый фон',
    steps: [
      'Сядьте или лягте удобно.',
      'Положите ладонь на грудь или живот.',
      'Заметьте, как тело двигается на вдохе.',
      'На выдохе отпускайте напряжение в плечах.',
      'Повторяйте фразу: “Сейчас я в безопасности”.',
    ],
    isFeatured: true,
  );

  static const sleepRecovery = PracticeDefinition(
    id: 'sleep_recovery',
    title: 'Для сна',
    subtitle: 'Медленное расслабление перед сном',
    kind: PracticeKind.meditation,
    albums: [PracticeAlbum.sleep],
    supportedLevels: [StressLevel.high, StressLevel.medium],
    minutes: 12,
    imageHint: 'Сканирование тела сверху вниз',
    soundTitle: 'Ночной шум',
    steps: [
      'Лягте и уберите лишний свет.',
      'Расслабьте лицо, челюсть и язык.',
      'Перенесите внимание к плечам и рукам.',
      'Медленно расслабьте живот, ноги и стопы.',
      'Позвольте дыханию стать тише.',
    ],
  );

  static const longAudioMeditation = PracticeDefinition(
    id: 'long_audio_meditation',
    title: 'Глубокая медитация',
    subtitle: 'Длинная практика для высокого напряжения',
    kind: PracticeKind.meditation,
    albums: [PracticeAlbum.calm],
    supportedLevels: [StressLevel.high],
    minutes: 15,
    imageHint: 'Медленный свет и точка внимания',
    soundTitle: 'Глубокий эмбиент',
    steps: [
      'Найдите устойчивую позу.',
      'Сделайте три спокойных выдоха.',
      'Наблюдайте ощущения в теле без оценки.',
      'Если появляется мысль, назовите её “мысль”.',
      'Вернитесь к дыханию и ощущению опоры.',
    ],
  );

  static const shortBreathing = PracticeDefinition(
    id: 'short_breathing',
    title: 'Короткое дыхание',
    subtitle: 'Быстрая техника на 4 минуты',
    kind: PracticeKind.breathing,
    albums: [PracticeAlbum.focus, PracticeAlbum.calm],
    supportedLevels: [StressLevel.low],
    minutes: 4,
    imageHint: 'Вдох носом, длинный спокойный выдох',
    soundTitle: 'Лёгкий ритм',
    breathingPattern: [
      BreathingPhase(type: BreathingPhaseType.inhale, seconds: 3),
      BreathingPhase(type: BreathingPhaseType.exhale, seconds: 5),
    ],
    steps: [
      'Выпрямите спину без напряжения.',
      'Вдохните на 3 счёта.',
      'Выдохните на 5 счётов.',
      'Сделайте 8-10 повторов.',
    ],
  );

  static const oceanSleep = PracticeDefinition(
    id: 'ocean_sleep',
    title: 'Океан для сна',
    subtitle: 'Мягкие волны для засыпания',
    kind: PracticeKind.sound,
    albums: [PracticeAlbum.sleep],
    supportedLevels: [StressLevel.low, StressLevel.medium, StressLevel.high],
    minutes: 14,
    imageHint: 'Тёмная вода, ровные волны, спокойный берег',
    soundTitle: 'Океанские волны',
    steps: [
      'Уменьшите яркость экрана.',
      'Включите звук на комфортной громкости.',
      'Дышите медленно, не стараясь контролировать сон.',
      'Представьте, как волна уносит лишние мысли.',
    ],
  );

  static const grounding54321 = PracticeDefinition(
    id: 'grounding_54321',
    title: 'Заземление 5-4-3-2-1',
    subtitle: 'Помогает вернуться в момент при тревоге',
    kind: PracticeKind.meditation,
    albums: [PracticeAlbum.focus, PracticeAlbum.calm],
    supportedLevels: [StressLevel.medium, StressLevel.high],
    minutes: 7,
    imageHint: '5 предметов, 4 ощущения, 3 звука',
    soundTitle: 'Тихий фон',
    steps: [
      'Назовите 5 предметов, которые видите.',
      'Заметьте 4 телесных ощущения.',
      'Услышьте 3 звука вокруг.',
      'Назовите 2 запаха или вкуса.',
      'Сделайте 1 медленный выдох.',
    ],
  );

  static const List<PracticeDefinition> all = [
    breathing478,
    boxBreathing,
    natureSounds,
    gentleMeditation,
    sleepRecovery,
    longAudioMeditation,
    shortBreathing,
    oceanSleep,
    grounding54321,
  ];

  static const List<PracticeAlbumDefinition> albums = [
    PracticeAlbumDefinition(
      album: PracticeAlbum.sleep,
      title: 'Для сна',
      subtitle: 'Звуки, дыхание и медитации для засыпания',
      iconAsset: 'assets/icons/Activity.svg',
    ),
    PracticeAlbumDefinition(
      album: PracticeAlbum.calm,
      title: 'Успокоиться',
      subtitle: 'Практики для тревоги и напряжения',
      iconAsset: 'assets/icons/Coffee.svg',
    ),
    PracticeAlbumDefinition(
      album: PracticeAlbum.focus,
      title: 'Собраться',
      subtitle: 'Перед учёбой, выступлением или делом',
      iconAsset: 'assets/icons/Grid.svg',
    ),
  ];

  static PracticeDefinition? byId(String id) {
    for (final practice in all) {
      if (practice.id == id) return practice;
    }
    return null;
  }

  static List<PracticeDefinition> byAlbum(PracticeAlbum album) {
    return all.where((practice) => practice.albums.contains(album)).toList();
  }
}
