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

    // Left spoke
    canvas.drawLine(
      Offset(center.dx - hubRadius, center.dy),
      Offset(center.dx - outerRadius, center.dy),
      spokePaint,
    );

    // Right spoke
    canvas.drawLine(
      Offset(center.dx + hubRadius, center.dy),
      Offset(center.dx + outerRadius, center.dy),
      spokePaint,
    );

    // Bottom spoke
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
