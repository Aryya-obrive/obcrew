import 'package:flutter/material.dart';

/// 4-Step Progress Indicator matching the new OBCREW design:
/// - Completed steps: solid dark teal circle (#00392F) with white checkmark
/// - Active step: solid dark teal circle with white numeral
/// - Inactive steps: light circle with grey border and numeral
/// - Connecting track lines: dark teal for completed segments, light grey for upcoming
class KycStepProgressIndicator extends StatelessWidget {
  final int currentStep;
  final int totalSteps;
  final Set<int> completedSteps;

  const KycStepProgressIndicator({
    super.key,
    required this.currentStep,
    this.totalSteps = 4,
    this.completedSteps = const {},
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          for (int i = 1; i <= totalSteps; i++) ...[
            _buildStepCircle(i),
            if (i < totalSteps) _buildConnectingLine(i),
          ],
        ],
      ),
    );
  }

  Widget _buildStepCircle(int step) {
    final isDone = completedSteps.contains(step) || step < currentStep;
    final isActive = step == currentStep && !isDone;

    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: (isDone || isActive)
            ? const Color(0xFF2A2720)
            : Colors.transparent,
        border: Border.all(
          color: (isDone || isActive)
              ? const Color(0xFF2A2720)
              : const Color(0xFFA3B197),
          width: 1.4,
        ),
      ),
      alignment: Alignment.center,
      child: isDone
          ? const Icon(
              Icons.check,
              size: 13,
              color: Colors.white,
            )
          : Text(
              '$step',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isActive ? Colors.white : const Color(0xFF78857F),
              ),
            ),
    );
  }

  Widget _buildConnectingLine(int step) {
    final isDone = completedSteps.contains(step) || step < currentStep;

    return Expanded(
      child: Container(
        height: 1.2,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        color: isDone ? const Color(0xFF2A2720) : const Color(0xFFA3B197),
      ),
    );
  }
}

/// Shared Header with Title on Left and 3D Isometric Platform Graphic on Right
class KycHeaderSection extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? badgeText;

  const KycHeaderSection({
    super.key,
    required this.title,
    required this.subtitle,
    this.badgeText,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title & Subtitle
        Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (badgeText != null) ...[
                Text(
                  badgeText!,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 6),
              ],
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF2A2720),
                  height: 1.2,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 12,
                  color: Color(0xFF78857F),
                  height: 1.45,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 8),

        // 3D Isometric Platform Artwork
        Expanded(
          flex: 4,
          child: Align(
            alignment: Alignment.topRight,
            child: Image.asset(
              'assets/images/header_car_graphic.png',
              height: 95,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return Image.asset(
                  'assets/images/login_hero.png',
                  height: 95,
                  fit: BoxFit.contain,
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Subtle City Watermark at the bottom of the screens
class KycCityWatermark extends StatelessWidget {
  final bool showCarAndPin;

  const KycCityWatermark({
    super.key,
    this.showCarAndPin = false,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        size: const Size(double.infinity, 120),
        painter: _KycWatermarkPainter(showCarAndPin: showCarAndPin),
      ),
    );
  }
}

class _KycWatermarkPainter extends CustomPainter {
  final bool showCarAndPin;

  _KycWatermarkPainter({required this.showCarAndPin});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final paintLight = Paint()
      ..color = const Color(0xFFD6F2EA).withValues(alpha: 0.45)
      ..style = PaintingStyle.fill;

    // Draw stylized silhouette buildings along bottom
    final path = Path();
    path.moveTo(0, h);
    path.lineTo(0, h * 0.45);
    path.lineTo(w * 0.08, h * 0.45);
    path.lineTo(w * 0.08, h * 0.30);
    path.lineTo(w * 0.12, h * 0.30);
    path.lineTo(w * 0.12, h * 0.55);
    path.lineTo(w * 0.20, h * 0.55);
    path.lineTo(w * 0.20, h * 0.20);
    path.lineTo(w * 0.24, h * 0.20);
    path.lineTo(w * 0.24, h * 0.50);
    path.lineTo(w * 0.35, h * 0.50);
    path.lineTo(w * 0.35, h * 0.35);
    path.lineTo(w * 0.40, h * 0.35);
    path.lineTo(w * 0.40, h * 0.60);
    path.lineTo(w * 0.55, h * 0.60);
    path.lineTo(w * 0.55, h * 0.25);
    path.lineTo(w * 0.60, h * 0.25);
    path.lineTo(w * 0.60, h * 0.55);
    path.lineTo(w * 0.72, h * 0.55);
    path.lineTo(w * 0.72, h * 0.30);
    path.lineTo(w * 0.76, h * 0.30);
    path.lineTo(w * 0.76, h * 0.50);
    path.lineTo(w * 0.85, h * 0.50);
    path.lineTo(w * 0.85, h * 0.15);
    path.lineTo(w * 0.88, h * 0.15);
    path.lineTo(w * 0.88, h * 0.45);
    path.lineTo(w, h * 0.45);
    path.lineTo(w, h);
    path.close();

    canvas.drawPath(path, paintLight);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
