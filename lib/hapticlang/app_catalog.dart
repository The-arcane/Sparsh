import 'package:flutter/material.dart';

import 'iconic_touches.dart';

class AppProfile {
  const AppProfile({
    required this.packageName,
    required this.name,
    required this.emoji,
    required this.color,
    required this.defaultTouch,
    this.defaultLevel = 'auto', // auto | important | normal | mute
  });

  final String packageName;
  final String name;
  final String emoji;
  final Color color;
  final IconicTouchId defaultTouch;
  final String defaultLevel;
}

/// Built-in defaults for 26 popular Indian & global apps so Gmail, WhatsApp,
/// PhonePe, Swiggy, Instagram, and Calls each feel unmistakably different out of the box.
const List<AppProfile> kBuiltInApps = [
  AppProfile(
    packageName: 'com.whatsapp',
    name: 'WhatsApp',
    emoji: '💬',
    color: Color(0xFF25D366),
    defaultTouch: IconicTouchId.bubblePop,
  ),
  AppProfile(
    packageName: 'com.whatsapp.w4b',
    name: 'WhatsApp Business',
    emoji: '💬',
    color: Color(0xFF128C7E),
    defaultTouch: IconicTouchId.bubblePop,
  ),
  AppProfile(
    packageName: 'org.telegram.messenger',
    name: 'Telegram',
    emoji: '✈️',
    color: Color(0xFF2AABEE),
    defaultTouch: IconicTouchId.bubblePop,
  ),
  AppProfile(
    packageName: 'com.google.android.apps.messaging',
    name: 'Messages',
    emoji: '💭',
    color: Color(0xFF3B82F6),
    defaultTouch: IconicTouchId.bubblePop,
  ),
  AppProfile(
    packageName: 'com.google.android.gm',
    name: 'Gmail',
    emoji: '✉️',
    color: Color(0xFFEA4335),
    defaultTouch: IconicTouchId.envelopeWave,
  ),
  AppProfile(
    packageName: 'com.microsoft.office.outlook',
    name: 'Outlook',
    emoji: '📧',
    color: Color(0xFF0078D4),
    defaultTouch: IconicTouchId.envelopeWave,
  ),
  AppProfile(
    packageName: 'com.instagram.android',
    name: 'Instagram',
    emoji: '❤️',
    color: Color(0xFFE1306C),
    defaultTouch: IconicTouchId.heartbeat,
  ),
  AppProfile(
    packageName: 'com.snapchat.android',
    name: 'Snapchat',
    emoji: '👻',
    color: Color(0xFFFACC15),
    defaultTouch: IconicTouchId.heartbeat,
  ),
  AppProfile(
    packageName: 'com.phonepe.app',
    name: 'PhonePe',
    emoji: '💰',
    color: Color(0xFF7C3AED),
    defaultTouch: IconicTouchId.chaChing,
  ),
  AppProfile(
    packageName: 'com.google.android.apps.nbu.paisa.user',
    name: 'Google Pay',
    emoji: '💳',
    color: Color(0xFF34A853),
    defaultTouch: IconicTouchId.chaChing,
  ),
  AppProfile(
    packageName: 'net.one97.paytm',
    name: 'Paytm',
    emoji: '💸',
    color: Color(0xFF00BAF2),
    defaultTouch: IconicTouchId.chaChing,
  ),
  AppProfile(
    packageName: 'in.org.npci.upiapp',
    name: 'BHIM',
    emoji: '🏦',
    color: Color(0xFF10B981),
    defaultTouch: IconicTouchId.chaChing,
  ),
  AppProfile(
    packageName: 'com.dreamplug.androidapp',
    name: 'CRED',
    emoji: '💎',
    color: Color(0xFFA78BFA),
    defaultTouch: IconicTouchId.chaChing,
  ),
  AppProfile(
    packageName: 'in.swiggy.android',
    name: 'Swiggy',
    emoji: '🍔',
    color: Color(0xFFFC8019),
    defaultTouch: IconicTouchId.doorbell,
  ),
  AppProfile(
    packageName: 'com.application.zomato',
    name: 'Zomato',
    emoji: '🍕',
    color: Color(0xFFE23744),
    defaultTouch: IconicTouchId.doorbell,
  ),
  AppProfile(
    packageName: 'com.grofers.customerapp',
    name: 'Blinkit',
    emoji: '🛒',
    color: Color(0xFFF8CB46),
    defaultTouch: IconicTouchId.doorbell,
  ),
  AppProfile(
    packageName: 'com.zeptoconsumerapp',
    name: 'Zepto',
    emoji: '⚡',
    color: Color(0xFF9333EA),
    defaultTouch: IconicTouchId.doorbell,
  ),
  AppProfile(
    packageName: 'in.amazon.mShop.android.shopping',
    name: 'Amazon',
    emoji: '📦',
    color: Color(0xFFFF9900),
    defaultTouch: IconicTouchId.doorbell,
  ),
  AppProfile(
    packageName: 'com.flipkart.android',
    name: 'Flipkart',
    emoji: '🛍️',
    color: Color(0xFF2874F0),
    defaultTouch: IconicTouchId.doorbell,
  ),
  AppProfile(
    packageName: 'com.google.android.apps.maps',
    name: 'Google Maps',
    emoji: '🧭',
    color: Color(0xFF14B8A6),
    defaultTouch: IconicTouchId.arrow,
  ),
  AppProfile(
    packageName: 'com.ubercab',
    name: 'Uber',
    emoji: '🚗',
    color: Color(0xFF94A3B8),
    defaultTouch: IconicTouchId.arrow,
  ),
  AppProfile(
    packageName: 'com.olacabs.customer',
    name: 'Ola',
    emoji: '🚕',
    color: Color(0xFF84CC16),
    defaultTouch: IconicTouchId.arrow,
  ),
  AppProfile(
    packageName: 'com.rapido.passenger',
    name: 'Rapido',
    emoji: '🏍️',
    color: Color(0xFFFBBF24),
    defaultTouch: IconicTouchId.arrow,
  ),
  AppProfile(
    packageName: 'com.Slack',
    name: 'Slack',
    emoji: '💼',
    color: Color(0xFFE01E5A),
    defaultTouch: IconicTouchId.knock,
  ),
  AppProfile(
    packageName: 'com.microsoft.teams',
    name: 'Teams',
    emoji: '👥',
    color: Color(0xFF6264A7),
    defaultTouch: IconicTouchId.knock,
  ),
  AppProfile(
    packageName: 'com.linkedin.android',
    name: 'LinkedIn',
    emoji: '🔗',
    color: Color(0xFF0A66C2),
    defaultTouch: IconicTouchId.knock,
  ),
  AppProfile(
    packageName: 'com.google.android.calendar',
    name: 'Calendar',
    emoji: '📅',
    color: Color(0xFF38BDF8),
    defaultTouch: IconicTouchId.tickTock,
  ),
  AppProfile(
    packageName: 'com.google.android.dialer',
    name: 'Phone',
    emoji: '📞',
    color: Color(0xFF34D399),
    defaultTouch: IconicTouchId.ringRing,
    defaultLevel: 'important',
  ),
];

/// Looks up an app by package name or friendly name; falls back cleanly for any unseen app.
AppProfile lookupApp(String packageName, {String? fallbackLabel}) {
  final lowerPkg = packageName.toLowerCase();
  for (final app in kBuiltInApps) {
    if (app.packageName.toLowerCase() == lowerPkg) return app;
  }
  if (fallbackLabel != null && fallbackLabel.isNotEmpty) {
    final lowerLbl = fallbackLabel.toLowerCase();
    for (final app in kBuiltInApps) {
      if (app.name.toLowerCase() == lowerLbl) return app;
    }
  }
  // Heuristic color & touch for any other installed app
  final hash = packageName.hashCode.abs();
  const palette = [
    Color(0xFF60A5FA),
    Color(0xFFF59E0B),
    Color(0xFF34D399),
    Color(0xFFF472B6),
    Color(0xFFA78BFA),
    Color(0xFF2DD4BF),
  ];
  return AppProfile(
    packageName: packageName,
    name: fallbackLabel ?? packageName.split('.').last,
    emoji: '📱',
    color: palette[hash % palette.length],
    defaultTouch: IconicTouchId.whisper,
  );
}

/// Finds a built-in app mentioned in a natural-language sentence ("Ignore Swiggy offers").
AppProfile? findAppMentionedInText(String text) {
  final lower = text.toLowerCase();
  for (final app in kBuiltInApps) {
    if (lower.contains(app.name.toLowerCase())) return app;
  }
  if (lower.contains('gpay')) {
    return lookupApp('com.google.android.apps.nbu.paisa.user');
  }
  if (lower.contains('insta')) {
    return lookupApp('com.instagram.android');
  }
  if (lower.contains('mail') || lower.contains('email')) {
    return lookupApp('com.google.android.gm');
  }
  if (lower.contains('sms')) {
    return lookupApp('com.google.android.apps.messaging');
  }
  return null;
}

/// Serializable per-app user rule synced to Kotlin `relay_config.json`.
class AppTouchRule {
  const AppTouchRule({
    required this.packageName,
    required this.appName,
    required this.touch,
    this.level = 'auto', // auto | important | normal | mute
  });

  factory AppTouchRule.fromJson(Map<String, dynamic> j) => AppTouchRule(
        packageName: (j['packageName'] as String?) ?? '',
        appName: (j['appName'] as String?) ?? 'App',
        touch: iconicTouchFromName(j['touch'] as String?),
        level: (j['level'] as String?) ?? 'auto',
      );

  final String packageName;
  final String appName;
  final IconicTouchId touch;
  final String level;

  AppTouchRule copyWith({IconicTouchId? touch, String? level}) => AppTouchRule(
        packageName: packageName,
        appName: appName,
        touch: touch ?? this.touch,
        level: level ?? this.level,
      );

  Map<String, dynamic> toJson() => {
        'packageName': packageName,
        'appName': appName,
        'touch': touch.name,
        'level': level,
      };
}
