class LocalUserProfile {
  final String name;
  final int? age;
  final String gender;
  final String? email;
  final String? password;
  final String primaryGoal;
  final List<String> preferredPractices;
  final List<String> stressTriggers;

  const LocalUserProfile({
    required this.name,
    required this.age,
    required this.gender,
    this.email,
    this.password,
    required this.primaryGoal,
    required this.preferredPractices,
    required this.stressTriggers,
  });

  const LocalUserProfile.empty()
      : name = '',
        age = null,
        gender = 'Не указан',
        email = null,
        password = null,
        primaryGoal = '',
        preferredPractices = const [],
        stressTriggers = const [];

  bool get isCreated => name.trim().isNotEmpty || age != null || email != null;

  factory LocalUserProfile.fromJson(Map<String, dynamic> json) {
    return LocalUserProfile(
      name: json['name'] as String? ?? '',
      age: (json['age'] as num?)?.round(),
      gender: json['gender'] as String? ?? 'Не указан',
      email: json['email'] as String?,
      password: json['password'] as String?,
      primaryGoal: json['primaryGoal'] as String? ?? '',
      preferredPractices: _stringListFromJson(json['preferredPractices']),
      stressTriggers: _stringListFromJson(json['stressTriggers']),
    );
  }

  LocalUserProfile copyWith({
    String? name,
    int? age,
    bool clearAge = false,
    String? gender,
    String? email,
    bool clearEmail = false,
    String? password,
    bool clearPassword = false,
    String? primaryGoal,
    List<String>? preferredPractices,
    List<String>? stressTriggers,
  }) {
    return LocalUserProfile(
      name: name ?? this.name,
      age: clearAge ? null : age ?? this.age,
      gender: gender ?? this.gender,
      email: clearEmail ? null : email ?? this.email,
      password: clearPassword ? null : password ?? this.password,
      primaryGoal: primaryGoal ?? this.primaryGoal,
      preferredPractices: preferredPractices ?? this.preferredPractices,
      stressTriggers: stressTriggers ?? this.stressTriggers,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'age': age,
      'gender': gender,
      'email': email,
      'password': password,
      'primaryGoal': primaryGoal,
      'preferredPractices': preferredPractices,
      'stressTriggers': stressTriggers,
    };
  }

  static List<String> _stringListFromJson(Object? value) {
    if (value is! List) {
      return const [];
    }
    return value.whereType<String>().toList();
  }
}
