import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/entities/kyc_document.dart';
import '../../domain/entities/partner_type.dart';
import 'verification_in_progress_screen.dart';

class VerifyDocumentsScreen extends StatefulWidget {
  final PartnerType partnerType;
  final String partnerName;

  const VerifyDocumentsScreen({
    super.key,
    required this.partnerType,
    this.partnerName = 'Rajesh',
  });

  @override
  State<VerifyDocumentsScreen> createState() => _VerifyDocumentsScreenState();
}

class _VerifyDocumentsScreenState extends State<VerifyDocumentsScreen> {
  late List<KycDocument> _documents;

  @override
  void initState() {
    super.initState();
    _documents = _initDocumentList();
  }

  List<KycDocument> _initDocumentList() {
    final isMechanic = widget.partnerType == PartnerType.mechanic;

    return [
      const KycDocument(
        id: 'aadhaar',
        title: 'Aadhaar Card',
        subtitle: 'Upload front and back side',
        icon: Icons.badge_outlined,
      ),
      KycDocument(
        id: 'license',
        title: isMechanic ? 'Trade / Skill License' : 'Driving License',
        subtitle: isMechanic
            ? 'Upload valid trade or vocational certificate'
            : 'Upload valid driving license',
        icon: isMechanic ? Icons.handyman_outlined : Icons.drive_eta_outlined,
      ),
      KycDocument(
        id: 'rc_or_cert',
        title: isMechanic ? 'Workshop / Cert Document' : 'Vehicle RC',
        subtitle: isMechanic
            ? 'Upload garage registration or certification'
            : 'Upload vehicle registration certificate',
        icon: Icons.description_outlined,
      ),
      KycDocument(
        id: 'insurance',
        title: isMechanic ? 'Commercial Insurance' : 'Vehicle Insurance',
        subtitle: 'Upload valid insurance document',
        icon: Icons.verified_user_outlined,
      ),
      const KycDocument(
        id: 'bank',
        title: 'Bank Account',
        subtitle: 'Upload cancelled cheque / passbook',
        icon: Icons.account_balance_outlined,
      ),
      const KycDocument(
        id: 'photo',
        title: 'Profile Photo',
        subtitle: 'Upload a clear profile photo',
        icon: Icons.person_outline,
      ),
    ];
  }

  void _triggerDummyUpload(KycDocument doc) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Upload ${doc.title}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                doc.subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 20),
              _buildUploadOption(
                icon: Icons.camera_alt_outlined,
                title: 'Take Photo',
                subtitle: 'Capture with phone camera',
                onTap: () => _completeUpload(doc, 'camera_photo.jpg', ctx),
              ),
              const SizedBox(height: 12),
              _buildUploadOption(
                icon: Icons.photo_library_outlined,
                title: 'Choose from Gallery',
                subtitle: 'Select an image from device',
                onTap: () => _completeUpload(doc, 'gallery_image.png', ctx),
              ),
              const SizedBox(height: 12),
              _buildUploadOption(
                icon: Icons.upload_file_outlined,
                title: 'Upload PDF Document',
                subtitle: 'Browse files on device (max 5MB)',
                onTap: () => _completeUpload(doc, '${doc.id}_document.pdf', ctx),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      );
    },
  );
}

  Widget _buildUploadOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                color: AppColors.iconBadgeBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AppColors.textLight,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  void _completeUpload(KycDocument doc, String fileName, BuildContext bottomSheetCtx) {
    Navigator.pop(bottomSheetCtx);

    setState(() {
      final index = _documents.indexWhere((d) => d.id == doc.id);
      if (index != -1) {
        _documents[index] = doc.copyWith(
          isUploaded: true,
          uploadedFileName: fileName,
        );
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${doc.title} uploaded successfully!'),
        backgroundColor: AppColors.primaryMedium,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _submitForVerification() {
    final pendingDocs = _documents.where((d) => d.isRequired && !d.isUploaded).toList();

    if (pendingDocs.isNotEmpty) {
      showDialog(
        context: context,
        builder: (ctx) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
                SizedBox(width: 10),
                Text('Missing Documents', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'All documents are mandatory for partner KYC. Please upload the following to proceed:',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                ...pendingDocs.map(
                  (d) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        const Icon(Icons.circle, size: 6, color: Colors.redAccent),
                        const SizedBox(width: 8),
                        Text(
                          d.title,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK', style: TextStyle(color: AppColors.primaryMedium, fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      );
      return;
    }

    // All documents are uploaded! Proceed to Verification In Progress screen
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => VerificationInProgressScreen(
          partnerType: widget.partnerType,
          partnerName: widget.partnerName,
        ),
      ),
    );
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

            // Step Indicator: Step 1 Done, Step 2 Done, Step 3 Active (Corrected: 3 not 4th)
            const _StepProgressIndicator(currentStep: 3, totalSteps: 4),

            // Main Scrollable Area
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),

                    // Header with Title & Phone KYC Artwork
                    _buildHeader(),

                    const SizedBox(height: 20),

                    // Security Encryption Notice
                    _buildSecurityBanner(),

                    const SizedBox(height: 24),

                    // Section Title
                    const Text(
                      'Required Documents',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),

                    const SizedBox(height: 14),

                    // List of Mandatory Documents
                    ..._documents.map((doc) => _buildDocumentItem(doc)),

                    const SizedBox(height: 18),

                    // Turnaround Notice (Amber Card)
                    _buildTurnaroundNotice(),

                    const SizedBox(height: 24),

                    // Submit Action Button
                    _buildSubmitButton(),

                    const SizedBox(height: 16),

                    // Trust Badge Footer
                    _buildTrustBadge(),

                    const SizedBox(height: 30),
                  ],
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
                'Verify Your\nDocuments',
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
                'Complete KYC verification to activate\nyour partner account.',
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
              painter: _KycHeaderArtworkPainter(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSecurityBanner() {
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
            decoration: BoxDecoration(
              color: AppColors.noticeShieldBg,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.verified_user_outlined,
              size: 16,
              color: AppColors.iconColor,
            ),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your documents are 100% secure',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'We use industry-standard encryption to protect your data.',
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

  Widget _buildDocumentItem(KycDocument doc) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: doc.isUploaded
              ? AppColors.checkmarkGreen.withValues(alpha: 0.5)
              : Colors.grey.shade200,
          width: doc.isUploaded ? 1.4 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icon Circle Badge
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: doc.isUploaded
                  ? AppColors.checkmarkGreen.withValues(alpha: 0.12)
                  : AppColors.iconBadgeBg,
              shape: BoxShape.circle,
            ),
            child: Icon(
              doc.icon,
              size: 18,
              color: doc.isUploaded
                  ? AppColors.checkmarkGreen
                  : AppColors.iconColor,
            ),
          ),

          const SizedBox(width: 10),

          // Title & Subtitle / Status (Full Document Title Visible on One Line)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  doc.title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    if (!doc.isUploaded) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F6EE),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Required',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryMedium,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                    ],
                    Expanded(
                      child: Text(
                        doc.isUploaded && doc.uploadedFileName != null
                            ? '✓ ${doc.uploadedFileName}'
                            : doc.subtitle,
                        style: TextStyle(
                          fontSize: 11,
                          color: doc.isUploaded
                              ? AppColors.checkmarkGreen
                              : AppColors.textMuted,
                          fontWeight: doc.isUploaded
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 6),

          // Upload Action Button
          InkWell(
            onTap: () => _triggerDummyUpload(doc),
            borderRadius: BorderRadius.circular(6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: doc.isUploaded
                    ? AppColors.checkmarkGreen.withValues(alpha: 0.1)
                    : const Color(0xFFE8F6EE),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    doc.isUploaded ? 'UPLOADED' : 'UPLOAD',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                      color: doc.isUploaded
                          ? AppColors.checkmarkGreen
                          : AppColors.primaryMedium,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    doc.isUploaded ? Icons.check : Icons.chevron_right,
                    size: 13,
                    color: doc.isUploaded
                        ? AppColors.checkmarkGreen
                        : AppColors.primaryMedium,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTurnaroundNotice() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFFDE68A),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Color(0xFFFEF3C7),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.access_time_rounded,
              size: 16,
              color: Color(0xFFD97706),
            ),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Verification usually takes 24–48 hours',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF92400E),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  "You'll be notified once your account is approved.",
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFFB45309),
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

  Widget _buildSubmitButton() {
    final allUploaded = _documents.every((d) => !d.isRequired || d.isUploaded);

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _submitForVerification,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'SUBMIT FOR VERIFICATION',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              allUploaded ? Icons.check_circle_outline : Icons.arrow_forward,
              size: 18,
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
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Document Verification Help',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '• Ensure all documents are clear, well-lit, and uncropped.\n'
                '• Official documents must match the name provided in Step 2.\n'
                '• Accepted formats: JPG, PNG, or PDF up to 5MB each.\n'
                '• Our operations team verifies submissions within 24–48 hours.',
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
                  onPressed: () => Navigator.pop(ctx),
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
// 4-Step Progress Indicator (Step 3 Active - Corrected 3 not 4th)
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
// KYC Header Artwork Painter (Phone + Shield + Car + Skyline)
// ---------------------------------------------------------------------------
class _KycHeaderArtworkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Skyline bars backdrop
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

    // Smartphone Mockup Body
    final phoneX = size.width * 0.40;
    final phoneY = size.height * 0.05;
    final phoneW = size.width * 0.50;
    final phoneH = size.height * 0.88;

    final phonePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final phoneBorder = Paint()
      ..color = AppColors.primaryMedium
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    final phoneRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(phoneX, phoneY, phoneW, phoneH),
      const Radius.circular(12),
    );

    canvas.drawRRect(phoneRRect, phonePaint);
    canvas.drawRRect(phoneRRect, phoneBorder);

    // Avatar on phone screen
    final avatarCenter = Offset(phoneX + phoneW / 2, phoneY + 28);
    final avatarBg = Paint()
      ..color = AppColors.iconBadgeBg
      ..style = PaintingStyle.fill;
    canvas.drawCircle(avatarCenter, 14, avatarBg);

    final avatarIcon = Paint()
      ..color = AppColors.iconColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(avatarCenter.dx, avatarCenter.dy - 3), 4.5, avatarIcon);
    final bodyPath = Path();
    bodyPath.addArc(
      Rect.fromCircle(center: Offset(avatarCenter.dx, avatarCenter.dy + 8), radius: 8),
      3.14,
      3.14,
    );
    canvas.drawPath(bodyPath, avatarIcon);

    // Check lines on phone
    final linePaint = Paint()
      ..color = AppColors.stepInactive
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 3; i++) {
      final y = phoneY + 52.0 + (i * 9);
      canvas.drawLine(
        Offset(phoneX + 10, y),
        Offset(phoneX + phoneW - 14, y),
        linePaint,
      );
    }

    // Shield Emblem on right of phone
    final shieldCenter = Offset(phoneX + phoneW - 2, phoneY + phoneH * 0.6);
    final shieldFill = Paint()
      ..color = AppColors.primaryMedium
      ..style = PaintingStyle.fill;

    final shieldPath = Path();
    final sw = 26.0;
    final sh = 30.0;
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

    // Checkmark inside shield
    final checkPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final checkPath = Path();
    checkPath.moveTo(shieldCenter.dx - 5, shieldCenter.dy - 1);
    checkPath.lineTo(shieldCenter.dx - 1, shieldCenter.dy + 3);
    checkPath.lineTo(shieldCenter.dx + 5, shieldCenter.dy - 4);
    canvas.drawPath(checkPath, checkPaint);

    // Car silhouette in foreground
    final carX = size.width * 0.10;
    final carY = size.height - 18;
    final carPaint = Paint()
      ..color = AppColors.primaryMedium.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final carPath = Path();
    carPath.moveTo(carX, carY);
    carPath.lineTo(carX + 8, carY - 6);
    carPath.lineTo(carX + 26, carY - 6);
    carPath.lineTo(carX + 34, carY);
    carPath.lineTo(carX + 42, carY + 3);
    carPath.lineTo(carX - 4, carY + 3);
    carPath.close();
    canvas.drawPath(carPath, carPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
