import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/partner_type.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/profile_provider.dart';
import '../home/main_shell_screen.dart';
import '../onboarding_kyc/choose_partner_type_screen.dart';
import '../onboarding_kyc/verification_in_progress_screen.dart';
import '../onboarding_kyc/verify_documents_screen.dart';
import 'widgets/whatsapp_otp_bottom_sheet.dart';

enum AuthInputMode {
  email,
  phone,
}

/// OBCREW Partner Login Screen
/// Recreates the exact visual design of the OBCREW brand onboarding login:
/// - Mint gradient background (#CAFDF8 to #D7FBF7)
/// - Top OBCREW logo & typography ("Welcome to OBCREW", "Your journey starts here.")
/// - 3D isometric platform hero illustration
/// - "Sign in to continue" heading
/// - "Continue with Google"
/// - "Continue with Apple"
/// - "Continue with Mobile Number"
/// - "OR" divider
/// - Direct Email / Phone input field with formatted hints
/// - Primary dark-green pill button ("Continue with Email" / "Continue with Mobile")
/// - Terms of Service & Privacy Policy footer
class LoginScreen extends ConsumerStatefulWidget {
  final Widget? nextScreen;

  const LoginScreen({
    super.key,
    this.nextScreen,
  });

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();
  AuthInputMode _inputMode = AuthInputMode.email;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _inputController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  Future<void> _proceedToNextScreen() async {
    Widget destination;

    if (widget.nextScreen != null) {
      destination = widget.nextScreen!;
    } else {
      try {
        final prefs = await SharedPreferences.getInstance();
        // Remove legacy global key if it exists
        await prefs.remove('obcrew_onboarding_completed');

        final authUser = ref.read(authNotifierProvider).user;
        final currentPhone = prefs.getString('obcrew_current_login_phone') ??
            (authUser?.phoneNumber.replaceAll(RegExp(r'\D'), '') ??
                _inputController.text.replaceAll(RegExp(r'\D'), ''));

        // Determine if this is an EXISTING user who has already completed onboarding:
        // 1. Cloud check: Name is configured (not backend's default placeholder 'User')
        final hasCloudName = authUser != null &&
            authUser.firstName.trim().isNotEmpty &&
            authUser.firstName.trim().toLowerCase() != 'user';

        // 2. Cloud check: KYC status has progressed beyond initial 'DRAFT'
        final hasAdvancedKyc = authUser != null &&
            authUser.kycStatus.trim().isNotEmpty &&
            authUser.kycStatus.trim().toUpperCase() != 'DRAFT';

        // 3. Check verification states (dashboard access requires admin verification)
        final kycUpper = authUser?.kycStatus.trim().toUpperCase() ?? '';

        final isKycVerified = kycUpper == 'VERIFIED' || kycUpper == 'APPROVED';
        final isKycUnderReview = kycUpper == 'PENDING' ||
            kycUpper == 'UNDER_REVIEW' ||
            kycUpper == 'IN_PROGRESS' ||
            (currentPhone.isNotEmpty &&
                (prefs.getBool('obcrew_kyc_under_review_$currentPhone') ?? false));
        final isAtDocVerification = kycUpper == 'DOCUMENTS_PENDING' ||
            kycUpper == 'REJECTED' ||
            kycUpper == 'ACTION_REQUIRED' ||
            (currentPhone.isNotEmpty &&
                (prefs.getBool('obcrew_at_verify_documents_$currentPhone') ?? false));

        final isExistingUser = hasCloudName || hasAdvancedKyc;

        if (isExistingUser) {
          // Resolve role and partner name
          final roleStr = authUser.role.trim().isNotEmpty
              ? authUser.role.trim()
              : (prefs.getString('obcrew_role_$currentPhone')?.trim() ?? 'DRIVER');

          final partnerType = roleStr.toUpperCase() == 'MECHANIC'
              ? PartnerType.mechanic
              : PartnerType.driver;

          String partnerName = '';
          if (hasCloudName) {
            partnerName = authUser.fullName.trim();
          } else {
            final savedLocalName = prefs.getString('obcrew_name_$currentPhone');
            if (savedLocalName != null && savedLocalName.trim().isNotEmpty) {
              partnerName = savedLocalName.trim();
            } else {
              partnerName = 'Partner';
            }
          }

          final emailStr = authUser.email?.trim();
          final cityStr = authUser.city?.trim();

          // Cache to local device storage
          if (currentPhone.isNotEmpty) {
            await prefs.setString('obcrew_name_$currentPhone', partnerName);
            await prefs.setString('obcrew_role_$currentPhone', roleStr);
            if (cityStr != null && cityStr.isNotEmpty) {
              await prefs.setString('obcrew_city_$currentPhone', cityStr);
            }
            if (emailStr != null && emailStr.isNotEmpty) {
              await prefs.setString('obcrew_email_$currentPhone', emailStr);
            }
          }
          await prefs.setString('obcrew_saved_partner_name', partnerName);

          // Update active providers with real partner name and type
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

          // Destination branching based on verification status:
          if (isKycVerified) {
            if (currentPhone.isNotEmpty) {
              await prefs.setBool('obcrew_onboarding_completed_$currentPhone', true);
              await prefs.remove('obcrew_at_verify_documents_$currentPhone');
              await prefs.remove('obcrew_kyc_under_review_$currentPhone');
            }
            destination = MainShellScreen(
              partnerType: partnerType,
              partnerName: partnerName,
            );
          } else if (isKycUnderReview) {
            destination = VerificationInProgressScreen(
              partnerType: partnerType,
              partnerName: partnerName,
            );
          } else if (isAtDocVerification) {
            destination = VerifyDocumentsScreen(
              partnerType: partnerType,
              partnerName: partnerName,
            );
          } else {
            destination = const ChoosePartnerTypeScreen();
          }
        } else {
          // Brand NEW user -> Must select role and go through onboarding & KYC
          destination = const ChoosePartnerTypeScreen();
        }
      } catch (_) {
        destination = const ChoosePartnerTypeScreen();
      }
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 450),
      ),
    );
  }

  Future<void> _handleSocialAuth(String provider) async {
    if (provider == 'Google') {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
      final success = await ref
          .read(authNotifierProvider.notifier)
          .startGoogleAuthForRoleSelection();
      if (!mounted) return;
      setState(() => _isLoading = false);
      if (success) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                const ChoosePartnerTypeScreen(),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
            transitionDuration: const Duration(milliseconds: 450),
          ),
        );
      } else {
        final err = ref.read(authNotifierProvider).errorMessage;
        setState(() {
          _errorMessage = err ?? 'Google sign-in failed. Please try again.';
        });
      }
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    // Simulated short authentication delay for other providers
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    setState(() {
      _isLoading = false;
    });

    await _proceedToNextScreen();
  }

  Future<void> _showEmailPasswordDialog(String email) async {
    final passwordController = TextEditingController();
    bool isObscured = true;
    bool isSubmitting = false;
    String? dialogError;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Email Authentication',
                    style: TextStyle(
                      fontFamily: 'Microgramma',
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A817F),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Signing in as: $email',
                style: const TextStyle(
                  fontFamily: 'Michroma',
                  fontSize: 11,
                  color: Color(0xFF7E9E97),
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: passwordController,
                obscureText: isObscured,
                decoration: InputDecoration(
                  labelText: 'Password',
                  hintText: 'Enter account password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded,
                      color: Color(0xFF1A817F)),
                  suffixIcon: IconButton(
                    icon: Icon(
                      isObscured ? Icons.visibility_off : Icons.visibility,
                      color: const Color(0xFF7E9E97),
                    ),
                    onPressed: () =>
                        setModalState(() => isObscured = !isObscured),
                  ),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: Color(0xFF1A817F), width: 1.8),
                  ),
                ),
              ),
              if (dialogError != null) ...[
                const SizedBox(height: 12),
                Text(
                  dialogError!,
                  style: const TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: 10.5,
                    color: Color(0xFFDC2626),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final pass = passwordController.text.trim();
                          if (pass.length < 6) {
                            setModalState(() {
                              dialogError =
                                  'Password must be at least 6 characters.';
                            });
                            return;
                          }
                          setModalState(() {
                            isSubmitting = true;
                            dialogError = null;
                          });

                          final success = await ref
                              .read(authNotifierProvider.notifier)
                              .startEmailAuthForRoleSelection(
                                email: email,
                                password: pass,
                              );

                          if (!mounted) return;
                          if (success) {
                            if (ctx.mounted) Navigator.pop(ctx);
                            Navigator.of(context).pushReplacement(
                              PageRouteBuilder(
                                pageBuilder:
                                    (context, animation, secondaryAnimation) =>
                                        const ChoosePartnerTypeScreen(),
                                transitionsBuilder: (context, animation,
                                    secondaryAnimation, child) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: child,
                                  );
                                },
                                transitionDuration:
                                    const Duration(milliseconds: 450),
                              ),
                            );
                          } else {
                            final err =
                                ref.read(authNotifierProvider).errorMessage;
                            setModalState(() {
                              isSubmitting = false;
                              dialogError = err ?? 'Email sign-in failed.';
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1A817F),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : const Text(
                          'Continue with Email',
                          style: TextStyle(
                            fontFamily: 'Microgramma',
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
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

  Future<void> _handleDirectSubmit() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _errorMessage = _inputMode == AuthInputMode.email
            ? 'Please enter your email address'
            : 'Please enter your mobile number';
      });
      return;
    }

    if (_inputMode == AuthInputMode.email) {
      final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
      if (!emailRegex.hasMatch(text)) {
        setState(() {
          _errorMessage = 'Please enter a valid email address';
        });
        return;
      }
      await _showEmailPasswordDialog(text);
    } else {
      final digits = text.replaceAll(RegExp(r'\D'), '');
      if (digits.length < 10) {
        setState(() {
          _errorMessage = 'Please enter a valid 10-digit mobile number';
        });
        return;
      }

      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      String? savedRole;
      bool hasCompletedOnboarding = false;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('obcrew_current_login_phone', digits);
        await prefs.setString('obcrew_saved_phone', digits);
        ref.read(profileProvider.notifier).setPhoneNumber(digits);
        savedRole = prefs.getString('obcrew_role_$digits');
        hasCompletedOnboarding =
            prefs.getBool('obcrew_onboarding_completed_$digits') ?? false;
      } catch (_) {}

      // If user already completed onboarding previously on this device with a known role:
      if (hasCompletedOnboarding && savedRole != null && savedRole.isNotEmpty) {
        final roleToUse = savedRole;
        final sent = await ref.read(authNotifierProvider.notifier).sendWhatsAppOtp(
              phone: digits,
              role: roleToUse,
            );

        if (!mounted) return;
        setState(() => _isLoading = false);

        if (sent) {
          await _openOtpBottomSheet(digits: digits, roleToUse: roleToUse);
          return;
        } else {
          // Attempt developer fallback login if WhatsApp OTP could not be delivered
          final fallbackSuccess = await ref
              .read(authNotifierProvider.notifier)
              .loginWithMobile(phone: digits, role: roleToUse);

          if (!mounted) return;
          if (fallbackSuccess) {
            await _proceedToNextScreen();
            return;
          }

          // Fall back to Firebase SMS OTP verification sheet
          await _openOtpBottomSheet(
            digits: digits,
            roleToUse: roleToUse,
            startInSmsMode: true,
          );
          return;
        }
      }

      // First-time or new user: Proceed directly to Step 1 (ChoosePartnerTypeScreen)
      // where the user selects Driver or Mechanic, and backend account is initialized with their chosen role!
      if (!mounted) return;
      setState(() => _isLoading = false);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const ChoosePartnerTypeScreen(),
        ),
      );
    }
  }

  Future<void> _openOtpBottomSheet({
    required String digits,
    required String roleToUse,
    bool startInSmsMode = false,
  }) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => WhatsAppOtpBottomSheet(
        phoneNumber: digits,
        role: roleToUse,
        startInSmsMode: startInSmsMode,
        onVerified: (user) async {
          Navigator.pop(sheetCtx);
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('obcrew_role_$digits', user.role);
            if (user.firstName.trim().isNotEmpty &&
                user.firstName.trim().toLowerCase() != 'user') {
              await prefs.setString('obcrew_name_$digits', user.fullName);
              await prefs.setBool('obcrew_onboarding_completed_$digits', true);
            }
            if (user.city != null && user.city!.trim().isNotEmpty) {
              await prefs.setString('obcrew_city_$digits', user.city!);
            }
            if (user.email != null && user.email!.trim().isNotEmpty) {
              await prefs.setString('obcrew_email_$digits', user.email!);
            }
          } catch (_) {}
          await _proceedToNextScreen();
        },
      ),
    );
  }

  void _switchInputMode(AuthInputMode mode) {
    setState(() {
      _inputMode = mode;
      _inputController.clear();
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFCAFDF8),
                Color(0xFFE2FFF9),
                Color(0xFFD7FBF7),
              ],
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: screenWidth > 500 ? 460 : double.infinity,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 8),

                    // Top Logo & Brand Mark
                    _buildTopBrandHeader(),

                    const SizedBox(height: 16),

                    // 3D Isometric Platform Hero Artwork
                    _buildHeroArtwork(),

                    const SizedBox(height: 20),

                    // "Sign in to continue" Header
                    const Text(
                      'Sign in to continue',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Microgramma',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A817F),
                        letterSpacing: 0.4,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // 1. Continue with Google Button
                    _SocialPillButton(
                      label: 'Continue with Google',
                      icon: const _GoogleLogoIcon(),
                      onTap: () => _handleSocialAuth('Google'),
                    ),

                    const SizedBox(height: 12),

                    // 2. Continue with Apple Button
                    _SocialPillButton(
                      label: 'Continue with Apple',
                      icon: const Icon(
                        Icons.apple,
                        size: 24,
                        color: Colors.black,
                      ),
                      onTap: () => _handleSocialAuth('Apple'),
                    ),

                    const SizedBox(height: 12),

                    // 3. Continue with Mobile Number Button
                    _SocialPillButton(
                      label: _inputMode == AuthInputMode.phone
                          ? 'Using Mobile Number'
                          : 'Continue with Mobile Number',
                      icon: const Icon(
                        Icons.phone_iphone_rounded,
                        size: 22,
                        color: Color(0xFF1A817F),
                      ),
                      isSelected: _inputMode == AuthInputMode.phone,
                      onTap: () {
                        _switchInputMode(
                          _inputMode == AuthInputMode.phone
                              ? AuthInputMode.email
                              : AuthInputMode.phone,
                        );
                        _inputFocusNode.requestFocus();
                      },
                    ),

                    const SizedBox(height: 18),

                    // "OR" Divider
                    _buildOrDivider(),

                    const SizedBox(height: 18),

                    // Direct Input Box (Email or Phone)
                    _buildInputField(),

                    if (_errorMessage != null) ...[
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(
                              fontFamily: 'Michroma',
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFFD32F2F),
                            ),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    // Primary Dark Green Pill Button ("Continue with Email" / "Continue with Mobile")
                    _buildPrimaryActionButton(),

                    const SizedBox(height: 24),

                    // Legal Footer (Terms of Service & Privacy Policy)
                    _buildFooterDisclaimer(),

                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- Top Header: Logo, "Welcome to OBCREW", "Your journey starts here." ---
  Widget _buildTopBrandHeader() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/app logo/obcrew logo (2).png',
          width: 56,
          height: 56,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return Image.asset(
              'assets/images/obcrew_main_app_icon.png',
              width: 56,
              height: 56,
              fit: BoxFit.contain,
            );
          },
        ),
        const SizedBox(height: 14),
        const Text(
          'Welcome to OBCREW',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Inter',
            fontFamilyFallback: ['Roboto', 'sans-serif'],
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0A322D),
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Your journey starts here.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Inter',
            fontFamilyFallback: ['Roboto', 'sans-serif'],
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: Color(0xFF1F5456),
            letterSpacing: 0.1,
          ),
        ),
      ],
    );
  }

  // --- 3D Hero Artwork: Isometric Platform with feathered blend ---
  Widget _buildHeroArtwork() {
    return Center(
      child: Image.asset(
        'assets/images/signinpage_hero.png',
        height: 170,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          // Fallback to onboarding illustration if hero asset is missing
          return Image.asset(
            'assets/images/app_onboarding/onboarding3.png',
            height: 170,
            fit: BoxFit.contain,
          );
        },
      ),
    );
  }

  // --- "OR" Divider Line ---
  Widget _buildOrDivider() {
    return Row(
      children: const [
        Expanded(
          child: Divider(
            color: Color(0xFFC7EAE1),
            thickness: 1,
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            'OR',
            style: TextStyle(
              fontFamily: 'Microgramma',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFF6B9B92),
              letterSpacing: 1.0,
            ),
          ),
        ),
        Expanded(
          child: Divider(
            color: Color(0xFFC7EAE1),
            thickness: 1,
          ),
        ),
      ],
    );
  }

  // --- Text Input Container: Email / Phone with icon ---
  Widget _buildInputField() {
    final isEmail = _inputMode == AuthInputMode.email;

    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: _errorMessage != null
              ? const Color(0xFFE57373)
              : const Color(0xFFBCE8DE),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A817F).withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Icon(
            isEmail ? Icons.mail_outline_rounded : Icons.phone_android_rounded,
            size: 20,
            color: const Color(0xFF6B9B92),
          ),
          const SizedBox(width: 12),
          if (!isEmail) ...[
            const Text(
              '+91',
              style: TextStyle(
                fontFamily: 'Michroma',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A817F),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              height: 18,
              width: 1,
              color: const Color(0xFFBCE8DE),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: TextField(
              controller: _inputController,
              focusNode: _inputFocusNode,
              keyboardType: isEmail
                  ? TextInputType.emailAddress
                  : TextInputType.phone,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _handleDirectSubmit(),
              style: const TextStyle(
                fontFamily: 'Michroma',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF1A817F),
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                hintText: isEmail
                    ? 'Enter your email address'
                    : 'Enter mobile number (e.g. 93627 361xx)',
                hintStyle: const TextStyle(
                  fontFamily: 'Michroma',
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF88B3AA),
                ),
              ),
            ),
          ),
          if (_inputController.text.isNotEmpty)
            GestureDetector(
              onTap: () {
                _inputController.clear();
                setState(() {});
              },
              child: const Icon(
                Icons.cancel,
                size: 16,
                color: Color(0xFFA5C9C1),
              ),
            ),
        ],
      ),
    );
  }

  // --- Primary Dark Green Pill Button ---
  Widget _buildPrimaryActionButton() {
    final label = _inputMode == AuthInputMode.email
        ? 'Continue with Email'
        : 'Continue with Mobile';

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
          onTap: _isLoading ? null : _handleDirectSubmit,
          child: Center(
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text(
                    label,
                    style: const TextStyle(
                      fontFamily: 'Michroma',
                      fontSize: 14,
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

  // --- Footer Terms & Privacy Policy ---
  Widget _buildFooterDisclaimer() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          const Text(
            'By continuing, you agree to our',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Michroma',
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: Color(0xFF6B9B92),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () {},
                child: const Text(
                  'Terms of Service',
                  style: TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A817F),
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              const Text(
                ' and ',
                style: TextStyle(
                  fontFamily: 'Michroma',
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF6B9B92),
                ),
              ),
              GestureDetector(
                onTap: () {},
                child: const Text(
                  'Privacy Policy',
                  style: TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A817F),
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              const Text(
                '.',
                style: TextStyle(
                  fontFamily: 'Michroma',
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF6B9B92),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// White Rounded Pill Button for Social Authentication
class _SocialPillButton extends StatelessWidget {
  final String label;
  final Widget icon;
  final VoidCallback onTap;
  final bool isSelected;

  const _SocialPillButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFFE8FBF7) : Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: isSelected
              ? const Color(0xFF1A817F)
              : const Color(0xFFDCEFEA),
          width: isSelected ? 1.4 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A817F).withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 26,
                  height: 26,
                  child: Center(child: icon),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontFamily: 'Michroma',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A817F),
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Official 4-Color Google "G" Vector Icon
class _GoogleLogoIcon extends StatelessWidget {
  const _GoogleLogoIcon();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(20, 20),
      painter: _GoogleLogoPainter(),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Google Blue (#4285F4)
    final bluePaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;

    // Google Green (#34A853)
    final greenPaint = Paint()
      ..color = const Color(0xFF34A853)
      ..style = PaintingStyle.fill;

    // Google Yellow (#FBBC05)
    final yellowPaint = Paint()
      ..color = const Color(0xFFFBBC05)
      ..style = PaintingStyle.fill;

    // Google Red (#EA4335)
    final redPaint = Paint()
      ..color = const Color(0xFFEA4335)
      ..style = PaintingStyle.fill;

    final center = Offset(w / 2, h / 2);
    final radius = w / 2;

    // Blue horizontal bar
    final barRect = Rect.fromLTRB(w * 0.45, h * 0.38, w, h * 0.62);
    canvas.drawRRect(
      RRect.fromRectAndRadius(barRect, const Radius.circular(2)),
      bluePaint,
    );

    // Outer circle bounds
    final rect = Rect.fromCircle(center: center, radius: radius * 0.85);

    // Blue arc (bottom right to right)
    canvas.drawArc(rect, -0.4, 0.9, true, bluePaint);

    // Green arc (bottom)
    canvas.drawArc(rect, 0.5, 1.4, true, greenPaint);

    // Yellow arc (left)
    canvas.drawArc(rect, 1.9, 1.4, true, yellowPaint);

    // Red arc (top)
    canvas.drawArc(rect, 3.3, 1.5, true, redPaint);

    // Inner cutout to make it a "G" ring
    final innerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 0.50, innerPaint);

    // Re-draw inner blue crossbar over inner circle cutout
    canvas.drawRect(
      Rect.fromLTRB(w * 0.48, h * 0.40, w * 0.92, h * 0.60),
      bluePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

