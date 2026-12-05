import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../hapticlang/feeling_codec.dart';
import '../hapticlang/sparsh_ai_translator.dart';
import '../hapticlang/spec.dart';
import '../platform/haptic_bridge.dart';
import 'evaluator_mode.dart';
import 'providers.dart';

enum _DemoVisualKind {
  aiNeural,
  crownFidget,
  bubblePop,
  promoBlocked,
  vipReply,
  phoneRingtone,
  xrayStego,
  sonarRadar,
  riderLeft,
  riderRight,
  riderArrived,
  shieldDeflect,
  sunriseRamp,
  breatheInhale,
  breatheHold,
  breatheExhale,
  ecgSos,
  pocketGesture,
}

class _DemoScene {
  const _DemoScene({
    required this.tag,
    required this.title,
    required this.description,
    required this.feelCaption,
    required this.stageLabel,
    required this.accent,
    required this.visual,
    required this.segments,
  });

  final String tag;
  final String title;
  final String description;
  final String feelCaption;
  final String stageLabel;
  final Color accent;
  final _DemoVisualKind visual;
  final List<HapticSegment> segments;

  int get patternDurationMs {
    if (segments.isEmpty) return 0;
    var maxEnd = 0;
    for (final s in segments) {
      final end = s.startMs + s.durationMs;
      if (end > maxEnd) maxEnd = end;
    }
    return maxEnd;
  }
}

/// Full-Screen Cinematic Live Demo Theater opened from any Evaluator `i` sheet.
/// Syncs bespoke 60fps animations + a real-time LRA waveform oscilloscope directly
/// to Sparsh's physical vibration motor with comfortable reading pace & full controls.
class EvaluatorLiveDemoScreen extends ConsumerStatefulWidget {
  const EvaluatorLiveDemoScreen({
    super.key,
    required this.item,
    this.openFeatureScreen,
  });

  final EvaluatorGuideItem item;
  final Widget? openFeatureScreen;

  @override
  ConsumerState<EvaluatorLiveDemoScreen> createState() =>
      _EvaluatorLiveDemoScreenState();
}

class _EvaluatorLiveDemoScreenState extends ConsumerState<EvaluatorLiveDemoScreen>
    with TickerProviderStateMixin {
  late final AnimationController _ambientCtrl;
  late final AnimationController _pulseCtrl;
  late final HapticBridge _hapticBridge;
  late List<_DemoScene> _scenes;
  int _index = 0;
  bool _autoPlay = true;
  bool _isVibrating = false;
  double _playElapsedMs = -1;
  Timer? _autoTimer;
  Timer? _vibEndTimer;
  int _playGeneration = 0;

  @override
  void initState() {
    super.initState();
    _hapticBridge = ref.read(hapticBridgeProvider);
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..addListener(() {
        final dur = _current.patternDurationMs;
        if (dur > 0) {
          setState(() => _playElapsedMs = _pulseCtrl.value * dur);
        }
      });

    _scenes = _buildScenes(widget.item.topic);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _playCurrentScene();
    });
  }

  @override
  void dispose() {
    _playGeneration++;
    _autoTimer?.cancel();
    _vibEndTimer?.cancel();
    _ambientCtrl.dispose();
    _pulseCtrl.dispose();
    unawaited(_hapticBridge.cancel());
    super.dispose();
  }

  _DemoScene get _current => _scenes[_index];

  List<_DemoScene> _buildScenes(EvaluatorTopic topic) {
    final settings = ref.read(sparshSettingsProvider);
    final tier = ref.read(effectiveTierProvider);

    switch (topic) {
      case EvaluatorTopic.pulseShield:
        const translator = SparshAiTranslator();
        final r1 = translator.translate(
          rawInput: 'Bhai jaldi gate pe aa',
          classifier: settings.buildClassifier(),
          tier: tier,
          strengthScale: settings.strengthScale,
        );
        final r2 = translator.translate(
          rawInput: '₹2,450 received on PhonePe',
          classifier: settings.buildClassifier(),
          tier: tier,
          strengthScale: settings.strengthScale,
        );
        return [
          _DemoScene(
            tag: 'SCENE 1 OF 3 · HINGLISH URGENT AI',
            title: '"Bhai jaldi gate pe aa"',
            description:
                'Sparsh runs Multinomial Naive Bayes + Hinglish intent parsing in <1 ms completely offline — detecting ${r1.urgencyPercent}% urgency without any cloud API.',
            feelCaption: '⚡ 3 rapid escalating urgent pulses (sharp → punchy → max)',
            stageLabel: 'HINGLISH → ${r1.intentLabel.toUpperCase()} (${r1.urgencyPercent}%) · 0 INTERNET',
            accent: const Color(0xFFFF5A1F),
            visual: _DemoVisualKind.aiNeural,
            segments: const [
              HapticSegment(startMs: 0, durationMs: 75, amplitude: 175),
              HapticSegment(startMs: 145, durationMs: 95, amplitude: 225),
              HapticSegment(startMs: 310, durationMs: 160, amplitude: 255),
            ],
          ),
          _DemoScene(
            tag: 'SCENE 2 OF 3 · UPI PAYMENT METAPHOR',
            title: '"₹2,450 received on PhonePe"',
            description:
                'Recognizes Indian UPI payment semantics instantly and synthesizes a crisp metallic "Cha-Ching" double rise instead of a generic buzz.',
            feelCaption: '💰 Crisp metallic Cha-Ching (quick coin tap → bright high ring)',
            stageLabel: 'UPI DETECTED → ${r2.touchName.toUpperCase()}',
            accent: const Color(0xFF00D68F),
            visual: _DemoVisualKind.aiNeural,
            segments: const [
              HapticSegment(startMs: 0, durationMs: 40, amplitude: 165),
              HapticSegment(startMs: 110, durationMs: 45, amplitude: 215),
              HapticSegment(startMs: 225, durationMs: 170, amplitude: 255),
            ],
          ),
          const _DemoScene(
            tag: 'SCENE 3 OF 3 · WARM EMOTION',
            title: '"Miss you, sending a warm hug"',
            description:
                'Emotional words trigger a slow, enveloping sine-like swell — proving one single motor can speak urgency, money, and warmth differently.',
            feelCaption: '🤗 Slow soft rise → warm peak embrace → gentle fade out',
            stageLabel: 'EMOTION → WARM HUG ENVELOPE',
            accent: Color(0xFFF43F5E),
            visual: _DemoVisualKind.aiNeural,
            segments: [
              HapticSegment(startMs: 0, durationMs: 200, amplitude: 85),
              HapticSegment(startMs: 200, durationMs: 280, amplitude: 195),
              HapticSegment(startMs: 480, durationMs: 240, amplitude: 105),
            ],
          ),
        ];

      case EvaluatorTopic.powerModes:
        return const [
          _DemoScene(
            tag: 'SCENE 1 OF 3 · MECHANICAL CROWN',
            title: 'Watch-Crown Ratchet Ticks',
            description:
                'Spinning the Tactile Lab 3D dial fires ultra-short 18 ms LRA detents every 15° — mimicking a luxury mechanical watch crown for calm fidgeting.',
            feelCaption: '⚙️ 6 crisp micro-ratchet clicks (18 ms ticks + heavy 6th detent)',
            stageLabel: 'MECHANICAL CROWN · 24 CLICKS / ROTATION',
            accent: Color(0xFF2DD4BF),
            visual: _DemoVisualKind.crownFidget,
            segments: [
              HapticSegment(startMs: 0, durationMs: 18, amplitude: 185),
              HapticSegment(startMs: 120, durationMs: 18, amplitude: 185),
              HapticSegment(startMs: 240, durationMs: 18, amplitude: 185),
              HapticSegment(startMs: 360, durationMs: 18, amplitude: 185),
              HapticSegment(startMs: 480, durationMs: 18, amplitude: 185),
              HapticSegment(startMs: 600, durationMs: 34, amplitude: 255),
            ],
          ),
          _DemoScene(
            tag: 'SCENE 2 OF 3 · INFINITE BUBBLE-WRAP',
            title: 'Plasma Bubble Pops + Clear Wave',
            description:
                'Each plasma orb gives a snappy pop; clearing all 16 bubbles triggers a celebratory rising wave and increments your persisted Daily Streak.',
            feelCaption: '🫧 Snappy bubble pops → rising 3-step celebration wave',
            stageLabel: '16/16 PLASMA ORBS CLEARED · STREAK +1',
            accent: Color(0xFF00D68F),
            visual: _DemoVisualKind.bubblePop,
            segments: [
              HapticSegment(startMs: 0, durationMs: 30, amplitude: 220),
              HapticSegment(startMs: 170, durationMs: 30, amplitude: 235),
              HapticSegment(startMs: 380, durationMs: 70, amplitude: 175),
              HapticSegment(startMs: 490, durationMs: 90, amplitude: 220),
              HapticSegment(startMs: 620, durationMs: 170, amplitude: 255),
            ],
          ),
          _DemoScene(
            tag: 'SCENE 3 OF 3 · BLIND BEAT REFLEX',
            title: 'Close Your Eyes & Count the Beat',
            description:
                'Sparsh plays a secret rhythm (try counting these 4 pulses with eyes closed!) and challenges you or a friend to tap back the exact count for high-score combos.',
            feelCaption: '🎯 Count these 4 distinct beats (280 ms apart)!',
            stageLabel: 'BLIND BEAT REFLEX · 4 SECRET PULSES',
            accent: Color(0xFFFF5A1F),
            visual: _DemoVisualKind.bubblePop,
            segments: [
              HapticSegment(startMs: 0, durationMs: 85, amplitude: 220),
              HapticSegment(startMs: 280, durationMs: 85, amplitude: 230),
              HapticSegment(startMs: 560, durationMs: 85, amplitude: 242),
              HapticSegment(startMs: 840, durationMs: 85, amplitude: 255),
            ],
          ),
        ];

      case EvaluatorTopic.liveTimeline:
        return const [
          _DemoScene(
            tag: 'SCENE 1 OF 3 · PROMO & OTP GUARD',
            title: '"Zomato · 50% OFF Flash Sale!"',
            description:
                'Sparsh identifies promotional, marketing, OTP, and automated company alerts — silently muting them AND completely hiding the Reply button so you never reply to spam.',
            feelCaption: '🤫 ZERO VIBRATION — Marketing noise auto-silenced & Reply blocked!',
            stageLabel: '🚫 PROMO BLOCKED · 0 BUZZ · REPLY HIDDEN',
            accent: Color(0xFFF43F5E),
            visual: _DemoVisualKind.promoBlocked,
            segments: [],
          ),
          _DemoScene(
            tag: 'SCENE 2 OF 3 · GROUP + SENDER CONTEXT',
            title: 'Mom in "Family Group": "Reached?"',
            description:
                'Human messages keep Group Name, Sender & preview strictly in volatile RAM (never written to disk!), show an amber Group Chat warning, and buzz with a Warm Hug.',
            feelCaption: '🤗 Warm VIP Hug pulse — unmistakable even inside your pocket',
            stageLabel: 'GROUP: FAMILY · SENDER: MOM · RAM-ONLY',
            accent: Color(0xFFF59E0B),
            visual: _DemoVisualKind.vipReply,
            segments: [
              HapticSegment(startMs: 0, durationMs: 180, amplitude: 95),
              HapticSegment(startMs: 180, durationMs: 260, amplitude: 205),
              HapticSegment(startMs: 440, durationMs: 190, amplitude: 110),
            ],
          ),
          _DemoScene(
            tag: 'SCENE 3 OF 3 · 2-STEP VERIFIED AI REPLY',
            title: 'Offline English/Hinglish Draft + Confirm',
            description:
                'Generates context-aware replies ("Haan pahunch gaya 👍", "Reached safely!") offline and requires a 2-step confirmation dialog — zero accidental pocket sends.',
            feelCaption: '✅ Crisp confirmation double-tick once explicitly verified',
            stageLabel: 'AI DRAFT → 2-STEP CONFIRM → SAFE SEND ✓',
            accent: Color(0xFF00D68F),
            visual: _DemoVisualKind.vipReply,
            segments: [
              HapticSegment(startMs: 0, durationMs: 45, amplitude: 185),
              HapticSegment(startMs: 110, durationMs: 95, amplitude: 245),
            ],
          ),
        ];

      case EvaluatorTopic.touchStudio:
        return const [
          _DemoScene(
            tag: 'SCENE 1 OF 3 · TOUCH RINGTONE: UPI',
            title: 'PhonePe / GPay → "Cha-Ching"',
            description:
                'Instead of memorizing Morse code, HapticLang v1.1 maps everyday apps to physical metaphors. Feel the bright rising metallic coin rhythm for payments.',
            feelCaption: '💰 Two crisp coin clicks → rising metallic sustain',
            stageLabel: 'PHONEPE / UPI · CHA-CHING SIGNATURE',
            accent: Color(0xFF00D68F),
            visual: _DemoVisualKind.phoneRingtone,
            segments: [
              HapticSegment(startMs: 0, durationMs: 38, amplitude: 165),
              HapticSegment(startMs: 100, durationMs: 42, amplitude: 215),
              HapticSegment(startMs: 210, durationMs: 190, amplitude: 255),
            ],
          ),
          _DemoScene(
            tag: 'SCENE 2 OF 3 · TOUCH RINGTONE: CHAT',
            title: 'WhatsApp → "Bubble Pop"',
            description:
                'Completely different temporal spacing and bounce from UPI: three light, playful quick pops you recognize in 0.4 seconds without looking.',
            feelCaption: '🫧 Three quick playful light pops (pop-pop-POP!)',
            stageLabel: 'WHATSAPP · BUBBLE POP SIGNATURE',
            accent: Color(0xFF2DD4BF),
            visual: _DemoVisualKind.phoneRingtone,
            segments: [
              HapticSegment(startMs: 0, durationMs: 35, amplitude: 145),
              HapticSegment(startMs: 130, durationMs: 35, amplitude: 180),
              HapticSegment(startMs: 260, durationMs: 55, amplitude: 230),
            ],
          ),
          _DemoScene(
            tag: 'SCENE 3 OF 3 · TOUCH RINGTONE: DELIVERY',
            title: 'Swiggy / Zomato → "Doorbell Knock"',
            description:
                'A heavy knock-knock cadence mimicking someone at your door — unit-tested for >0.18 pairwise perceptual separation across all 1,368 compiled combinations.',
            feelCaption: '🚪 Deep heavy Door Knock (KNOCK — KNOCK!)',
            stageLabel: 'SWIGGY · DOORBELL KNOCK SIGNATURE',
            accent: Color(0xFFFF5A1F),
            visual: _DemoVisualKind.phoneRingtone,
            segments: [
              HapticSegment(startMs: 0, durationMs: 110, amplitude: 245),
              HapticSegment(startMs: 260, durationMs: 110, amplitude: 245),
              HapticSegment(startMs: 520, durationMs: 150, amplitude: 255),
            ],
          ),
        ];

      case EvaluatorTopic.feelingCanvas:
        const codec = FeelingCodec();
        final token = codec.encodeToken(kFeelingPresets.first.pulses);
        return [
          _DemoScene(
            tag: 'SCENE 1 OF 3 · ZERO-WIDTH ENCODING',
            title: 'Hiding Touch Inside "Miss you ❤️"',
            description:
                'Your drawn finger pulses are packed with an 8-bit checksum into ${token.length} completely invisible Unicode characters — zero ugly visible text codes!',
            feelCaption: '✨ Crisp encoding tick as ${token.length} invisible chars embed in text',
            stageLabel: 'VISIBLE: "Miss you ❤️"  +  ${token.length} HIDDEN CHARS',
            accent: const Color(0xFFA855F7),
            visual: _DemoVisualKind.xrayStego,
            segments: const [
              HapticSegment(startMs: 0, durationMs: 28, amplitude: 175),
              HapticSegment(startMs: 85, durationMs: 28, amplitude: 205),
              HapticSegment(startMs: 170, durationMs: 28, amplitude: 235),
            ],
          ),
          const _DemoScene(
            tag: 'SCENE 2 OF 3 · RECEIVER AUTO-DECODE',
            title: 'Works Over WhatsApp, SMS & Telegram',
            description:
                'No Sparsh server or account needed! When the receiver gets the normal WhatsApp message, Sparsh silently detects the invisible zero-width marker and verifies the checksum.',
            feelCaption: '🤗 Receiver feels your exact Warm Hug automatically!',
            stageLabel: 'CHECKSUM VERIFIED ✓ → REPLAYING WARM HUG',
            accent: Color(0xFFFF4D6D),
            visual: _DemoVisualKind.xrayStego,
            segments: [
              HapticSegment(startMs: 0, durationMs: 210, amplitude: 90),
              HapticSegment(startMs: 210, durationMs: 300, amplitude: 215),
              HapticSegment(startMs: 510, durationMs: 230, amplitude: 100),
            ],
          ),
          const _DemoScene(
            tag: 'SCENE 3 OF 3 · CUSTOM HEARTBEAT',
            title: 'Send Your Real Heartbeat Rhythm',
            description:
                'Short tap = spark, long hold = warm squeeze. Send a custom lub-dub Heartbeat to someone far away so they literally feel you in their palm.',
            feelCaption: '❤️ Authentic lub-dub … lub-dub double heartbeat',
            stageLabel: 'INVISIBLE HEARTBEAT · 100% OFFLINE',
            accent: Color(0xFFF43F5E),
            visual: _DemoVisualKind.ecgSos,
            segments: [
              HapticSegment(startMs: 0, durationMs: 95, amplitude: 235),
              HapticSegment(startMs: 175, durationMs: 70, amplitude: 155),
              HapticSegment(startMs: 540, durationMs: 95, amplitude: 245),
              HapticSegment(startMs: 715, durationMs: 70, amplitude: 165),
            ],
          ),
        ];

      case EvaluatorTopic.soundRadar:
        return const [
          _DemoScene(
            tag: 'SCENE 1 OF 3 · SPEECH REJECTION DSP',
            title: 'Normal Talking & Singing → Ignored',
            description:
                'Parseval broadband normalization + 160–320 Hz speech fundamental rejection ensure everyday conversation never triggers false alarms on your wrist or pocket.',
            feelCaption: '🤫 ZERO VIBRATION — Human speech cleanly filtered out!',
            stageLabel: 'SPEECH 240 Hz DETECTED → IGNORED (0 FALSE ALARMS)',
            accent: Color(0xFF94A3B8),
            visual: _DemoVisualKind.sonarRadar,
            segments: [],
          ),
          _DemoScene(
            tag: 'SCENE 2 OF 3 · FIRE ALARM SIREN',
            title: '3.2 kHz Siren → Urgent Danger Pulse',
            description:
                'For a Deaf student alone in a hostel room, a fire alarm is invisible. Sparsh\'s 16 kHz RAM-only Goertzel DSP locks onto the siren and fires unmistakable max-power SOS bursts.',
            feelCaption: '🚨 4 urgent max-power danger bursts (impossible to miss!)',
            stageLabel: '🔥 FIRE ALARM LOCKED · 3.2 kHz SIREN',
            accent: Color(0xFFF43F5E),
            visual: _DemoVisualKind.sonarRadar,
            segments: [
              HapticSegment(startMs: 0, durationMs: 140, amplitude: 255),
              HapticSegment(startMs: 210, durationMs: 140, amplitude: 255),
              HapticSegment(startMs: 420, durationMs: 140, amplitude: 255),
              HapticSegment(startMs: 630, durationMs: 220, amplitude: 255),
            ],
          ),
          _DemoScene(
            tag: 'SCENE 3 OF 3 · DOORBELL & KNOCK',
            title: 'Crisp Double Knock → Calm Door Alert',
            description:
                'Adaptive noise floor + impulse crest-factor detection recognizes two crisp knocks spaced 150–850 ms apart — alerting you immediately without recording a single byte of audio.',
            feelCaption: '🚪 Two distinct friendly door-chime knocks',
            stageLabel: '🚪 DOOR KNOCK DETECTED · RAM-ONLY DSP',
            accent: Color(0xFF38BDF8),
            visual: _DemoVisualKind.sonarRadar,
            segments: [
              HapticSegment(startMs: 0, durationMs: 90, amplitude: 205),
              HapticSegment(startMs: 250, durationMs: 130, amplitude: 240),
            ],
          ),
        ];

      case EvaluatorTopic.riderMaps:
        return const [
          _DemoScene(
            tag: 'SCENE 1 OF 3 · TURN LEFT (ASYMMETRIC)',
            title: '⬅ Turn Left in 50m',
            description:
                'Asymmetric temporal coding makes Left and Right impossible to confuse through a jacket pocket: Left ALWAYS starts SHORT then finishes LONG.',
            feelCaption: '⬅ SHORT tap (65 ms) → LONG heavy sweep (280 ms)',
            stageLabel: 'GOOGLE MAPS → ⬅ TURN LEFT (SHORT → LONG)',
            accent: Color(0xFF38BDF8),
            visual: _DemoVisualKind.riderLeft,
            segments: [
              HapticSegment(startMs: 0, durationMs: 65, amplitude: 185),
              HapticSegment(startMs: 170, durationMs: 280, amplitude: 255),
            ],
          ),
          _DemoScene(
            tag: 'SCENE 2 OF 3 · TURN RIGHT (MIRRORED)',
            title: '➡ Turn Right in 50m',
            description:
                'Exact mirror image of Left: Right ALWAYS starts LONG then finishes with a crisp SHORT tap — bikers never need to take their eyes off traffic!',
            feelCaption: '➡ LONG heavy sweep (280 ms) → SHORT tap (65 ms)',
            stageLabel: 'GOOGLE MAPS → ➡ TURN RIGHT (LONG → SHORT)',
            accent: Color(0xFFFF5A1F),
            visual: _DemoVisualKind.riderRight,
            segments: [
              HapticSegment(startMs: 0, durationMs: 280, amplitude: 255),
              HapticSegment(startMs: 390, durationMs: 65, amplitude: 185),
            ],
          ),
          _DemoScene(
            tag: 'SCENE 3 OF 3 · DESTINATION ARRIVED',
            title: '🏁 You Have Arrived!',
            description:
                'A joyful triple ascending fanfare lets you know you reached your stop without ever pulling your phone out on a busy road.',
            feelCaption: '🏁 Triple ascending celebration wave (soft → medium → bold!)',
            stageLabel: 'GOOGLE MAPS → 🏁 ARRIVED SAFELY',
            accent: Color(0xFF00D68F),
            visual: _DemoVisualKind.riderArrived,
            segments: [
              HapticSegment(startMs: 0, durationMs: 90, amplitude: 145),
              HapticSegment(startMs: 165, durationMs: 120, amplitude: 205),
              HapticSegment(startMs: 360, durationMs: 240, amplitude: 255),
            ],
          ),
        ];

      case EvaluatorTopic.focusShield:
        return const [
          _DemoScene(
            tag: 'SCENE 1 OF 3 · SPAM DEFLECTED',
            title: 'Instagram & Promo Noise Blocked',
            description:
                'Place your phone face-down for deep study. Focus Shield activates native Quiet Shield + Promo Mute so distracting apps stay completely silent.',
            feelCaption: '🤫 ZERO VIBRATION — Distractions bounce right off the shield!',
            stageLabel: '🛡️ FOCUS SHIELD ACTIVE · SPAM DEFLECTED',
            accent: Color(0xFF8B5CF6),
            visual: _DemoVisualKind.shieldDeflect,
            segments: [],
          ),
          _DemoScene(
            tag: 'SCENE 2 OF 3 · EYES-FREE PACE TAP',
            title: 'Soft 5-Minute Time Check',
            description:
                'Instead of grabbing your phone to check the clock (and falling into reels), a feather-light single tap lets you feel time passing calmly.',
            feelCaption: '🪶 One feather-light 40 ms whisper tap',
            stageLabel: '⏱️ 5-MIN PACE TAP · ZERO SCREEN GLANCES',
            accent: Color(0xFF2DD4BF),
            visual: _DemoVisualKind.shieldDeflect,
            segments: [
              HapticSegment(startMs: 0, durationMs: 42, amplitude: 105),
            ],
          ),
          _DemoScene(
            tag: 'SCENE 3 OF 3 · VIP BREAKTHROUGH',
            title: 'Urgent Call from Mom Breaks Through',
            description:
                'You never worry about missing real emergencies while studying — VIPs and high-urgency alerts cut straight through Focus Shield.',
            feelCaption: '🚨 Unmistakable VIP urgent breakthrough pulse!',
            stageLabel: '⭐ VIP EMERGENCY BREAKTHROUGH',
            accent: Color(0xFFF43F5E),
            visual: _DemoVisualKind.shieldDeflect,
            segments: [
              HapticSegment(startMs: 0, durationMs: 120, amplitude: 245),
              HapticSegment(startMs: 200, durationMs: 120, amplitude: 245),
              HapticSegment(startMs: 400, durationMs: 200, amplitude: 255),
            ],
          ),
        ];

      case EvaluatorTopic.silentAlarm:
        return const [
          _DemoScene(
            tag: 'STAGE 1 OF 3 · GENTLE DAWN',
            title: '🌅 Stage 1: Whisper Sunrise Wave',
            description:
                'Built for hostel rooms, shared bedrooms, and Deaf/Hard-of-Hearing sleepers: wakes ONLY you with zero sound, starting with soft, calm swells.',
            feelCaption: '🪶 Very gentle low-amplitude double swell (never jolts you)',
            stageLabel: 'STAGE 1/3 · GENTLE DAWN (ZERO SOUND)',
            accent: Color(0xFF38BDF8),
            visual: _DemoVisualKind.sunriseRamp,
            segments: [
              HapticSegment(startMs: 0, durationMs: 160, amplitude: 80),
              HapticSegment(startMs: 320, durationMs: 180, amplitude: 115),
            ],
          ),
          _DemoScene(
            tag: 'STAGE 2 OF 3 · WARM HEARTBEAT',
            title: '☀️ Stage 2: Rising Heartbeat',
            description:
                'If you haven\'t dismissed yet, Stage 2 escalates smoothly into a rhythmic, medium-strong heartbeat pattern using Android USAGE_ALARM (bypasses DND!).',
            feelCaption: '❤️ Medium-strong rhythmic lub-dub escalation',
            stageLabel: 'STAGE 2/3 · WARM HEARTBEAT ESCALATION',
            accent: Color(0xFFF59E0B),
            visual: _DemoVisualKind.sunriseRamp,
            segments: [
              HapticSegment(startMs: 0, durationMs: 100, amplitude: 195),
              HapticSegment(startMs: 180, durationMs: 75, amplitude: 145),
              HapticSegment(startMs: 480, durationMs: 100, amplitude: 220),
              HapticSegment(startMs: 660, durationMs: 75, amplitude: 165),
            ],
          ),
          _DemoScene(
            tag: 'STAGE 3 OF 3 · FULL WAKE-UP',
            title: '⚡ Stage 3: Full-Power Tactile Wake',
            description:
                'Maximum-amplitude crisp wake-up bursts guarantee you wake up on time while your roommates sleep peacefully in total silence.',
            feelCaption: '⚡ Full-power 255-amplitude wake bursts!',
            stageLabel: 'STAGE 3/3 · FULL WAKE (USAGE_ALARM)',
            accent: Color(0xFFFF5A1F),
            visual: _DemoVisualKind.sunriseRamp,
            segments: [
              HapticSegment(startMs: 0, durationMs: 140, amplitude: 255),
              HapticSegment(startMs: 210, durationMs: 140, amplitude: 255),
              HapticSegment(startMs: 420, durationMs: 250, amplitude: 255),
            ],
          ),
        ];

      case EvaluatorTopic.breathe3d:
        return const [
          _DemoScene(
            tag: 'PHASE 1 OF 3 · INHALE SWELL',
            title: '🌬️ Inhale — Smooth Rising Swell',
            description:
                'Close your eyes and hold the phone: feel the 8-step contiguous LRA envelope rise smoothly from a whisper into a full lung breath.',
            feelCaption: '📈 Continuous rising intensity (65 → 120 → 175 → 230)',
            stageLabel: 'INHALE · RISING TACTILE SWELL',
            accent: Color(0xFF2DD4BF),
            visual: _DemoVisualKind.breatheInhale,
            segments: [
              HapticSegment(startMs: 0, durationMs: 240, amplitude: 65),
              HapticSegment(startMs: 240, durationMs: 260, amplitude: 120),
              HapticSegment(startMs: 500, durationMs: 280, amplitude: 175),
              HapticSegment(startMs: 780, durationMs: 320, amplitude: 230),
            ],
          ),
          _DemoScene(
            tag: 'PHASE 2 OF 3 · HOLD STILLNESS',
            title: '✨ Hold — Complete Motor Silence',
            description:
                'We explicitly cancel the LRA actuator during Hold and Rest so the boundary between Inhale, Hold, and Exhale feels unmistakably crisp with eyes closed.',
            feelCaption: '🤫 ZERO VIBRATION — Hold your breath in calm stillness',
            stageLabel: 'HOLD · COMPLETE STILLNESS',
            accent: Color(0xFF8B5CF6),
            visual: _DemoVisualKind.breatheHold,
            segments: [],
          ),
          _DemoScene(
            tag: 'PHASE 3 OF 3 · EXHALE TIDE',
            title: '🌊 Exhale — Gentle Falling Tide',
            description:
                'Feel the vibration smoothly ebb away from full to feather-soft, followed by a clean 2-second Rest before Cycle 2 begins.',
            feelCaption: '📉 Smooth falling tide (215 → 150 → 95 → 50)',
            stageLabel: 'EXHALE · FALLING TACTILE TIDE',
            accent: Color(0xFF38BDF8),
            visual: _DemoVisualKind.breatheExhale,
            segments: [
              HapticSegment(startMs: 0, durationMs: 280, amplitude: 215),
              HapticSegment(startMs: 280, durationMs: 280, amplitude: 150),
              HapticSegment(startMs: 560, durationMs: 280, amplitude: 95),
              HapticSegment(startMs: 840, durationMs: 260, amplitude: 50),
            ],
          ),
        ];

      case EvaluatorTopic.safeWalk:
        return const [
          _DemoScene(
            tag: 'SCENE 1 OF 2 · DISCREET CHECK-IN',
            title: '💓 Calm Companion Heartbeat',
            description:
                'Walking home alone at night? Safe Walk sends a reassuring, discreet pocket heartbeat check-in so you stay grounded without holding a glowing screen.',
            feelCaption: '💓 Warm reassuring double-heartbeat check-in',
            stageLabel: 'SAFE WALK ACTIVE · COMPANION HEARTBEAT',
            accent: Color(0xFF00D68F),
            visual: _DemoVisualKind.ecgSos,
            segments: [
              HapticSegment(startMs: 0, durationMs: 95, amplitude: 205),
              HapticSegment(startMs: 175, durationMs: 70, amplitude: 145),
              HapticSegment(startMs: 520, durationMs: 95, amplitude: 215),
              HapticSegment(startMs: 695, durationMs: 70, amplitude: 150),
            ],
          ),
          _DemoScene(
            tag: 'SCENE 2 OF 2 · ZERO-INTERNET SOS',
            title: '🆘 1-Tap GPS + Invisible Urgent SOS',
            description:
                'Hands off your live on-device GPS coordinates + an invisible urgent touch via Android Share Sheet — so Sparsh NEVER needs android.permission.INTERNET.',
            feelCaption: '🆘 Classic S-O-S Morse cadence (· · ·  — — —)',
            stageLabel: 'SOS HANDOFF · 0 INTERNET PERMISSION',
            accent: Color(0xFFF43F5E),
            visual: _DemoVisualKind.ecgSos,
            segments: [
              HapticSegment(startMs: 0, durationMs: 65, amplitude: 255),
              HapticSegment(startMs: 120, durationMs: 65, amplitude: 255),
              HapticSegment(startMs: 240, durationMs: 65, amplitude: 255),
              HapticSegment(startMs: 420, durationMs: 190, amplitude: 255),
              HapticSegment(startMs: 690, durationMs: 190, amplitude: 255),
            ],
          ),
        ];

      case EvaluatorTopic.pocketMode:
        return const [
          _DemoScene(
            tag: 'GESTURE 1 OF 3 · DOUBLE-TAP TIME',
            title: '✌️ Double-Tap → Feel the Time',
            description:
                'On the pure AMOLED black Pocket pad, double-tap to feel the current hour as clear tactile chimes — perfect for dark cinemas, lectures, or blind users.',
            feelCaption: '🕒 3 crisp hour chimes (distinct 160 ms spacing)',
            stageLabel: '✌️ DOUBLE-TAP · TACTILE CLOCK CHIMES',
            accent: Color(0xFFF59E0B),
            visual: _DemoVisualKind.pocketGesture,
            segments: [
              HapticSegment(startMs: 0, durationMs: 70, amplitude: 215),
              HapticSegment(startMs: 220, durationMs: 70, amplitude: 215),
              HapticSegment(startMs: 440, durationMs: 70, amplitude: 215),
            ],
          ),
          _DemoScene(
            tag: 'GESTURE 2 OF 3 · SWIPE RIGHT BATTERY',
            title: '👉 Swipe Right → Feel Battery %',
            description:
                'Swipe right across the dark pad to feel 1 to 5 crisp ticks representing 20%–100% battery without lighting up your screen.',
            feelCaption: '🔋 4 crisp ticks = 80% battery remaining',
            stageLabel: '👉 SWIPE RIGHT · 4 TICKS (80% BATTERY)',
            accent: Color(0xFF00D68F),
            visual: _DemoVisualKind.pocketGesture,
            segments: [
              HapticSegment(startMs: 0, durationMs: 36, amplitude: 195),
              HapticSegment(startMs: 120, durationMs: 36, amplitude: 195),
              HapticSegment(startMs: 240, durationMs: 36, amplitude: 195),
              HapticSegment(startMs: 360, durationMs: 36, amplitude: 195),
            ],
          ),
          _DemoScene(
            tag: 'GESTURE 3 OF 3 · 100% LOCAL SAFETY',
            title: '👇 Long-Press → Toggle Quiet Shield',
            description:
                'Every Pocket Mode gesture is strictly local (replay alert, time, battery, quiet toggle) — it NEVER sends outbound WhatsApp/SMS replies by accident!',
            feelCaption: '🛡️ Firm downward lock-in thud (Quiet Shield toggled)',
            stageLabel: '👇 LONG-PRESS · ZERO ACCIDENTAL REPLIES',
            accent: Color(0xFF38BDF8),
            visual: _DemoVisualKind.pocketGesture,
            segments: [
              HapticSegment(startMs: 0, durationMs: 180, amplitude: 225),
              HapticSegment(startMs: 240, durationMs: 65, amplitude: 120),
            ],
          ),
        ];
    }
  }

  Future<void> _playCurrentScene() async {
    final gen = ++_playGeneration;
    _autoTimer?.cancel();
    _vibEndTimer?.cancel();
    _pulseCtrl.stop();

    final scene = _current;
    final durMs = scene.patternDurationMs;

    setState(() {
      _isVibrating = durMs > 0;
      _playElapsedMs = durMs > 0 ? 0 : -1;
    });

    if (durMs > 0) {
      final pat = HapticPattern(
        tier: ref.read(effectiveTierProvider),
        usage: 'alarm',
        segments: scene.segments,
        baseUnitMsUsed: 70,
        humanDescription: scene.title,
      );
      _pulseCtrl.duration = Duration(milliseconds: durMs);
      _pulseCtrl.forward(from: 0);
      unawaited(ref.read(hapticBridgeProvider).playPattern(pat));

      _vibEndTimer = Timer(Duration(milliseconds: durMs + 120), () {
        if (!mounted || gen != _playGeneration) return;
        setState(() {
          _isVibrating = false;
          _playElapsedMs = -1;
        });
      });
    } else {
      await ref.read(hapticBridgeProvider).cancel();
    }

    if (_autoPlay) {
      final totalWait = math.max(4400, durMs + 3000);
      _autoTimer = Timer(Duration(milliseconds: totalWait), () {
        if (!mounted || gen != _playGeneration || !_autoPlay) return;
        if (_index < _scenes.length - 1) {
          setState(() => _index++);
          _playCurrentScene();
        } else {
          setState(() => _autoPlay = false);
        }
      });
    }
  }

  void _goTo(int nextIndex) {
    final clamped = nextIndex.clamp(0, _scenes.length - 1);
    setState(() => _index = clamped);
    _playCurrentScene();
  }

  @override
  Widget build(BuildContext context) {
    final scene = _current;
    final isLast = _index == _scenes.length - 1;

    return Scaffold(
      backgroundColor: const Color(0xFF06060B),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top bar: Feature Title + Scene Stepper + Close
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: scene.accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: scene.accent.withValues(alpha: 0.55)),
                        ),
                        child: Text(
                          'LIVE DEMO · ${_index + 1} / ${_scenes.length}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.1,
                            color: scene.accent,
                          ),
                        ),
                      ),
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () {
                      setState(() => _autoPlay = !_autoPlay);
                      if (_autoPlay) {
                        _playCurrentScene();
                      } else {
                        _autoTimer?.cancel();
                      }
                    },
                    icon: Icon(
                      _autoPlay
                          ? Icons.pause_circle_outline_rounded
                          : Icons.play_circle_outline_rounded,
                      size: 16,
                      color: Colors.white70,
                    ),
                    label: Text(
                      _autoPlay ? 'Auto' : 'Paused',
                      style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Segmented progress bar across scenes
              Row(
                children: [
                  for (var i = 0; i < _scenes.length; i++)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _goTo(i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          height: i == _index ? 5.5 : 4,
                          decoration: BoxDecoration(
                            color: i <= _index
                                ? scene.accent
                                : Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: i == _index
                                ? [BoxShadow(color: scene.accent.withValues(alpha: 0.7), blurRadius: 8)]
                                : null,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),

              // BIG CINEMATIC ANIMATED VISUAL STAGE
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: _playCurrentScene,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: double.infinity,
                          height: 224,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(26),
                            color: const Color(0xFF0E0E17),
                            border: Border.all(
                              color: scene.accent.withValues(alpha: _isVibrating ? 0.95 : 0.45),
                              width: _isVibrating ? 2.0 : 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: scene.accent.withValues(alpha: _isVibrating ? 0.35 : 0.14),
                                blurRadius: _isVibrating ? 34 : 20,
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(25),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                AnimatedBuilder(
                                  animation: Listenable.merge([_ambientCtrl, _pulseCtrl]),
                                  builder: (_, _) => CustomPaint(
                                    painter: _LiveStagePainter(
                                      visual: scene.visual,
                                      accent: scene.accent,
                                      ambientPhase: _ambientCtrl.value,
                                      isVibrating: _isVibrating,
                                      activeAmplitude: _currentAmplitudeAt(_playElapsedMs, scene),
                                    ),
                                  ),
                                ),
                                // Stage HUD top badge
                                Positioned(
                                  top: 12,
                                  left: 14,
                                  right: 14,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          scene.stageLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.2,
                                            color: scene.accent,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: (_isVibrating
                                                  ? scene.accent
                                                  : Colors.white24)
                                              .withValues(alpha: 0.22),
                                          borderRadius: BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          scene.segments.isEmpty
                                              ? 'SILENT'
                                              : (_isVibrating ? 'MOTOR LIVE' : 'TAP TO FEEL'),
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w900,
                                            color: _isVibrating ? scene.accent : Colors.white70,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Bottom Real-Time LRA Oscilloscope Bar
                                Positioned(
                                  left: 14,
                                  right: 14,
                                  bottom: 12,
                                  height: 40,
                                  child: _LiveWaveformBar(
                                    segments: scene.segments,
                                    totalMs: scene.patternDurationMs,
                                    elapsedMs: _playElapsedMs,
                                    accent: scene.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Scene Copy & Explanation
                      Text(
                        scene.tag,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.4,
                          color: scene.accent,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        scene.title,
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.18,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        scene.description,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.48,
                          color: Color(0xFFC4C4D6),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // "WHAT YOU'RE FEELING RIGHT NOW" tactile callout
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: scene.accent.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: scene.accent.withValues(alpha: 0.45)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'WHAT YOU ARE FEELING IN YOUR HAND',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.3,
                                color: scene.accent,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              scene.feelCaption,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Bottom Judge Controls: Prev | Replay Feel | Next / Open Feature
              Row(
                children: [
                  IconButton.outlined(
                    visualDensity: VisualDensity.compact,
                    onPressed: _index > 0 ? () => _goTo(_index - 1) : null,
                    icon: const Icon(Icons.arrow_back_rounded, size: 20),
                    color: Colors.white,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _playCurrentScene,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(color: scene.accent.withValues(alpha: 0.7)),
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                      ),
                      icon: const Icon(Icons.replay_rounded, size: 16),
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Feel Again', maxLines: 1),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: scene.accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                      ),
                      onPressed: () {
                        if (!isLast) {
                          _goTo(_index + 1);
                        } else if (widget.openFeatureScreen != null) {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(builder: (_) => widget.openFeatureScreen!),
                          );
                        } else {
                          Navigator.pop(context);
                        }
                      },
                      icon: Icon(
                        isLast
                            ? (widget.openFeatureScreen != null
                                ? Icons.open_in_new_rounded
                                : Icons.check_rounded)
                            : Icons.arrow_forward_rounded,
                        size: 16,
                      ),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          isLast
                              ? (widget.openFeatureScreen != null ? 'Try Real' : 'Done')
                              : 'Next Scene',
                          maxLines: 1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  double _currentAmplitudeAt(double elapsedMs, _DemoScene scene) {
    if (elapsedMs < 0 || scene.segments.isEmpty) return 0.0;
    for (final s in scene.segments) {
      if (elapsedMs >= s.startMs && elapsedMs <= s.startMs + s.durationMs) {
        return (s.amplitude / 255.0).clamp(0.15, 1.0);
      }
    }
    return 0.0;
  }
}

/// Real-time LRA Waveform Oscilloscope bar showing every exact vibration segment
/// and sweeping a live glowing playhead across them in sync with the motor!
class _LiveWaveformBar extends StatelessWidget {
  const _LiveWaveformBar({
    required this.segments,
    required this.totalMs,
    required this.elapsedMs,
    required this.accent,
  });

  final List<HapticSegment> segments;
  final int totalMs;
  final double elapsedMs;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: segments.isEmpty
          ? Center(
              child: Text(
                '━━━━━━━━  0 ms · INTENTIONAL SILENCE  ━━━━━━━━',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: accent.withValues(alpha: 0.9),
                ),
              ),
            )
          : CustomPaint(
              painter: _WaveformOscilloscopePainter(
                segments: segments,
                totalMs: math.max(1, totalMs),
                elapsedMs: elapsedMs,
                accent: accent,
              ),
            ),
    );
  }
}

class _WaveformOscilloscopePainter extends CustomPainter {
  const _WaveformOscilloscopePainter({
    required this.segments,
    required this.totalMs,
    required this.elapsedMs,
    required this.accent,
  });

  final List<HapticSegment> segments;
  final int totalMs;
  final double elapsedMs;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    // Baseline
    canvas.drawLine(
      Offset(0, size.height * 0.88),
      Offset(size.width, size.height * 0.88),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.16)
        ..strokeWidth = 1,
    );

    // Draw each vibration pulse bar proportional to startMs, durationMs, and amplitude
    for (final s in segments) {
      final x1 = (s.startMs / totalMs) * size.width;
      final w = math.max(4.0, (s.durationMs / totalMs) * size.width);
      final h = (s.amplitude / 255.0) * (size.height * 0.82);
      final isHit = elapsedMs >= s.startMs && elapsedMs <= s.startMs + s.durationMs;
      final isPast = elapsedMs > s.startMs + s.durationMs;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x1, size.height * 0.88 - h, w, h),
        const Radius.circular(4),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..color = isHit
              ? Colors.white
              : accent.withValues(alpha: isPast ? 0.85 : 0.45),
      );
    }

    // Live sweeping playhead
    if (elapsedMs >= 0 && elapsedMs <= totalMs) {
      final px = (elapsedMs / totalMs) * size.width;
      canvas.drawLine(
        Offset(px, 0),
        Offset(px, size.height),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 2.0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformOscilloscopePainter old) =>
      old.elapsedMs != elapsedMs || old.accent != accent;
}

/// Bespoke 60fps animated visual stage synced to the active LRA vibration amplitude.
class _LiveStagePainter extends CustomPainter {
  const _LiveStagePainter({
    required this.visual,
    required this.accent,
    required this.ambientPhase,
    required this.isVibrating,
    required this.activeAmplitude,
  });

  final _DemoVisualKind visual;
  final Color accent;
  final double ambientPhase;
  final bool isVibrating;
  final double activeAmplitude;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.46);
    final t = ambientPhase * math.pi * 2;
    final kick = activeAmplitude; // 0..1 live motor punch!

    // Ambient radial glow pulsing with the live motor
    final glowR = size.width * (0.34 + kick * 0.16);
    canvas.drawCircle(
      c,
      glowR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: 0.24 + kick * 0.34),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: c, radius: glowR)),
    );

    switch (visual) {
      case _DemoVisualKind.sonarRadar:
        for (var i = 1; i <= 3; i++) {
          canvas.drawCircle(
            c,
            i * 22.0 + kick * 5,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4
              ..color = accent.withValues(alpha: 0.32),
          );
        }
        // Rotating sonar sweep
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(t);
        canvas.drawLine(
          Offset.zero,
          const Offset(66, 0),
          Paint()
            ..color = accent
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round,
        );
        canvas.restore();
        canvas.drawCircle(
          c,
          8 + kick * 10,
          Paint()..color = isVibrating ? Colors.white : accent,
        );

      case _DemoVisualKind.riderLeft:
      case _DemoVisualKind.riderRight:
      case _DemoVisualKind.riderArrived:
        // Road lane lines
        for (var dx in const [-44.0, 44.0]) {
          canvas.drawLine(
            Offset(c.dx + dx, c.dy - 48),
            Offset(c.dx + dx, c.dy + 42),
            Paint()
              ..color = Colors.white.withValues(alpha: 0.2)
              ..strokeWidth = 2,
          );
        }
        // Glowing animated directional arrow
        final dir = visual == _DemoVisualKind.riderLeft
            ? -1.0
            : (visual == _DemoVisualKind.riderRight ? 1.0 : 0.0);
        final path = Path();
        if (dir != 0) {
          path.moveTo(c.dx, c.dy + 34);
          path.lineTo(c.dx, c.dy - 4);
          path.lineTo(c.dx + dir * (34 + kick * 12), c.dy - 4);
          // Arrowhead
          final tipX = c.dx + dir * (34 + kick * 12);
          path.moveTo(tipX - dir * 14, c.dy - 16);
          path.lineTo(tipX, c.dy - 4);
          path.lineTo(tipX - dir * 14, c.dy + 8);
        } else {
          // Flag/Check target pulse
          canvas.drawCircle(
            c,
            24 + kick * 16,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3.2
              ..color = accent,
          );
          path.moveTo(c.dx - 12, c.dy);
          path.lineTo(c.dx - 3, c.dy + 10);
          path.lineTo(c.dx + 14, c.dy - 10);
        }
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5.0 + kick * 2.5
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..color = isVibrating ? Colors.white : accent,
        );

      case _DemoVisualKind.sunriseRamp:
        // Horizon line
        canvas.drawLine(
          Offset(c.dx - 95, c.dy + 26),
          Offset(c.dx + 95, c.dy + 26),
          Paint()
            ..color = Colors.white24
            ..strokeWidth = 1.6,
        );
        final sunY = c.dy + 12 - kick * 24 - math.sin(ambientPhase * math.pi) * 8;
        final sunC = Offset(c.dx, sunY);
        canvas.drawCircle(
          sunC,
          28 + kick * 12,
          Paint()
            ..shader = RadialGradient(
              colors: [Colors.white, accent, accent.withValues(alpha: 0.0)],
            ).createShader(Rect.fromCircle(center: sunC, radius: 44)),
        );

      case _DemoVisualKind.breatheInhale:
      case _DemoVisualKind.breatheHold:
      case _DemoVisualKind.breatheExhale:
        final baseR = visual == _DemoVisualKind.breatheHold
            ? 46.0
            : (visual == _DemoVisualKind.breatheInhale
                ? 24.0 + ambientPhase * 30.0
                : 54.0 - ambientPhase * 28.0);
        for (var i = 0; i < 3; i++) {
          canvas.drawCircle(
            c,
            baseR + i * 8 + kick * 7,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.4 - i * 0.5
              ..color = accent.withValues(alpha: 0.85 - i * 0.25),
          );
        }
        canvas.drawCircle(
          c,
          baseR * 0.45,
          Paint()..color = accent.withValues(alpha: 0.35 + kick * 0.45),
        );

      case _DemoVisualKind.crownFidget:
        const notches = 24;
        final r = 46.0 + kick * 4;
        for (var i = 0; i < notches; i++) {
          final a = (i / notches) * math.pi * 2 + t * 0.6;
          final major = i % 6 == 0;
          canvas.drawLine(
            Offset(c.dx + math.cos(a) * (r - (major ? 10 : 5)),
                c.dy + math.sin(a) * (r - (major ? 10 : 5))),
            Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r),
            Paint()
              ..strokeWidth = major ? 3.0 : 1.6
              ..strokeCap = StrokeCap.round
              ..color = major ? accent : Colors.white30,
          );
        }
        canvas.drawCircle(
          c,
          24 + kick * 4,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..color = isVibrating ? Colors.white : accent,
        );

      case _DemoVisualKind.ecgSos:
        final ecg = Path()..moveTo(c.dx - 105, c.dy);
        for (var x = -105.0; x <= 105.0; x += 6) {
          final norm = ((x + 105) / 210 + ambientPhase) % 1.0;
          var y = 0.0;
          if (norm > 0.42 && norm < 0.48) {
            y = -(28 + kick * 18);
          } else if (norm >= 0.48 && norm < 0.53) {
            y = 18 + kick * 10;
          } else if (norm >= 0.53 && norm < 0.60) {
            y = -(14 + kick * 8);
          }
          ecg.lineTo(c.dx + x, c.dy + y);
        }
        canvas.drawPath(
          ecg,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.0
            ..strokeCap = StrokeCap.round
            ..color = isVibrating ? Colors.white : accent,
        );

      case _DemoVisualKind.promoBlocked:
      case _DemoVisualKind.shieldDeflect:
        // Glowing protective shield ring + deflected particles
        canvas.drawCircle(
          c,
          44 + kick * 10,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2
            ..color = accent,
        );
        // Diagonal slash for blocked promo
        if (visual == _DemoVisualKind.promoBlocked) {
          canvas.drawLine(
            Offset(c.dx - 28, c.dy - 28),
            Offset(c.dx + 28, c.dy + 28),
            Paint()
              ..color = accent
              ..strokeWidth = 4.2
              ..strokeCap = StrokeCap.round,
          );
        } else {
          // Orbiting sparks bouncing off shield
          for (var i = 0; i < 6; i++) {
            final a = t + i * (math.pi / 3);
            final dist = 58 + math.sin(t * 2 + i) * 10;
            canvas.drawCircle(
              Offset(c.dx + math.cos(a) * dist, c.dy + math.sin(a) * dist),
              3.2,
              Paint()..color = i == 0 ? Colors.white : accent.withValues(alpha: 0.65),
            );
          }
        }

      default:
        // Gyroscopic tactile resonance waves (AI Neural, Bubble Pop, Phone Ringtone, X-Ray, Pocket)
        for (var i = 0; i < 3; i++) {
          final local = (ambientPhase + i / 3.0) % 1.0;
          final r = 16.0 + local * 64.0 + kick * 10;
          canvas.drawCircle(
            c,
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.4 * (1 - local) + kick * 1.4
              ..color = accent.withValues(alpha: (1 - local) * 0.85),
          );
        }
        canvas.drawCircle(
          c,
          16 + kick * 14,
          Paint()
            ..shader = RadialGradient(
              colors: [Colors.white, accent],
            ).createShader(Rect.fromCircle(center: c, radius: 30)),
        );
    }
  }

  @override
  bool shouldRepaint(covariant _LiveStagePainter old) => true;
}
