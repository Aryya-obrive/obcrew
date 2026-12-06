import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/widgets/obcrew_loading_view.dart';
import '../../domain/entities/partner_type.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/profile_provider.dart';
import '../app_onboarding/app_onboarding_screen.dart';
import '../auth/login_screen.dart';
import '../home/main_shell_screen.dart';
import '../onboarding_kyc/choose_partner_type_screen.dart';
import '../onboarding_kyc/verification_in_progress_screen.dart';
import '../onboarding_kyc/verify_documents_screen.dart';

/// OBCREW Splash Screen matching the brand design with:
/// - Background: assets/images/splash_screen.jpg
/// - Center Logo: assets/images/obcrew_logo.png
/// - Brand Name: OBCREW
/// - Bottom Taglines: DRIVE. FIX. MOVE / Powered by AI/AR
///
/// Features persistent session restoration:
/// Automatically checks for saved credentials and active partner profile,
/// routing directly to the appropriate dashboard without forcing re-login.
class SplashScreen extends ConsumerStatefulWidget {
  final Duration duration;
  final Widget? nextScreen;

  const SplashScreen({
    super.key,
    this.duration = const Duration(milliseconds: 2500),
    this.nextScreen,
  });

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  Timer? _timer;
  bool _hasNavigated = false;
  bool _isWaitingForDestination = false;
  Future<Widget>? _destinationFuture;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );

    _scaleAnimation = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutCubic,
      ),
    );

    _animationController.forward();

    // Concurrently resolve destination while splash animation plays
    _destinationFuture = _resolveDestination();

    _timer = Timer(widget.duration, _onTimerComplete);
  }

  Future<void> _onTimerComplete() async {
    if (!mounted || _hasNavigated) return;
    setState(() => _isWaitingForDestination = true);
    final destination = await (_destinationFuture ?? _resolveDestination());
    _navigateToDestination(destination);
  }

  Future<void> _onUserTapSkip() async {
    if (!mounted || _hasNavigated) return;
    _timer?.cancel();
    setState(() => _isWaitingForDestination = true);
    final destination = await (_destinationFuture ?? _resolveDestination());
    _navigateToDestination(destination);
  }

  void _navigateToDestination(Widget destination) {
    if (!mounted || _hasNavigated) return;
    _hasNavigated = true;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  Future<Widget> _resolveDestination() async {
    if (widget.nextScreen != null) {
      return widget.nextScreen!;
    }

    try {
      final authState =
          await ref.read(authNotifierProvider.notifier).restoreSession();
      final prefs = await SharedPreferences.getInstance();

      final hasSeenIntro = prefs.getBool('obcrew_has_seen_onboarding') ?? false;

      if (!authState.isAuthenticated || authState.user == null) {
        return hasSeenIntro
            ? const LoginScreen()
            : const AppOnboardingScreen();
      }

      final user = authState.user!;
      final cleanUserPhone = user.phoneNumber.replaceAll(RegExp(r'\D'), '');
      final last10Phone = cleanUserPhone.length > 10
          ? cleanUserPhone.substring(cleanUserPhone.length - 10)
          : cleanUserPhone;

      final rawCurrent = prefs.getString('obcrew_current_login_phone') ??
          (last10Phone.isNotEmpty
              ? last10Phone
              : (prefs.getString('obcrew_saved_phone') ?? ''));
      final rawCurrentDigits = rawCurrent.replaceAll(RegExp(r'\D'), '');
      final currentPhone = rawCurrentDigits.length > 10
          ? rawCurrentDigits.substring(rawCurrentDigits.length - 10)
          : (rawCurrentDigits.isNotEmpty ? rawCurrentDigits : last10Phone);

      final roleStr = user.role.trim().isNotEmpty
          ? user.role.trim()
          : (prefs.getString('obcrew_role_$currentPhone')?.trim() ?? 'DRIVER');

      final partnerType = roleStr.toUpperCase() == 'MECHANIC'
          ? PartnerType.mechanic
          : PartnerType.driver;

      final hasCloudName = user.firstName.trim().isNotEmpty &&
          user.firstName.trim().toLowerCase() != 'user';

      String partnerName = '';
      if (hasCloudName) {
        partnerName = user.fullName.trim();
      } else {
        final savedLocalName = prefs.getString('obcrew_name_$currentPhone') ??
            prefs.getString('obcrew_saved_partner_name');
        if (savedLocalName != null && savedLocalName.trim().isNotEmpty) {
          partnerName = savedLocalName.trim();
        } else {
          partnerName = 'Partner';
        }
      }

      final kycUpper = user.kycStatus.trim().toUpperCase();

      // 1. Fully verified partner -> Navigate straight to Dashboard (admin-verified only)
      final isKycVerified = kycUpper == 'VERIFIED' || kycUpper == 'APPROVED';

      if (isKycVerified) {
        final emailStr = user.email?.trim();
        final cityStr = user.city?.trim();

        final phoneKeysToClean = {
          currentPhone,
          last10Phone,
          cleanUserPhone,
          if (currentPhone.isNotEmpty) '91$currentPhone',
          if (currentPhone.isNotEmpty) '+$currentPhone',
          if (currentPhone.isNotEmpty) '+91$currentPhone',
        };

        for (final k in phoneKeysToClean) {
          if (k.isNotEmpty) {
            await prefs.setBool('obcrew_onboarding_completed_$k', true);
            await prefs.remove('obcrew_at_verify_documents_$k');
            await prefs.remove('obcrew_kyc_under_review_$k');
            await prefs.setString('obcrew_name_$k', partnerName);
            await prefs.setString('obcrew_role_$k', roleStr);
            if (cityStr != null && cityStr.isNotEmpty) {
              await prefs.setString('obcrew_city_$k', cityStr);
            }
            if (emailStr != null && emailStr.isNotEmpty) {
              await prefs.setString('obcrew_email_$k', emailStr);
            }
          }
        }
        await prefs.setString('obcrew_current_login_phone', currentPhone);
        await prefs.setString('obcrew_saved_partner_name', partnerName);
        await prefs.setBool('obcrew_has_seen_onboarding', true);

        // Update active providers
        if (currentPhone.isNotEmpty) {
          ref.read(profileProvider.notifier).setPhoneNumber(currentPhone);
        }
        ref.read(profileProvider.notifier).setPartnerName(partnerName);
        if (emailStr != null && emailStr.isNotEmpty) {
          ref.read(profileProvider.notifier).setEmail(emailStr);
        }
        ref.read(dashboardProvider.notifier).setPartner(
              name: partnerName,
              type: partnerType,
            );

        return MainShellScreen(
          partnerType: partnerType,
          partnerName: partnerName,
        );
      }

      // 2. Documents submitted and verification is in progress / under review
      final isKycUnderReview = kycUpper == 'PENDING' ||
          kycUpper == 'UNDER_REVIEW' ||
          kycUpper == 'IN_PROGRESS' ||
          (currentPhone.isNotEmpty &&
              (prefs.getBool('obcrew_kyc_under_review_$currentPhone') ?? false));

      if (isKycUnderReview) {
        return VerificationInProgressScreen(
          partnerType: partnerType,
          partnerName: partnerName,
        );
      }

      // 3. Reached document verification step or needs re-upload after rejection
      final isAtDocumentVerification = kycUpper == 'DOCUMENTS_PENDING' ||
          kycUpper == 'REJECTED' ||
          kycUpper == 'ACTION_REQUIRED' ||
          (currentPhone.isNotEmpty &&
              (prefs.getBool('obcrew_at_verify_documents_$currentPhone') ?? false));

      if (isAtDocumentVerification) {
        return VerifyDocumentsScreen(
          partnerType: partnerType,
          partnerName: partnerName,
        );
      }

      // 4. Authenticated user with incomplete/unrecognized KYC state (e.g. DRAFT):
      // Keep the valid session intact and resume onboarding instead of logging out.
      return const ChoosePartnerTypeScreen();
    } catch (e) {
      debugPrint('SplashScreen session resolution error: $e');
      return const LoginScreen();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _onUserTapSkip,
          child: _isWaitingForDestination
              ? const ObCrewLoadingView()
              : Stack(
            fit: StackFit.expand,
            children: [
              // Full-screen background artwork with teal/mint waves
              Image.asset(
                'assets/images/splash_screen.jpg',
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: const Color(0xFFD3E8E8),
                  );
                },
              ),

              // Middle Icon & Brand Name (True Center)
              Center(
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: ScaleTransition(
                    scale: _scaleAnimation,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/app logo/obcrew logo (2).png',
                          width: 118,
                          height: 118,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return Image.asset(
                              'assets/images/obcrew_main_app_icon.png',
                              width: 118,
                              height: 118,
                              fit: BoxFit.contain,
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'OBCREW',
                          style: TextStyle(
                            fontFamily: 'Microgramma',
                            color: Color(0xFF1A817F),
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom Slogan & Subtitle
              Positioned(
                left: 20,
                right: 20,
                bottom: 48,
                child: SafeArea(
                  top: false,
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'DRIVE. FIX. MOVE',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Microgramma',
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.6,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Powered by AI/AR',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Michroma',
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
