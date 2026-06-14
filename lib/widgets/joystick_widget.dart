import 'dart:math';
import 'package:flutter/material.dart';
import '../theme.dart';

enum JoyDirection { none, forward, backward, left, right }

class JoystickWidget extends StatefulWidget {
  final void Function(JoyDirection direction) onDirectionChanged;
  final double size;

  const JoystickWidget({
    super.key,
    required this.onDirectionChanged,
    this.size = 220,
  });

  @override
  State<JoystickWidget> createState() => _JoystickWidgetState();
}

class _JoystickWidgetState extends State<JoystickWidget> {
  Offset _stickPos = Offset.zero;
  JoyDirection _currentDir = JoyDirection.none;
  bool _active = false;

  double get _maxRadius => widget.size * 0.32;
  double get _deadZone => widget.size * 0.08;

  void _updateStick(Offset localPos) {
    final center = Offset(widget.size / 2, widget.size / 2);
    final delta = localPos - center;
    final dist = delta.distance;

    final clampedDelta =
        dist > _maxRadius ? delta * (_maxRadius / dist) : delta;

    setState(() => _stickPos = clampedDelta);

    final dir = _getDirection(clampedDelta);
    if (dir != _currentDir) {
      _currentDir = dir;
      widget.onDirectionChanged(dir);
    }
  }

  JoyDirection _getDirection(Offset delta) {
    if (delta.distance < _deadZone) return JoyDirection.none;
    final deg = atan2(delta.dy, delta.dx) * 180 / pi;
    if (deg >= -45 && deg < 45) return JoyDirection.right;
    if (deg >= 45 && deg < 135) return JoyDirection.backward;
    if (deg >= 135 || deg < -135) return JoyDirection.left;
    return JoyDirection.forward;
  }

  void _release() {
    setState(() {
      _stickPos = Offset.zero;
      _active = false;
    });
    if (_currentDir != JoyDirection.none) {
      _currentDir = JoyDirection.none;
      widget.onDirectionChanged(JoyDirection.none);
    }
  }

  @override
  Widget build(BuildContext context) {
    final half = widget.size / 2;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (d) {
          _active = true;
          _updateStick(d.localPosition);
        },
        onPanUpdate: (d) => _updateStick(d.localPosition),
        onPanEnd: (_) => _release(),
        onPanCancel: _release,
        child: CustomPaint(
          painter: _JoystickPainter(
            stickOffset: _stickPos,
            radius: half,
            maxRadius: _maxRadius,
            active: _active,
            direction: _currentDir,
          ),
        ),
      ),
    );
  }
}

class _JoystickPainter extends CustomPainter {
  final Offset stickOffset;
  final double radius;
  final double maxRadius;
  final bool active;
  final JoyDirection direction;

  _JoystickPainter({
    required this.stickOffset,
    required this.radius,
    required this.maxRadius,
    required this.active,
    required this.direction,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(radius, radius);

    // Outer base — neumorphic sunken circle
    canvas.drawCircle(
      center,
      radius * 0.9,
      Paint()..color = bgColor,
    );

    // Outer shadow highlight (top-left)
    canvas.drawCircle(
      center,
      radius * 0.9,
      Paint()
        ..color = shadowLight.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Outer border
    canvas.drawCircle(
      center,
      radius * 0.9,
      Paint()
        ..color = active ? accentColor : dimColor.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = active ? 2.5 : 1.5,
    );

    // Direction arrows
    _drawArrows(canvas, center, radius);

    // Stick shadow
    final stickCenter = center + stickOffset;
    canvas.drawCircle(
      stickCenter + const Offset(2, 2),
      radius * 0.28,
      Paint()..color = shadowDark.withValues(alpha: 0.4),
    );

    // Stick body
    final stickPaint = Paint()
      ..color = active ? accentColor : primaryColor.withValues(alpha: 0.6);
    canvas.drawCircle(stickCenter, radius * 0.28, stickPaint);

    // Stick top highlight
    canvas.drawCircle(
      stickCenter - Offset(radius * 0.08, radius * 0.08),
      radius * 0.1,
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );
  }

  void _drawArrows(Canvas canvas, Offset center, double r) {
    final paint = Paint()
      ..color = dimColor.withValues(alpha: 0.5)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.fill
      ..strokeCap = StrokeCap.round;

    const arrowSize = 12.0;
    final dist = r * 0.65;

    _drawArrow(canvas, center + Offset(0, -dist), 0, arrowSize, paint);
    _drawArrow(canvas, center + Offset(0, dist), pi, arrowSize, paint);
    _drawArrow(canvas, center + Offset(-dist, 0), -pi / 2, arrowSize, paint);
    _drawArrow(canvas, center + Offset(dist, 0), pi / 2, arrowSize, paint);
  }

  void _drawArrow(
      Canvas canvas, Offset pos, double rotation, double sz, Paint paint) {
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(rotation);
    final path = Path()
      ..moveTo(0, -sz / 2)
      ..lineTo(sz / 2.5, sz / 2)
      ..lineTo(-sz / 2.5, sz / 2)
      ..close();
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_JoystickPainter old) =>
      old.stickOffset != stickOffset ||
      old.active != active ||
      old.direction != direction;
}

// ── D-Pad ─────────────────────────────────────────────────────────────────────

class DPadWidget extends StatelessWidget {
  final void Function(JoyDirection direction) onPress;
  final void Function() onRelease;

  const DPadWidget({
    super.key,
    required this.onPress,
    required this.onRelease,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 190,
      height: 190,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _btn(Icons.arrow_drop_up_rounded, JoyDirection.forward),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _btn(Icons.arrow_left_rounded, JoyDirection.left),
              const SizedBox(width: 44, height: 44),
              _btn(Icons.arrow_right_rounded, JoyDirection.right),
            ],
          ),
          _btn(Icons.arrow_drop_down_rounded, JoyDirection.backward),
        ],
      ),
    );
  }

  Widget _btn(IconData icon, JoyDirection dir) {
    return GestureDetector(
      onTapDown: (_) => onPress(dir),
      onTapUp: (_) => onRelease(),
      onTapCancel: onRelease,
      child: Container(
        width: 58,
        height: 58,
        decoration: raisedCardDecoration(radius: 12),
        child: Icon(icon, color: accentColor, size: 30),
      ),
    );
  }
}
