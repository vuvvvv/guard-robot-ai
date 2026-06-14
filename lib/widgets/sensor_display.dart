import 'dart:math';
import 'package:flutter/material.dart';
import '../models/robot_state.dart';
import '../theme.dart';

class SensorPanel extends StatelessWidget {
  final RobotState state;

  const SensorPanel({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      radius: 12,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _SensorItem(
            icon: Icons.radar_rounded,
            label: 'المسافة',
            value: state.distance < 0
                ? '---'
                : '${state.distance.toStringAsFixed(1)} cm',
            color: _distanceColor(state.distance),
          ),
          Container(width: 1, height: 36, color: dimColor.withValues(alpha: 0.25)),
          _SensorItem(
            icon: Icons.person_rounded,
            label: 'وجود',
            value: state.presence ? 'مكتشف' : 'لا يوجد',
            color: state.presence ? dangerColor : successColor,
          ),
          Container(width: 1, height: 36, color: dimColor.withValues(alpha: 0.25)),
          _SensorItem(
            icon: Icons.directions_run_rounded,
            label: 'حركة',
            value: state.motion ? 'يتحرك' : 'ساكن',
            color: state.motion ? warningColor : successColor,
          ),
        ],
      ),
    );
  }


  Color _distanceColor(double d) {
    if (d < 0) return dimColor;
    if (d < 30) return dangerColor;
    if (d < 60) return warningColor;
    return successColor;
  }
}

class _SensorItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _SensorItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(color: dimColor, fontSize: 11)),
        const SizedBox(height: 2),
        Text(value,
            style: TextStyle(
                color: color, fontSize: 13, fontWeight: FontWeight.w800)),
      ],
    );
  }
}

// ── Radar ────────────────────────────────────────────────────────────────────

class ScanRadar extends StatelessWidget {
  final double scanAngle;
  final double distance;
  final bool presence;
  final double? size;

  const ScanRadar({
    super.key,
    required this.scanAngle,
    required this.distance,
    this.presence = false,
    this.size,
  });

  @override
  Widget build(BuildContext context) {
    if (size != null) {
      return _buildCanvas(size!, size! * 0.55);
    }
    return LayoutBuilder(builder: (_, constraints) {
      final w = constraints.maxWidth;
      return _buildCanvas(w, w * 0.55);
    });
  }

  Widget _buildCanvas(double w, double h) => ClipRect(
        child: SizedBox(
          width: w,
          height: h,
          child: CustomPaint(
            size: Size(w, h),
            painter: _RadarPainter(
              scanAngle: scanAngle,
              distance: distance,
              presence: presence,
              maxDistance: 400,
            ),
          ),
        ),
      );
}

class _RadarPainter extends CustomPainter {
  final double scanAngle;
  final double distance;
  final bool presence;
  final double maxDistance;

  _RadarPainter({
    required this.scanAngle,
    required this.distance,
    required this.presence,
    required this.maxDistance,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 2);
    final r = size.width / 2 - 6;

    // Background
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      pi, pi, true,
      Paint()..color = bgColor,
    );

    // Grid circles
    final gridPaint = Paint()
      ..color = dimColor.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (int i = 1; i <= 3; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r * i / 3),
        pi, pi, false, gridPaint,
      );
    }

    // Grid lines
    for (int deg in [0, 30, 60, 90, 120, 150, 180]) {
      final rad = deg * pi / 180;
      final x = center.dx + r * cos(pi + rad);
      final y = center.dy + r * sin(pi + rad);
      canvas.drawLine(center, Offset(x, y), gridPaint);
    }

    // Sweep glow
    final sweepRad = scanAngle * pi / 180;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      pi + sweepRad - 0.18,
      0.36,
      true,
      Paint()..color = accentColor.withValues(alpha: 0.18),
    );

    // Scan line
    final lineX = center.dx + r * cos(pi + sweepRad);
    final lineY = center.dy + r * sin(pi + sweepRad);
    canvas.drawLine(
      center,
      Offset(lineX, lineY),
      Paint()
        ..color = accentColor
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke,
    );

    // Object dot — shows detected object position on the radar
    if (distance > 0 || presence) {
      final normalized = (distance > 0 ? distance / maxDistance : 0.15).clamp(0.0, 1.0);
      final dotR = r * normalized;
      final dotX = center.dx + dotR * cos(pi + sweepRad);
      final dotY = center.dy + dotR * sin(pi + sweepRad);
      final dotColor = (presence || distance < 30)
          ? dangerColor
          : distance < 60
              ? warningColor
              : successColor;

      // Outer glow ring
      canvas.drawCircle(
        Offset(dotX, dotY),
        8,
        Paint()..color = dotColor.withValues(alpha: 0.25),
      );
      // Solid dot
      canvas.drawCircle(
        Offset(dotX, dotY),
        5,
        Paint()..color = dotColor,
      );
      // Bright center
      canvas.drawCircle(
        Offset(dotX, dotY),
        2,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
    }

    // Border arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      pi, pi, false,
      Paint()
        ..color = accentColor.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_RadarPainter old) =>
      old.scanAngle != scanAngle || old.distance != distance || old.presence != presence;
}

// ── Connection badge ──────────────────────────────────────────────────────────

class ConnectionBadge extends StatelessWidget {
  final bool connected;

  const ConnectionBadge({super.key, required this.connected});

  @override
  Widget build(BuildContext context) {
    final color = connected ? successColor : dangerColor;
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      radius: 20,
      blur: 8,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: [
                BoxShadow(
                    color: color.withValues(alpha: 0.5),
                    blurRadius: 6,
                    spreadRadius: 1),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            connected ? 'متصل' : 'غير متصل',
            style: TextStyle(
                color: color, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
