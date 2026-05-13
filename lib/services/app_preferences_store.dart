import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/local_user_profile.dart';

class AppPreferencesStore {
  static const _settingsKey = 'app_settings';
  static const _profileKey = 'local_user_profile';
  static const _onboardingCompletedKey = 'onboarding_completed';
  static const _homeGoalPromptShownKey = 'home_goal_prompt_shown';
  static const _registeredUsersKey = 'registered_users';
  static const _currentUserIdKey = 'current_user_id';
  static const _localUserId = 'local';
  static const _guestScope = 'guest';

  const AppPreferencesStore();

  Future<AppSettings> loadSettings() async {
    final preferences = await SharedPreferences.getInstance();
    final rawSettings = preferences.getString(
      await _scopedKey(_settingsKey, preferences),
    );

    if (rawSettings == null || rawSettings.isEmpty) {
      return const AppSettings.initial();
    }

    final decoded = jsonDecode(rawSettings);
    if (decoded is! Map) {
      return const AppSettings.initial();
    }

    return AppSettings.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<void> saveSettings(AppSettings settings) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      await _scopedKey(_settingsKey, preferences),
      jsonEncode(settings.toJson()),
    );
  }

  Future<LocalUserProfile> loadProfile() async {
    final preferences = await SharedPreferences.getInstance();
    final rawProfile = preferences.getString(
      await _scopedKey(_profileKey, preferences),
    );

    if (rawProfile == null || rawProfile.isEmpty) {
      return const LocalUserProfile.empty();
    }

    final decoded = jsonDecode(rawProfile);
    if (decoded is! Map) {
      return const LocalUserProfile.empty();
    }

    return LocalUserProfile.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<void> saveProfile(LocalUserProfile profile) async {
    final preferences = await SharedPreferences.getInstance();
    await _saveProfileForCurrentUser(preferences, profile);

    final email = _normalizeEmail(profile.email);
    if (email != null) {
      final users = _loadRegisteredUsers(preferences);
      users[email] = profile.copyWith(email: email);
      await _saveRegisteredUsers(preferences, users);
    }
  }

  Future<void> registerEmailAccount(LocalUserProfile profile) async {
    final email = _normalizeEmail(profile.email);
    if (email == null) {
      throw ArgumentError('Email is required for email account');
    }

    final preferences = await SharedPreferences.getInstance();
    final users = _loadRegisteredUsers(preferences);

    if (users.containsKey(email)) {
      throw StateError('account_exists');
    }

    final normalizedProfile = profile.copyWith(email: email);
    users[email] = normalizedProfile;
    await _saveRegisteredUsers(preferences, users);
    await preferences.setString(_currentUserIdKey, email);
    await _saveProfileForCurrentUser(preferences, normalizedProfile);
    await setOnboardingCompleted(false);
    await setHomeGoalPromptShown(false);
  }

  Future<void> createLocalAccount(LocalUserProfile profile) async {
    final preferences = await SharedPreferences.getInstance();
    final localProfile = profile.copyWith(clearEmail: true, clearPassword: true);

    await preferences.setString(_currentUserIdKey, _localUserId);
    await _saveProfileForCurrentUser(preferences, localProfile);
    await setOnboardingCompleted(false);
    await setHomeGoalPromptShown(false);
  }

  Future<bool> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    if (normalizedEmail == null) {
      return false;
    }

    final preferences = await SharedPreferences.getInstance();
    final users = _loadRegisteredUsers(preferences);
    final profile = users[normalizedEmail];

    if (profile == null || profile.password != password) {
      return false;
    }

    await preferences.setString(_currentUserIdKey, normalizedEmail);
    await _saveProfileForCurrentUser(preferences, profile);
    return true;
  }

  Future<void> signOut() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_currentUserIdKey);
  }

  Future<void> deleteCurrentAccount() async {
    final preferences = await SharedPreferences.getInstance();
    final currentUserId = preferences.getString(_currentUserIdKey);

    if (currentUserId != null && currentUserId != _localUserId) {
      final users = _loadRegisteredUsers(preferences);
      users.remove(currentUserId);
      await _saveRegisteredUsers(preferences, users);
    }

    await preferences.remove(await _scopedKey(_profileKey, preferences));
    await preferences.remove(await _scopedKey(_settingsKey, preferences));
    await preferences.remove(await _scopedKey(_onboardingCompletedKey, preferences));
    await preferences.remove(await _scopedKey(_homeGoalPromptShownKey, preferences));
    await preferences.remove(_currentUserIdKey);
  }

  Future<void> clearProfile() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(await _scopedKey(_profileKey, preferences));
  }

  Future<bool> isOnboardingCompleted() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(
          await _scopedKey(_onboardingCompletedKey, preferences),
        ) ??
        false;
  }

  Future<void> setOnboardingCompleted(bool value) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(
      await _scopedKey(_onboardingCompletedKey, preferences),
      value,
    );
  }

  Future<bool> isHomeGoalPromptShown() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(
          await _scopedKey(_homeGoalPromptShownKey, preferences),
        ) ??
        false;
  }

  Future<void> setHomeGoalPromptShown(bool value) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(
      await _scopedKey(_homeGoalPromptShownKey, preferences),
      value,
    );
  }

  Future<String> currentUserScope() async {
    final preferences = await SharedPreferences.getInstance();
    return _scopeFromUserId(preferences.getString(_currentUserIdKey));
  }

  Future<String?> currentUserId() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(_currentUserIdKey);
  }

  Future<void> _saveProfileForCurrentUser(
    SharedPreferences preferences,
    LocalUserProfile profile,
  ) async {
    await preferences.setString(
      await _scopedKey(_profileKey, preferences),
      jsonEncode(profile.toJson()),
    );
  }

  Future<String> _scopedKey(
    String key,
    SharedPreferences preferences,
  ) async {
    final scope = _scopeFromUserId(preferences.getString(_currentUserIdKey));
    return '${key}_$scope';
  }

  String _scopeFromUserId(String? userId) {
    if (userId == null || userId.isEmpty) {
      return _guestScope;
    }

    return userId
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }

  Map<String, LocalUserProfile> _loadRegisteredUsers(
    SharedPreferences preferences,
  ) {
    final rawUsers = preferences.getString(_registeredUsersKey);
    if (rawUsers == null || rawUsers.isEmpty) {
      return {};
    }

    final decoded = jsonDecode(rawUsers);
    if (decoded is! Map) {
      return {};
    }

    return decoded.map((key, value) {
      if (value is! Map) {
        return MapEntry(key.toString(), const LocalUserProfile.empty());
      }

      return MapEntry(
        key.toString(),
        LocalUserProfile.fromJson(Map<String, dynamic>.from(value)),
      );
    });
  }

  Future<void> _saveRegisteredUsers(
    SharedPreferences preferences,
    Map<String, LocalUserProfile> users,
  ) async {
    final rawUsers = users.map(
      (email, profile) => MapEntry(email, profile.toJson()),
    );
    await preferences.setString(_registeredUsersKey, jsonEncode(rawUsers));
  }

  String? _normalizeEmail(String? email) {
    final normalized = email?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty || !normalized.contains('@')) {
      return null;
    }
    return normalized;
  }
}
