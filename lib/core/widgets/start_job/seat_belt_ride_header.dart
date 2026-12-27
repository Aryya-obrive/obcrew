import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import 'start_job_header_shell.dart';

/// Deterministic physics snapshot driving [SeatBeltPainter].
@immutable
class SeatBeltState {
  /// Story segment (`0`: slide out, `1`: catch/slip-back, `2`: retry, `3`: snap-lock).
  final int phase;

  /// Tongue insertion travel (`0.0` retracted left -> `1.0` latched inside buckle).
  final double p;

  /// Normalized story progress (`0.0 -> 1.0`).
  final double r;

  /// Post-latch damped settle progress (`0.0` before latch, `0.0 -> 1.0` after `0.75`).
  final double settle;

  /// Travelling webbing ripple offset (`0.0 -> 1.0`) triggered at snap-lock.
  final double refreshes;

  /// Whether the latch pin has snapped home (`r >= 0.75`).
  final bool locked;

  const SeatBeltState({
    required this.phase,
    required this.p,
    required this.r,
    required this.settle,
    required this.refreshes,
    required this.locked,
  });

  factory SeatBeltState.fromProgress(double rawR) {
    final r = rawR.clamp(0.0, 1.0);
    if (r < 0.42) {
      final t = Curves.easeOutCubic.transform(r / 0.42);
      return SeatBeltState(
        phase: 0,
        p: 0.84 * t,
        r: r,
        settle: 0.0,
        refreshes: 0.0,
        locked: false,
      );
    }
    if (r < 0.56) {
      final u = (r - 0.42) / 0.14;
      final slip = math.sin(u * math.pi) * 0.13;
      return SeatBeltState(
        phase: 1,
        p: 0.84 - slip,
        r: r,
        settle: 0.0,
        refreshes: 0.0,
        locked: false,
      );
    }
    if (r < 0.75) {
      final u = Curves.easeInOutCubic.transform((r - 0.56) / 0.19);
      return SeatBeltState(
        phase: 2,
        p: 0.76 + (0.20 * u),
        r: r,
        settle: 0.0,
        refreshes: 0.0,
        locked: false,
      );
    }
    final settle = ((r - 0.75) / 0.25).clamp(0.0, 1.0);
    return SeatBeltState(
      phase: 3,
      p: 1.0,
      r: r,
      settle: settle,
      refreshes: settle,
      locked: true,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SeatBeltState &&
          phase == other.phase &&
          p == other.p &&
          r == other.r &&
          settle == other.settle &&
          refreshes == other.refreshes &&
          locked == other.locked;

  @override
  int get hashCode => Object.hash(phase, p, r, settle, refreshes, locked);
}

/// Global Driver Start-of-Trip Header with deterministic Seat-Belt Buckle animation.
class SeatBeltRideHeader extends StatelessWidget {
  final String bookingId;
  final String? customerName;
  final String? bookingCode;
  final VoidCallback? onTap;
  final VoidCallback? onDismissed;

  const SeatBeltRideHeader({
    super.key,
    required this.bookingId,
    this.customerName,
    this.bookingCode,
    this.onTap,
    this.onDismissed,
  });

  String get onceKey => 'driver_start_$bookingId';

  @override
  Widget build(BuildContext context) {
    return StartJobHeaderShell(
      onceKey: onceKey,
      pendingLabel: 'Buckling in...',
      lockedLabel: 'Buckled in, trip started',
      customerName: customerName,
      bookingCode: bookingCode,
      onTap: onTap,
      onDismissed: onDismissed,
      painterBuilder: (r) => SeatBeltPainter(SeatBeltState.fromProgress(r)),
    );
  }
}

/// Pure deterministic [CustomPainter] rendering the Driver Seat-Belt tongue,
/// woven 44pt-scaled webbing strap, molded polymer buckle, PRESS button, and LED.
class SeatBeltPainter extends CustomPainter {
  final SeatBeltState state;

  const SeatBeltPainter(this.state);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final w = size.width;
    final h = size.height;
    final cy = h * 0.52;
    // Scale reference off a 44pt track core inside the 62pt strip
    final scale = (h / 62.0).clamp(0.75, 1.5);
    final unit = 44.0 * scale;

    // 1. Top-lit workshop/track backdrop (#E7ECE9 -> #F3F6F4 -> #E9EEEC)
    final bgRect = Offset.zero & size;
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: [0.0, 0.48, 1.0],
        colors: [Color(0xFFE7ECE9), Color(0xFFF3F6F4), Color(0xFFE9EEEC)],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    // Subtle top shadow lip
    final topLipPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.textPrimary.withValues(alpha: 0.11),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, 6.0));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, 6.0), topLipPaint);

    // Center guide rail line
    canvas.drawLine(
      Offset(0, cy),
      Offset(w, cy),
      Paint()
        ..color = const Color(0xFF9EA9A3).withValues(alpha: 0.25)
        ..strokeWidth = 1.0,
    );

    // Buckle geometry on the right edge with damped snap-kick at latch
    final kick = state.locked
        ? math.sin(state.settle * math.pi * 2.0) *
            math.exp(-3.8 * state.settle) *
            4.0 *
            scale
        : 0.0;
    final buckleWidth = unit * 1.95; // ~86pt at 1x
    final buckleHeight = unit * 0.86; // ~38pt at 1x
    final buckleLeft = w - buckleWidth - (10.0 * scale) + kick;
    final buckleRect = Rect.fromLTWH(
      buckleLeft,
      cy - buckleHeight / 2,
      buckleWidth + 14.0 * scale,
      buckleHeight,
    );

    // Tongue geometry sliding from left toward buckle slot
    final tongueTipEnd = buckleLeft + (16.0 * scale);
    final tongueTipStart = unit * 1.55;
    final tongueTipX =
        tongueTipStart + (tongueTipEnd - tongueTipStart) * state.p;
    final steelW = unit * 0.62;
    final gripW = unit * 0.72;
    final gripRight = tongueTipX - steelW;
    final gripLeft = gripRight - gripW;
    final strapRight = gripLeft + (4.0 * scale);
    final strapH = unit * 0.54; // ~24pt woven strap core

    // 2. Woven Black Webbing Strap with Travelling Ribs & Snap Ripple
    if (strapRight > 0) {
      final strapRect = Rect.fromLTWH(
        -8.0,
        cy - strapH / 2,
        strapRight + 8.0,
        strapH,
      );
      // Soft underneath drop shadow
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          strapRect.shift(Offset(0, 2.5 * scale)),
          Radius.circular(3 * scale),
        ),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.16)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
      );

      // Webbing base body
      canvas.drawRect(
        strapRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF333836),
              Color(0xFF1B1F1E),
              Color(0xFF282D2B),
            ],
          ).createShader(strapRect),
      );

      // Travelling woven ribs + subtle ripple wave after snap-lock
      final rippleCenter = state.locked
          ? strapRight * (1.0 - state.refreshes * 1.1)
          : -999.0;
      final ribPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.09)
        ..strokeWidth = 1.4 * scale;
      final ribShadow = Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..strokeWidth = 1.4 * scale;
      final ribSpacing = 6.5 * scale;
      final ribShift = (strapRight) % ribSpacing;
      for (double rx = -ribSpacing + ribShift;
          rx < strapRight - 2;
          rx += ribSpacing) {
        final distToRipple = (rx - rippleCenter).abs();
        final rippleLift = state.locked && distToRipple < 24.0 * scale
            ? math.cos((distToRipple / (24.0 * scale)) * math.pi * 0.5) *
                (1.0 - state.refreshes) *
                2.2 *
                scale
            : 0.0;
        canvas.drawLine(
          Offset(rx, cy - strapH / 2 + 1.5 - rippleLift),
          Offset(rx - 2.0 * scale, cy + strapH / 2 - 1.5 - rippleLift),
          ribPaint,
        );
        canvas.drawLine(
          Offset(rx + 1.5 * scale, cy - strapH / 2 + 1.5 - rippleLift),
          Offset(rx - 0.5 * scale, cy + strapH / 2 - 1.5 - rippleLift),
          ribShadow,
        );
      }

      // Top-lit highlight edge on strap
      canvas.drawLine(
        Offset(0, cy - strapH / 2 + 0.8),
        Offset(strapRight, cy - strapH / 2 + 0.8),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.22)
          ..strokeWidth = 1.0,
      );
    }

    // 3. Brushed Steel Tongue with Square Latch Hole (drawn BEFORE buckle housing
    //    so its tip slides realistically inside the buckle mouth)
    final tongueH = unit * 0.44;
    final tongueRect = Rect.fromLTWH(
      gripRight - 2.0,
      cy - tongueH / 2,
      steelW + 2.0,
      tongueH,
    );
    final holeSize = unit * 0.19;
    final holeRect = Rect.fromCenter(
      center: Offset(tongueTipX - steelW * 0.40, cy),
      width: holeSize * 1.15,
      height: holeSize,
    );

    // Tongue drop shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        tongueRect.shift(Offset(0, 2.0 * scale)),
        Radius.circular(3 * scale),
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    final tonguePath = Path()
      ..addRRect(
        RRect.fromRectAndRadius(tongueRect, Radius.circular(3 * scale)),
      )
      ..addRRect(
        RRect.fromRectAndRadius(holeRect, Radius.circular(1.5 * scale)),
      )
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      tonguePath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFEDF1EF), Color(0xFFA9B2AE), Color(0xFFD9DFDD)],
        ).createShader(tongueRect),
    );
    canvas.drawPath(
      tonguePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = const Color(0xFF6B7470).withValues(alpha: 0.6),
    );

    // 4. Molded Black Plastic Tongue Grip
    final gripH = unit * 0.68;
    final gripRect = Rect.fromLTWH(gripLeft, cy - gripH / 2, gripW, gripH);
    final gripRRect =
        RRect.fromRectAndRadius(gripRect, Radius.circular(6 * scale));
    canvas.drawRRect(
      gripRRect.shift(Offset(0, 2.4 * scale)),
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
          colors: [Color(0xFF3A403E), Color(0xFF1A1E1D), Color(0xFF252928)],
        ).createShader(gripRect),
    );
    canvas.drawRRect(
      gripRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Colors.white.withValues(alpha: 0.16),
    );

    // 5. Right-Edge Buckle Housing + Recessed Red PRESS Button + Amber/Green LED
    final housingRRect =
        RRect.fromRectAndRadius(buckleRect, Radius.circular(7 * scale));
    // Soft underneath shadow
    canvas.drawRRect(
      housingRRect.shift(Offset(0, 3.0 * scale)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
    );
    // Molded black plastic housing
    canvas.drawRRect(
      housingRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF363C3A), Color(0xFF171A19), Color(0xFF202423)],
        ).createShader(buckleRect),
    );
    // Buckle slot mouth on the left face
    final mouthRect = Rect.fromLTWH(
      buckleLeft,
      cy - tongueH * 0.56,
      5.0 * scale,
      tongueH * 1.12,
    );
    canvas.drawRect(mouthRect, Paint()..color = const Color(0xFF0B0D0C));

    // Top-lit crisp rim highlight on housing
    canvas.drawRRect(
      housingRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Colors.white.withValues(alpha: 0.20),
    );

    // Recessed Red PRESS button
    final btnRect = Rect.fromLTWH(
      buckleLeft + 10.0 * scale,
      cy - unit * 0.27,
      unit * 0.62,
      unit * 0.54,
    );
    final btnRRect =
        RRect.fromRectAndRadius(btnRect, Radius.circular(4 * scale));
    // Recessed bezel
    canvas.drawRRect(
      btnRRect.inflate(1.6),
      Paint()..color = const Color(0xFF0D0F0E),
    );
    canvas.drawRRect(
      btnRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFEA5E58), Color(0xFFC83732)],
        ).createShader(btnRect),
    );
    // Tiny top highlight on red button
    canvas.drawLine(
      Offset(btnRect.left + 3, btnRect.top + 1.5),
      Offset(btnRect.right - 3, btnRect.top + 1.5),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..strokeWidth = 1.0,
    );

    // Micro "PRESS" label centered on red button
    final pressPainter = TextPainter(
      text: TextSpan(
        text: 'PRESS',
        style: TextStyle(
          fontFamily: 'HelveticaNeue',
          fontSize: 6.0 * scale,
          fontWeight: FontWeight.w800,
          color: Colors.white.withValues(alpha: 0.92),
          letterSpacing: 0.4,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    pressPainter.paint(
      canvas,
      Offset(
        btnRect.center.dx - pressPainter.width / 2,
        btnRect.center.dy - pressPainter.height / 2,
      ),
    );

    // Status LED on buckle housing (amber #E99A35 -> green #23865A, no glow)
    final ledCenter = Offset(buckleLeft + unit * 1.05, cy);
    final ledRadius = 4.2 * scale;
    // Bezel ring
    canvas.drawCircle(
      ledCenter,
      ledRadius + 1.6,
      Paint()..color = const Color(0xFF0D0F0E),
    );
    final ledColor = state.locked ? AppColors.success : AppColors.warning;
    canvas.drawCircle(ledCenter, ledRadius, Paint()..color = ledColor);
    // Top-lit specular highlight on LED dome
    canvas.drawCircle(
      ledCenter.translate(-ledRadius * 0.25, -ledRadius * 0.28),
      ledRadius * 0.32,
      Paint()..color = Colors.white.withValues(alpha: 0.65),
    );

    // 6. Bottom Hairline
    canvas.drawLine(
      Offset(0, h - 0.8),
      Offset(w, h - 0.8),
      Paint()
        ..color = AppColors.textPrimary.withValues(alpha: 0.14)
        ..strokeWidth = 0.8,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SeatBeltPainter oldDelegate) =>
      oldDelegate.state != state;
}
