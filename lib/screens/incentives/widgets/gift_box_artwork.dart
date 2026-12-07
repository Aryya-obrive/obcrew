import 'package:flutter/material.dart';

class GiftBoxArtwork extends StatelessWidget {
  final double size;

  const GiftBoxArtwork({
    super.key,
    this.size = 85,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        size: Size(size, size),
        painter: _GiftBoxPainter(),
      ),
    );
  }
}

class _GiftBoxPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Glowing sparkle stars around the gift
    _drawSparkle(canvas, Offset(w * 0.15, h * 0.2), 3.5, Colors.white.withValues(alpha: 0.9));
    _drawSparkle(canvas, Offset(w * 0.85, h * 0.3), 2.5, Colors.white.withValues(alpha: 0.8));
    _drawSparkle(canvas, Offset(w * 0.2, h * 0.75), 2.0, Colors.white.withValues(alpha: 0.7));

    // Shadow below the gift
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.88),
        width: w * 0.75,
        height: h * 0.2,
      ),
      shadowPaint,
    );

    // Box Base (Teal gradient cube)
    final boxRect = Rect.fromLTWH(w * 0.18, h * 0.42, w * 0.64, h * 0.42);
    final boxRRect = RRect.fromRectAndRadius(boxRect, const Radius.circular(8));
    final boxPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF00B49F), Color(0xFF1A817F), Color(0xFF1A817F)],
      ).createShader(boxRect);
    canvas.drawRRect(boxRRect, boxPaint);

    // Lid
    final lidRect = Rect.fromLTWH(w * 0.14, h * 0.32, w * 0.72, h * 0.15);
    final lidRRect = RRect.fromRectAndRadius(lidRect, const Radius.circular(7));
    final lidPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF2DD4BF), Color(0xFF1A817F)],
      ).createShader(lidRect);
    canvas.drawRRect(lidRRect, lidPaint);

    // Gold Vertical Ribbon on Box
    final vertRibbonRect = Rect.fromLTWH(w * 0.44, h * 0.32, w * 0.12, h * 0.52);
    final ribbonPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Color(0xFFFDE047), Color(0xFFF59E0B), Color(0xFFD97706)],
      ).createShader(vertRibbonRect);
    canvas.drawRect(vertRibbonRect, ribbonPaint);

    // Gold Horizontal Ribbon on Box Base
    final horizRibbonRect = Rect.fromLTWH(w * 0.18, h * 0.57, w * 0.64, h * 0.1);
    final horizRibbonPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFEF08A), Color(0xFFF59E0B)],
      ).createShader(horizRibbonRect);
    canvas.drawRect(horizRibbonRect, horizRibbonPaint);

    // Top Bow (Golden loops)
    final bowPaint = Paint()
      ..color = const Color(0xFFFDE047)
      ..style = PaintingStyle.fill;

    final bowShadowPaint = Paint()
      ..color = const Color(0xFFD97706)
      ..style = PaintingStyle.fill;

    // Left bow loop
    final leftLoop = Path()
      ..moveTo(w * 0.5, h * 0.32)
      ..cubicTo(w * 0.38, h * 0.16, w * 0.22, h * 0.2, w * 0.34, h * 0.32)
      ..close();
    canvas.drawPath(leftLoop, bowPaint);
    canvas.drawCircle(Offset(w * 0.34, h * 0.26), 2.5, bowShadowPaint);

    // Right bow loop
    final rightLoop = Path()
      ..moveTo(w * 0.5, h * 0.32)
      ..cubicTo(w * 0.62, h * 0.16, w * 0.78, h * 0.2, w * 0.66, h * 0.32)
      ..close();
    canvas.drawPath(rightLoop, bowPaint);
    canvas.drawCircle(Offset(w * 0.66, h * 0.26), 2.5, bowShadowPaint);

    // Bow Center Knot
    canvas.drawCircle(Offset(w * 0.5, h * 0.32), 6, Paint()..color = const Color(0xFFF59E0B));
    canvas.drawCircle(Offset(w * 0.5, h * 0.32), 4, Paint()..color = const Color(0xFFFEF08A));
  }

  void _drawSparkle(Canvas canvas, Offset center, double radius, Color color) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(center.dx, center.dy - radius * 2)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + radius * 2, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + radius * 2)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - radius * 2, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - radius * 2)
      ..close();
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

