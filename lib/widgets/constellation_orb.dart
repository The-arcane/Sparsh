import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../hapticlang/app_catalog.dart';
import '../hapticlang/spec.dart';
import '../platform/relay_bridge.dart';
import 'tactile_orb_3d.dart';

/// "Your Day as a Constellation" — the 3D Tactile Orb surrounded by glowing
/// orbiting dots representing today's real alerts in each app's brand color.
/// Important alerts orbit closer & larger; silenced promos orbit faintly on the outer ring.
/// Supports eyes-free gestures: Tap = feel orb, Double-tap = Feel Battery, Long-press = Feel Time.
class ConstellationOrb extends StatefulWidget {
  const ConstellationOrb({
    super.key,
    required this.events,
    required this.pulseTrigger,
    required this.isUrgent,
    required this.onTapOrb,
    required this.onLongPressTime,
    required this.onDoubleTapBattery,
    required this.onTapEventDot,
  });

  final List<NativeRelayEvent> events;
  final int pulseTrigger;
  final bool isUrgent;
  final VoidCallback onTapOrb;
  final VoidCallback onLongPressTime;
  final VoidCallback onDoubleTapBattery;
  final ValueChanged<NativeRelayEvent> onTapEventDot;

  @override
  State<ConstellationOrb> createState() => _ConstellationOrbState();
}

class _ConstellationOrbState extends State<ConstellationOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _orbitCtrl;

  @override
  void initState() {
    super.initState();
    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 26),
    )..repeat();
  }

  @override
  void dispose() {
    _orbitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final visible = widget.events.take(10).toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const totalSize = 250.0;
    const center = totalSize / 2;

    return SizedBox(
      width: totalSize,
      height: totalSize,
      child: AnimatedBuilder(
        animation: _orbitCtrl,
        builder: (_, _) {
          final spin = disableAnim ? 0.0 : _orbitCtrl.value * math.pi * 2;
          return Stack(
            alignment: Alignment.center,
            children: [
              // Subtle constellation orbit rings
              CustomPaint(
                size: const Size(totalSize, totalSize),
                painter: _OrbitRingsPainter(isDark: isDark),
              ),

              // Central 3D Tactile Orb with eyes-free gestures
              GestureDetector(
                onDoubleTap: widget.onDoubleTapBattery,
                onLongPress: widget.onLongPressTime,
                child: TactileOrb3D(
                  size: 146,
                  isUrgent: widget.isUrgent,
                  pulseTrigger: widget.pulseTrigger,
                  onTap: widget.onTapOrb,
                  semanticLabel:
                      'Sparsh orb. Tap to feel a touch, long press to feel time, double tap to feel battery.',
                ),
              ),

              // Orbiting alert dots (real alerts in each app's brand color)
              for (var i = 0; i < visible.length; i++)
                Builder(builder: (context) {
                  final ev = visible[i];
                  final app = lookupApp(ev.pkg, fallbackLabel: ev.sourceLabel);
                  final isImp = ev.urgency == Urgency.high && !ev.silenced;
                  final orbitR = ev.silenced ? 114.0 : (isImp ? 84.0 : 100.0);
                  final dotSize = ev.silenced ? 14.0 : (isImp ? 24.0 : 19.0);
                  final baseAngle = (i / math.max(1, visible.length)) * math.pi * 2;
                  final speed = ev.silenced ? 0.4 : (isImp ? 1.0 : 0.7);
                  final angle = baseAngle + spin * speed;
                  final x = center + orbitR * math.cos(angle) - dotSize / 2;
                  final y = center + orbitR * math.sin(angle) - dotSize / 2;

                  return Positioned(
                    left: x,
                    top: y,
                    child: Semantics(
                      button: true,
                      label: 'Feel ${ev.sourceLabel} alert',
                      child: GestureDetector(
                        onTap: () => widget.onTapEventDot(ev),
                        child: Container(
                          width: dotSize,
                          height: dotSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: ev.silenced
                                ? app.color.withValues(alpha: 0.35)
                                : app.color,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: ev.silenced ? 0.25 : 0.8),
                              width: isImp ? 2 : 1.2,
                            ),
                            boxShadow: ev.silenced
                                ? null
                                : [
                                    BoxShadow(
                                      color: app.color.withValues(alpha: 0.65),
                                      blurRadius: isImp ? 12 : 7,
                                    ),
                                  ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

class _OrbitRingsPainter extends CustomPainter {
  const _OrbitRingsPainter({required this.isDark});
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final ringColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFF9C8972).withValues(alpha: 0.18);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = ringColor;

    canvas.drawCircle(c, 84, paint);
    canvas.drawCircle(c, 100, paint);
    canvas.drawCircle(c, 114, paint);
  }

  @override
  bool shouldRepaint(covariant _OrbitRingsPainter old) => old.isDark != isDark;
}
