import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import 'start_job_header_shell.dart';

/// Deterministic physics snapshot driving [TorqueWrenchPainter].
@immutable
class TorqueWrenchState {
  /// Story segment (`0`: slide/seat, `1`: first torque pull + slip-back,
  /// `2`: second firmer pull, `3`: break-click lock & recoil ripple).
  final int phase;

  /// Normalized wrench engagement/rotation factor (`0.0 -> 1.0`).
  final double p;

  /// Normalized story progress (`0.0 -> 1.0`).
  final double r;

  /// Post-lock damped recoil progress (`0.0` before `0.75`, `0.0 -> 1.0` after).
  final double settle;

  /// Travelling shaft highlight ripple offset after break-click (`0.0 -> 1.0`).
  final double refreshes;

  const TorqueWrenchState({
    required this.phase,
    required this.p,
    required this.r,
    required this.settle,
    required this.refreshes,
  });

  bool get isLocked => r >= StartJobHeaderShell.latchThreshold;

  factory TorqueWrenchState.fromProgress(double rawR) {
    final r = rawR.clamp(0.0, 1.0);
    if (r < 0.36) {
      final t = Curves.easeOutCubic.transform(r / 0.36);
      return TorqueWrenchState(
        phase: 0,
        p: 0.55 * t,
        r: r,
        settle: 0.0,
        refreshes: 0.0,
      );
    }
    if (r < 0.55) {
      final u = (r - 0.36) / 0.19;
      final pull = math.sin(u * math.pi) * 0.22;
      return TorqueWrenchState(
        phase: 1,
        p: 0.55 + pull,
        r: r,
        settle: 0.0,
        refreshes: 0.0,
      );
    }
    if (r < 0.75) {
      final u = Curves.easeInOutCubic.transform((r - 0.55) / 0.20);
      return TorqueWrenchState(
        phase: 2,
        p: 0.58 + (0.38 * u),
        r: r,
        settle: 0.0,
        refreshes: 0.0,
      );
    }
    final settle = ((r - 0.75) / 0.25).clamp(0.0, 1.0);
    return TorqueWrenchState(
      phase: 3,
      p: 1.0,
      r: r,
      settle: settle,
      refreshes: settle,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TorqueWrenchState &&
          phase == other.phase &&
          p == other.p &&
          r == other.r &&
          settle == other.settle &&
          refreshes == other.refreshes;

  @override
  int get hashCode => Object.hash(phase, p, r, settle, refreshes);
}

/// Global Mechanic Start-of-Repair Header with deterministic Torque-Wrench & Hex-Bolt animation.
class MechanicTorqueHeader extends StatelessWidget {
  final String bookingId;
  final String? customerName;
  final String? bookingCode;
  final VoidCallback? onTap;
  final VoidCallback? onDismissed;

  const MechanicTorqueHeader({
    super.key,
    required this.bookingId,
    this.customerName,
    this.bookingCode,
    this.onTap,
    this.onDismissed,
  });

  String get onceKey => 'mech_start_$bookingId';

  @override
  Widget build(BuildContext context) {
    return StartJobHeaderShell(
      onceKey: onceKey,
      pendingLabel: 'Locking torque...',
      lockedLabel: 'Torque locked, repair started',
      customerName: customerName,
      bookingCode: bookingCode,
      onTap: onTap,
      onDismissed: onDismissed,
      painterBuilder: (r) =>
          TorqueWrenchPainter(TorqueWrenchState.fromProgress(r)),
    );
  }
}

/// Pure deterministic [CustomPainter] rendering the Mechanic knurled polymer grip,
/// brushed chrome torque shaft with `Nm` calibration window, box wrench head,
/// machined steel block with rotating hex bolt, and amber -> green status LED.
class TorqueWrenchPainter extends CustomPainter {
  final TorqueWrenchState state;

  const TorqueWrenchPainter(this.state);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final w = size.width;
    final h = size.height;
    final cy = h * 0.52;
    final scale = (h / 62.0).clamp(0.75, 1.5);

    // 1. Top-lit workshop backdrop (#E7ECE9 -> #F3F6F4 -> #E9EEEC)
    final bgRect = Offset.zero & size;
    canvas.drawRect(
      bgRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.48, 1.0],
          colors: [Color(0xFFE7ECE9), Color(0xFFF3F6F4), Color(0xFFE9EEEC)],
        ).createShader(bgRect),
    );

    // Subtle top shadow lip
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, 6.0),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.textPrimary.withValues(alpha: 0.11),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, 6.0)),
    );

    // 2. Machined Steel Mounting Block on Right Edge + Hex Bolt + LED
    final blockW = 86.0 * scale;
    final blockH = 42.0 * scale;
    final blockLeft = w - blockW - 8.0 * scale;
    final blockRect = Rect.fromLTWH(
      blockLeft,
      cy - blockH / 2,
      blockW + 12.0 * scale,
      blockH,
    );
    final blockRRect =
        RRect.fromRectAndRadius(blockRect, Radius.circular(6 * scale));

    // Soft underneath shadow on mounting block
    canvas.drawRRect(
      blockRRect.shift(Offset(0, 2.8 * scale)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
    );
    // Steel body
    canvas.drawRRect(
      blockRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFDCE2DF), Color(0xFF9EA7A3), Color(0xFFC3CBC7)],
        ).createShader(blockRect),
    );
    // Machined top bevel highlight
    canvas.drawRRect(
      blockRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Colors.white.withValues(alpha: 0.65),
    );

    // Hex bolt center & rotation derived deterministically from story progress
    final boltCenter = Offset(blockLeft + 26.0 * scale, cy);
    final boltRadius = 11.5 * scale;
    final double torqueAngle;
    if (state.phase == 0) {
      torqueAngle = 0.0;
    } else if (state.phase == 1) {
      final u = (state.r - 0.36) / 0.19;
      torqueAngle = math.sin(u * math.pi) * 0.24;
    } else if (state.phase == 2) {
      final u = Curves.easeInOutCubic.transform((state.r - 0.55) / 0.20);
      torqueAngle = 0.36 * u;
    } else {
      final recoil = math.sin(state.settle * math.pi * 2.5) *
          math.exp(-4.0 * state.settle) *
          0.07;
      torqueAngle = 0.36 + recoil;
    }

    // Hex bolt washer collar
    canvas.drawCircle(
      boltCenter,
      boltRadius * 1.24,
      Paint()..color = const Color(0xFF7B8480),
    );
    // 6-sided rotating hex bolt
    final hexPath = Path();
    for (int i = 0; i < 6; i++) {
      final a = torqueAngle + (math.pi / 3.0) * i;
      final pt = Offset(
        boltCenter.dx + math.cos(a) * boltRadius,
        boltCenter.dy + math.sin(a) * boltRadius,
      );
      if (i == 0) {
        hexPath.moveTo(pt.dx, pt.dy);
      } else {
        hexPath.lineTo(pt.dx, pt.dy);
      }
    }
    hexPath.close();
    canvas.drawPath(
      hexPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF3F6F5), Color(0xFF8E9793)],
        ).createShader(
          Rect.fromCircle(center: boltCenter, radius: boltRadius),
        ),
    );
    canvas.drawPath(
      hexPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = const Color(0xFF4F5754),
    );
    // Center Allen socket
    canvas.drawCircle(
      boltCenter,
      boltRadius * 0.36,
      Paint()..color = const Color(0xFF3A413F),
    );

    // Status LED on mounting block (amber -> green, no glow, no emoji)
    final ledCenter = Offset(blockLeft + 62.0 * scale, cy);
    final ledRadius = 4.4 * scale;
    canvas.drawCircle(
      ledCenter,
      ledRadius + 1.8,
      Paint()..color = const Color(0xFF4C5451),
    );
    final ledColor = state.isLocked ? AppColors.success : AppColors.warning;
    canvas.drawCircle(ledCenter, ledRadius, Paint()..color = ledColor);
    canvas.drawCircle(
      ledCenter.translate(-ledRadius * 0.25, -ledRadius * 0.28),
      ledRadius * 0.32,
      Paint()..color = Colors.white.withValues(alpha: 0.65),
    );

    // 3. Sliding & Pivoting Torque Wrench (left edge -> seated on hex bolt)
    final slideProgress =
        state.phase == 0 ? Curves.easeOutCubic.transform(state.r / 0.36) : 1.0;
    final pivotX = lerpDouble(
      boltCenter.dx - 70.0 * scale,
      boltCenter.dx,
      slideProgress,
    );
    final wrenchAngle = state.phase == 0 ? 0.0 : torqueAngle * 0.45;
    final headRadius = 14.5 * scale;
    final shaftLen = (pivotX - headRadius).clamp(80.0, w * 0.68);
    final shaftH = 12.0 * scale;

    canvas.save();
    canvas.translate(pivotX, cy);
    canvas.rotate(-wrenchAngle);

    // Box wrench ring head around hex bolt
    final headRect = Rect.fromCircle(center: Offset.zero, radius: headRadius);
    canvas.drawCircle(
      Offset(0, 2.2 * scale),
      headRadius,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.20)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
    );
    final headPath = Path()
      ..addOval(headRect)
      ..addOval(
        Rect.fromCircle(center: Offset.zero, radius: boltRadius * 0.88),
      )
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      headPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF6F9F8), Color(0xFFA0A9A5), Color(0xFFD5DCD9)],
        ).createShader(headRect),
    );
    canvas.drawPath(
      headPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = const Color(0xFF66706C),
    );

    // Brushed chrome torque shaft extending left from wrench head
    final shaftRect = Rect.fromLTWH(
      -shaftLen - 12.0,
      -shaftH / 2,
      shaftLen,
      shaftH,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        shaftRect.shift(Offset(0, 2.2 * scale)),
        Radius.circular(3 * scale),
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(shaftRect, Radius.circular(3 * scale)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF4F7F6), Color(0xFFA5AEAA), Color(0xFFDBE1DF)],
        ).createShader(shaftRect),
    );

    // Travelling recoil chrome glint on lock
    if (state.isLocked) {
      final glintX =
          shaftRect.right - (shaftRect.width * state.refreshes * 0.95);
      final glintRect = Rect.fromLTWH(
        (glintX - 14.0 * scale).clamp(shaftRect.left, shaftRect.right),
        shaftRect.top,
        24.0 * scale,
        shaftH,
      );
      canvas.drawRect(
        glintRect,
        Paint()
          ..color =
              Colors.white.withValues(alpha: 0.55 * (1.0 - state.refreshes)),
      );
    }

    // Nm calibration window along chrome shaft
    final calWidth = 44.0 * scale;
    final calLeft = -headRadius - calWidth - 28.0 * scale;
    if (calLeft > shaftRect.left + 20.0 * scale) {
      final calRect = Rect.fromLTWH(
        calLeft,
        -shaftH * 0.38,
        calWidth,
        shaftH * 0.76,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(calRect, Radius.circular(2 * scale)),
        Paint()..color = const Color(0xFF232826),
      );
      // Scale ticks
      final tickPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.65)
        ..strokeWidth = 0.8;
      for (int i = 1; i <= 5; i++) {
        final tx = calRect.left + (calWidth / 6) * i;
        canvas.drawLine(
          Offset(tx, calRect.top + 1.5),
          Offset(tx, calRect.top + 4.0 * scale),
          tickPaint,
        );
      }
      // Nm readout needle
      final needleX = calRect.left + 6.0 + (calWidth - 18.0) * state.p;
      canvas.drawLine(
        Offset(needleX, calRect.top + 1.0),
        Offset(needleX, calRect.bottom - 1.0),
        Paint()
          ..color = AppColors.brandPrimary
          ..strokeWidth = 1.4,
      );
      final nmPainter = TextPainter(
        text: TextSpan(
          text: 'Nm',
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 5.5 * scale,
            fontWeight: FontWeight.w700,
            color: Colors.white.withValues(alpha: 0.85),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      nmPainter.paint(
        canvas,
        Offset(calRect.right - nmPainter.width - 3, calRect.bottom - nmPainter.height),
      );
    }

    // Knurled black polymer grip on left end of shaft
    final gripW = (shaftLen * 0.42).clamp(54.0 * scale, 110.0 * scale);
    final gripH = 19.0 * scale;
    final gripRect = Rect.fromLTWH(
      shaftRect.left - 4.0,
      -gripH / 2,
      gripW,
      gripH,
    );
    final gripRRect =
        RRect.fromRectAndRadius(gripRect, Radius.circular(5 * scale));
    canvas.drawRRect(
      gripRRect.shift(Offset(0, 2.2 * scale)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );
    canvas.drawRRect(
      gripRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF393F3D), Color(0xFF171A19), Color(0xFF262B29)],
        ).createShader(gripRect),
    );
    // Diagonal polymer knurl ridges
    final knurlPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..strokeWidth = 1.1;
    for (double kx = gripRect.left + 8; kx < gripRect.right - 6; kx += 5.5 * scale) {
      canvas.drawLine(
        Offset(kx, gripRect.top + 2.5),
        Offset(kx - 3.0 * scale, gripRect.bottom - 2.5),
        knurlPaint,
      );
    }

    canvas.restore();

    // 4. Bottom Hairline
    canvas.drawLine(
      Offset(0, h - 0.8),
      Offset(w, h - 0.8),
      Paint()
        ..color = AppColors.textPrimary.withValues(alpha: 0.14)
        ..strokeWidth = 0.8,
    );

    canvas.restore();
  }

  static double lerpDouble(double a, double b, double t) => a + (b - a) * t;

  @override
  bool shouldRepaint(covariant TorqueWrenchPainter oldDelegate) =>
      oldDelegate.state != state;
}
