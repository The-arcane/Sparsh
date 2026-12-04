import 'package:flutter/material.dart';

import 'tactile_orb_3d.dart';

/// Silky 1.5s cinematic brand intro with 3D tactile orb & concentric wave reveal.
/// Automatically skipped when MediaQuery.disableAnimations is enabled, and skippable on tap.
class CinematicIntroScreen extends StatefulWidget {
  const CinematicIntroScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<CinematicIntroScreen> createState() => _CinematicIntroScreenState();
}

class _CinematicIntroScreenState extends State<CinematicIntroScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) _finish();
    });
    _ctrl.forward();
  }

  void _finish() {
    if (_done) return;
    _done = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reducedMotion) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
      return const SizedBox.shrink();
    }

    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: _finish,
      child: Scaffold(
        body: Center(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (_, _) {
              final fade = CurvedAnimation(
                parent: _ctrl,
                curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
              ).value;
              final slide = (1.0 - fade) * 16.0;
              return Opacity(
                opacity: fade,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TactileOrb3D(
                      size: 196,
                      pulseTrigger: _ctrl.value > 0.25 ? 1 : 0,
                      semanticLabel: 'Sparsh brand intro animation',
                    ),
                    const SizedBox(height: 18),
                    Transform.translate(
                      offset: Offset(0, slide),
                      child: Column(
                        children: [
                          Text(
                            'Sparsh',
                            style: textTheme.headlineMedium?.copyWith(
                              fontSize: 34,
                              letterSpacing: -0.8,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Feel What Matters',
                            style: textTheme.bodyLarge?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
