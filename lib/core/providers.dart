import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../hapticlang/app_catalog.dart';
import '../hapticlang/compiler.dart';
import '../hapticlang/iconic_touches.dart';
import '../hapticlang/spec.dart';
import '../hapticlang/urgency_classifier.dart';
import '../metrics/metrics.dart';
import '../platform/haptic_bridge.dart';
import '../platform/relay_bridge.dart';
import 'database.dart';

const List<String> kParticipantIds = [
  'self',
  'P01', 'P02', 'P03', 'P04', 'P05', 'P06', 'P07', 'P08',
  'P09', 'P10', 'P11', 'P12', 'P13', 'P14', 'P15', 'P16',
  'P17', 'P18', 'P19', 'P20', 'P21', 'P22', 'P23', 'P24',
  'BLV01', 'BLV02', 'BLV03', 'BLV04', 'BLV05',
];

final hapticBridgeProvider = Provider<HapticBridge>((ref) => HapticBridge());
final relayBridgeProvider = Provider<RelayBridge>((ref) => RelayBridge());
final hapticCompilerProvider = Provider<HapticCompiler>((ref) => const HapticCompiler());
final iconicCompilerProvider = Provider<IconicTouchCompiler>((ref) => const IconicTouchCompiler());
final databaseProvider = Provider<SparshDatabase>((ref) => SparshDatabase());

final capabilitiesProvider = FutureProvider<DeviceCapabilities>((ref) async {
  return ref.read(hapticBridgeProvider).getCapabilities();
});

/// Global screen-wide synced ripple trigger ("See What You Feel").
class FeelRippleSignal {
  const FeelRippleSignal({
    required this.id,
    required this.color,
    required this.durationMs,
    this.isImportant = false,
  });

  final int id;
  final Color color;
  final int durationMs;
  final bool isImportant;
}

final feelRippleProvider = StateProvider<FeelRippleSignal?>((ref) => null);

/// Plays any [HapticPattern] AND fires the synced Aurora screen ripple.
Future<void> playWithRipple(
  WidgetRef ref,
  HapticPattern pattern, {
  Color? color,
  bool isImportant = false,
}) async {
  final nextId = (ref.read(feelRippleProvider)?.id ?? 0) + 1;
  ref.read(feelRippleProvider.notifier).state = FeelRippleSignal(
    id: nextId,
    color: color ?? (isImportant ? const Color(0xFFF43F5E) : const Color(0xFFF59E0B)),
    durationMs: pattern.totalMs.clamp(280, 2600),
    isImportant: isImportant,
  );
  await ref.read(hapticBridgeProvider).playPattern(pattern);
}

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
    } else if (saved == 'system') {
      state = ThemeMode.system;
    } else if (saved == 'dark') {
      state = ThemeMode.dark;
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    final str = mode == ThemeMode.light
        ? 'light'
        : (mode == ThemeMode.system ? 'system' : 'dark');
    await prefs.setString(_key, str);
  }

  Future<void> toggle() => setMode(state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
}

/// Evaluator Mode is available in both Hackathon & Play Store builds (OFF by default
/// for everyday users; 1-tap ON via Walkthrough or Settings for judges/reviewers).
const bool kEnableEvaluatorModeOption = true;

/// Live trigger to open or close the interactive 6-step Guided Walkthrough.
final activeTourProvider = StateProvider<bool>((ref) => false);

/// Complete Sparsh 2.0 user preferences (Simple vs Pro Code, name, VIPs, per-app rules, quiet hours, Expert Mode).
class SparshSettings {
  const SparshSettings({
    this.userName = '',
    this.feelMode = 'simple', // simple | pro
    this.strengthScale = 1.0,
    this.expertMode = false,
    this.evaluatorMode = false,
    this.heroStyle = 'core', // core | shield | spam | ai
    this.envContext = 'auto', // auto | quiet | pocket | walking | noisy
    this.alertsEnabled = true,
    this.mutePromos = true,
    this.quietEnabled = false,
    this.quietStartHour = 23,
    this.quietEndHour = 7,
    this.riderModeEnabled = false,
    this.favourites = const [],
    this.appRules = const {},
    this.taughtExamples = const [],
  });

  final String userName;
  final String feelMode;
  final double strengthScale;
  final bool expertMode;
  final bool evaluatorMode;
  final String heroStyle;
  final String envContext;
  final bool alertsEnabled;
  final bool mutePromos;
  final bool quietEnabled;
  final int quietStartHour;
  final int quietEndHour;
  final bool riderModeEnabled;
  final List<String> favourites;
  final Map<String, AppTouchRule> appRules;
  final List<UserTaughtExample> taughtExamples;

  bool get isSimpleMode => feelMode == 'simple';
  bool get isEvaluatorActive => kEnableEvaluatorModeOption && evaluatorMode;

  EnvironmentContext get resolvedEnvironmentContext => switch (envContext) {
        'pocket' => EnvironmentContext.pocket,
        'walking' => EnvironmentContext.walking,
        'noisy' => EnvironmentContext.noisy,
        _ => EnvironmentContext.quiet,
      };

  OfflineUrgencyClassifier buildClassifier() =>
      OfflineUrgencyClassifier(userExamples: taughtExamples);

  SparshSettings copyWith({
    String? userName,
    String? feelMode,
    double? strengthScale,
    bool? expertMode,
    bool? evaluatorMode,
    String? heroStyle,
    String? envContext,
    bool? alertsEnabled,
    bool? mutePromos,
    bool? quietEnabled,
    int? quietStartHour,
    int? quietEndHour,
    bool? riderModeEnabled,
    List<String>? favourites,
    Map<String, AppTouchRule>? appRules,
    List<UserTaughtExample>? taughtExamples,
  }) {
    return SparshSettings(
      userName: userName ?? this.userName,
      feelMode: feelMode ?? this.feelMode,
      strengthScale: strengthScale ?? this.strengthScale,
      expertMode: expertMode ?? this.expertMode,
      evaluatorMode: evaluatorMode ?? this.evaluatorMode,
      heroStyle: heroStyle ?? this.heroStyle,
      envContext: envContext ?? this.envContext,
      alertsEnabled: alertsEnabled ?? this.alertsEnabled,
      mutePromos: mutePromos ?? this.mutePromos,
      quietEnabled: quietEnabled ?? this.quietEnabled,
      quietStartHour: quietStartHour ?? this.quietStartHour,
      quietEndHour: quietEndHour ?? this.quietEndHour,
      riderModeEnabled: riderModeEnabled ?? this.riderModeEnabled,
      favourites: favourites ?? this.favourites,
      appRules: appRules ?? this.appRules,
      taughtExamples: taughtExamples ?? this.taughtExamples,
    );
  }
}

final sparshSettingsProvider = StateNotifierProvider<SparshSettingsNotifier, SparshSettings>((ref) {
  return SparshSettingsNotifier(ref);
});

class SparshSettingsNotifier extends StateNotifier<SparshSettings> {
  SparshSettingsNotifier(this._ref) : super(const SparshSettings()) {
    _load();
  }

  final Ref _ref;

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final rawRules = prefs.getString('sparsh_app_rules');
    final rules = <String, AppTouchRule>{};
    if (rawRules != null) {
      try {
        final decoded = (jsonDecode(rawRules) as Map).cast<String, dynamic>();
        for (final entry in decoded.entries) {
          rules[entry.key] = AppTouchRule.fromJson((entry.value as Map).cast<String, dynamic>());
        }
      } catch (_) {}
    }

    final taughtRaw = prefs.getString('sparsh_ai_taught');
    var taught = const <UserTaughtExample>[];
    if (taughtRaw != null) {
      try {
        taught = (jsonDecode(taughtRaw) as List)
            .map((e) => UserTaughtExample.fromJson((e as Map).cast<String, dynamic>()))
            .toList();
      } catch (_) {}
    }

    state = SparshSettings(
      userName: prefs.getString('sparsh_user_name') ?? '',
      feelMode: prefs.getString('sparsh_feel_mode') ?? 'simple',
      strengthScale: prefs.getDouble('sparsh_strength_scale') ?? 1.0,
      expertMode: prefs.getBool('sparsh_expert_mode') ?? false,
      evaluatorMode: prefs.getBool('sparsh_evaluator_mode') ?? false,
      heroStyle: prefs.getString('sparsh_hero_style') ?? 'core',
      envContext: prefs.getString('sparsh_env_context') ?? 'auto',
      alertsEnabled: prefs.getBool('sparsh_relay_active') ?? true,
      mutePromos: prefs.getBool('sparsh_relay_mute_promo') ?? true,
      quietEnabled: prefs.getBool('sparsh_quiet_enabled') ?? false,
      quietStartHour: prefs.getInt('sparsh_quiet_start') ?? 23,
      quietEndHour: prefs.getInt('sparsh_quiet_end') ?? 7,
      riderModeEnabled: prefs.getBool('sparsh_rider_mode') ?? false,
      favourites: prefs.getStringList('sparsh_relay_favs') ?? const [],
      appRules: rules,
      taughtExamples: taught,
    );
    await syncToNative();
  }

  Future<void> update(SparshSettings next) async {
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sparsh_user_name', next.userName);
    await prefs.setString('sparsh_feel_mode', next.feelMode);
    await prefs.setDouble('sparsh_strength_scale', next.strengthScale);
    await prefs.setBool('sparsh_expert_mode', next.expertMode);
    await prefs.setBool('sparsh_evaluator_mode', next.evaluatorMode);
    await prefs.setString('sparsh_hero_style', next.heroStyle);
    await prefs.setString('sparsh_env_context', next.envContext);
    await prefs.setBool('sparsh_relay_active', next.alertsEnabled);
    await prefs.setBool('sparsh_relay_mute_promo', next.mutePromos);
    await prefs.setBool('sparsh_quiet_enabled', next.quietEnabled);
    await prefs.setInt('sparsh_quiet_start', next.quietStartHour);
    await prefs.setInt('sparsh_quiet_end', next.quietEndHour);
    await prefs.setBool('sparsh_rider_mode', next.riderModeEnabled);
    await prefs.setStringList('sparsh_relay_favs', next.favourites);
    await prefs.setString(
      'sparsh_app_rules',
      jsonEncode({for (final e in next.appRules.entries) e.key: e.value.toJson()}),
    );
    await prefs.setString(
      'sparsh_ai_taught',
      jsonEncode(next.taughtExamples.map((e) => e.toJson()).toList()),
    );
    await syncToNative();
  }

  Future<void> setAppRule(AppTouchRule rule) async {
    final map = Map<String, AppTouchRule>.from(state.appRules);
    map[rule.packageName] = rule;
    await update(state.copyWith(appRules: map));
  }

  Future<void> addVip(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    if (state.favourites.any((f) => f.toLowerCase() == clean.toLowerCase())) return;
    await update(state.copyWith(favourites: [...state.favourites, clean]));
  }

  Future<void> removeVip(String name) async {
    await update(
      state.copyWith(favourites: state.favourites.where((f) => f != name).toList()),
    );
  }

  Future<void> teachAlertFeedback({
    required String pkg,
    required String appName,
    required AlertImportance desired,
  }) async {
    final base = state.appRules[pkg] ??
        AppTouchRule(
          packageName: pkg,
          appName: appName,
          touch: lookupApp(pkg, fallbackLabel: appName).defaultTouch,
        );
    final levelStr = desired == AlertImportance.important
        ? 'important'
        : (desired == AlertImportance.ignore ? 'mute' : 'normal');
    final urgency = desired == AlertImportance.important
        ? Urgency.high
        : (desired == AlertImportance.ignore ? Urgency.low : Urgency.normal);
    final nextTaught = [
      ...state.taughtExamples,
      UserTaughtExample(text: appName, urgency: urgency),
    ];
    final map = Map<String, AppTouchRule>.from(state.appRules);
    if (pkg.isNotEmpty) {
      map[pkg] = base.copyWith(level: levelStr);
    }
    await update(state.copyWith(appRules: map, taughtExamples: nextTaught));
  }

  Future<void> syncToNative() async {
    await _ref.read(relayBridgeProvider).syncRelayTable(
          compiler: _ref.read(hapticCompilerProvider),
          tier: _ref.read(effectiveTierProvider),
          profile: _ref.read(userProfileProvider),
          context: _ref.read(environmentContextProvider),
          enabled: state.alertsEnabled,
          favourites: state.favourites,
          feelMode: state.feelMode,
          strengthScale: state.strengthScale,
          appRules: state.appRules,
          quietEnabled: state.quietEnabled,
          quietStartHour: state.quietStartHour,
          quietEndHour: state.quietEndHour,
          riderModeEnabled: state.riderModeEnabled,
          muteLowPromo: state.mutePromos,
          envContext: state.envContext,
          classifier: state.buildClassifier(),
        );
  }

  Future<void> resetAll() async {
    state = const SparshSettings();
    await syncToNative();
  }
}

final environmentContextProvider =
    StateProvider<EnvironmentContext>((ref) => EnvironmentContext.quiet);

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

  static const _key = 'sparsh_v2_setup_done';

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
