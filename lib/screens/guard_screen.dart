import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/robot_state.dart';
import '../services/robot_service.dart';
import '../theme.dart';
import '../widgets/sensor_display.dart';

class GuardScreen extends StatefulWidget {
  const GuardScreen({super.key});

  @override
  State<GuardScreen> createState() => _GuardScreenState();
}

class _GuardScreenState extends State<GuardScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  RobotAlert? _lastShownAlert;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  String _dirLabel(String dir) => switch (dir) {
        'left' => 'يسار',
        'right' => 'يمين',
        'front' => 'أمام',
        _ => 'غير محدد',
      };

  String _timeLabel(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    final s = t.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  void _showPhoto(BuildContext ctx, String url) {
    showDialog(
      context: ctx,
      builder: (_) => Dialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.network(url,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('تعذّر تحميل الصورة',
                        style: TextStyle(color: dimColor)),
                  )),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RobotState>();
    final service = context.read<RobotService>();

    // Snackbar for new alerts
    final latest = state.latestAlert;
    if (latest != null && latest != _lastShownAlert) {
      _lastShownAlert = latest;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: latest.level == AlertLevel.danger
                ? dangerColor
                : warningColor,
            duration: const Duration(seconds: 5),
            content: Row(
              children: [
                Icon(
                  latest.level == AlertLevel.danger
                      ? Icons.person_rounded
                      : Icons.directions_run_rounded,
                  color: Colors.white,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(latest.message,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700)),
                      Text(
                          'الاتجاه: ${_dirLabel(latest.direction)}  |  '
                          '${latest.distance.toStringAsFixed(1)} cm',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
                if (latest.photoUrl != null)
                  GestureDetector(
                    onTap: () => _showPhoto(context, latest.photoUrl!),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: Colors.white38, width: 1),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(7),
                        child: Image.network(latest.photoUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                                Icons.image_not_supported_rounded,
                                color: Colors.white54,
                                size: 20)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
        state.clearLatestAlert();
      });
    }

    final hasAlert = state.presence || state.motion;

    return Scaffold(
      appBar: AppBar(
        title: const Text('وضع الحراسة'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: ConnectionBadge(connected: state.connected)),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Status card ─────────────────────────────────────────
              AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (_, __) {
                  final alertColor =
                      hasAlert ? dangerColor : successColor;
                  final glow =
                      hasAlert ? 0.12 + _pulseCtrl.value * 0.22 : 0.07;
                  return Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: hasAlert
                          ? dangerColor.withValues(alpha: glow)
                          : successColor.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: alertColor.withValues(
                              alpha: hasAlert ? 0.5 : 0.2),
                          width: hasAlert ? 2 : 1),
                      boxShadow: [
                        BoxShadow(
                            color: alertColor.withValues(alpha: glow),
                            blurRadius: 18,
                            spreadRadius: 2),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: alertColor.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            hasAlert
                                ? Icons.warning_amber_rounded
                                : Icons.shield_rounded,
                            color: alertColor,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                hasAlert
                                    ? 'تم الكشف عن تهديد!'
                                    : 'الحراسة نشطة',
                                style: TextStyle(
                                  color: alertColor,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                hasAlert
                                    ? 'تحقق من سجل التنبيهات'
                                    : 'يراقب — نطاق LD2420: ≤ 50 سم',
                                style: const TextStyle(
                                    color: dimColor, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 10),

              // ── Sensor row ──────────────────────────────────────────
              LightGlassCard(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                radius: 14,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _chip(Icons.radar_rounded, 'مسافة',
                        state.distance < 0
                            ? '---'
                            : '${state.distance.toStringAsFixed(0)} cm',
                        _distColor(state.distance)),
                    _vdiv(),
                    _chip(Icons.person_rounded, 'وجود',
                        state.presence ? 'مكتشف' : 'لا يوجد',
                        state.presence ? dangerColor : successColor),
                    _vdiv(),
                    _chip(Icons.directions_run_rounded, 'حركة',
                        state.motion ? 'يتحرك' : 'ساكن',
                        state.motion ? warningColor : successColor),
                    _vdiv(),
                    _chip(
                        Icons.sensors_rounded,
                        'LD2420',
                        state.ld2420Distance < 0
                            ? '---'
                            : '${state.ld2420Distance.toStringAsFixed(0)} cm',
                        state.ld2420Distance > 0 &&
                                state.ld2420Distance <= 50
                            ? dangerColor
                            : successColor),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // ── Alert log header ────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [
                    const Icon(Icons.list_alt_rounded,
                        color: accentColor, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      'سجل التنبيهات (${state.alerts.length})',
                      style: const TextStyle(
                          color: primaryColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w700),
                    ),
                  ]),
                  if (state.alerts.isNotEmpty)
                    GestureDetector(
                      onTap: state.clearAlerts,
                      child: LightGlassCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        radius: 8,
                        child: const Text('مسح الكل',
                            style: TextStyle(
                                color: dangerColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 8),

              // ── Alert list ──────────────────────────────────────────
              Expanded(
                child: state.alerts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            LightGlassCard(
                              padding: const EdgeInsets.all(20),
                              radius: 36,
                              child: Icon(
                                  Icons.check_circle_outline_rounded,
                                  color:
                                      successColor.withValues(alpha: 0.6),
                                  size: 40),
                            ),
                            const SizedBox(height: 12),
                            const Text('لا توجد تنبيهات',
                                style: TextStyle(
                                    color: dimColor, fontSize: 14)),
                          ],
                        ),
                      )
                    : ListView.separated(
                        itemCount: state.alerts.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 8),
                        itemBuilder: (ctx, i) {
                          final a = state.alerts[i];
                          return _AlertTile(
                            alert: a,
                            timeLabel: _timeLabel(a.timestamp),
                            dirLabel: _dirLabel(a.direction),
                            onPhotoTap: a.photoUrl != null
                                ? () => _showPhoto(ctx, a.photoUrl!)
                                : null,
                          );
                        },
                      ),
              ),

              const SizedBox(height: 10),

              // ── Deactivate ──────────────────────────────────────────
              GestureDetector(
                onTap: () {
                  service.setMode('manual');
                  Navigator.pop(context);
                },
                child: LightGlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  radius: 12,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shield_outlined,
                          color: dangerColor, size: 20),
                      SizedBox(width: 8),
                      Text('إيقاف الحراسة',
                          style: TextStyle(
                              color: dangerColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 15)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(IconData icon, String label, String value, Color color) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(height: 3),
          Text(label,
              style: const TextStyle(color: dimColor, fontSize: 10)),
          const SizedBox(height: 1),
          Text(value,
              style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w800)),
        ],
      );

  Widget _vdiv() => Container(
        height: 34, width: 1,
        color: dimColor.withValues(alpha: 0.2),
      );

  Color _distColor(double d) {
    if (d < 0) return dimColor;
    if (d < 30) return dangerColor;
    if (d < 60) return warningColor;
    return successColor;
  }
}

class _AlertTile extends StatelessWidget {
  final RobotAlert alert;
  final String timeLabel;
  final String dirLabel;
  final VoidCallback? onPhotoTap;

  const _AlertTile({
    required this.alert,
    required this.timeLabel,
    required this.dirLabel,
    this.onPhotoTap,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        alert.level == AlertLevel.danger ? dangerColor : warningColor;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: color.withValues(alpha: 0.25), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Photo or icon
            if (alert.photoUrl != null)
              GestureDetector(
                onTap: onPhotoTap,
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(11),
                      bottomLeft: Radius.circular(11)),
                  child: Image.network(
                    alert.photoUrl!,
                    width: 64,
                    height: 66,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 64,
                      height: 66,
                      color: color.withValues(alpha: 0.1),
                      child: Icon(Icons.image_not_supported_rounded,
                          color: color.withValues(alpha: 0.5), size: 22),
                    ),
                  ),
                ),
              )
            else
              Container(
                width: 52,
                height: 66,
                color: color.withValues(alpha: 0.1),
                child: Icon(
                  alert.level == AlertLevel.danger
                      ? Icons.person_rounded
                      : Icons.directions_run_rounded,
                  color: color,
                  size: 26,
                ),
              ),

            const SizedBox(width: 10),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(alert.message,
                        style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w700,
                            fontSize: 13)),
                    const SizedBox(height: 3),
                    Text(
                        'الاتجاه: $dirLabel  |  '
                        '${alert.distance.toStringAsFixed(1)} cm',
                        style: const TextStyle(
                            color: dimColor, fontSize: 11)),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(timeLabel,
                      style:
                          const TextStyle(color: dimColor, fontSize: 10)),
                  if (alert.photoUrl != null)
                    GestureDetector(
                      onTap: onPhotoTap,
                      child: const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Icon(Icons.open_in_new_rounded,
                            color: accentColor, size: 14),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
