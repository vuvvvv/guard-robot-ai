import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/robot_state.dart';
import '../services/robot_service.dart';
import '../theme.dart';
import '../widgets/joystick_widget.dart';
import '../widgets/sensor_display.dart';

class ManualScreen extends StatefulWidget {
  const ManualScreen({super.key});

  @override
  State<ManualScreen> createState() => _ManualScreenState();
}

class _ManualScreenState extends State<ManualScreen> {
  int _speed = 20;
  JoyDirection _currentDir = JoyDirection.none;
  bool _useJoystick = true;

  void _onDirection(JoyDirection dir) {
    final service = context.read<RobotService>();
    setState(() => _currentDir = dir);
    if (dir == JoyDirection.none) {
      service.stop();
    } else {
      service.move(_dirToString(dir), speed: _speed);
    }
  }

  String _dirToString(JoyDirection dir) => switch (dir) {
        JoyDirection.forward => 'forward',
        JoyDirection.backward => 'backward',
        JoyDirection.left => 'left',
        JoyDirection.right => 'right',
        JoyDirection.none => 'stop',
      };

  String _dirLabel(JoyDirection dir) => switch (dir) {
        JoyDirection.forward => '↑ للأمام',
        JoyDirection.backward => '↓ للخلف',
        JoyDirection.left => '← يسار',
        JoyDirection.right => 'يمين →',
        JoyDirection.none => 'في الانتظار',
      };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RobotState>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('التحكم اليدوي'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: ConnectionBadge(connected: state.connected)),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
          child: Column(
            children: [
              // ── Sensors disabled notice ──────────────────────────────
              LightGlassCard(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 9),
                radius: 10,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.sensors_off_rounded,
                        color: dimColor, size: 16),
                    SizedBox(width: 8),
                    Text('الحساسات معطلة في وضع التحكم اليدوي',
                        style: TextStyle(
                            color: dimColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w500)),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // ── Direction indicator ──────────────────────────────────
              LightGlassCard(
                padding: const EdgeInsets.symmetric(vertical: 14),
                radius: 14,
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    _currentDir == JoyDirection.none
                        ? 'في الانتظار...'
                        : _dirLabel(_currentDir),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _currentDir == JoyDirection.none
                          ? dimColor
                          : accentColor,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // ── Control type toggle ──────────────────────────────────
              LightGlassCard(
                padding:
                    const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                radius: 10,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('D-Pad',
                        style: TextStyle(
                            color: !_useJoystick ? primaryColor : dimColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                    Switch(
                      value: _useJoystick,
                      onChanged: (v) => setState(() => _useJoystick = v),
                      activeThumbColor: accentColor,
                      inactiveThumbColor: primaryColor,
                    ),
                    Text('Joystick',
                        style: TextStyle(
                            color: _useJoystick ? primaryColor : dimColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),

              const SizedBox(height: 6),

              // ── Joystick / D-pad ─────────────────────────────────────
              Expanded(
                child: Center(
                  child: _useJoystick
                      ? JoystickWidget(
                          onDirectionChanged: _onDirection, size: 240)
                      : DPadWidget(
                          onPress: _onDirection,
                          onRelease: () => _onDirection(JoyDirection.none),
                        ),
                ),
              ),

              // ── Speed slider ─────────────────────────────────────────
              LightGlassCard(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                radius: 14,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(children: [
                          Icon(Icons.speed_rounded,
                              color: accentColor, size: 18),
                          SizedBox(width: 6),
                          Text('السرعة',
                              style: TextStyle(
                                  color: primaryColor,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700)),
                        ]),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: accentColor,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text('$_speed%',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12)),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderThemeData(
                        activeTrackColor: accentColor,
                        inactiveTrackColor:
                            dimColor.withValues(alpha: 0.2),
                        thumbColor: accentColor,
                        overlayColor:
                            accentColor.withValues(alpha: 0.15),
                        trackHeight: 4,
                      ),
                      child: Slider(
                        value: _speed.toDouble(),
                        min: 20,
                        max: 100,
                        divisions: 16,
                        onChanged: (v) =>
                            setState(() => _speed = v.round()),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // ── Stop button ──────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _onDirection(JoyDirection.none),
                  icon: const Icon(Icons.stop_circle_rounded, size: 22),
                  label: const Text('إيقاف فوري',
                      style: TextStyle(fontSize: 15)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: dangerColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 3,
                    shadowColor: dangerColor.withValues(alpha: 0.35),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
