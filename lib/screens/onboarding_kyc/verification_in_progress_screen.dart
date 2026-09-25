import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/obcrew_bottom_nav.dart';
import '../../domain/entities/partner_type.dart';
import '../home/main_shell_screen.dart';

class VerificationInProgressScreen extends StatefulWidget {
  final PartnerType partnerType;
  final String partnerName;

  const VerificationInProgressScreen({
    super.key,
    this.partnerType = PartnerType.driver,
    this.partnerName = 'Rajesh',
  });

  @override
  State<VerificationInProgressScreen> createState() => _VerificationInProgressScreenState();
}

class _VerificationInProgressScreenState extends State<VerificationInProgressScreen> {
  int _activeStep = 2; // 1: Submitted, 2: Under Review, 3: In Progress, 4: Approved
  final bool _docVerified = true;
  bool _bgCheckInProgress = true;
  bool _bgCheckDone = false;
  bool _accountApprovalInProgress = false;
  bool _accountApprovalDone = false;
  bool _redirecting = false;

  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    _startSequentialReviewSimulation();
  }

  void _startSequentialReviewSimulation() {
    // Stage 1: Document verification already ticked / verified
    // Stage 2: Background Check starts spinning and completes at 1500ms
    _timers.add(
      Timer(const Duration(milliseconds: 1400), () {
        if (!mounted) return;
        setState(() {
          _bgCheckInProgress = false;
          _bgCheckDone = true;
          _activeStep = 3;
          _accountApprovalInProgress = true;
        });
      }),
    );

    // Stage 3: Account Approval completes at 2800ms
    _timers.add(
      Timer(const Duration(milliseconds: 2800), () {
        if (!mounted) return;
        setState(() {
          _accountApprovalInProgress = false;
          _accountApprovalDone = true;
          _activeStep = 4;
          _redirecting = true;
        });
      }),
    );

    // Stage 4: Smooth auto-redirect to Home Screen at 3800ms
    _timers.add(
      Timer(const Duration(milliseconds: 3800), () {
        if (!mounted) return;
        _navigateToHomeScreen();
      }),
    );
  }

  void _navigateToHomeScreen() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MainShellScreen(
          partnerType: widget.partnerType,
          partnerName: widget.partnerName,
          initialIndex: 0,
        ),
      ),
    );
  }

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDriver = widget.partnerType == PartnerType.driver;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF8),
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeaderGraphicSection(isDriver),
            const SizedBox(height: 16),
            _buildUnderReviewCard(),
            const SizedBox(height: 14),
            _buildNeedHelpCard(),
            const SizedBox(height: 14),
            _buildPromoUnlockCard(),
            const SizedBox(height: 20),
            if (_redirecting)
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5F1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFD4EBE4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primaryMedium,
                        ),
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Verification complete! Loading dashboard...',
                        style: TextStyle(
                          color: AppColors.primaryMedium,
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
          ],
        ),
      ),
      bottomNavigationBar: ObcrewBottomNav(
        currentIndex: 0,
        onTap: (index) {
          // Allow immediate tab navigation if user taps
          for (final t in _timers) {
            t.cancel();
          }
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => MainShellScreen(
                partnerType: widget.partnerType,
                partnerName: widget.partnerName,
                initialIndex: index,
              ),
            ),
          );
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      title: const Text(
        'Welcome to OBCREW 👋',
        style: TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
      actions: [
        Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.notifications_none_rounded, color: AppColors.textPrimary, size: 24),
              onPressed: () {},
            ),
            Positioned(
              top: 14,
              right: 14,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFFFF3B30),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildHeaderGraphicSection(bool isDriver) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Verification\nIn Progress',
                style: TextStyle(
                  fontFamily: 'Microgramma',
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                  height: 1.25,
                  letterSpacing: 0.5,
                ),
              ),
              SizedBox(height: 8),
              Text(
                "Your account is under review.\nWe'll notify you once it's approved.",
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 5,
          child: SizedBox(
            height: 130,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Skyline silhouette
                Positioned(
                  bottom: 24,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 14, height: 40, color: const Color(0xFFE2EFE9)),
                      const SizedBox(width: 3),
                      Container(width: 18, height: 55, color: const Color(0xFFE2EFE9)),
                      const SizedBox(width: 3),
                      Container(width: 22, height: 35, color: const Color(0xFFE2EFE9)),
                      const SizedBox(width: 3),
                      Container(width: 16, height: 48, color: const Color(0xFFE2EFE9)),
                    ],
                  ),
                ),
                // Pedestal
                Positioned(
                  bottom: 8,
                  child: Container(
                    width: 120,
                    height: 20,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4EBE4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                // Green Shield
                Positioned(
                  top: 10,
                  child: Container(
                    width: 64,
                    height: 74,
                    decoration: BoxDecoration(
                      color: AppColors.primaryMedium,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(32),
                        bottom: Radius.circular(24),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryMedium.withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(Icons.person, color: Colors.white, size: 36),
                    ),
                  ),
                ),
                // Car or Tool in foreground
                Positioned(
                  bottom: 12,
                  left: 8,
                  child: Icon(
                    isDriver ? Icons.directions_car_filled_rounded : Icons.handyman_rounded,
                    color: const Color(0xFF4B5563),
                    size: 34,
                  ),
                ),
                // Magnifying glass
                Positioned(
                  bottom: 16,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: AppColors.primaryMedium,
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

  Widget _buildUnderReviewCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Color(0xFFE8F5F1),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(Icons.access_time_rounded, color: AppColors.primaryMedium, size: 24),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Under Review',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Estimated time: 24–48 hours',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryMedium,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          _buildHorizontalStepper(),
          const SizedBox(height: 18),
          const Divider(color: Color(0xFFF3F4F6), height: 1),
          const SizedBox(height: 14),
          const Text(
            'What happens next?',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          _buildChecklistItem(
            icon: Icons.find_in_page_outlined,
            title: 'Document Verification',
            subtitle: 'Our team is verifying your documents and information.',
            isComplete: _docVerified,
            isInProgress: false,
          ),
          const SizedBox(height: 14),
          _buildChecklistItem(
            icon: Icons.person_outline_rounded,
            title: 'Background Check',
            subtitle: "We'll run a quick background verification to ensure trust and safety.",
            isComplete: _bgCheckDone,
            isInProgress: _bgCheckInProgress,
          ),
          const SizedBox(height: 14),
          _buildChecklistItem(
            icon: Icons.verified_user_outlined,
            title: 'Account Approval',
            subtitle: 'Once approved, you can start receiving jobs and earning.',
            isComplete: _accountApprovalDone,
            isInProgress: _accountApprovalInProgress,
          ),
        ],
      ),
    );
  }

  Widget _buildHorizontalStepper() {
    return Column(
      children: [
        Row(
          children: [
            _buildStepCircle(stepNum: 1, isCompleted: true, isActive: false),
            Expanded(child: _buildConnectingLine(isPassed: true)),
            _buildStepCircle(
              stepNum: 2,
              isCompleted: _activeStep > 2,
              isActive: _activeStep == 2,
            ),
            Expanded(child: _buildConnectingLine(isPassed: _activeStep >= 3)),
            _buildStepCircle(
              stepNum: 3,
              isCompleted: _activeStep > 3,
              isActive: _activeStep == 3,
            ),
            Expanded(child: _buildConnectingLine(isPassed: _activeStep >= 4)),
            _buildStepCircle(
              stepNum: 4,
              isCompleted: _activeStep >= 4,
              isActive: false,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _buildStepLabel(
                title: 'Submitted',
                subtitle: 'Today, 10:30 AM',
                isHighlight: true,
              ),
            ),
            Expanded(
              child: _buildStepLabel(
                title: 'Under Review',
                subtitle: '',
                isHighlight: _activeStep >= 2,
              ),
            ),
            Expanded(
              child: _buildStepLabel(
                title: 'Verification\nIn Progress',
                subtitle: '',
                isHighlight: _activeStep >= 3,
              ),
            ),
            Expanded(
              child: _buildStepLabel(
                title: _activeStep >= 4 ? 'Approved' : 'Approval\nPending',
                subtitle: '',
                isHighlight: _activeStep >= 4,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStepCircle({
    required int stepNum,
    required bool isCompleted,
    required bool isActive,
  }) {
    if (isCompleted) {
      return Container(
        width: 26,
        height: 26,
        decoration: const BoxDecoration(
          color: AppColors.primaryMedium,
          shape: BoxShape.circle,
        ),
        child: const Center(
          child: Icon(Icons.check, size: 16, color: Colors.white),
        ),
      );
    }

    if (isActive) {
      return Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: AppColors.primaryMedium,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryMedium.withValues(alpha: 0.35),
              blurRadius: 6,
            ),
          ],
        ),
        child: Center(
          child: Text(
            '$stepNum',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    }

    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFD1D5DB)),
      ),
      child: Center(
        child: Text(
          '$stepNum',
          style: const TextStyle(
            color: Color(0xFF9CA3AF),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildConnectingLine({required bool isPassed}) {
    return Container(
      height: 2.5,
      color: isPassed ? AppColors.primaryMedium : const Color(0xFFE5E7EB),
    );
  }

  Widget _buildStepLabel({
    required String title,
    required String subtitle,
    required bool isHighlight,
  }) {
    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: isHighlight ? FontWeight.bold : FontWeight.w500,
            color: isHighlight ? AppColors.primaryMedium : const Color(0xFF6B7280),
            height: 1.2,
          ),
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 9.5,
              color: AppColors.primaryMedium,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildChecklistItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isComplete,
    required bool isInProgress,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: const BoxDecoration(
            color: Color(0xFFE8F5F1),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Icon(icon, color: AppColors.primaryMedium, size: 20),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        _buildStatusIndicator(isComplete: isComplete, isInProgress: isInProgress),
      ],
    );
  }

  Widget _buildStatusIndicator({
    required bool isComplete,
    required bool isInProgress,
  }) {
    if (isComplete) {
      return Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF10B981), width: 1.8),
        ),
        child: const Center(
          child: Icon(Icons.check, size: 15, color: Color(0xFF10B981)),
        ),
      );
    }

    if (isInProgress) {
      return const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          color: AppColors.primaryMedium,
        ),
      );
    }

    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFD1D5DB), width: 1.5),
      ),
      child: const Center(
        child: Icon(Icons.access_time_rounded, size: 13, color: Color(0xFF9CA3AF)),
      ),
    );
  }

  Widget _buildNeedHelpCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: Color(0xFFE8F5F1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.headset_mic_outlined, color: AppColors.primaryMedium, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Need Help?',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Our support team is here for you.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF0D5341)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(0, 34),
            ),
            child: const Text(
              'CONTACT SUPPORT',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0D5341),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPromoUnlockCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF003328), Color(0xFF054436)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(Icons.emoji_events_rounded, color: Color(0xFF6EE7B7), size: 30),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Complete verification and',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'unlock unlimited opportunities.',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF6EE7B7),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildPromoBadge(Icons.work_outline_rounded, 'Get More Jobs'),
              _buildPromoBadge(Icons.star_outline_rounded, 'Build Reputation'),
              _buildPromoBadge(Icons.account_balance_wallet_outlined, 'Earn More'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPromoBadge(IconData icon, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
