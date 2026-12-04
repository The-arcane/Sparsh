import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/database.dart';
import '../../core/providers.dart';
import '../../hapticlang/spec.dart';
import 'beacon_math.dart';

class BeaconScreen extends ConsumerStatefulWidget {
  const BeaconScreen({super.key});

  @override
  ConsumerState<BeaconScreen> createState() => _BeaconScreenState();
}

class _BeaconScreenState extends ConsumerState<BeaconScreen> {
  static const _headingChannel = EventChannel('com.sparsh.app/heading');

  final _nameCtrl = TextEditingController();
  SavedBeacon? _activeBeacon;
  Position? _position;
  double? _headingDeg;
  int _headingAccuracy = 2;
  bool _headingAvailable = true;
  bool _autoCue = false;
  String? _statusMessage;

  StreamSubscription<Position>? _posSub;
  StreamSubscription<dynamic>? _headSub;
  Timer? _autoTimer;

  @override
  void dispose() {
    _stopGuidance();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<bool> _ensureLocationPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _statusMessage = 'Location services are turned off. Enable GPS to use Beacon.');
      return false;
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      setState(() => _statusMessage = 'Location permission denied. Open Settings to grant access.');
      return false;
    }
    setState(() => _statusMessage = null);
    return true;
  }

  Future<void> _saveCurrentSpot() async {
    if (!await _ensureLocationPermission()) return;
    final name = _nameCtrl.text.trim().isEmpty ? 'Saved Spot' : _nameCtrl.text.trim();
    setState(() => _statusMessage = 'Acquiring GPS fix...');
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      await ref.read(databaseProvider).insertBeacon(SavedBeacon(
            name: name,
            latitude: pos.latitude,
            longitude: pos.longitude,
            createdIso: DateTime.now().toIso8601String(),
          ));
      _nameCtrl.clear();
      ref.invalidate(savedBeaconsProvider);
      if (mounted) {
        setState(() {
          _position = pos;
          _statusMessage = 'Saved "$name" (±${pos.accuracy.round()}m GPS accuracy).';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'Could not get location: $e');
    }
  }

  Future<void> _startGuidance(SavedBeacon beacon) async {
    if (!await _ensureLocationPermission()) return;
    _stopGuidance();
    setState(() => _activeBeacon = beacon);

    _posSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 2,
      ),
    ).listen((pos) {
      if (mounted) setState(() => _position = pos);
    });

    _headSub = _headingChannel.receiveBroadcastStream().listen((event) {
      if (event is Map && mounted) {
        setState(() {
          _headingAvailable = event['available'] != false;
          _headingDeg = (event['azimuthDeg'] as num?)?.toDouble();
          _headingAccuracy = (event['accuracy'] as num?)?.toInt() ?? 2;
        });
      }
    });

    _autoTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (_autoCue && mounted) _playCurrentCue();
    });
  }

  void _stopGuidance() {
    _posSub?.cancel();
    _headSub?.cancel();
    _autoTimer?.cancel();
    _posSub = null;
    _headSub = null;
    _autoTimer = null;
    if (mounted) setState(() => _activeBeacon = null);
  }

  NavigationMessage? _computeCurrentMessage() {
    final b = _activeBeacon;
    final p = _position;
    if (b == null || p == null || _headingDeg == null) return null;
    final dist = BeaconMath.haversineDistanceMeters(p.latitude, p.longitude, b.latitude, b.longitude);
    final bearing = BeaconMath.initialBearingDegrees(p.latitude, p.longitude, b.latitude, b.longitude);
    final dir = BeaconMath.relativeDirection(bearing, _headingDeg!);
    final band = BeaconMath.distanceToBand(dist);
    final arrived = BeaconMath.isSafeArrival(distanceMeters: dist, gpsAccuracyMeters: p.accuracy);
    return NavigationMessage(
      direction: dir,
      distance: band,
      urgency: arrived ? Urgency.high : Urgency.normal,
      confirm: arrived,
    );
  }

  Future<void> _playCurrentCue() async {
    final msg = _computeCurrentMessage();
    if (msg == null) return;
    final pattern = ref.read(hapticCompilerProvider).compile(
          message: msg,
          tier: ref.read(effectiveTierProvider),
          profile: ref.read(userProfileProvider),
          context: ref.read(environmentContextProvider),
        );
    await ref.read(hapticBridgeProvider).playPattern(pattern);
  }

  @override
  Widget build(BuildContext context) {
    final beaconsAsync = ref.watch(savedBeaconsProvider);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Mandatory Safety Disclaimer
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.health_and_safety_outlined, color: scheme.error),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Safety Notice: Beacon is a directional homing assistant only. It does NOT '
                    'provide obstacle detection, traffic awareness, pedestrian routing, or '
                    'road-crossing assistance. Never replace a white cane, guide dog, or visual vigilance.',
                    style: textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_statusMessage != null) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_statusMessage!, style: textTheme.bodyMedium?.copyWith(color: scheme.primary)),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (_activeBeacon != null) _buildActiveGuidance(context, textTheme, scheme),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Save Current Spot', style: textTheme.titleMedium),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Spot name',
                          hintText: 'e.g. Gate, Desk',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: _saveCurrentSpot,
                      icon: const Icon(Icons.add_location_alt_rounded),
                      label: const Text('Save'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Saved Beacons', style: textTheme.titleLarge),
        const SizedBox(height: 8),
        beaconsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Error loading beacons: $e'),
          data: (beacons) {
            if (beacons.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'No saved beacons yet. Save your current spot above to test relative directional haptic cues.',
                    style: textTheme.bodyMedium,
                  ),
                ),
              );
            }
            return Column(
              children: [
                for (final b in beacons)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        title: Text(b.name, style: textTheme.titleMedium),
                        subtitle: Text(
                            '${b.latitude.toStringAsFixed(5)}, ${b.longitude.toStringAsFixed(5)}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FilledButton(
                              onPressed: () => _startGuidance(b),
                              child: const Text('Guide'),
                            ),
                            IconButton(
                              tooltip: 'Delete beacon',
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () async {
                                if (b.id != null) {
                                  if (_activeBeacon?.id == b.id) _stopGuidance();
                                  await ref.read(databaseProvider).deleteBeacon(b.id!);
                                  ref.invalidate(savedBeaconsProvider);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildActiveGuidance(BuildContext context, TextTheme textTheme, ColorScheme scheme) {
    final b = _activeBeacon!;
    final p = _position;
    final dist = p == null
        ? null
        : BeaconMath.haversineDistanceMeters(p.latitude, p.longitude, b.latitude, b.longitude);
    final bearing = p == null
        ? null
        : BeaconMath.initialBearingDegrees(p.latitude, p.longitude, b.latitude, b.longitude);
    final relAngle = (bearing != null && _headingDeg != null)
        ? BeaconMath.relativeAngleDegrees(bearing, _headingDeg!)
        : null;
    final msg = _computeCurrentMessage();
    final lowGps = p != null && p.accuracy > 30.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        child: InkWell(
          onTap: _playCurrentCue,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Guiding to: ${b.name}', style: textTheme.titleLarge),
                    TextButton(onPressed: _stopGuidance, child: const Text('Stop')),
                  ],
                ),
                const SizedBox(height: 12),
                if (relAngle != null)
                  Transform.rotate(
                    angle: relAngle * math.pi / 180.0,
                    child: Icon(Icons.navigation_rounded, size: 72, color: scheme.primary),
                  )
                else
                  const CircularProgressIndicator(),
                const SizedBox(height: 10),
                Text(
                  msg?.summary ?? 'Waiting for GPS & compass heading...',
                  style: textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                if (dist != null && p != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Distance: ~${dist.round()} m · GPS accuracy: ±${p.accuracy.round()} m',
                    style: textTheme.bodyMedium,
                  ),
                ],
                if (lowGps) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Low GPS accuracy (>30 m) — arrival confirmation suppressed for safety.',
                    style: textTheme.bodyMedium?.copyWith(color: scheme.error),
                    textAlign: TextAlign.center,
                  ),
                ],
                if (!_headingAvailable || _headingAccuracy <= 1) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Compass accuracy low — gently move phone in a figure-8 to calibrate.',
                    style: textTheme.bodyMedium?.copyWith(color: scheme.error),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: msg != null ? _playCurrentCue : null,
                        icon: const Icon(Icons.vibration_rounded),
                        label: const Text('Feel Directional Cue'),
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Auto-repeat cue every 8s'),
                  value: _autoCue,
                  onChanged: (v) => setState(() => _autoCue = v),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
