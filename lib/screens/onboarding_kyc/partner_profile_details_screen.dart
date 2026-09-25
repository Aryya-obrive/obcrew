import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/partner_icons.dart';
import '../../domain/entities/partner_type.dart';
import 'verify_documents_screen.dart';

class PartnerProfileDetailsScreen extends ConsumerStatefulWidget {
  final PartnerType partnerType;

  const PartnerProfileDetailsScreen({
    super.key,
    required this.partnerType,
  });

  @override
  ConsumerState<PartnerProfileDetailsScreen> createState() =>
      _PartnerProfileDetailsScreenState();
}

class _PartnerProfileDetailsScreenState
    extends ConsumerState<PartnerProfileDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _cityController = TextEditingController();
  final _referralController = TextEditingController();

  bool _isReferralApplied = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _cityController.dispose();
    _referralController.dispose();
    super.dispose();
  }

  void _applyReferral() {
    final code = _referralController.text.trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please enter a referral code'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    setState(() {
      _isReferralApplied = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Referral code "$code" applied!'),
        backgroundColor: AppColors.primaryMedium,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => VerifyDocumentsScreen(
            partnerType: widget.partnerType,
            partnerName: _nameController.text.trim(),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar
            _buildTopAppBar(context),

            // Step Indicator: Step 1 Done, Step 2 Active
            const _StepProgressIndicator(currentStep: 2, totalSteps: 4),

            // Scrollable Form Content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),

                      // Header with Title and Profile Illustration
                      _buildHeader(),

                      const SizedBox(height: 20),

                      // Dynamic Selected Partner Pill
                      _buildSelectedPartnerPill(context),

                      const SizedBox(height: 22),

                      // Full Name Field
                      _buildInputField(
                        label: 'Full Name',
                        hintText: 'Enter your full name',
                        icon: Icons.person_outline,
                        controller: _nameController,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter your full name';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // Email Field (Optional)
                      _buildInputField(
                        label: 'Email Address (Optional)',
                        hintText: 'Enter your email address',
                        icon: Icons.mail_outline,
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                      ),

                      const SizedBox(height: 16),

                      // City Field
                      _buildInputField(
                        label: 'City',
                        hintText: 'Enter your city',
                        icon: Icons.location_on_outlined,
                        controller: _cityController,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter your city';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // Referral Code Field (Optional)
                      _buildReferralField(),

                      const SizedBox(height: 20),

                      // Safety Notice Banner
                      _buildNoticeBanner(),

                      const SizedBox(height: 24),

                      // Continue Action Button
                      _buildContinueButton(),

                      const SizedBox(height: 16),

                      // Security trust badge
                      _buildTrustBadge(),

                      const SizedBox(height: 12),

                      // Bottom Decorative Skyline with Car & Route
                      const _BottomRouteDecoration(),

                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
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
        const Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Let's Get to Know You",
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
                'Tell us a few details to create\nyour partner profile.',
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
        Expanded(
          flex: 4,
          child: SizedBox(
            height: 100,
            child: CustomPaint(
              painter: _ProfileClipboardPainter(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSelectedPartnerPill(BuildContext context) {
    final isDriver = widget.partnerType == PartnerType.driver;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F9F6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.cardBorder.withValues(alpha: 0.8),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Circular Badge with Partner Icon
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: AppColors.iconBadgeBg,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: isDriver
                  ? const SteeringWheelIcon(size: 34)
                  : const WrenchIcon(size: 32),
            ),
          ),
          const SizedBox(width: 14),

          // Label, Title, and Change button
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'You selected',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.partnerType.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'Change',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryMedium,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputField({
    required String label,
    required String hintText,
    required IconData icon,
    required TextEditingController controller,
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: const TextStyle(
              fontSize: 13,
              color: AppColors.textLight,
              fontWeight: FontWeight.w400,
            ),
            prefixIcon: Icon(
              icon,
              color: AppColors.iconColor,
              size: 20,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Colors.grey.shade300,
                width: 1,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Colors.grey.shade300,
                width: 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.primaryMedium,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReferralField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Referral Code (Optional)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _referralController,
          enabled: !_isReferralApplied,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: 'Enter referral code (if any)',
            hintStyle: const TextStyle(
              fontSize: 13,
              color: AppColors.textLight,
              fontWeight: FontWeight.w400,
            ),
            prefixIcon: const Icon(
              Icons.local_offer_outlined,
              color: AppColors.iconColor,
              size: 20,
            ),
            suffixIcon: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton(
                onPressed: _isReferralApplied ? null : _applyReferral,
                child: Text(
                  _isReferralApplied ? 'APPLIED' : 'APPLY',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: _isReferralApplied
                        ? AppColors.textLight
                        : AppColors.primaryMedium,
                  ),
                ),
              ),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Colors.grey.shade300,
                width: 1,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Colors.grey.shade300,
                width: 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.primaryMedium,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNoticeBanner() {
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
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your information is safe with OBCREW',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'We only use your details to verify your identity and improve your experience.',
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

  Widget _buildContinueButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'CONTINUE',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            SizedBox(width: 8),
            Icon(
              Icons.arrow_forward,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrustBadge() {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.lock_outline,
          size: 14,
          color: AppColors.primaryMedium,
        ),
        SizedBox(width: 6),
        Text(
          'Secure • Private • Trusted',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryMedium,
          ),
        ),
      ],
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
                'Profile Details Help',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Please enter your legal name as it appears on your official documents (Driving License or Trade Certification).\n\n'
                'Your city helps us match you with nearby service requests.',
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
// 4-Step Progress Indicator (Step 2 Active)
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
    final isDone = step < currentStep;
    final isActive = step == currentStep;

    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: (isDone || isActive) ? AppColors.stepActive : Colors.white,
        border: Border.all(
          color: (isDone || isActive)
              ? AppColors.stepActive
              : AppColors.stepInactive,
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: isDone
          ? const Icon(
              Icons.check,
              size: 14,
              color: Colors.white,
            )
          : Text(
              '$step',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isActive ? Colors.white : AppColors.stepTextInactive,
              ),
            ),
    );
  }

  Widget _buildConnectingLine(int step) {
    final isPassed = step < currentStep;

    return Expanded(
      child: Container(
        height: 1.5,
        color: isPassed ? AppColors.stepActive : AppColors.stepInactive,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header Profile Clipboard Painter
// ---------------------------------------------------------------------------
class _ProfileClipboardPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Backdrop soft skyline bars
    final skylinePaint = Paint()
      ..color = const Color(0xFFE8F4EE)
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.05, size.height * 0.35, 14, size.height * 0.65),
        const Radius.circular(2),
      ),
      skylinePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.20, size.height * 0.18, 16, size.height * 0.82),
        const Radius.circular(2),
      ),
      skylinePaint,
    );

    // Clipboard body
    final clipX = size.width * 0.35;
    final clipY = size.height * 0.12;
    final clipW = size.width * 0.55;
    final clipH = size.height * 0.82;

    final boardPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = AppColors.primaryMedium
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    final boardRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(clipX, clipY, clipW, clipH),
      const Radius.circular(10),
    );

    canvas.drawRRect(boardRRect, boardPaint);
    canvas.drawRRect(boardRRect, borderPaint);

    // Top clip
    final clipTopPaint = Paint()
      ..color = AppColors.primaryMedium
      ..style = PaintingStyle.fill;

    final clipTopW = clipW * 0.45;
    final clipTopH = 8.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(clipX + (clipW - clipTopW) / 2, clipY - 3, clipTopW, clipTopH),
        const Radius.circular(4),
      ),
      clipTopPaint,
    );

    // Avatar Circle inside clipboard
    final avatarCenter = Offset(clipX + clipW / 2, clipY + 28);
    final avatarPaint = Paint()
      ..color = AppColors.iconBadgeBg
      ..style = PaintingStyle.fill;
    canvas.drawCircle(avatarCenter, 14, avatarPaint);

    final avatarIconPaint = Paint()
      ..color = AppColors.iconColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(avatarCenter.dx, avatarCenter.dy - 3), 4.5, avatarIconPaint);
    final bodyPath = Path();
    bodyPath.addArc(
      Rect.fromCircle(center: Offset(avatarCenter.dx, avatarCenter.dy + 8), radius: 8),
      3.14,
      3.14,
    );
    canvas.drawPath(bodyPath, avatarIconPaint);

    // Check lines
    final linePaint = Paint()
      ..color = AppColors.stepInactive
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 3; i++) {
      final y = clipY + 52.0 + (i * 9);
      canvas.drawLine(
        Offset(clipX + 12, y),
        Offset(clipX + clipW - 14, y),
        linePaint,
      );
    }

    // Shield Emblem at bottom right of clipboard
    final shieldCenter = Offset(clipX + clipW - 4, clipY + clipH - 8);
    final shieldFill = Paint()
      ..color = AppColors.primaryMedium
      ..style = PaintingStyle.fill;

    final shieldPath = Path();
    final sw = 22.0;
    final sh = 26.0;
    final sy = shieldCenter.dy - sh / 2;

    shieldPath.moveTo(shieldCenter.dx - sw / 2, sy);
    shieldPath.lineTo(shieldCenter.dx + sw / 2, sy);
    shieldPath.quadraticBezierTo(
      shieldCenter.dx + sw / 2,
      sy + sh * 0.6,
      shieldCenter.dx,
      sy + sh,
    );
    shieldPath.quadraticBezierTo(
      shieldCenter.dx - sw / 2,
      sy + sh * 0.6,
      shieldCenter.dx - sw / 2,
      sy,
    );
    shieldPath.close();

    canvas.drawPath(shieldPath, shieldFill);

    // Check inside shield
    final checkPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final checkPath = Path();
    checkPath.moveTo(shieldCenter.dx - 4, shieldCenter.dy - 1);
    checkPath.lineTo(shieldCenter.dx - 1, shieldCenter.dy + 2);
    checkPath.lineTo(shieldCenter.dx + 4, shieldCenter.dy - 3);
    canvas.drawPath(checkPath, checkPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// Bottom Route & Car Decoration
// ---------------------------------------------------------------------------
class _BottomRouteDecoration extends StatelessWidget {
  const _BottomRouteDecoration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 80,
      width: double.infinity,
      child: CustomPaint(
        painter: _BottomRoutePainter(),
      ),
    );
  }
}

class _BottomRoutePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Soft skyline backdrop
    final skylinePaint = Paint()
      ..color = const Color(0xFFF3FAF6)
      ..style = PaintingStyle.fill;

    final barWidth = size.width / 22;
    for (int i = 0; i < 22; i++) {
      final h = 12.0 + ((i * 5) % 20);
      canvas.drawRect(
        Rect.fromLTWH(i * barWidth, size.height - h, barWidth - 2, h),
        skylinePaint,
      );
    }

    // Road baseline
    final roadPaint = Paint()
      ..color = const Color(0xFFE5E7EB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawLine(
      Offset(0, size.height - 4),
      Offset(size.width, size.height - 4),
      roadPaint,
    );

    // Centered Car
    final carX = size.width * 0.44;
    final carY = size.height - 18;
    final carPaint = Paint()
      ..color = AppColors.primaryMedium.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final carPath = Path();
    carPath.moveTo(carX, carY);
    carPath.lineTo(carX + 8, carY - 6);
    carPath.lineTo(carX + 28, carY - 6);
    carPath.lineTo(carX + 36, carY);
    carPath.lineTo(carX + 44, carY + 3);
    carPath.lineTo(carX - 4, carY + 3);
    carPath.close();
    canvas.drawPath(carPath, carPaint);

    // Wheels
    final wheelPaint = Paint()
      ..color = AppColors.primaryMedium
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(carX + 6, carY + 4), 3, wheelPaint);
    canvas.drawCircle(Offset(carX + 32, carY + 4), 3, wheelPaint);

    // Dashed Route to pin
    final dashPaint = Paint()
      ..color = AppColors.primaryMedium.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final pinX = size.width * 0.65;
    final pinY = size.height - 46;

    // Curved dashed path from car to pin
    final path = Path();
    path.moveTo(carX + 42, carY - 2);
    path.quadraticBezierTo(carX + 54, carY - 24, pinX, pinY + 8);
    canvas.drawPath(path, dashPaint);

    // Green Location Pin
    final pinPaint = Paint()
      ..color = AppColors.primaryMedium
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(pinX, pinY), 4, pinPaint);

    final pinDot = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(pinX, pinY), 1.5, pinDot);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
