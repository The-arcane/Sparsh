import 'dart:convert';

const String kHapticLangSchemaVersion = '1.0';
const int kMaxDefaultPatternDurationMs = 3000;
const int kDefaultBaseUnitMs = 70;
const int kMinBaseUnitMs = 45;
const int kMaxBaseUnitMs = 110;
const int kBinaryMinPulseMs = 60;

enum HardwareTier { rich, amplitude, binary, none }

enum MessageCategory { navigation, notification, confirmation }

enum Urgency { low, normal, high }

enum Direction { ahead, left, right, behind }

enum DistanceBand { near, mid, far }

enum NotifyEventType { message, call, calendar, alert }

enum SenderTier { favourite, known, other }

enum EnvironmentContext { quiet, pocket, walking, noisy }

enum GlyphToken {
  urgLow,
  urgNormal,
  urgHigh,
  dirAhead,
  dirLeft,
  dirRight,
  dirBehind,
  distNear,
  distMid,
  distFar,
  navConfirmNo,
  navConfirmYes,
  evMessage,
  evCall,
  evCalendar,
  evAlert,
  senderFav,
  senderKnown,
  senderOther,
  confirmPositive,
  confirmNegative,
}

class ValidationResult {
  const ValidationResult._(this.isValid, this.errors);
  const ValidationResult.ok() : this._(true, const []);
  const ValidationResult.invalid(List<String> errors) : this._(false, errors);

  final bool isValid;
  final List<String> errors;
}

sealed class SemanticMessage {
  const SemanticMessage({required this.urgency});

  final Urgency urgency;
  MessageCategory get category;
  String get summary;

  ValidationResult validate() => const ValidationResult.ok();

  Map<String, dynamic> toJson();

  String toPrettyJson() => const JsonEncoder.withIndent('  ').convert(toJson());

  static SemanticMessage fromJson(Map<String, dynamic> json) {
    final version = json['schemaVersion'] as String?;
    if (version != kHapticLangSchemaVersion) {
      throw FormatException('Unsupported HapticLang schemaVersion: $version');
    }
    final catName = json['category'] as String?;
    final urgName = json['urgency'] as String?;
    final urgency = Urgency.values.byName(urgName ?? '');
    final fields = (json['fields'] as Map?)?.cast<String, dynamic>() ?? const {};

    switch (catName) {
      case 'navigation':
        return NavigationMessage(
          direction: Direction.values.byName(fields['direction'] as String),
          distance: DistanceBand.values.byName(fields['distanceBand'] as String),
          urgency: urgency,
          confirm: (fields['confirm'] as bool?) ?? false,
        );
      case 'notification':
        return NotificationMessage(
          eventType: NotifyEventType.values.byName(fields['eventType'] as String),
          senderTier: SenderTier.values.byName(fields['senderTier'] as String),
          urgency: urgency,
        );
      case 'confirmation':
        return ConfirmationMessage(
          positive: fields['positive'] as bool,
          urgency: urgency,
        );
      default:
        throw FormatException('Unknown HapticLang category: $catName');
    }
  }
}

class NavigationMessage extends SemanticMessage {
  const NavigationMessage({
    required this.direction,
    required this.distance,
    required super.urgency,
    this.confirm = false,
  });

  final Direction direction;
  final DistanceBand distance;
  final bool confirm;

  @override
  MessageCategory get category => MessageCategory.navigation;

  @override
  String get summary {
    final distLabel = switch (distance) {
      DistanceBand.near => '<20m',
      DistanceBand.mid => '20-100m',
      DistanceBand.far => '>100m',
    };
    final confStr = confirm ? ' · Confirmed' : '';
    return 'Nav: ${_cap(direction.name)} · $distLabel · ${_cap(urgency.name)}$confStr';
  }

  @override
  Map<String, dynamic> toJson() => {
        'schemaVersion': kHapticLangSchemaVersion,
        'category': category.name,
        'urgency': urgency.name,
        'fields': {
          'direction': direction.name,
          'distanceBand': distance.name,
          'confirm': confirm,
        },
      };

  @override
  bool operator ==(Object other) =>
      other is NavigationMessage &&
      other.direction == direction &&
      other.distance == distance &&
      other.urgency == urgency &&
      other.confirm == confirm;

  @override
  int get hashCode => Object.hash(direction, distance, urgency, confirm);
}

class NotificationMessage extends SemanticMessage {
  const NotificationMessage({
    required this.eventType,
    required this.senderTier,
    required super.urgency,
  });

  final NotifyEventType eventType;
  final SenderTier senderTier;

  @override
  MessageCategory get category => MessageCategory.notification;

  @override
  String get summary =>
      'Notify: ${_cap(eventType.name)} · ${_cap(senderTier.name)} · ${_cap(urgency.name)}';

  @override
  Map<String, dynamic> toJson() => {
        'schemaVersion': kHapticLangSchemaVersion,
        'category': category.name,
        'urgency': urgency.name,
        'fields': {
          'eventType': eventType.name,
          'senderTier': senderTier.name,
        },
      };

  @override
  bool operator ==(Object other) =>
      other is NotificationMessage &&
      other.eventType == eventType &&
      other.senderTier == senderTier &&
      other.urgency == urgency;

  @override
  int get hashCode => Object.hash(eventType, senderTier, urgency);
}

class ConfirmationMessage extends SemanticMessage {
  const ConfirmationMessage({
    required this.positive,
    super.urgency = Urgency.normal,
  });

  final bool positive;

  @override
  MessageCategory get category => MessageCategory.confirmation;

  @override
  String get summary =>
      'Confirm: ${positive ? 'Positive' : 'Negative'} · ${_cap(urgency.name)}';

  @override
  Map<String, dynamic> toJson() => {
        'schemaVersion': kHapticLangSchemaVersion,
        'category': category.name,
        'urgency': urgency.name,
        'fields': {
          'positive': positive,
        },
      };

  @override
  bool operator ==(Object other) =>
      other is ConfirmationMessage &&
      other.positive == positive &&
      other.urgency == urgency;

  @override
  int get hashCode => Object.hash(positive, urgency);
}

class DeviceCapabilities {
  const DeviceCapabilities({
    required this.model,
    required this.manufacturer,
    required this.device,
    required this.sdkInt,
    required this.androidRelease,
    required this.hasVibrator,
    required this.hasAmplitudeControl,
    required this.supportsComposition,
    required this.supportedPrimitives,
    required this.hasFrequencyControl,
    required this.resonantFrequencyHz,
    required this.areEnvelopeEffectsSupported,
    required this.detectedTier,
  });

  factory DeviceCapabilities.fallbackUnknown() => const DeviceCapabilities(
        model: 'Unknown',
        manufacturer: 'Unknown',
        device: 'Unknown',
        sdkInt: 26,
        androidRelease: '8.0',
        hasVibrator: true,
        hasAmplitudeControl: false,
        supportsComposition: false,
        supportedPrimitives: {},
        hasFrequencyControl: false,
        resonantFrequencyHz: null,
        areEnvelopeEffectsSupported: false,
        detectedTier: HardwareTier.binary,
      );

  factory DeviceCapabilities.fromMap(Map<Object?, Object?> raw) {
    final primsRaw = (raw['supportedPrimitives'] as Map?) ?? const {};
    final prims = <String, bool>{
      for (final e in primsRaw.entries) e.key.toString(): e.value == true,
    };
    final tierStr = (raw['detectedTier'] as String?) ?? 'binary';
    final tier = HardwareTier.values.firstWhere(
      (t) => t.name == tierStr,
      orElse: () => HardwareTier.binary,
    );
    return DeviceCapabilities(
      model: (raw['model'] as String?) ?? 'Unknown',
      manufacturer: (raw['manufacturer'] as String?) ?? 'Unknown',
      device: (raw['device'] as String?) ?? 'Unknown',
      sdkInt: (raw['sdkInt'] as num?)?.toInt() ?? 26,
      androidRelease: (raw['androidRelease'] as String?) ?? 'Unknown',
      hasVibrator: raw['hasVibrator'] == true,
      hasAmplitudeControl: raw['hasAmplitudeControl'] == true,
      supportsComposition: raw['supportsComposition'] == true,
      supportedPrimitives: prims,
      hasFrequencyControl: raw['hasFrequencyControl'] == true,
      resonantFrequencyHz: (raw['resonantFrequencyHz'] as num?)?.toDouble(),
      areEnvelopeEffectsSupported: raw['areEnvelopeEffectsSupported'] == true,
      detectedTier: tier,
    );
  }

  final String model;
  final String manufacturer;
  final String device;
  final int sdkInt;
  final String androidRelease;
  final bool hasVibrator;
  final bool hasAmplitudeControl;
  final bool supportsComposition;
  final Map<String, bool> supportedPrimitives;
  final bool hasFrequencyControl;
  final double? resonantFrequencyHz;
  final bool areEnvelopeEffectsSupported;
  final HardwareTier detectedTier;

  String get frequencyDisclosure => hasFrequencyControl
      ? 'Hardware reports frequency control${resonantFrequencyHz != null ? ' (resonant ${resonantFrequencyHz!.toStringAsFixed(0)} Hz)' : ''}.'
      : 'Frequency control unavailable on this hardware/API — using timing & amplitude adaptation.';
}

class ContrastBoost {
  const ContrastBoost({
    this.longDurationFactor = 1.0,
    this.intraGapFactor = 1.0,
    this.amplitudeDelta = 0,
  });

  factory ContrastBoost.fromJson(Map<String, dynamic> json) => ContrastBoost(
        longDurationFactor: (json['longDurationFactor'] as num?)?.toDouble() ?? 1.0,
        intraGapFactor: (json['intraGapFactor'] as num?)?.toDouble() ?? 1.0,
        amplitudeDelta: (json['amplitudeDelta'] as num?)?.toInt() ?? 0,
      );

  final double longDurationFactor;
  final double intraGapFactor;
  final int amplitudeDelta;

  Map<String, dynamic> toJson() => {
        'longDurationFactor': longDurationFactor,
        'intraGapFactor': intraGapFactor,
        'amplitudeDelta': amplitudeDelta,
      };
}

class PersonalisationChange {
  const PersonalisationChange({
    required this.timestampIso,
    required this.pairA,
    required this.pairB,
    required this.confusionRate,
    required this.adjustment,
    required this.reason,
  });

  factory PersonalisationChange.fromJson(Map<String, dynamic> json) =>
      PersonalisationChange(
        timestampIso: json['timestampIso'] as String,
        pairA: json['pairA'] as String,
        pairB: json['pairB'] as String,
        confusionRate: (json['confusionRate'] as num).toDouble(),
        adjustment: json['adjustment'] as String,
        reason: json['reason'] as String,
      );

  final String timestampIso;
  final String pairA;
  final String pairB;
  final double confusionRate;
  final String adjustment;
  final String reason;

  Map<String, dynamic> toJson() => {
        'timestampIso': timestampIso,
        'pairA': pairA,
        'pairB': pairB,
        'confusionRate': confusionRate,
        'adjustment': adjustment,
        'reason': reason,
      };
}

class UserProfile {
  const UserProfile({
    this.participantId = 'self',
    this.baseUnitMs = kDefaultBaseUnitMs,
    this.intensityFloor = 0.35,
    this.intensityCeiling = 0.95,
    this.contrastBoosts = const {},
    this.changeLog = const [],
    this.isCalibrated = false,
  });

  factory UserProfile.defaults({String participantId = 'self'}) =>
      UserProfile(participantId: participantId);

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final boostsRaw = (json['contrastBoosts'] as Map?) ?? const {};
    final boosts = <String, ContrastBoost>{
      for (final e in boostsRaw.entries)
        e.key.toString():
            ContrastBoost.fromJson((e.value as Map).cast<String, dynamic>()),
    };
    final logRaw = (json['changeLog'] as List?) ?? const [];
    final log = logRaw
        .map((e) => PersonalisationChange.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
    return UserProfile(
      participantId: (json['participantId'] as String?) ?? 'self',
      baseUnitMs: ((json['baseUnitMs'] as num?)?.toInt() ?? kDefaultBaseUnitMs)
          .clamp(kMinBaseUnitMs, kMaxBaseUnitMs),
      intensityFloor: ((json['intensityFloor'] as num?)?.toDouble() ?? 0.35)
          .clamp(0.15, 0.80),
      intensityCeiling: ((json['intensityCeiling'] as num?)?.toDouble() ?? 0.95)
          .clamp(0.50, 1.0),
      contrastBoosts: boosts,
      changeLog: log,
      isCalibrated: json['isCalibrated'] == true,
    );
  }

  final String participantId;
  final int baseUnitMs;
  final double intensityFloor;
  final double intensityCeiling;
  final Map<String, ContrastBoost> contrastBoosts;
  final List<PersonalisationChange> changeLog;
  final bool isCalibrated;

  UserProfile copyWith({
    String? participantId,
    int? baseUnitMs,
    double? intensityFloor,
    double? intensityCeiling,
    Map<String, ContrastBoost>? contrastBoosts,
    List<PersonalisationChange>? changeLog,
    bool? isCalibrated,
  }) =>
      UserProfile(
        participantId: participantId ?? this.participantId,
        baseUnitMs: (baseUnitMs ?? this.baseUnitMs).clamp(kMinBaseUnitMs, kMaxBaseUnitMs),
        intensityFloor: (intensityFloor ?? this.intensityFloor).clamp(0.15, 0.80),
        intensityCeiling: (intensityCeiling ?? this.intensityCeiling).clamp(0.50, 1.0),
        contrastBoosts: contrastBoosts ?? this.contrastBoosts,
        changeLog: changeLog ?? this.changeLog,
        isCalibrated: isCalibrated ?? this.isCalibrated,
      );

  Map<String, dynamic> toJson() => {
        'participantId': participantId,
        'baseUnitMs': baseUnitMs,
        'intensityFloor': intensityFloor,
        'intensityCeiling': intensityCeiling,
        'contrastBoosts': {
          for (final e in contrastBoosts.entries) e.key: e.value.toJson(),
        },
        'changeLog': changeLog.map((c) => c.toJson()).toList(),
        'isCalibrated': isCalibrated,
      };
}

class HapticSegment {
  const HapticSegment({
    required this.startMs,
    required this.durationMs,
    required this.amplitude,
    this.primitive,
    this.primitiveScale = 0.8,
  });

  final int startMs;
  final int durationMs;
  final int amplitude; // 1..255
  final String? primitive;
  final double primitiveScale;

  int get endMs => startMs + durationMs;

  Map<String, dynamic> toMap() => {
        'startMs': startMs,
        'durationMs': durationMs,
        'amplitude': amplitude,
        if (primitive != null) 'primitive': primitive,
        'primitiveScale': primitiveScale,
      };
}

class HapticPattern {
  const HapticPattern({
    required this.tier,
    required this.usage,
    required this.segments,
    required this.baseUnitMsUsed,
    required this.humanDescription,
  });

  final HardwareTier tier;
  final String usage;
  final List<HapticSegment> segments;
  final int baseUnitMsUsed;
  final String humanDescription;

  int get totalMs => segments.isEmpty ? 0 : segments.last.endMs;

  Map<String, dynamic> toNativeMap() => {
        'tier': tier.name,
        'usage': usage,
        'totalMs': totalMs,
        'baseUnitMsUsed': baseUnitMsUsed,
        'segments': segments.map((s) => s.toMap()).toList(),
      };
}

String _cap(String s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
