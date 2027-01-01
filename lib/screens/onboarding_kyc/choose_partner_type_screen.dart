import 'package:flutter/material.dart';
import 'package:obcrew_app/core/widgets/liquid_glass_bottom_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/obcrew_pressable.dart';
import '../../core/widgets/onboarding_kyc_header.dart';
import '../../core/widgets/partner_icons.dart';
import '../../domain/entities/partner_type.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/partner_selection_provider.dart';
import '../../providers/profile_provider.dart';
import '../auth/login_screen.dart';
import '../auth/widgets/whatsapp_otp_bottom_sheet.dart';
import '../home/main_shell_screen.dart';
import 'partner_profile_details_screen.dart';
import 'verification_in_progress_screen.dart';
import 'verify_documents_screen.dart';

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
            // Bottom City Watermark
            const Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 120,
              child: KycCityWatermark(showCarAndPin: false),
            ),

            // Scrollable Content
            Column(
              children: [
                const SizedBox(height: 8),

                // 4-Step Progress Indicator (Step 1 active)
                const KycStepProgressIndicator(
                  currentStep: 1,
                  totalSteps: 4,
                ),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),

                        // Header with Title & 3D Car Graphic
                        const KycHeaderSection(
                          title: 'Choose Your\nPartner Type',
                          subtitle:
                              'Select the option that best describes you.\nYou can only choose one.',
                        ),

                        const SizedBox(height: 24),

                        // Card 1: I'M A DRIVER
                        _PartnerSelectionCard(
                          title: "I'M A DRIVER",
                          subtitle: 'Provide professional\ndriver services',
                          tagsText:
                              'One Way - Round Trip - Hourly,\nDaily - Outstation - Event - Corporate',
                          avatarBadge: const DriverAvatarBadge(size: 60),
                          isSelected: selectedType == PartnerType.driver,
                          onTap: () {
                            ref
                                .read(partnerSelectionProvider.notifier)
                                .select(PartnerType.driver);
                          },
                        ),

                        const SizedBox(height: 16),

                        // Card 2: I'M A MECHANIC
                        _PartnerSelectionCard(
                          title: "I'M A MECHANIC",
                          subtitle: 'Provide professional\ncar repair services',
                          tagsText:
                              'General Service - Breakdown - Diagnostics,\nRepairs AC Service - Tyre Battery & More',
                          avatarBadge: const MechanicAvatarBadge(size: 60),
                          isSelected: selectedType == PartnerType.mechanic,
                          onTap: () {
                            ref
                                .read(partnerSelectionProvider.notifier)
                                .select(PartnerType.mechanic);
                          },
                        ),

                        const SizedBox(height: 20),

                        // Caution Notice Banner ("You can't change this later.")
                        _buildCautionBanner(),

                        // Continue Button (appears when a partner type is chosen)
                        if (selectedType != null) ...[
                          const SizedBox(height: 20),
                          Container(
                            width: double.infinity,
                            height: 54,
                            decoration: BoxDecoration(
                              color: const Color(0xFF2A2720),
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF2A2720)
                                      .withValues(alpha: 0.24),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => _onPartnerSelected(context, ref, selectedType),
                                child: const Center(
                                  child: Text(
                                    'Continue',
                                    style: TextStyle(
                                      fontFamily: 'HelveticaNeue',
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],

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

  bool _isRoleConflictError(String? message) {
    if (message == null || message.isEmpty) return false;
    return message.contains('registered as a') ||
        message.contains('different role');
  }

  String _roleConflictMessageForExisting(
    String existingRole, {
    bool isMobile = false,
  }) {
    final normalizedExisting = existingRole.trim().toUpperCase();
    final existingLabel = normalizedExisting == 'MECHANIC'
        ? 'Mechanic Partner'
        : 'Driver Partner';
    final correctCard = normalizedExisting == 'MECHANIC'
        ? "I'M A MECHANIC"
        : "I'M A DRIVER";
    final subject = isMobile ? 'This mobile number' : 'This account';
    return '$subject is already registered as a $existingLabel. Please select "$correctCard" to continue.';
  }

  Future<void> _onPartnerSelected(
      BuildContext context, WidgetRef ref, PartnerType type) async {
    final serviceType = type == PartnerType.mechanic ? 'MECHANIC' : 'DRIVER';

    final prefs = await SharedPreferences.getInstance();
    final phone = prefs.getString('obcrew_current_login_phone') ??
        prefs.getString('obcrew_saved_phone') ??
        '';
    final authState = ref.read(authNotifierProvider);

    // If user signed in via Firebase (Google / Email) and we held the token
    // until role selection, exchange token + selected role together now.
    if (authState.hasPendingFirebaseToken) {
      if (!context.mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
          child: CircularProgressIndicator(
            color: Color(0xFF2A2720),
          ),
        ),
      );

      final ok = await ref
          .read(authNotifierProvider.notifier)
          .completeFirebaseLoginWithRole(role: serviceType);

      if (!context.mounted) return;
      Navigator.pop(context); // Dismiss loading dialog

      if (!ok) {
        final errorMsg = ref.read(authNotifierProvider).errorMessage ??
            'Sign-in failed. Please try again.';
        if (errorMsg.contains('registered as a') ||
            errorMsg.contains('different role')) {
          _showRoleConflictDialog(context, ref, type, errorMsg);
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }

      await ref
          .read(authNotifierProvider.notifier)
          .initCrewProfile(serviceType: serviceType);

      final signedInUser = ref.read(authNotifierProvider).user;
      final signedRole = signedInUser?.role.trim().toUpperCase() ?? '';
      if ((signedRole == 'DRIVER' || signedRole == 'MECHANIC') &&
          signedRole != serviceType &&
          ((signedInUser!.firstName.trim().isNotEmpty &&
                  signedInUser.firstName.trim().toLowerCase() != 'user') ||
              (signedInUser.kycStatus.trim().isNotEmpty &&
                  signedInUser.kycStatus.trim().toUpperCase() != 'DRAFT') ||
              signedRole == 'MECHANIC')) {
        await ref.read(authNotifierProvider.notifier).logout();
        if (!context.mounted) return;
        _showRoleConflictDialog(
          context,
          ref,
          type,
          _roleConflictMessageForExisting(signedRole),
        );
        return;
      }

      final initOk = await ref
          .read(authNotifierProvider.notifier)
          .initCrewProfile(serviceType: serviceType);
      if (!initOk) {
        final initErr = ref.read(authNotifierProvider).errorMessage;
        if (_isRoleConflictError(initErr)) {
          await ref.read(authNotifierProvider.notifier).logout();
          if (!context.mounted) return;
          _showRoleConflictDialog(context, ref, type, initErr!);
          return;
        }
      }

      final liveCrew =
          await ref.read(authNotifierProvider.notifier).getCrewProfile();
      final resolvedUser = liveCrew ?? ref.read(authNotifierProvider).user;
      final resolvedRole = resolvedUser?.role.trim().toUpperCase() ?? '';
      final effectiveType = resolvedRole == 'MECHANIC'
          ? PartnerType.mechanic
          : (resolvedRole == 'DRIVER' ? PartnerType.driver : type);
      final userPhone =
          resolvedUser?.phoneNumber.replaceAll(RegExp(r'\D'), '') ?? phone;
      if (userPhone.isNotEmpty) {
        await prefs.setString(
          'obcrew_role_$userPhone',
          effectiveType == PartnerType.mechanic ? 'MECHANIC' : 'DRIVER',
        );
      }

      if (!context.mounted) return;

      final kycUpper = resolvedUser?.kycStatus.trim().toUpperCase() ?? '';
      final hasCloudName = resolvedUser != null &&
          resolvedUser.firstName.trim().isNotEmpty &&
          resolvedUser.firstName.trim().toLowerCase() != 'user';
      final isKycVerified =
          kycUpper == 'VERIFIED' || kycUpper == 'APPROVED';
      final isKycUnderReview = kycUpper == 'PENDING' ||
          kycUpper == 'UNDER_REVIEW' ||
          kycUpper == 'IN_PROGRESS';
      final isAtDocVerification = kycUpper == 'DOCUMENTS_PENDING' ||
          kycUpper == 'REJECTED' ||
          kycUpper == 'ACTION_REQUIRED';

      if (isKycVerified || isKycUnderReview || isAtDocVerification) {
        final partnerName = resolvedUser?.fullName.trim().isNotEmpty == true
            ? resolvedUser!.fullName.trim()
            : 'Partner';
        ref.read(profileProvider.notifier).setPartnerName(partnerName);
        if (resolvedUser?.email?.trim().isNotEmpty == true) {
          ref.read(profileProvider.notifier).setEmail(resolvedUser!.email!.trim());
        }
        ref.read(dashboardProvider.notifier).setPartner(
              name: partnerName,
              type: effectiveType,
            );

        Widget destination;
        if (isKycVerified) {
          destination = MainShellScreen(
            partnerType: effectiveType,
            partnerName: partnerName,
          );
        } else if (isKycUnderReview) {
          destination = VerificationInProgressScreen(
            partnerType: effectiveType,
            partnerName: partnerName,
          );
        } else {
          destination = VerifyDocumentsScreen(
            partnerType: effectiveType,
            partnerName: partnerName,
          );
        }

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => destination),
          (route) => false,
        );
        return;
      }

      if (hasCloudName) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PartnerProfileDetailsScreen(
              partnerType: effectiveType,
            ),
          ),
        );
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PartnerProfileDetailsScreen(partnerType: effectiveType),
        ),
      );
      return;
    }

    // Only reuse an already-authenticated session if it matches the phone
    // entered on LoginScreen (never reuse stale or mismatched phone sessions).
    bool samePhone(String a, String b) {
      final da = a.replaceAll(RegExp(r'\D'), '');
      final db = b.replaceAll(RegExp(r'\D'), '');
      if (da.isEmpty || db.isEmpty) return false;
      final la = da.length > 10 ? da.substring(da.length - 10) : da;
      final lb = db.length > 10 ? db.substring(db.length - 10) : db;
      return la == lb;
    }

    if (authState.isAuthenticated &&
        authState.user != null &&
        samePhone(authState.user!.phoneNumber, phone)) {
      final serverUser =
          await ref.read(authNotifierProvider.notifier).getCrewProfile() ??
              authState.user!;
      final existingRole = serverUser.role.trim().toUpperCase();
      final hasCloudName = serverUser.firstName.trim().isNotEmpty &&
          serverUser.firstName.trim().toLowerCase() != 'user';
      final hasAdvancedKyc = serverUser.kycStatus.trim().isNotEmpty &&
          serverUser.kycStatus.trim().toUpperCase() != 'DRAFT';

      if ((existingRole == 'DRIVER' || existingRole == 'MECHANIC') &&
          existingRole != serviceType &&
          (hasCloudName || hasAdvancedKyc || existingRole == 'MECHANIC')) {
        if (!context.mounted) return;
        _showRoleConflictDialog(
          context,
          ref,
          type,
          _roleConflictMessageForExisting(existingRole),
        );
        return;
      }

      final initOk = await ref
          .read(authNotifierProvider.notifier)
          .initCrewProfile(serviceType: serviceType);
      if (!initOk) {
        final initErr = ref.read(authNotifierProvider).errorMessage;
        if (_isRoleConflictError(initErr)) {
          if (!context.mounted) return;
          _showRoleConflictDialog(context, ref, type, initErr!);
          return;
        }
      }

      final postCrew =
          await ref.read(authNotifierProvider.notifier).getCrewProfile() ??
              serverUser;
      final postKyc = postCrew.kycStatus.trim().toUpperCase();
      final resolvedRole = postCrew.role.trim().toUpperCase();
      final effectiveType = resolvedRole == 'MECHANIC'
          ? PartnerType.mechanic
          : (resolvedRole == 'DRIVER' ? PartnerType.driver : type);

      if (phone.isNotEmpty) {
        await prefs.setString(
          'obcrew_role_$phone',
          effectiveType == PartnerType.mechanic ? 'MECHANIC' : 'DRIVER',
        );
      }
      if (!context.mounted) return;

      final partnerName = postCrew.fullName.trim().isNotEmpty
          ? postCrew.fullName.trim()
          : 'Partner';
      if (postKyc == 'VERIFIED' || postKyc == 'APPROVED') {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => MainShellScreen(
              partnerType: effectiveType,
              partnerName: partnerName,
            ),
          ),
          (route) => false,
        );
        return;
      }
      if (postKyc == 'PENDING' ||
          postKyc == 'UNDER_REVIEW' ||
          postKyc == 'IN_PROGRESS') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => VerificationInProgressScreen(
              partnerType: effectiveType,
              partnerName: partnerName,
            ),
          ),
        );
        return;
      }
      if (postKyc == 'DOCUMENTS_PENDING' ||
          postKyc == 'REJECTED' ||
          postKyc == 'ACTION_REQUIRED') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => VerifyDocumentsScreen(
              partnerType: effectiveType,
              partnerName: partnerName,
            ),
          ),
        );
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              PartnerProfileDetailsScreen(partnerType: effectiveType),
        ),
      );
      return;
    }

    if (phone.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please verify your mobile number or email before registering.'),
          backgroundColor: Color(0xFFD94B45),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
      return;
    }

    if (!context.mounted) return;

    // Show loading dialog while sending WhatsApp OTP
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF2A2720),
        ),
      ),
    );

    final sent = await ref.read(authNotifierProvider.notifier).sendWhatsAppOtp(
          phone: phone,
          role: serviceType,
        );

    if (!context.mounted) return;
    Navigator.pop(context); // Dismiss loading dialog

    if (!sent) {
      final authState = ref.read(authNotifierProvider);
      final errorMsg = authState.errorMessage ?? 'Failed to send WhatsApp OTP.';

      // Check if 403 role conflict
      if (errorMsg.contains('registered as a') || errorMsg.contains('different role')) {
        _showRoleConflictDialog(context, ref, type, errorMsg);
        return;
      }

      // Show error dialog with option to retry or use dev fallback
      _showOtpErrorOrFallbackDialog(
        context: context,
        ref: ref,
        phone: phone,
        serviceType: serviceType,
        type: type,
        errorMsg: errorMsg,
      );
      return;
    }

    // WhatsApp OTP successfully dispatched! Open verification bottom sheet
    if (!context.mounted) return;
    await _openOtpVerificationSheet(
      context: context,
      ref: ref,
      phone: phone,
      serviceType: serviceType,
      type: type,
    );
  }

  Future<void> _openOtpVerificationSheet({
    required BuildContext context,
    required WidgetRef ref,
    required String phone,
    required String serviceType,
    required PartnerType type,
    bool startInSmsMode = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (!context.mounted) return;
    await showLiquidGlassBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => WhatsAppOtpBottomSheet(
        phoneNumber: phone,
        role: serviceType,
        startInSmsMode: startInSmsMode,
        onRoleConflict: (msg) {
          if (context.mounted) {
            _showRoleConflictDialog(context, ref, type, msg);
          }
        },
        onVerified: (authUser) async {
          Navigator.pop(sheetCtx); // Close OTP sheet

          // Check if the returned user already belongs to the opposite role.
          final hasCloudName = authUser.firstName.trim().isNotEmpty &&
              authUser.firstName.trim().toLowerCase() != 'user';
          final hasAdvancedKyc = authUser.kycStatus.trim().isNotEmpty &&
              authUser.kycStatus.trim().toUpperCase() != 'DRAFT';
          final userRoleUpper = authUser.role.trim().toUpperCase();

          if ((userRoleUpper == 'DRIVER' || userRoleUpper == 'MECHANIC') &&
              userRoleUpper != serviceType &&
              (hasCloudName ||
                  hasAdvancedKyc ||
                  userRoleUpper == 'MECHANIC')) {
            await ref.read(authNotifierProvider.notifier).logout();
            if (!context.mounted) return;
            _showRoleConflictDialog(
              context,
              ref,
              type,
              _roleConflictMessageForExisting(userRoleUpper, isMobile: true),
            );
            return;
          }

          // Initialize crew profile role on backend and enforce role consistency.
          final initOk = await ref
              .read(authNotifierProvider.notifier)
              .initCrewProfile(serviceType: serviceType);
          if (!initOk) {
            final initErr = ref.read(authNotifierProvider).errorMessage;
            if (_isRoleConflictError(initErr)) {
              await ref.read(authNotifierProvider.notifier).logout();
              if (!context.mounted) return;
              _showRoleConflictDialog(context, ref, type, initErr!);
              return;
            }
          }

          final liveCrew =
              await ref.read(authNotifierProvider.notifier).getCrewProfile();
          final resolvedUser =
              liveCrew ?? ref.read(authNotifierProvider).user ?? authUser;
          final resolvedRole = resolvedUser.role.trim().toUpperCase();
          if ((resolvedRole == 'DRIVER' || resolvedRole == 'MECHANIC') &&
              resolvedRole != serviceType &&
              (hasCloudName ||
                  hasAdvancedKyc ||
                  resolvedRole == 'MECHANIC')) {
            await ref.read(authNotifierProvider.notifier).logout();
            if (!context.mounted) return;
            _showRoleConflictDialog(
              context,
              ref,
              type,
              _roleConflictMessageForExisting(resolvedRole, isMobile: true),
            );
            return;
          }

          final effectiveType = resolvedRole == 'MECHANIC'
              ? PartnerType.mechanic
              : (resolvedRole == 'DRIVER' ? PartnerType.driver : type);

          await prefs.setString(
            'obcrew_role_$phone',
            effectiveType == PartnerType.mechanic ? 'MECHANIC' : 'DRIVER',
          );

          if (!context.mounted) return;

          final kycUpper = resolvedUser.kycStatus.trim().toUpperCase();
          final partnerName = resolvedUser.fullName.trim().isNotEmpty
              ? resolvedUser.fullName.trim()
              : 'Partner';

          if (kycUpper == 'VERIFIED' || kycUpper == 'APPROVED') {
            ref.read(profileProvider.notifier).setPartnerName(partnerName);
            ref.read(dashboardProvider.notifier).setPartner(
                  name: partnerName,
                  type: effectiveType,
                );
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (context) => MainShellScreen(
                  partnerType: effectiveType,
                  partnerName: partnerName,
                ),
              ),
              (route) => false,
            );
            return;
          }

          if (kycUpper == 'PENDING' ||
              kycUpper == 'UNDER_REVIEW' ||
              kycUpper == 'IN_PROGRESS') {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (context) => VerificationInProgressScreen(
                  partnerType: effectiveType,
                  partnerName: partnerName,
                ),
              ),
              (route) => false,
            );
            return;
          }

          if (kycUpper == 'DOCUMENTS_PENDING' ||
              kycUpper == 'REJECTED' ||
              kycUpper == 'ACTION_REQUIRED') {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (context) => VerifyDocumentsScreen(
                  partnerType: effectiveType,
                  partnerName: partnerName,
                ),
              ),
              (route) => false,
            );
            return;
          }

          // New or DRAFT partner: advance strictly to Step 2 (Profile Details -> Docs -> Verification)
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  PartnerProfileDetailsScreen(partnerType: effectiveType),
            ),
          );
        },
      ),
    );
  }

  void _showOtpErrorOrFallbackDialog({
    required BuildContext context,
    required WidgetRef ref,
    required String phone,
    required String serviceType,
    required PartnerType type,
    required String errorMsg,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFE99A35), size: 24),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'WhatsApp OTP Notice',
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2A2720),
                ),
              ),
            ),
          ],
        ),
        content: Text(
          '$errorMsg\n\nPlease check your connection and tap Retry to request a new OTP.',
          style: const TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 12,
            color: Color(0xFF263431),
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 12, color: Color(0xFF78857F)),
            ),
          ),
          OutlinedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _openOtpVerificationSheet(
                context: context,
                ref: ref,
                phone: phone,
                serviceType: serviceType,
                type: type,
                startInSmsMode: true,
              );
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF2A2720),
              side: const BorderSide(color: Color(0xFF2A2720)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            child: const Text(
              'Use SMS OTP',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _onPartnerSelected(context, ref, type);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD5E24A),
              foregroundColor: const Color(0xFF2A2720),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            child: const Text(
              'Retry',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2A2720),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showRoleConflictDialog(
    BuildContext context,
    WidgetRef ref,
    PartnerType currentSelection,
    String message,
  ) {
    final alternateType = currentSelection == PartnerType.driver
        ? PartnerType.mechanic
        : PartnerType.driver;
    final alternateLabel = alternateType == PartnerType.mechanic
        ? 'Switch to Mechanic'
        : 'Switch to Driver';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Row(
          children: [
            Icon(Icons.info_outline_rounded, color: Color(0xFF2A2720), size: 24),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Different Role Registered',
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2A2720),
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 12.5,
            color: Color(0xFF263431),
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 12,
                color: Color(0xFF78857F),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(partnerSelectionProvider.notifier).select(alternateType);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD5E24A),
              foregroundColor: const Color(0xFF2A2720),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            child: Text(
              alternateLabel,
              style: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2A2720),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Pill Banner: "You can't change this later."
  Widget _buildCautionBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: AppColors.claymorphicDecoration(radius: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: const BoxDecoration(
              color: Color(0xFF23865A),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: Colors.white,
              size: 14,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "You can't change this later.",
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Choose carefully to get the best experience.',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF78857F),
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

/// Redesigned Partner Selection Card matching the exact reference layout
class _PartnerSelectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String tagsText;
  final Widget avatarBadge;
  final bool isSelected;
  final VoidCallback onTap;

  const _PartnerSelectionCard({
    required this.title,
    required this.subtitle,
    required this.tagsText,
    required this.avatarBadge,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ObcrewPressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(18),
        decoration: AppColors.frostedDecoration(
          radius: 22,
          selected: isSelected,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Avatar + Title & Subtitle
            Row(
              children: [
                avatarBadge,
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2A2720),
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 13,
                          color: Color(0xFF78857F),
                          height: 1.35,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Tag/Features row with checkmark badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 2),
                  padding: const EdgeInsets.all(3.5),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFFD5E24A)
                        : Colors.transparent,
                    shape: BoxShape.circle,
                    border: isSelected
                        ? Border.all(
                            color: const Color(0xFF2A2720),
                            width: 1.2,
                          )
                        : Border.all(
                            color: const Color(0xFF78857F),
                            width: 1.4,
                          ),
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    color: isSelected
                        ? const Color(0xFF2A2720)
                        : const Color(0xFF78857F),
                    size: 12,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tagsText,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 11.5,
                      color: Color(0xFF78857F),
                      height: 1.45,
                      fontWeight: FontWeight.w400,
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
}
