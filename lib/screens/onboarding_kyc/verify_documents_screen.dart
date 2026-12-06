import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/widgets/onboarding_kyc_header.dart';
import '../../domain/entities/kyc_document.dart';
import '../../domain/entities/partner_type.dart';
import '../../providers/auth_provider.dart';
import '../../providers/kyc_provider.dart';
import '../../providers/profile_provider.dart';
import '../auth/login_screen.dart';
import '../home/main_shell_screen.dart';
import 'verification_in_progress_screen.dart';
import 'widgets/bank_details_bottom_sheet.dart';

class VerifyDocumentsScreen extends ConsumerStatefulWidget {
  final PartnerType partnerType;
  final String partnerName;

  const VerifyDocumentsScreen({
    super.key,
    required this.partnerType,
    this.partnerName = 'Rajesh',
  });

  @override
  ConsumerState<VerifyDocumentsScreen> createState() =>
      _VerifyDocumentsScreenState();
}

class _VerifyDocumentsScreenState extends ConsumerState<VerifyDocumentsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authUser = ref.read(authNotifierProvider).user;
      final kyc = authUser?.kycStatus.trim().toUpperCase() ?? '';
      if (kyc == 'APPROVED' || kyc == 'VERIFIED') {
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => MainShellScreen(
              partnerType: widget.partnerType,
              partnerName: widget.partnerName,
            ),
          ),
        );
        return;
      }
      ref.read(kycNotifierProvider.notifier).initialize(widget.partnerType);
    });
  }

  void _triggerUploadModal(KycDocument doc) {
    if (doc.id == 'bank') {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) =>
            BankDetailsBottomSheet(defaultAccountName: widget.partnerName),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD4EBE4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Upload ${doc.title}',
                  style: const TextStyle(
                    fontFamily: 'Microgramma',
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A817F),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  doc.subtitle,
                  style: const TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: 11,
                    color: Color(0xFF7E9E97),
                  ),
                ),
                const SizedBox(height: 24),
                _buildUploadOption(
                  icon: Icons.camera_alt_outlined,
                  title: 'Take Photo',
                  subtitle: 'Use camera to capture document',
                  onTap: () => _handleUploadOption(doc, fromCamera: true),
                ),
                const SizedBox(height: 12),
                _buildUploadOption(
                  icon: Icons.photo_library_outlined,
                  title: 'Choose from Gallery',
                  subtitle: 'Select existing image or PDF',
                  onTap: () => _handleUploadOption(doc, fromCamera: false),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleUploadOption(
    KycDocument doc, {
    required bool fromCamera,
  }) async {
    Navigator.pop(context);
    final success = await ref
        .read(kycNotifierProvider.notifier)
        .pickAndUploadDocument(doc, fromCamera: fromCamera);

    if (doc.id == 'photo' && success) {
      final updatedDoc = ref
          .read(kycNotifierProvider)
          .documents
          .firstWhere((d) => d.id == 'photo');
      if (updatedDoc.localFilePath != null) {
        ref
            .read(profileProvider.notifier)
            .updateAvatar(updatedDoc.localFilePath!);
      }
    }
  }

  Future<void> _submitVerification() async {
    final kycState = ref.read(kycNotifierProvider);
    final missingDocs = kycState.documents
        .where((d) => d.isRequired && !d.isUploaded)
        .toList();

    if (missingDocs.isNotEmpty) {
      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              'Missing Documents',
              style: TextStyle(
                fontFamily: 'Microgramma',
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A817F),
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Please upload all required documents to proceed with partner activation:',
                  style: TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: 11,
                    color: Color(0xFF4B5563),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                ...missingDocs.map(
                  (d) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 15,
                          color: Color(0xFFE57373),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          d.title,
                          style: const TextStyle(
                            fontFamily: 'Michroma',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1F2937),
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
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'OK',
                  style: TextStyle(
                    fontFamily: 'Microgramma',
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A817F),
                  ),
                ),
              ),
            ],
          );
        },
      );
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final currentPhone = prefs.getString('obcrew_current_login_phone') ?? '';
      if (currentPhone.isNotEmpty) {
        await prefs.setBool('obcrew_kyc_under_review_$currentPhone', true);
        await prefs.remove('obcrew_at_verify_documents_$currentPhone');
      }
    } catch (_) {}

    if (!mounted) return;

    // Proceed to Step 4: Verification In Progress (clear back stack so user cannot go back)
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => VerificationInProgressScreen(
          partnerType: widget.partnerType,
          partnerName: widget.partnerName,
        ),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final kycState = ref.watch(kycNotifierProvider);

    ref.listen<KycState>(kycNotifierProvider, (previous, next) {
      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              next.errorMessage!,
              style: const TextStyle(fontFamily: 'Michroma', fontSize: 11),
            ),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else if (next.successMessage != null &&
          next.successMessage != previous?.successMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              next.successMessage!,
              style: const TextStyle(fontFamily: 'Michroma', fontSize: 11),
            ),
            backgroundColor: const Color(0xFF1A817F),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Color(0xFF1A817F),
            size: 20,
          ),
          onPressed: () => Navigator.maybePop(context),
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await ref.read(authNotifierProvider.notifier).logout();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            icon: const Icon(
              Icons.logout_rounded,
              size: 16,
              color: Color(0xFFEF4444),
            ),
            label: const Text(
              'Sign Out',
              style: TextStyle(
                fontFamily: 'Michroma',
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: Color(0xFFEF4444),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            // Bottom City Watermark
            const Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 120,
              child: KycCityWatermark(showCarAndPin: true),
            ),

            // Scrollable Content
            Column(
              children: [
                const SizedBox(height: 8),

                // 4-Step Progress Indicator (Steps 1, 2, 3 completed)
                const KycStepProgressIndicator(
                  currentStep: 3,
                  totalSteps: 4,
                  completedSteps: {1, 2, 3},
                ),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),

                        // Header: "Verify Your Documents" + 3D Car Graphic
                        const KycHeaderSection(
                          title: 'Verify Your\nDocuments',
                          subtitle: 'Complete KYC Verification to\nactivate your partner account.',
                        ),

                        const SizedBox(height: 16),

                        // Rejection / Action Required Banner (when admin rejects KYC)
                        if (kycState.hasRejectedDocuments ||
                            kycState.kycStatus == 'REJECTED' ||
                            kycState.kycStatus == 'ACTION_REQUIRED') ...[
                          _buildRejectionBanner(kycState),
                          const SizedBox(height: 14),
                        ],

                        // Top Security Banner ("Your document are 100% secure.")
                        _buildSecurityBanner(),

                        const SizedBox(height: 16),

                        // Rejection / Action Required Banner (when admin rejects KYC)
                        if (kycState.hasRejectedDocuments ||
                            kycState.kycStatus == 'REJECTED' ||
                            kycState.kycStatus == 'ACTION_REQUIRED') ...[
                          _buildRejectionBanner(kycState),
                          const SizedBox(height: 14),
                        ],

                        // Section Heading: "Required Documents"
                        const Text(
                          'Required Documents',
                          style: TextStyle(
                            fontFamily: 'Microgramma',
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF1A817F),
                            letterSpacing: 0.4,
                          ),
                        ),

                        const SizedBox(height: 14),

                        // Document Cards from KycState
                        ...kycState.documents.map(
                          (doc) => _buildDocumentItem(doc),
                        ),

                        const SizedBox(height: 16),

                        // Time Estimate Notice Banner ("Verification usually take 24 - 48 hours")
                        _buildTimeEstimateBanner(),

                        const SizedBox(height: 22),

                        // Action Button ("Submit for verification")
                        _buildSubmitButton(),

                        const SizedBox(height: 36),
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

  // Security Banner matching the reference
  Widget _buildSecurityBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF2FAF7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD4EBE4), width: 1.0),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: const BoxDecoration(
              color: Color(0xFFD8F2EA),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_user_rounded,
              color: Color(0xFF1A817F),
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your document are 100% secure.',
                  style: TextStyle(
                    fontFamily: 'Microgramma',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A817F),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'We use industry-standard encryption to protect your data.',
                  style: TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: 9.5,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF7E9E97),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRejectionBanner(KycState kycState) {
    final rejectedDocs = kycState.documents.where((d) => d.isRejected).toList();
    final reasonText = (kycState.overallRejectionReason?.isNotEmpty == true)
        ? kycState.overallRejectionReason!
        : (rejectedDocs.isNotEmpty
            ? 'Please re-upload the highlighted document(s): ${rejectedDocs.map((d) => d.title).join(', ')}.'
            : 'Some KYC details were rejected. Please re-upload your documents.');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFCA5A5), width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFDC2626),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'KYC Verification Rejected',
                  style: TextStyle(
                    fontFamily: 'Microgramma',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFDC2626),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  reasonText,
                  style: const TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: 9.5,
                    color: Color(0xFF7F1D1D),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Single Document Card
  Widget _buildDocumentItem(KycDocument doc) {
    final isUploaded = doc.isUploaded;
    final isUploading = doc.isUploading;
    final isRejected = doc.isRejected;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isRejected
              ? const Color(0xFFEF4444)
              : (isUploaded
                    ? const Color(0xFF1A817F)
                    : (doc.uploadError != null
                          ? const Color(0xFFFCA5A5)
                          : const Color(0xFFE2EFEA))),
          width: (isUploaded || isRejected) ? 1.4 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A817F).withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Circular Icon Badge
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isRejected || doc.uploadError != null
                  ? const Color(0xFFFEF2F2)
                  : (isUploaded
                        ? const Color(0xFFE8F7F3)
                        : const Color(0xFFF2F9F6)),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isRejected || doc.uploadError != null
                  ? Icons.warning_amber_rounded
                  : (isUploaded ? Icons.check_circle_rounded : doc.icon),
              size: 20,
              color: isRejected || doc.uploadError != null
                  ? const Color(0xFFDC2626)
                  : const Color(0xFF1A817F),
            ),
          ),

          const SizedBox(width: 10),

          // Title & Subtitle + "Required" Tag
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        doc.title,
                        style: const TextStyle(
                          fontFamily: 'Microgramma',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1A817F),
                          letterSpacing: 0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 5),
                    if (doc.isRequired)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCF4EE),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Required',
                          style: TextStyle(
                            fontFamily: 'Michroma',
                            fontSize: 7.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1A817F),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  isRejected
                      ? (doc.rejectionReason?.isNotEmpty == true
                            ? 'Rejected: ${doc.rejectionReason}'
                            : 'Rejected — please re-upload')
                      : (doc.uploadedFileName != null
                            ? 'Uploaded: ${doc.uploadedFileName}'
                            : doc.subtitle),
                  style: TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: 9.5,
                    fontWeight: isRejected ? FontWeight.w600 : FontWeight.w400,
                    color: isRejected
                        ? const Color(0xFFDC2626)
                        : (doc.uploadedFileName != null
                              ? const Color(0xFF1A817F)
                              : const Color(0xFF8FAEA7)),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (doc.uploadError != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    doc.uploadError!,
                    style: const TextStyle(
                      fontFamily: 'Michroma',
                      fontSize: 8.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFFDC2626),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(width: 6),

          // Upload Action Button
          GestureDetector(
            onTap: isUploading ? null : () => _triggerUploadModal(doc),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
              child: isUploading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF1A817F),
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isRejected
                              ? 'Re-upload'
                              : (isUploaded ? 'UPLOADED' : 'Upload'),
                          style: TextStyle(
                            fontFamily: 'Michroma',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isRejected
                                ? const Color(0xFFDC2626)
                                : const Color(0xFF1A817F),
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          isRejected
                              ? Icons.refresh_rounded
                              : (isUploaded ? Icons.done : Icons.chevron_right),
                          size: 14,
                          color: isRejected
                              ? const Color(0xFFDC2626)
                              : const Color(0xFF1A817F),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // Time Estimate Notice Banner ("Verification usually take 24 - 48 hours")
  Widget _buildTimeEstimateBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6ED),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFE0C2), width: 1.0),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: const BoxDecoration(
              color: Color(0xFFFFE6D0),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.work_outline_rounded,
              color: Color(0xFFE67E22),
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Verification usually take 24 - 48 hours',
                  style: TextStyle(
                    fontFamily: 'Microgramma',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A817F),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  "You'll be notified once your account is approved.",
                  style: TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: 9.5,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF8C7A6B),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Primary "Submit for verification" Button
  Widget _buildSubmitButton() {
    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        color: const Color(0xFF1A817F),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A817F).withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: _submitVerification,
          child: const Center(
            child: Text(
              'Submit for verification',
              style: TextStyle(
                fontFamily: 'Michroma',
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUploadOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: const BoxDecoration(
          color: Color(0xFFEBF6F2),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: const Color(0xFF1A817F)),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontFamily: 'Michroma',
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1A817F),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          fontFamily: 'Michroma',
          fontSize: 10.5,
          color: Color(0xFF7E9E97),
        ),
      ),
      trailing: const Icon(Icons.chevron_right, color: Color(0xFF7E9E97)),
      onTap: onTap,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2EFEA)),
      ),
    );
  }
}
