import 'package:flutter/widgets.dart';

/// Exact [GlobalKey] anchors for every widget highlighted by the 16-step
/// Guided Walkthrough so spotlights lock onto exact pixel bounds and
/// auto-scroll both vertically and horizontally before highlighting.
class TourAnchors {
  TourAnchors._();

  // AppBar & Bottom Nav
  static final youAvatar = GlobalKey(debugLabel: 'tour_you_avatar');
  static final navStudio = GlobalKey(debugLabel: 'tour_nav_studio');
  static final navCanvas = GlobalKey(debugLabel: 'tour_nav_canvas');
  static final navRadar = GlobalKey(debugLabel: 'tour_nav_radar');

  // Pulse Tab (vertical & horizontal scroll targets)
  static final pulseDial = GlobalKey(debugLabel: 'tour_pulse_dial');
  static final pulseFilter = GlobalKey(debugLabel: 'tour_pulse_filter');
  static final modeTactileLab = GlobalKey(debugLabel: 'tour_mode_tactile_lab');
  static final modeRider = GlobalKey(debugLabel: 'tour_mode_rider');
  static final modeFocus = GlobalKey(debugLabel: 'tour_mode_focus');
  static final modeAlarm = GlobalKey(debugLabel: 'tour_mode_alarm');
  static final modeBreathe = GlobalKey(debugLabel: 'tour_mode_breathe');
  static final modeSafeWalk = GlobalKey(debugLabel: 'tour_mode_safewalk');
  static final modePocket = GlobalKey(debugLabel: 'tour_mode_pocket');
  static final pulseTimeline = GlobalKey(debugLabel: 'tour_pulse_timeline');
  static final pulseTellBar = GlobalKey(debugLabel: 'tour_pulse_tell_bar');

  // Learn, Measure, Labs
  static final studioPhone = GlobalKey(debugLabel: 'tour_studio_phone');
  static final measureMotor = GlobalKey(debugLabel: 'tour_measure_motor');
  static final labsHub = GlobalKey(debugLabel: 'tour_labs_hub');
  static final canvasPad = GlobalKey(debugLabel: 'tour_canvas_pad');
  static final radarCore = GlobalKey(debugLabel: 'tour_radar_core');
}
