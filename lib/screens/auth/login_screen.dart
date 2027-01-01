import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:obcrew_app/core/widgets/liquid_glass_bottom_sheet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/obcrew_pressable.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../onboarding_kyc/choose_partner_type_screen.dart';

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
      _errorMessage =
          '$provider sign-in is not enabled yet. Please use Google, Email, or Mobile Number.';
    });
  }

  Future<void> _showEmailPasswordDialog(String email) async {
    final passwordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    bool isObscured = true;
    bool isSubmitting = false;
    bool isRegisterMode = false;
    String? dialogError;

    await showLiquidGlassBottomSheet(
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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isRegisterMode
                          ? 'Register Partner Account'
                          : 'Email Sign In',
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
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
                  isRegisterMode
                      ? 'Create credentials for $email, then select your role and complete KYC.'
                      : 'Signing in as: $email',
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 12,
                    color: Color(0xFF78857F),
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  decoration: AppColors.formCardDecoration(radius: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  child: TextField(
                    controller: passwordController,
                    obscureText: isObscured,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      hintText: 'Enter account password',
                      prefixIcon: const Icon(Icons.lock_outline_rounded,
                          color: Color(0xFF2A2720)),
                      suffixIcon: IconButton(
                        icon: Icon(
                          isObscured ? Icons.visibility_off : Icons.visibility,
                          color: const Color(0xFF78857F),
                        ),
                        onPressed: () =>
                            setModalState(() => isObscured = !isObscured),
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
                if (isRegisterMode) ...[
                  const SizedBox(height: 12),
                  Container(
                    decoration: AppColors.formCardDecoration(radius: 10),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                    child: TextField(
                      controller: confirmPasswordController,
                      obscureText: isObscured,
                      decoration: const InputDecoration(
                        labelText: 'Confirm Password',
                        hintText: 'Re-enter password',
                        prefixIcon: Icon(Icons.lock_reset_rounded,
                            color: Color(0xFF2A2720)),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ),
                ],
                if (dialogError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    dialogError!,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 11.5,
                      color: Color(0xFFD94B45),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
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
                            if (isRegisterMode &&
                                confirmPasswordController.text.trim() != pass) {
                              setModalState(() {
                                dialogError = 'Passwords do not match.';
                              });
                              return;
                            }
                            setModalState(() {
                              isSubmitting = true;
                              dialogError = null;
                            });

                            // Only authenticates with Firebase first (no /auth/login
                            // until partner role is selected on ChoosePartnerTypeScreen).
                            final success = await ref
                                .read(authNotifierProvider.notifier)
                                .startEmailAuthForRoleSelection(
                                  email: email,
                                  password: pass,
                                  allowRegistration: isRegisterMode,
                                );

                            if (!mounted) return;
                            if (success) {
                              if (ctx.mounted) Navigator.pop(ctx);
                              Navigator.of(context).pushReplacement(
                                PageRouteBuilder(
                                  pageBuilder: (context, animation,
                                          secondaryAnimation) =>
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
                                dialogError = err ??
                                    (isRegisterMode
                                        ? 'Email registration failed.'
                                        : 'Email sign-in failed.');
                              });
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD5E24A),
                      foregroundColor: const Color(0xFF2A2720),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Color(0xFF2A2720), strokeWidth: 2),
                          )
                        : Text(
                            isRegisterMode
                                ? 'Register with Email'
                                : 'Continue with Email',
                            style: const TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2A2720),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: isSubmitting
                        ? null
                        : () => setModalState(() {
                              isRegisterMode = !isRegisterMode;
                              dialogError = null;
                            }),
                    child: Text(
                      isRegisterMode
                          ? 'Already registered? Sign In instead'
                          : 'New partner? Register with Email',
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2A2720),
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

      // Clear any stale cached session/role flags so OTP is NEVER triggered
      // before choosing the role and the backend receives the explicitly chosen role.
      try {
        final currentUser = ref.read(authNotifierProvider).user;
        if (currentUser != null) {
          await ref.read(authNotifierProvider.notifier).logout();
        }
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('obcrew_current_login_phone', digits);
        await prefs.setString('obcrew_saved_phone', digits);
        await prefs.remove('obcrew_role_$digits');
        await prefs.remove('obcrew_onboarding_completed_$digits');
        ref.read(profileProvider.notifier).setPhoneNumber(digits);
      } catch (_) {}

      if (!mounted) return;
      setState(() => _isLoading = false);

      // Always choose Driver / Mechanic role first on ChoosePartnerTypeScreen;
      // OTP verification happens immediately after selecting the role and
      // sends both mobile number and selected role to the backend.
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const ChoosePartnerTypeScreen(),
        ),
      );
    }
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
        backgroundColor: AppColors.background,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          color: AppColors.background,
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
                        fontFamily: 'HelveticaNeue',
                        fontSize: 17,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                        letterSpacing: 0.1,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // 1. Continue with Google Button
                    _SocialPillButton(
                      label: 'Continue with Google',
                      icon: const _GoogleLogoIcon(),
                      onTap: () => _handleSocialAuth('Google'),
                    ),

                    if (defaultTargetPlatform == TargetPlatform.iOS ||
                        defaultTargetPlatform == TargetPlatform.macOS) ...[
                      const SizedBox(height: 12),

                      // 2. Continue with Apple Button (Apple platforms only)
                      _SocialPillButton(
                        label: 'Continue with Apple',
                        icon: const Icon(
                          Icons.apple,
                          size: 24,
                          color: Colors.black,
                        ),
                        onTap: () => _handleSocialAuth('Apple'),
                      ),
                    ],

                    const SizedBox(height: 12),

                    // 3. Continue with Mobile Number Button
                    _SocialPillButton(
                      label: _inputMode == AuthInputMode.phone
                          ? 'Using Mobile Number'
                          : 'Continue with Mobile Number',
                      icon: const Icon(
                        Icons.phone_iphone_rounded,
                        size: 22,
                        color: Color(0xFF2A2720),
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
                              fontFamily: 'HelveticaNeue',
                              fontSize: 12,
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
          'assets/app logo/App icon.png',
          width: 64,
          height: 64,
          fit: BoxFit.contain,
        ),
        const SizedBox(height: 14),
        const Text(
          'Welcome to OBCREW',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontFamilyFallback: ['Roboto', 'sans-serif'],
            fontSize: 25,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Your journey starts here.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontFamilyFallback: ['Roboto', 'sans-serif'],
            fontSize: 14.5,
            fontWeight: FontWeight.w400,
            color: AppColors.textSecondary,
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
        'assets/images/app_onboarding/sign_in_page.png',
        height: 185,
        fit: BoxFit.contain,
      ),
    );
  }

  // --- "OR" Divider Line ---
  Widget _buildOrDivider() {
    return Row(
      children: const [
        Expanded(
          child: Divider(
            color: AppColors.frostedDivider,
            thickness: 1,
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            'OR',
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF78857F),
              letterSpacing: 1.0,
            ),
          ),
        ),
        Expanded(
          child: Divider(
            color: AppColors.frostedDivider,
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
      decoration: _errorMessage != null
          ? AppColors.formCardDecoration(
              radius: 10,
              borderColor: AppColors.error,
              borderWidth: 1.4,
            )
          : AppColors.formCardDecoration(radius: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Icon(
            isEmail ? Icons.mail_outline_rounded : Icons.phone_android_rounded,
            size: 20,
            color: const Color(0xFF78857F),
          ),
          const SizedBox(width: 12),
          if (!isEmail) ...[
            const Text(
              '+91',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Color(0xFF263431),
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
                fontFamily: 'HelveticaNeue',
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Color(0xFF263431),
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                hintText: isEmail
                    ? 'Enter your email address'
                    : 'Enter mobile number (e.g. 93627 361xx)',
                hintStyle: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 14,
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

    return ObcrewPressable(
      onTap: _isLoading ? null : _handleDirectSubmit,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          color: const Color(0xFF2A2720),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2A2720).withValues(alpha: 0.18),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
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
                    fontFamily: 'HelveticaNeue',
                    fontSize: 15.5,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                    letterSpacing: 0.3,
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
              fontFamily: 'HelveticaNeue',
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: Color(0xFF78857F),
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
                    fontFamily: 'HelveticaNeue',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF2A2720),
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              const Text(
                ' and ',
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF78857F),
                ),
              ),
              GestureDetector(
                onTap: () {},
                child: const Text(
                  'Privacy Policy',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF2A2720),
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              const Text(
                '.',
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF78857F),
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
    return ObcrewPressable(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: AppColors.frostedDecoration(
          radius: 10,
          selected: isSelected,
        ),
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
                      fontFamily: 'HelveticaNeue',
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                      letterSpacing: 0.15,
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
    final center = Offset(w / 2, h / 2);
    final strokeWidth = w * 0.21;
    final ringRadius = (w - strokeWidth) * 0.48;
    final arcRect = Rect.fromCircle(center: center, radius: ringRadius);

    Paint strokePaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt
      ..isAntiAlias = true;

    // Google 4-color "G" ring (transparent center, zero white blob)
    canvas.drawArc(arcRect, -0.06, 0.86, false, strokePaint(const Color(0xFF4285F4)));
    canvas.drawArc(arcRect, 0.78, 1.56, false, strokePaint(const Color(0xFF34A853)));
    canvas.drawArc(arcRect, 2.32, 1.50, false, strokePaint(const Color(0xFFFBBC05)));
    canvas.drawArc(arcRect, 3.80, 1.75, false, strokePaint(const Color(0xFFEA4335)));

    // Clean horizontal blue crossbar aligned flush with outer ring right edge
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final barRight = center.dx + ringRadius + strokeWidth / 2;
    final barTop = center.dy - strokeWidth * 0.46;
    final barBottom = center.dy + strokeWidth * 0.46;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(center.dx - w * 0.02, barTop, barRight, barBottom),
        topLeft: const Radius.circular(1.5),
        bottomLeft: const Radius.circular(1.5),
        topRight: const Radius.circular(1.5),
        bottomRight: const Radius.circular(3.0),
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

