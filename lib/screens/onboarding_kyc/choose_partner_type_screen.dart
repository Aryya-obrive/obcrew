import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/partner_icons.dart';
import '../../domain/entities/partner_type.dart';
import '../../providers/partner_selection_provider.dart';
import 'partner_profile_details_screen.dart';

class ChoosePartnerTypeScreen extends ConsumerWidget {
  const ChoosePartnerTypeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedType = ref.watch(partnerSelectionProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            // Background bottom watermark decoration
            const Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 180,
              child: _BottomWatermark(),
            ),

            // Scrollable main content
            Column(
              children: [
                // Top App Bar
                _buildTopAppBar(context),

                // Step Indicator (Step 1 of 4)
                const _StepProgressIndicator(currentStep: 1, totalSteps: 4),

                // Content
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),

                        // Header with Title & Car Graphic
                        _buildHeader(),

                        const SizedBox(height: 24),

                        // Card 1: I'M A DRIVER
                        _PartnerCard(
                          type: PartnerType.driver,
                          isSelected: selectedType == PartnerType.driver,
                          onTap: () {
                            ref
                                .read(partnerSelectionProvider.notifier)
                                .select(PartnerType.driver);
                            _onPartnerSelected(context, PartnerType.driver);
                          },
                        ),

                        const SizedBox(height: 16),

                        // Card 2: I'M A MECHANIC
                        _PartnerCard(
                          type: PartnerType.mechanic,
                          isSelected: selectedType == PartnerType.mechanic,
                          onTap: () {
                            ref
                                .read(partnerSelectionProvider.notifier)
                                .select(PartnerType.mechanic);
                            _onPartnerSelected(context, PartnerType.mechanic);
                          },
                        ),

                        const SizedBox(height: 20),

                        // Warning / Notice Banner
                        const _NoticeBanner(),

                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Back button
          IconButton(
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              }
            },
            icon: const Icon(
              Icons.arrow_back,
              color: AppColors.textPrimary,
              size: 24,
            ),
            splashRadius: 20,
          ),

          // Help button
          InkWell(
            onTap: () => _showHelpDialog(context),
            borderRadius: BorderRadius.circular(20),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  Icon(
                    Icons.help_outline,
                    color: AppColors.primaryMedium,
                    size: 18,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Help',
                    style: TextStyle(
                      color: AppColors.primaryMedium,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title and subtitle
        const Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Choose Your\nPartner Type',
                style: TextStyle(
                  fontFamily: 'Microgramma',
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                  height: 1.25,
                  letterSpacing: 0.3,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Select the option that best describes you.\nYou can only choose one.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMuted,
                  height: 1.4,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),

        // Header Artwork (Skyline + Location Pin + Car)
        Expanded(
          flex: 4,
          child: SizedBox(
            height: 100,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Skyline backdrop
                Positioned(
                  bottom: 12,
                  right: 0,
                  left: 0,
                  child: CustomPaint(
                    size: const Size(140, 70),
                    painter: _HeaderSkylinePainter(),
                  ),
                ),

                // Green Location Pin
                Positioned(
                  top: 0,
                  right: 24,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryMedium,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),

              ],
            ),
          ),
        ),
      ],
    );
  }

  void _onPartnerSelected(BuildContext context, PartnerType type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PartnerProfileDetailsScreen(partnerType: type),
      ),
    );
  }

  void _showHelpDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Need Help Choosing?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '• Driver: For licensed drivers providing commercial, personal, or on-demand chauffeuring services.\n'
                '• Mechanic: For certified automotive mechanics and repair technicians providing doorstep or roadside services.\n\n'
                'Note: Partner type cannot be changed after registration approval.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryMedium,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Got It'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 4-Step Progress Indicator
// ---------------------------------------------------------------------------
class _StepProgressIndicator extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const _StepProgressIndicator({
    required this.currentStep,
    required this.totalSteps,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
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
    final isActive = step == currentStep;
    final isDone = step < currentStep;

    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: (isActive || isDone) ? AppColors.stepActive : Colors.white,
        border: Border.all(
          color: (isActive || isDone)
              ? AppColors.stepActive
              : AppColors.stepInactive,
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        '$step',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: (isActive || isDone) ? Colors.white : AppColors.stepTextInactive,
        ),
      ),
    );
  }

  Widget _buildConnectingLine(int step) {
    final isCompleted = step < currentStep;

    return Expanded(
      child: Container(
        height: 1.5,
        color: isCompleted ? AppColors.stepActive : AppColors.stepInactive,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Partner Selection Card
// ---------------------------------------------------------------------------
class _PartnerCard extends StatelessWidget {
  final PartnerType type;
  final bool isSelected;
  final VoidCallback onTap;

  const _PartnerCard({
    required this.type,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDriver = type == PartnerType.driver;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.cardBgSelected : AppColors.cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected
                ? AppColors.cardBorderSelected
                : AppColors.cardBorder,
            width: isSelected ? 2.0 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? AppColors.primaryMedium.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Icon + Title + Subtitle + Chevron
            Row(
              children: [
                // Circular Icon Badge
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.iconBadgeBg,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: isDriver
                        ? const SteeringWheelIcon(size: 40)
                        : const WrenchIcon(size: 38),
                  ),
                ),

                const SizedBox(width: 16),

                // Title & Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        type.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        type.subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),

                // Chevron Right
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.primaryMedium,
                  size: 24,
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Feature Bullet Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Green checkmark
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.check_circle,
                    size: 15,
                    color: AppColors.checkmarkGreen,
                  ),
                ),

                const SizedBox(width: 8),

                // Feature items formatted across lines
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: type.featureLines.map((line) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          line,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            height: 1.35,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Permanent Notice Banner
// ---------------------------------------------------------------------------
class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.noticeBannerBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.cardBorder.withValues(alpha: 0.6),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Shield check badge
          Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(
              color: AppColors.noticeShieldBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_user_outlined,
              size: 16,
              color: AppColors.iconColor,
            ),
          ),

          const SizedBox(width: 10),

          // Notice texts
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "You can't change this later.",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Choose carefully to get the best experience.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header Skyline Painter
// ---------------------------------------------------------------------------
class _HeaderSkylinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE8F4EE)
      ..style = PaintingStyle.fill;

    // Silhouette building bars
    final buildings = [
      Rect.fromLTWH(size.width * 0.1, size.height * 0.35, 16, size.height * 0.65),
      Rect.fromLTWH(size.width * 0.28, size.height * 0.15, 20, size.height * 0.85),
      Rect.fromLTWH(size.width * 0.48, size.height * 0.40, 15, size.height * 0.60),
      Rect.fromLTWH(size.width * 0.64, size.height * 0.10, 22, size.height * 0.90),
      Rect.fromLTWH(size.width * 0.84, size.height * 0.30, 18, size.height * 0.70),
    ];

    for (final rect in buildings) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// Bottom Watermark & Skyline Backdrop
// ---------------------------------------------------------------------------
class _BottomWatermark extends StatelessWidget {
  const _BottomWatermark();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _WatermarkPainter(),
      ),
    );
  }
}

class _WatermarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.55);

    // Concentric soft circles
    final ringPaint = Paint()
      ..color = AppColors.watermarkGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawCircle(center, 46, ringPaint);
    canvas.drawCircle(center, 64, ringPaint);

    // Shield outline in center
    final shieldPaint = Paint()
      ..color = AppColors.watermarkShield
      ..style = PaintingStyle.fill;

    final path = Path();
    final sw = 42.0;
    final sh = 48.0;
    final topY = center.dy - sh / 2;

    path.moveTo(center.dx - sw / 2, topY);
    path.lineTo(center.dx + sw / 2, topY);
    path.quadraticBezierTo(
      center.dx + sw / 2,
      topY + sh * 0.6,
      center.dx,
      topY + sh,
    );
    path.quadraticBezierTo(
      center.dx - sw / 2,
      topY + sh * 0.6,
      center.dx - sw / 2,
      topY,
    );
    path.close();
    canvas.drawPath(path, shieldPaint);

    // Checkmark inside shield
    final checkPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final checkPath = Path();
    checkPath.moveTo(center.dx - 8, center.dy + 1);
    checkPath.lineTo(center.dx - 2, center.dy + 7);
    checkPath.lineTo(center.dx + 9, center.dy - 5);
    canvas.drawPath(checkPath, checkPaint);

    // Faint skyline silhouette at the very bottom
    final skylinePaint = Paint()
      ..color = const Color(0xFFF3FAF6)
      ..style = PaintingStyle.fill;

    final barWidth = size.width / 18;
    for (int i = 0; i < 18; i++) {
      final h = 18.0 + ((i * 7) % 24);
      canvas.drawRect(
        Rect.fromLTWH(i * barWidth, size.height - h, barWidth - 2, h),
        skylinePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
