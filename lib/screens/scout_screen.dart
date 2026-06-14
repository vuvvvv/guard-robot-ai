import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/robot_state.dart';
import '../services/robot_service.dart';
import '../theme.dart';
import '../widgets/joystick_widget.dart';
import '../widgets/sensor_display.dart';

const int _scoutSpeed = 20;

class ScoutScreen extends StatefulWidget {
  const ScoutScreen({super.key});

  @override
  State<ScoutScreen> createState() => _ScoutScreenState();
}

class _ScoutScreenState extends State<ScoutScreen> {
  Timer? _cameraTimer;
  String _cameraUrl = '';
  bool _cameraError = false;

  @override
  void initState() {
    super.initState();
    _refreshCamera();
    _cameraTimer = Timer.periodic(
        const Duration(milliseconds: 200), (_) => _refreshCamera());
  }

  void _refreshCamera() {
    if (!mounted) return;
    setState(() {
      _cameraUrl =
          'http://192.168.11.171:8080/snapshot?t=${DateTime.now().millisecondsSinceEpoch}';
      _cameraError = false;
    });
  }

  @override
  void dispose() {
    _cameraTimer?.cancel();
    super.dispose();
  }

  void _onDirection(JoyDirection dir) {
    final service = context.read<RobotService>();
    if (dir == JoyDirection.none) {
      service.stop();
    } else {
      service.move(_dirToString(dir), speed: _scoutSpeed);
    }
  }

  String _dirToString(JoyDirection dir) => switch (dir) {
        JoyDirection.forward => 'forward',
        JoyDirection.backward => 'backward',
        JoyDirection.left => 'left',
        JoyDirection.right => 'right',
        JoyDirection.none => 'stop',
      };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RobotState>();
    final service = context.read<RobotService>();
    final cameraOffline = _cameraError || _cameraUrl.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('وضع الاستطلاع'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: ConnectionBadge(connected: state.connected)),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
          child: Column(
            children: [
              // ── 1. Camera feed ───────────────────────────────────────
              if (!cameraOffline)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    height: 200,
                    width: double.infinity,
                    child: Image.network(
                      _cameraUrl,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      errorBuilder: (_, __, ___) {
                        if (!_cameraError) {
                          WidgetsBinding.instance.addPostFrameCallback(
                              (_) => setState(() => _cameraError = true));
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                )
              else
                _noCamera(),

              const SizedBox(height: 10),

              // ── 2. Sensors (full width) ──────────────────────────────
              LightGlassCard(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                radius: 14,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _sensorRow(
                      Icons.person_rounded,
                      'وجود',
                      state.presence ? 'مكتشف' : 'لا يوجد',
                      state.presence ? dangerColor : successColor,
                    ),
                    Divider(height: 16, color: dimColor.withValues(alpha: 0.2)),
                    _sensorRow(
                      Icons.directions_run_rounded,
                      'حركة',
                      state.motion ? 'يتحرك' : 'ساكن',
                      state.motion ? warningColor : successColor,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // ── 3. Radar (full width) ────────────────────────────────
              LightGlassCard(
                padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
                radius: 14,
                child: ScanRadar(
                  scanAngle: state.scanAngle,
                  distance: state.distance,
                  presence: state.presence,
                ),
              ),

              const SizedBox(height: 10),

              // ── 4. Stop button ───────────────────────────────────────
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: service.stop,
                  icon: const Icon(Icons.stop_circle_rounded, size: 20),
                  label: const Text('إيقاف'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: dangerColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                    shadowColor: dangerColor.withValues(alpha: 0.3),
                  ),
                ),
              ),

              // ── 5. Joystick (remaining space) ────────────────────────
              Expanded(
                child: Center(
                  child: JoystickWidget(
                    onDirectionChanged: _onDirection,
                    size: 220,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sensorRow(IconData icon, String label, String value, Color color) =>
      Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Text(label,
              style: const TextStyle(
                  color: dimColor, fontSize: 13, fontWeight: FontWeight.w600)),
          const Spacer(),
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 13, fontWeight: FontWeight.w800)),
        ],
      );

  Color _distColor(double d) {
    if (d < 0) return dimColor;
    if (d < 30) return dangerColor;
    if (d < 60) return warningColor;
    return successColor;
  }

  Widget _noCamera() => LightGlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        radius: 14,
        child: Row(
          children: [
            Icon(Icons.videocam_off_rounded, color: dimColor, size: 20),
            const SizedBox(width: 10),
            const Text('الكاميرا غير متاحة',
                style: TextStyle(
                    color: dimColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
            const Spacer(),
            Text('192.168.11.171:8080',
                style: TextStyle(
                    color: dimColor.withValues(alpha: 0.6), fontSize: 11)),
          ],
        ),
      );
}
