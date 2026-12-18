import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

/// OBCREW Splash Screen matching the brand design (`splash screen new.svg` ->
/// `assets/images/splash_screen_new.png`), responsive across phones & tablets
/// with a smooth entrance and exit transition.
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
  late final Animation<double> _bgFadeAnimation;
  late final Animation<double> _logoFadeAnimation;
  late final Animation<double> _logoScaleAnimation;
  late final Animation<Offset> _logoSlideAnimation;
  late final Animation<double> _taglineFadeAnimation;
  late final Animation<Offset> _taglineSlideAnimation;
  Timer? _timer;
  bool _hasNavigated = false;
  bool _isWaitingForDestination = false;
  Future<Widget>? _destinationFuture;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );

    _bgFadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );

    _logoFadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.12, 0.72, curve: Curves.easeOut),
    );

    _logoScaleAnimation = Tween<double>(begin: 0.84, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.12, 0.78, curve: Curves.easeOutCubic),
      ),
    );

    _logoSlideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.12, 0.78, curve: Curves.easeOutCubic),
      ),
    );

    _taglineFadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.35, 0.95, curve: Curves.easeOut),
    );

    _taglineSlideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.35, 1.0, curve: Curves.easeOutCubic),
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
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeInOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.985, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 650),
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
        backgroundColor: const Color(0xFFF7F9F7),
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _onUserTapSkip,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final viewportRatio =
                  constraints.maxWidth / constraints.maxHeight;
              final isWideOrTablet = viewportRatio > 0.56;
              final logoSize = isWideOrTablet ? 148.0 : 124.0;
              final brandFontSize = isWideOrTablet ? 30.0 : 26.0;
              final titleFontSize = isWideOrTablet ? 22.0 : 19.0;
              final subtitleFontSize = isWideOrTablet ? 16.0 : 14.5;
              final bottomOffset =
                  (constraints.maxHeight * 0.055).clamp(32.0, 56.0);

              return Stack(
                fit: StackFit.expand,
                children: [
                  if (isWideOrTablet)
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.0, 0.72, 1.0],
                          colors: [
                            Color(0xFFF7F9F7),
                            Color(0xFFEAF2EF),
                            Color(0xFFD5E24A),
                          ],
                        ),
                      ),
                    ),

                  // Background artwork (phone full-bleed / tablet centered)
                  FadeTransition(
                    opacity: _bgFadeAnimation,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isWideOrTablet ? 520 : double.infinity,
                        ),
                        child: Image.asset(
                          'assets/images/splash_screen_new.png',
                          fit: isWideOrTablet ? BoxFit.contain : BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: const Color(0xFFF7F9F7),
                            );
                          },
                        ),
                      ),
                    ),
                  ),

                  // Center Logo + OBCREW Wordmark
                  Center(
                    child: FadeTransition(
                      opacity: _logoFadeAnimation,
                      child: SlideTransition(
                        position: _logoSlideAnimation,
                        child: ScaleTransition(
                          scale: _logoScaleAnimation,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset(
                                'assets/app logo/App icon.png',
                                width: logoSize,
                                height: logoSize,
                                fit: BoxFit.contain,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'OBCREW',
                                style: TextStyle(
                                  fontFamily: 'Microgramma',
                                  color: const Color(0xFF2A2720),
                                  fontSize: brandFontSize,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Bottom Taglines (DRIVE. FIX. MOVE / Powered by AI/AR)
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: bottomOffset,
                    child: SafeArea(
                      top: false,
                      child: FadeTransition(
                        opacity: _taglineFadeAnimation,
                        child: SlideTransition(
                          position: _taglineSlideAnimation,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'DRIVE. FIX. MOVE',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Microgramma',
                                  color: Colors.white,
                                  fontSize: titleFontSize,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.4,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Powered by AI/AR',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'HelveticaNeue',
                                  color: Colors.white.withValues(alpha: 0.94),
                                  fontSize: subtitleFontSize,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 0.9,
                                ),
                              ),
                              if (_isWaitingForDestination) ...[
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white.withValues(alpha: 0.85),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
