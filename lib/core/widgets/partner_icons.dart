import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class SteeringWheelIcon extends StatelessWidget {
  final double size;
  final Color? color;
  final Color? holeColor;

  const SteeringWheelIcon({
    super.key,
    this.size = 40,
    this.color,
    this.holeColor,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _SteeringWheelPainter(
        color: color ?? AppColors.iconColor,
        holeColor: holeColor ?? AppColors.iconBadgeBg,
      ),
    );
  }
}

class _SteeringWheelPainter extends CustomPainter {
  final Color color;
  final Color holeColor;

  const _SteeringWheelPainter({
    required this.color,
    required this.holeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.12
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width * 0.42;

    // Outer rim
    canvas.drawCircle(center, outerRadius, strokePaint);

    // Center hub
    final hubRadius = size.width * 0.14;
    canvas.drawCircle(center, hubRadius, fillPaint);

    // Inner cutout on hub
    final hubHolePaint = Paint()
      ..color = holeColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, hubRadius * 0.45, hubHolePaint);

    // 3 Spokes (Left, Right, Bottom)
    final spokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.08
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(center.dx - hubRadius, center.dy),
      Offset(center.dx - outerRadius, center.dy),
      spokePaint,
    );

    canvas.drawLine(
      Offset(center.dx + hubRadius, center.dy),
      Offset(center.dx + outerRadius, center.dy),
      spokePaint,
    );

    canvas.drawLine(
      Offset(center.dx, center.dy + hubRadius),
      Offset(center.dx, center.dy + outerRadius),
      spokePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class WrenchIcon extends StatelessWidget {
  final double size;
  final Color? color;

  const WrenchIcon({
    super.key,
    this.size = 38,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -math.pi / 4,
      child: Icon(
        Icons.build_rounded,
        size: size * 0.85,
        color: color ?? AppColors.iconColor,
      ),
    );
  }
}

/// Circular badge depicting a Driver in uniform behind a steering wheel
class DriverAvatarBadge extends StatelessWidget {
  final double size;
  final Color color;

  const DriverAvatarBadge({
    super.key,
    this.size = 64,
    this.color = const Color(0xFF1A817F),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xFFD4EBE4),
          width: 1.5,
        ),
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.65, size * 0.65),
          painter: _DriverAvatarPainter(color: color),
        ),
      ),
    );
  }
}

class _DriverAvatarPainter extends CustomPainter {
  final Color color;

  const _DriverAvatarPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.09
      ..strokeCap = StrokeCap.round;

    // 1. Chauffeur Cap & Head
    final headCenter = Offset(w * 0.5, h * 0.24);
    final headRadius = w * 0.17;
    canvas.drawCircle(headCenter, headRadius, fillPaint);

    // Cap visor (curved brim)
    final capRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.14),
      width: w * 0.42,
      height: h * 0.10,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(capRect, Radius.circular(w * 0.05)),
      fillPaint,
    );

    // 2. Uniform Torso & Shoulders
    final bodyPath = Path();
    bodyPath.moveTo(w * 0.22, h * 0.70);
    bodyPath.quadraticBezierTo(w * 0.25, h * 0.44, w * 0.40, h * 0.44);
    bodyPath.lineTo(w * 0.60, h * 0.44);
    bodyPath.quadraticBezierTo(w * 0.75, h * 0.44, w * 0.78, h * 0.70);
    bodyPath.close();
    canvas.drawPath(bodyPath, fillPaint);

    // Collar V-cutout in white
    final collarPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final collarPath = Path();
    collarPath.moveTo(w * 0.42, h * 0.44);
    collarPath.lineTo(w * 0.50, h * 0.60);
    collarPath.lineTo(w * 0.58, h * 0.44);
    collarPath.close();
    canvas.drawPath(collarPath, collarPaint);

    // Tie
    final tiePath = Path();
    tiePath.moveTo(w * 0.47, h * 0.58);
    tiePath.lineTo(w * 0.53, h * 0.58);
    tiePath.lineTo(w * 0.52, h * 0.70);
    tiePath.lineTo(w * 0.48, h * 0.70);
    tiePath.close();
    canvas.drawPath(tiePath, fillPaint);

    // 3. Steering Wheel Rim at bottom
    final wheelRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.90),
      width: w * 0.78,
      height: h * 0.50,
    );
    canvas.drawArc(wheelRect, math.pi * 1.05, math.pi * 0.90, false, strokePaint);

    // Steering wheel center hub
    canvas.drawCircle(Offset(w * 0.5, h * 0.90), w * 0.08, fillPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Circular badge depicting a Mechanic in uniform with wrench
class MechanicAvatarBadge extends StatelessWidget {
  final double size;
  final Color color;

  const MechanicAvatarBadge({
    super.key,
    this.size = 64,
    this.color = const Color(0xFF1A817F),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xFFD4EBE4),
          width: 1.5,
        ),
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.65, size * 0.65),
          painter: _MechanicAvatarPainter(color: color),
        ),
      ),
    );
  }
}

class _MechanicAvatarPainter extends CustomPainter {
  final Color color;

  const _MechanicAvatarPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // 1. Baseball Cap & Head
    final headCenter = Offset(w * 0.5, h * 0.28);
    final headRadius = w * 0.18;
    canvas.drawCircle(headCenter, headRadius, fillPaint);

    // Cap visor (facing right)
    final capRect = Rect.fromCenter(
      center: Offset(w * 0.52, h * 0.17),
      width: w * 0.44,
      height: h * 0.09,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(capRect, Radius.circular(w * 0.04)),
      fillPaint,
    );

    // 2. Uniform Torso & Overalls
    final bodyPath = Path();
    bodyPath.moveTo(w * 0.20, h * 0.88);
    bodyPath.quadraticBezierTo(w * 0.22, h * 0.50, w * 0.40, h * 0.50);
    bodyPath.lineTo(w * 0.60, h * 0.50);
    bodyPath.quadraticBezierTo(w * 0.78, h * 0.50, w * 0.80, h * 0.88);
    bodyPath.close();
    canvas.drawPath(bodyPath, fillPaint);

    // 3. Wrench Emblem in center of chest (white)
    final whitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final emblemRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.70),
      width: w * 0.28,
      height: h * 0.20,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(emblemRect, Radius.circular(w * 0.04)),
      whitePaint,
    );

    // Crossed wrench stroke inside emblem
    final wrenchPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.05
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(w * 0.42, h * 0.64),
      Offset(w * 0.58, h * 0.76),
      wrenchPaint,
    );
    canvas.drawLine(
      Offset(w * 0.58, h * 0.64),
      Offset(w * 0.42, h * 0.76),
      wrenchPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
