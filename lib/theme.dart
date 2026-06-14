import 'dart:ui';
import 'package:flutter/material.dart';

const Color bgColor      = Color(0xFFF0EAE0);
const Color primaryColor = Color(0xFF1A2642);
const Color accentColor  = Color(0xFFD4A820);
const Color warningColor = Color(0xFFE07B00);
const Color dangerColor  = Color(0xFFCC2222);
const Color successColor = Color(0xFF2E7D32);
const Color dimColor     = Color(0xFF8B9BAD);

const Color surfaceColor = Color(0xFFFFFFFF);
const Color cardColor    = Color(0xFFFAF7F2);
const Color shadowLight  = Color(0xFFFFFFFF);
const Color shadowDark   = Color(0xFFCBC5BB);

// ── Frosted glass card ────────────────────────────────────────────────────────
class GlassCard extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final double blur;
  final double opacity;

  const GlassCard({
    super.key,
    required this.child,
    this.radius   = 16,
    this.padding  = const EdgeInsets.all(14),
    this.borderColor,
    this.blur     = 16,
    this.opacity  = 0.18,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: opacity),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: borderColor ?? Colors.white.withValues(alpha: 0.35),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

// ── Light glass card (for screens with cream bg) ──────────────────────────────
class LightGlassCard extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  const LightGlassCard({
    super.key,
    required this.child,
    this.radius  = 16,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.9),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.07),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.8),
                blurRadius: 6,
                offset: const Offset(-2, -2),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

BoxDecoration glassDecoration({
  double radius  = 16,
  Color? borderColor,
  double opacity = 0.55,
}) =>
    BoxDecoration(
      color: Colors.white.withValues(alpha: opacity),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? Colors.white.withValues(alpha: 0.75),
        width: 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.06),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ],
    );

BoxDecoration raisedCardDecoration({
  Color  color      = Colors.white,
  double radius     = 16,
  Color? borderColor,
}) =>
    BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: borderColor != null
          ? Border.all(color: borderColor, width: 1.5)
          : null,
      boxShadow: [
        BoxShadow(
          color: Colors.white.withValues(alpha: 0.9),
          offset: const Offset(-3, -3),
          blurRadius: 8,
        ),
        BoxShadow(
          color: shadowDark.withValues(alpha: 0.5),
          offset: const Offset(3, 3),
          blurRadius: 8,
        ),
      ],
    );

BoxDecoration pressedCardDecoration({double radius = 16}) => BoxDecoration(
      color: bgColor,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: shadowDark.withValues(alpha: 0.45),
          offset: const Offset(-2, -2),
          blurRadius: 6,
        ),
        BoxShadow(
          color: Colors.white.withValues(alpha: 0.9),
          offset: const Offset(2, 2),
          blurRadius: 6,
        ),
      ],
    );

ThemeData buildTheme() => ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: bgColor,
      colorScheme: const ColorScheme.light(
        surface: surfaceColor,
        primary: primaryColor,
        secondary: accentColor,
        error: dangerColor,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: primaryColor,
        elevation: 0,
        shadowColor: Colors.transparent,
        centerTitle: true,
        titleTextStyle: const TextStyle(
          color: primaryColor,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
        iconTheme: const IconThemeData(color: primaryColor),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentColor,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          textStyle:
              const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          shadowColor: Colors.transparent,
        ),
      ),
      textTheme: const TextTheme(
        bodyLarge:  TextStyle(color: primaryColor),
        bodyMedium: TextStyle(color: primaryColor),
        bodySmall:  TextStyle(color: dimColor),
      ),
    );
