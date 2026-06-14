import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/robot_state.dart';
import '../services/robot_service.dart';
import '../theme.dart';
import '../widgets/sensor_display.dart';
import 'manual_screen.dart';
import 'scout_screen.dart';
import 'guard_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state   = context.watch<RobotState>();
    final service = context.read<RobotService>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF08101E), // almost black-navy
                  Color(0xFF1A2642), // dark navy
                  Color(0xFF2A3B5C), // mid navy
                  Color.fromARGB(134, 240, 234, 224),           // cream
                ],
                stops: [0.0, 0.22, 0.40, 0.99],
              ),
            ),
          ),

          // ── Subtle hex pattern overlay (top area) ───────────────────
          Positioned(
            top: 0, left: 0, right: 0,
            height: 280,
            child: CustomPaint(painter: _HexPatternPainter()),
          ),

          // ── Content ─────────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Header card ──────────────────────────────────────
                  GlassCard(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    radius: 20,
                    opacity: 0.14,
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFD4A820), Color(0xFFAA8010)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: accentColor.withValues(alpha: 0.5),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.satellite_alt_rounded,
                              color: Colors.white, size: 28),
                        ),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'الراصد الذكي',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                           
                            Text(
                              '192.168.11.171',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.55),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),// IP address
                            ),
                          ],
                        ),
                        const Spacer(),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            ConnectionBadge(connected: state.connected),
                            if (!state.connected) ...[
                              const SizedBox(height: 6),
                              GestureDetector(
                                onTap: service.connect,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: accentColor.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                        color: accentColor.withValues(
                                            alpha: 0.5)),
                                  ),
                                  child: const Text('إعادة الاتصال',
                                      style: TextStyle(
                                          color: accentColor,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700)),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  Text(
                    'اختر وضع التشغيل',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ── Mode cards ───────────────────────────────────────
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(
                          child: _ModeCard(
                            icon: Icons.gamepad_rounded,
                            title: 'تحكم يدوي',
                            subtitle: 'تحكم كامل بالحركة — الحساسات معطلة',
                            accentCol: const Color(0xFF5B8DEE),
                            activeGradient: const LinearGradient(
                              colors: [Color(0xFF1E3A6E), Color(0xFF2E5090)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            mode: RobotMode.manual,
                            currentMode: state.mode,
                            onTap: () {
                              service.setMode('manual');
                              Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const ManualScreen()));
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: _ModeCard(
                            icon: Icons.travel_explore_rounded,
                            title: 'وضع الاستطلاع',
                            subtitle: 'بث الكاميرا + رادار المسح التلقائي',
                            accentCol: accentColor,
                            activeGradient: const LinearGradient(
                              colors: [Color(0xFF8B6500), Color(0xFFD4A820)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            mode: RobotMode.scout,
                            currentMode: state.mode,
                            onTap: () {
                              service.setMode('scout');
                              Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const ScoutScreen()));
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: _ModeCard(
                            icon: Icons.shield_rounded,
                            title: 'وضع الحراسة',
                            subtitle:
                                'رصد تلقائي — تنبيه فوري مع تصوير المتسلل',
                            accentCol: dangerColor,
                            activeGradient: const LinearGradient(
                              colors: [Color(0xFF8B0000), Color(0xFFCC2222)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            mode: RobotMode.guard,
                            currentMode: state.mode,
                            onTap: () {
                              service.setMode('guard');
                              Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const GuardScreen()));
                            },
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Animated mode card ────────────────────────────────────────────────────────

class _ModeCard extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentCol;
  final LinearGradient activeGradient;
  final RobotMode mode;
  final RobotMode currentMode;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accentCol,
    required this.activeGradient,
    required this.mode,
    required this.currentMode,
    required this.onTap,
  });

  @override
  State<_ModeCard> createState() => _ModeCardState();
}

class _ModeCardState extends State<_ModeCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _glow;

  @override
  void initState() {
    super.initState();
    _glow = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isActive = widget.currentMode == widget.mode;

    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, anim) =>
            FadeTransition(opacity: anim, child: child),
        child: isActive
            ? _buildActive()
            : _buildInactive(),
      ),
    );
  }

  Widget _buildActive() {
    return AnimatedBuilder(
      animation: _glow,
      builder: (_, child) {
        final glowAlpha = 0.3 + _glow.value * 0.35;
        return Container(
          key: const ValueKey('active'),
          decoration: BoxDecoration(
            gradient: widget.activeGradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: widget.accentCol.withValues(alpha: glowAlpha),
                blurRadius: 24 + _glow.value * 12,
                spreadRadius: 1,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(
              color: widget.accentCol.withValues(alpha: 0.6),
              width: 1.5,
            ),
          ),
          child: _CardContent(
            icon: widget.icon,
            title: widget.title,
            subtitle: widget.subtitle,
            accentCol: widget.accentCol,
            isActive: true,
          ),
        );
      },
    );
  }

  Widget _buildInactive() {
    return ClipRRect(
      key: const ValueKey('inactive'),
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.12),
                widget.accentCol.withValues(alpha: 0.06),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
              width: 1.2,
            ),
          ),
          child: _CardContent(
            icon: widget.icon,
            title: widget.title,
            subtitle: widget.subtitle,
            accentCol: widget.accentCol,
            isActive: false,
          ),
        ),
      ),
    );
  }
}

class _CardContent extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentCol;
  final bool isActive;

  const _CardContent({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accentCol,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          // Icon container
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: isActive
                  ? Colors.white.withValues(alpha: 0.2)
                  : accentCol.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isActive
                    ? Colors.white.withValues(alpha: 0.35)
                    : accentCol.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Icon(icon,
                color: isActive ? Colors.white : accentCol, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: isActive ? Colors.white : Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (isActive) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text('نشط',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: isActive
                        ? Colors.white.withValues(alpha: 0.75)
                        : Colors.white.withValues(alpha: 0.55),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isActive
                  ? Colors.white.withValues(alpha: 0.2)
                  : accentCol.withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(
                color: isActive
                    ? Colors.white.withValues(alpha: 0.4)
                    : accentCol.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Icon(
              Icons.arrow_forward_ios_rounded,
              color: isActive
                  ? Colors.white
                  : accentCol.withValues(alpha: 0.8),
              size: 14,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Hex pattern painter (decorative background) ───────────────────────────────

class _HexPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.03)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    const hexSize = 32.0;
    final hexH = hexSize * sqrt(3);
    final cols = (size.width / (hexSize * 1.5)).ceil() + 1;
    final rows = (size.height / hexH).ceil() + 1;

    for (int row = 0; row < rows; row++) {
      for (int col = 0; col < cols; col++) {
        final cx = col * hexSize * 1.5;
        final cy = row * hexH + (col.isOdd ? hexH / 2 : 0);
        _drawHex(canvas, paint, Offset(cx, cy), hexSize);
      }
    }
  }

  void _drawHex(Canvas canvas, Paint paint, Offset center, double size) {
    final path = Path();
    for (int i = 0; i < 6; i++) {
      final angle = (pi / 3) * i - pi / 6;
      final x = center.dx + size * cos(angle);
      final y = center.dy + size * sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_HexPatternPainter _) => false;
}
