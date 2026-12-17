import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/widgets/onboarding_kyc_header.dart';
import '../../data/services/crew_socket_service.dart';
import '../../domain/entities/partner_type.dart';
import '../../providers/auth_provider.dart';
import '../../providers/kyc_provider.dart';
import '../home/main_shell_screen.dart';
import 'verify_documents_screen.dart';

class VerificationInProgressScreen extends ConsumerStatefulWidget {
  final PartnerType partnerType;
  final String partnerName;
  final bool enableSimulation;

  const VerificationInProgressScreen({
    super.key,
    this.partnerType = PartnerType.driver,
    this.partnerName = 'Rajesh',
    this.enableSimulation = false,
  });

  @override
  ConsumerState<VerificationInProgressScreen> createState() =>
      _VerificationInProgressScreenState();
}

class _VerificationInProgressScreenState
    extends ConsumerState<VerificationInProgressScreen>
    with WidgetsBindingObserver {
  int _activeStep =
      2; // 1: Submitted, 2: Under Review, 3: In Progress, 4: Approved
  final List<Timer> _timers = [];
  bool _isChecking = false;
  bool _hasRedirected = false;
  String _kycStatus = 'UNDER_REVIEW';
  Timer? _pollingTimer;
  final CrewNotificationSocketService _notificationSocket =
      CrewNotificationSocketService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.enableSimulation) {
      _startSequentialReviewSimulation();
    } else {
      _checkLiveKycStatus();
      _startPeriodicPolling();
      _connectNotificationSocket();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        !widget.enableSimulation &&
        !_hasRedirected) {
      _checkLiveKycStatus();
    }
  }

  Future<void> _connectNotificationSocket() async {
    try {
      final authRepo = ref.read(authRepositoryProvider);
      final token = await authRepo.getSavedAccessToken();
      final userId = ref.read(authNotifierProvider).user?.id.trim() ?? '';
      if (!mounted || token == null || token.isEmpty || userId.isEmpty) return;

      _notificationSocket.connect(
        userId: userId,
        accessToken: token,
        onNewJobOffer: (_) {},
        onAnyNotification: () {
          if (mounted && !_hasRedirected) {
            _checkLiveKycStatus();
          }
        },
      );
    } catch (_) {}
  }

  void _startPeriodicPolling() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted && _activeStep < 4 && !_hasRedirected) {
        _checkLiveKycStatus();
      }
    });
  }

  Future<void> _checkLiveKycStatus({bool showFeedback = false}) async {
    if (_isChecking) return;
    setState(() {
      _isChecking = true;
    });

    try {
      final user =
          await ref.read(authNotifierProvider.notifier).getCrewProfile();
      final kycData = await ref.read(kycRepositoryProvider).getKycProfile();

      final rawStatus =
          (user?.kycStatus ?? kycData?['kycStatus'] ?? _kycStatus)
              .toString()
              .toUpperCase();
      _kycStatus = rawStatus;

      // Also detect per-document rejections even if top-level kycStatus lags.
      final docsList = kycData?['documents'];
      String? firstDocRejectionReason;
      var hasRejectedDoc = false;
      if (docsList is List) {
        for (final doc in docsList) {
          if (doc is Map) {
            final docStatus =
                (doc['status'] ?? doc['reviewStatus'])?.toString().trim().toUpperCase();
            if (docStatus == 'REJECTED' || docStatus == 'ACTION_REQUIRED') {
              hasRejectedDoc = true;
              final docReason = doc['rejectionReason']?.toString().trim();
              if (firstDocRejectionReason == null &&
                  docReason != null &&
                  docReason.isNotEmpty) {
                firstDocRejectionReason = docReason;
              }
            }
          }
        }
      }

      if (!mounted || _hasRedirected) return;

      if (rawStatus == 'APPROVED' || rawStatus == 'VERIFIED') {
        _hasRedirected = true;
        _pollingTimer?.cancel();
        setState(() {
          _activeStep = 4;
          _isChecking = false;
        });
        if (showFeedback) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Account Approved! Opening dashboard...'),
              backgroundColor: Color(0xFF2A2720),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        await Future.delayed(const Duration(milliseconds: 700));
        await _navigateToHomeScreen();
        return;
      } else if (rawStatus == 'REJECTED' ||
          rawStatus == 'ACTION_REQUIRED' ||
          hasRejectedDoc) {
        _hasRedirected = true;
        _pollingTimer?.cancel();
        await ref.read(kycNotifierProvider.notifier).syncFromBackend();
        if (!mounted) return;
        setState(() {
          _isChecking = false;
        });
        final serverReason = kycData?['rejectionReason']?.toString().trim();
        final reason = (serverReason != null && serverReason.isNotEmpty)
            ? serverReason
            : firstDocRejectionReason;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              (reason != null && reason.isNotEmpty)
                  ? 'KYC Rejected: $reason'
                  : 'Some KYC documents were rejected. Please re-upload.',
            ),
            backgroundColor: const Color(0xFFD94B45),
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => VerifyDocumentsScreen(
              partnerType: widget.partnerType,
              partnerName: widget.partnerName,
            ),
          ),
        );
        return;
      } else if (rawStatus == 'IN_PROGRESS') {
        setState(() {
          _activeStep = 3;
          _isChecking = false;
        });
        if (showFeedback) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Status: Background check in progress.'),
              backgroundColor: Color(0xFF2A2720),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } else {
        setState(() {
          _activeStep = 2;
          _isChecking = false;
        });
        if (showFeedback) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Status: Under Review. We\'ll notify you once approved.',
              ),
              backgroundColor: Color(0xFF2A2720),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isChecking = false;
        });
        if (showFeedback) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Unable to reach server. Please check your internet connection.',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  void _startSequentialReviewSimulation() {
    // Stage 1: Document verification already active
    // Stage 2: Background Check advances at 1400ms
    _timers.add(
      Timer(const Duration(milliseconds: 1400), () {
        if (!mounted) return;
        setState(() {
          _activeStep = 3;
        });
      }),
    );

    // Stage 3: Account Approval advances at 2800ms
    _timers.add(
      Timer(const Duration(milliseconds: 2800), () {
        if (!mounted) return;
        setState(() {
          _activeStep = 4;
        });
      }),
    );

    // Stage 4: Smooth auto-redirect to Home Dashboard at 4000ms
    _timers.add(
      Timer(const Duration(milliseconds: 4000), () {
        if (!mounted) return;
        _navigateToHomeScreen();
      }),
    );
  }

  Future<void> _navigateToHomeScreen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(
        'obcrew_onboarding_completed',
      ); // Clear legacy global key
      final currentPhone = prefs.getString('obcrew_current_login_phone') ?? '';

      if (currentPhone.isNotEmpty) {
        await prefs.setBool('obcrew_onboarding_completed_$currentPhone', true);
        await prefs.remove('obcrew_kyc_under_review_$currentPhone');
        await prefs.remove('obcrew_at_verify_documents_$currentPhone');
        await prefs.setString(
          'obcrew_role_$currentPhone',
          widget.partnerType == PartnerType.mechanic ? 'MECHANIC' : 'DRIVER',
        );
        await prefs.setString('obcrew_name_$currentPhone', widget.partnerName);
      }
    } catch (_) {}

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MainShellScreen(
          partnerName: widget.partnerName,
          partnerType: widget.partnerType,
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollingTimer?.cancel();
    _notificationSocket.disconnect();
    for (final timer in _timers) {
      timer.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
      backgroundColor: const Color(0xFFD0DDD4),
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
            SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),

                  // Header with "Welcome to OBCREW 👋", Title & 3D Car Graphic
                  const KycHeaderSection(
                    badgeText: 'Welcome to OBCREW 👋',
                    title: 'Verification\nIn Progress',
                    subtitle:
                        "Your account is under review.\nWe'll notify you once it's approved.",
                  ),

                  const SizedBox(height: 24),

                  // Main Status Card ("Under Review")
                  _buildMainStatusCard(),

                  const SizedBox(height: 20),

                  // Action Button: Check Review Status
                  _buildActionButtons(),

                  const SizedBox(height: 16),

                  // Support Card ("Need help with a trip? Contact Support")
                  _buildContactSupportCard(),

                  const SizedBox(height: 36),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        // Check Review Status Button
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed:
                _isChecking ? null : () => _checkLiveKycStatus(showFeedback: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD5E24A),
              foregroundColor: const Color(0xFF2A2720),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isChecking)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF2A2720),
                    ),
                  )
                else
                  const Icon(
                    Icons.refresh_rounded,
                    color: Color(0xFF2A2720),
                    size: 18,
                  ),
                const SizedBox(width: 8),
                Text(
                  _isChecking ? 'Checking Status...' : 'Check Review Status',
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Main Status Card matching the exact reference layout
  Widget _buildMainStatusCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x38839D92), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Clock Badge + "Under Review" & Estimated Time
          Row(
            children: [
              const UnderReviewClockBadge(size: 54),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Under Review',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                        letterSpacing: 0.4,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Estimated time: 24 - 48 hours',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF263431),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Horizontal 4-Stage Mini Stepper
          _buildMiniStepper(),

          const SizedBox(height: 20),

          // Divider Line
          const Divider(color: Color(0xFFE8F3EE), thickness: 1),

          const SizedBox(height: 14),

          // "What happens next?"
          const Text(
            'What happens next?',
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
              letterSpacing: 0.3,
            ),
          ),

          const SizedBox(height: 14),

          // Checklist Step 1: Document Verification
          _buildChecklistItem(
            title: 'Document Verification',
            description:
                'Our team is verifying your documents and information.',
            icon: Icons.fact_check_outlined,
            isComplete: true,
          ),

          const SizedBox(height: 14),

          // Checklist Step 2: Background Check
          _buildChecklistItem(
            title: 'Background Check',
            description: "We'll run a quick background verification to ensure trust and safety.",
            icon: Icons.person,
            isComplete: _activeStep >= 3,
          ),

          const SizedBox(height: 14),

          // Checklist Step 3: Account Approval
          _buildChecklistItem(
            title: 'Account Approval',
            description:
                'Once approved, you can start receiving jobs and earning.',
            icon: Icons.verified_rounded,
            isComplete: _activeStep >= 4,
          ),
        ],
      ),
    );
  }

  // Horizontal 4-Stage Mini Stepper
  Widget _buildMiniStepper() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildMiniStepItem(
          stepNumber: 1,
          line1: 'Submitted',
          line2: 'Today, 10:30 AM',
          isSubtext: true,
          isDone: true,
          isActive: false,
          isFirst: true,
          isLast: false,
        ),
        _buildMiniStepItem(
          stepNumber: 2,
          line1: 'Under Review',
          line2: null,
          isSubtext: false,
          isDone: _activeStep > 2,
          isActive: _activeStep == 2,
          isFirst: false,
          isLast: false,
        ),
        _buildMiniStepItem(
          stepNumber: 3,
          line1: 'Verification',
          line2: 'In Progress',
          isSubtext: false,
          isDone: _activeStep > 3,
          isActive: _activeStep == 3,
          isFirst: false,
          isLast: false,
        ),
        _buildMiniStepItem(
          stepNumber: 4,
          line1: 'Approval',
          line2: 'Pending',
          isSubtext: false,
          isDone: _activeStep > 4,
          isActive: _activeStep == 4,
          isFirst: false,
          isLast: true,
        ),
      ],
    );
  }

  Widget _buildMiniStepItem({
    required int stepNumber,
    required String line1,
    required String? line2,
    required bool isSubtext,
    required bool isDone,
    required bool isActive,
    required bool isFirst,
    required bool isLast,
  }) {
    // Left half-line connects to the previous step (active when _activeStep >= stepNumber)
    final bool leftLineActive = _activeStep >= stepNumber;
    // Right half-line connects to the next step (active when _activeStep >= stepNumber + 1)
    final bool rightLineActive = _activeStep >= (stepNumber + 1);

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header: connecting track behind circular badge
            SizedBox(
              height: 22,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Full-width connecting track behind the badge
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 1.5,
                          color: isFirst
                              ? Colors.transparent
                              : (leftLineActive
                                    ? const Color(0xFF2A2720)
                                    : const Color(0xFFA3B197)),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 1.5,
                          color: isLast
                              ? Colors.transparent
                              : (rightLineActive
                                    ? const Color(0xFF2A2720)
                                    : const Color(0xFFA3B197)),
                        ),
                      ),
                    ],
                  ),
                  // Solid circular step badge
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: (isDone || isActive)
                          ? const Color(0xFF2A2720)
                          : Colors.white,
                      border: Border.all(
                        color: (isDone || isActive)
                            ? const Color(0xFF2A2720)
                            : const Color(0xFFD1D5DB),
                        width: 1.2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: isDone
                        ? const Icon(Icons.check, size: 12, color: Colors.white)
                        : Text(
                            '$stepNumber',
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: isActive
                                  ? Colors.white
                                  : const Color(0xFF78857F),
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            // Line 1: Primary Label (e.g. Submitted, Under Review, Verification, Approval)
            SizedBox(
              height: 13,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.0),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.center,
                  child: Text(
                    line1,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: (isDone || isActive)
                          ? const Color(0xFF2A2720)
                          : const Color(0xFF78857F),
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            // Line 2: Subtitle or Status Suffix (e.g. Today, 10:30 AM, In Progress, Pending)
            SizedBox(
              height: 12,
              child: (line2 != null && line2.isNotEmpty)
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1.0),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.center,
                        child: Text(
                          line2,
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: isSubtext ? 7.5 : 8.5,
                            fontWeight: isSubtext
                                ? FontWeight.w500
                                : FontWeight.w600,
                            color: isSubtext
                                ? const Color(0xFF23865A)
                                : ((isDone || isActive)
                                      ? const Color(0xFF2A2720)
                                      : const Color(0xFF78857F)),
                            letterSpacing: 0.1,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  // Single Checklist Row Item
  Widget _buildChecklistItem({
    required String title,
    required String description,
    required IconData icon,
    required bool isComplete,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Icon in soft mint circular container matching Figma reference
        Container(
          width: 42,
          height: 42,
          decoration: const BoxDecoration(
            color: Color(0xFFE0F4EE),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 22, color: const Color(0xFF2A2720)),
        ),
        const SizedBox(width: 14),
        // Title & Description
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2A2720),
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF78857F),
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // Right Checkmark Icon
        Icon(
          isComplete
              ? Icons.check_circle_outline
              : Icons.radio_button_unchecked,
          size: 22,
          color: isComplete ? const Color(0xFF2A2720) : const Color(0xFFA3B197),
        ),
      ],
    );
  }

  // Support Card at the bottom ("Need help with a trip? Contact Support")
  Widget _buildContactSupportCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0x38839D92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFA3B197), width: 1.0),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Color(0xFFA3B197),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.headset_mic_outlined,
              color: Color(0xFF2A2720),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Need help with a trip?',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Our support team is here to help you.',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF78857F),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text(
                    'Connecting to OBCREW Partner Support...',
                  ),
                  backgroundColor: const Color(0xFF2A2720),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFF8CD8C9), width: 1.0),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
            ),
            child: const Text(
              'Contact Support',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2A2720),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Modern dual-tier clock badge matching the exact Figma reference:
/// - Outer mint circular container (#DDF5EE)
/// - Inner solid dark teal disc (#137D71)
/// - Crisp rounded white clock hands (minute hand at 12:00, hour hand at 4:00) with center pivot
class UnderReviewClockBadge extends StatelessWidget {
  final double size;

  const UnderReviewClockBadge({super.key, this.size = 54});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Color(0xFFD5E24A),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Container(
        width: size * 0.70, // 38px on 54px badge
        height: size * 0.70,
        decoration: const BoxDecoration(
          color: Color(0xFF2A2720),
          shape: BoxShape.circle,
        ),
        child: CustomPaint(painter: _ClockHandsPainter()),
      ),
    );
  }
}

class _ClockHandsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final handPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Minute hand pointing straight up (12:00)
    canvas.drawLine(
      center,
      Offset(center.dx, center.dy - (radius * 0.65)),
      handPaint,
    );

    // Hour hand pointing to ~4:00 (approx 30° below 3:00 horizontal)
    // cos(30°) ≈ 0.866, sin(30°) = 0.5
    final hourLen = radius * 0.52;
    canvas.drawLine(
      center,
      Offset(center.dx + (hourLen * 0.866), center.dy + (hourLen * 0.5)),
      handPaint,
    );

    // Center pivot dot
    final dotPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 1.8, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
