import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_event.dart';
import 'app_preferences_store.dart';

class UserHistoryStore {
  static const _storageKey = 'user_history_events';
  static const _preferencesStore = AppPreferencesStore();
  static final List<UserEvent> _events = [];
  static bool _loaded = false;
  static String? _loadedStorageKey;

  Future<void> append(UserEvent event) async {
    await _ensureLoaded();
    _events.add(event);
    await _save();
  }

  Future<List<UserEvent>> loadAll() async {
    await _ensureLoaded();
    return List<UserEvent>.unmodifiable(_events);
  }

  Future<void> clear() async {
    await _ensureLoaded();
    _events.clear();
    await _save();
  }

  Future<void> _ensureLoaded() async {
    final storageKey = await _currentStorageKey();

    if (_loaded && _loadedStorageKey == storageKey) {
      return;
    }

    final preferences = await SharedPreferences.getInstance();
    final rawEvents = preferences.getString(storageKey);

    _events
      ..clear()
      ..addAll(_decodeEvents(rawEvents));
    _loaded = true;
    _loadedStorageKey = storageKey;
  }

  Future<void> _save() async {
    final preferences = await SharedPreferences.getInstance();
    final storageKey = _loadedStorageKey ?? await _currentStorageKey();
    final rawEvents = jsonEncode(
      _events.map((event) => event.toJson()).toList(),
    );
    await preferences.setString(storageKey, rawEvents);
  }

  Future<String> _currentStorageKey() async {
    final scope = await _preferencesStore.currentUserScope();
    return '${_storageKey}_$scope';
  }

  List<UserEvent> _decodeEvents(String? rawEvents) {
    if (rawEvents == null || rawEvents.isEmpty) {
      return const [];
    }

    final decoded = jsonDecode(rawEvents);
    if (decoded is! List) {
      return const [];
    }

    return decoded
        .whereType<Map>()
        .map((event) => UserEvent.fromJson(Map<String, dynamic>.from(event)))
        .toList();
  }
}
