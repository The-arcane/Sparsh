import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../hapticlang/compiler.dart';
import '../hapticlang/spec.dart';
import '../metrics/metrics.dart';
import '../platform/haptic_bridge.dart';
import 'database.dart';

const List<String> kParticipantIds = ['self', 'P01', 'P02', 'P03', 'P04'];

final hapticBridgeProvider = Provider<HapticBridge>((ref) => HapticBridge());
final hapticCompilerProvider = Provider<HapticCompiler>((ref) => const HapticCompiler());
final databaseProvider = Provider<SparshDatabase>((ref) => SparshDatabase());

final capabilitiesProvider = FutureProvider<DeviceCapabilities>((ref) async {
  return ref.read(hapticBridgeProvider).getCapabilities();
});

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.dark) {
    _load();
  }

  static const _key = 'sparsh_theme_mode';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved == 'light') {
      state = ThemeMode.light;
    } else if (saved == 'dark') {
      state = ThemeMode.dark;
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode == ThemeMode.light ? 'light' : 'dark');
  }

  Future<void> toggle() => setMode(state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
}
final environmentContextProvider =
    StateProvider<EnvironmentContext>((ref) => EnvironmentContext.quiet);

/// Null = use real detected device tier; non-null = clearly labelled Developer Fallback Preview.
final developerTierOverrideProvider = StateProvider<HardwareTier?>((ref) => null);

final effectiveTierProvider = Provider<HardwareTier>((ref) {
  final override = ref.watch(developerTierOverrideProvider);
  if (override != null) return override;
  final caps = ref.watch(capabilitiesProvider).valueOrNull;
  return caps?.detectedTier ?? HardwareTier.binary;
});

final activeParticipantIdProvider = StateProvider<String>((ref) => 'self');

final onboardingCompleteProvider = StateNotifierProvider<OnboardingNotifier, bool>((ref) {
  return OnboardingNotifier();
});

class OnboardingNotifier extends StateNotifier<bool> {
  OnboardingNotifier() : super(false) {
    _load();
  }

  static const _key = 'sparsh_onboarding_done';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool(_key) ?? false;
  }

  Future<void> complete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
    state = true;
  }

  Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, false);
    state = false;
  }
}

final userProfileProvider = StateNotifierProvider<UserProfileNotifier, UserProfile>((ref) {
  final participantId = ref.watch(activeParticipantIdProvider);
  return UserProfileNotifier(participantId);
});

class UserProfileNotifier extends StateNotifier<UserProfile> {
  UserProfileNotifier(this.participantId)
      : super(UserProfile.defaults(participantId: participantId)) {
    _load();
  }

  final String participantId;

  String get _prefsKey => 'sparsh_profile_$participantId';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) {
      state = UserProfile.defaults(participantId: participantId);
      return;
    }
    try {
      state = UserProfile.fromJson((jsonDecode(raw) as Map).cast<String, dynamic>());
    } catch (_) {
      state = UserProfile.defaults(participantId: participantId);
    }
  }

  Future<void> update(UserProfile profile) async {
    state = profile.copyWith(participantId: participantId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(state.toJson()));
  }

  Future<void> resetToDefaults() async {
    await update(UserProfile.defaults(participantId: participantId));
  }
}

final completedLessonsProvider = FutureProvider<Set<String>>((ref) async {
  return ref.read(databaseProvider).getCompletedLessons();
});

final allTrialsProvider = FutureProvider<List<TrialRecord>>((ref) async {
  return ref.read(databaseProvider).getTrials();
});

final recentEventsProvider = FutureProvider<List<HapticEventLogItem>>((ref) async {
  return ref.read(databaseProvider).getRecentEvents();
});

final savedBeaconsProvider = FutureProvider<List<SavedBeacon>>((ref) async {
  return ref.read(databaseProvider).getBeacons();
});
