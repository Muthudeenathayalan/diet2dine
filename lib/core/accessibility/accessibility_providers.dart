import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Keys for persistence
const String _keyLargerText = 'pref_larger_text';
const String _keyMotionEnabled = 'pref_motion_enabled';

enum AppThemeMode { light }

class AccessibilityPreferences {
  final bool largerText;
  final bool motionEnabled;
  final AppThemeMode themeMode;

  const AccessibilityPreferences({
    this.largerText = false,
    this.motionEnabled = true,
    this.themeMode = AppThemeMode.light,
  });

  AccessibilityPreferences copyWith({
    bool? largerText,
    bool? motionEnabled,
    AppThemeMode? themeMode,
  }) {
    return AccessibilityPreferences(
      largerText: largerText ?? this.largerText,
      motionEnabled: motionEnabled ?? this.motionEnabled,
      themeMode: AppThemeMode.light,
    );
  }

  /// Scale factor based on user preference: 1.0 (default 18px body) or 1.25 (larger text)
  double get fontScaleMultiplier => largerText ? 1.25 : 1.0;

  ThemeMode get flutterThemeMode => ThemeMode.light;
}

class AccessibilityNotifier extends Notifier<AccessibilityPreferences> {
  SharedPreferences? get _prefs => ref.read(sharedPreferencesProvider);

  @override
  AccessibilityPreferences build() {
    final prefs = ref.watch(sharedPreferencesProvider);

    return AccessibilityPreferences(
      largerText: prefs?.getBool(_keyLargerText) ?? false,
      motionEnabled: prefs?.getBool(_keyMotionEnabled) ?? true,
      themeMode: AppThemeMode.light,
    );
  }

  Future<void> toggleLargerText() async {
    final next = !state.largerText;
    state = state.copyWith(largerText: next);
    await _prefs?.setBool(_keyLargerText, next);
  }

  Future<void> setLargerText(bool value) async {
    state = state.copyWith(largerText: value);
    await _prefs?.setBool(_keyLargerText, value);
  }

  Future<void> toggleMotion() async {
    final next = !state.motionEnabled;
    state = state.copyWith(motionEnabled: next);
    await _prefs?.setBool(_keyMotionEnabled, next);
  }

  Future<void> setMotion(bool value) async {
    state = state.copyWith(motionEnabled: value);
    await _prefs?.setBool(_keyMotionEnabled, value);
  }
}

final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

final accessibilityProvider =
    NotifierProvider<AccessibilityNotifier, AccessibilityPreferences>(
      AccessibilityNotifier.new,
    );
