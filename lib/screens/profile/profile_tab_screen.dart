import 'dart:async';
import 'package:obcrew_app/core/widgets/liquid_glass_bottom_sheet.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/entities/auth/auth_models.dart';
import '../../domain/entities/partner_type.dart';
import '../../domain/entities/profile_models.dart';
import '../../core/widgets/obcrew_bottom_nav.dart';
import '../../core/widgets/user_avatar.dart';
import '../../domain/entities/booking_models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../providers/duty_provider.dart';
import '../../providers/earnings_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/profile_provider.dart';
import '../auth/login_screen.dart';
import '../help/help_center_screen.dart';
import '../home/widgets/agency_invites_bottom_sheet.dart';
import '../notifications/notifications_screen.dart';
import '../onboarding_kyc/widgets/bank_details_bottom_sheet.dart';

class ProfileTabScreen extends ConsumerStatefulWidget {
  final PartnerType partnerType;
  final String partnerName;
  final ValueChanged<int>? onNavigateToTab;
  final VoidCallback? onBack;

  const ProfileTabScreen({
    super.key,
    this.partnerType = PartnerType.driver,
    this.partnerName = 'Nikhil Pathak',
    this.onNavigateToTab,
    this.onBack,
  });

  @override
  ConsumerState<ProfileTabScreen> createState() => _ProfileTabScreenState();
}

class _ProfileTabScreenState extends ConsumerState<ProfileTabScreen> {
  bool _isLogoutExpanded = false;
  bool _isLoggingOut = false;

  Future<void> _performLogout() async {
    if (_isLoggingOut) return;
    setState(() => _isLoggingOut = true);
    await ref.read(profileProvider.notifier).logout();
    await ref.read(authNotifierProvider.notifier).logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  Future<void> _openBankDetailsSheet(PartnerProfile profile) async {
    final saved = await showLiquidGlassBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BankDetailsBottomSheet(
        defaultAccountName: profile.fullName,
      ),
    );
    if (saved == true && mounted) {
      await Future.wait([
        ref.read(profileProvider.notifier).refreshProfile(),
        ref.read(earningsProvider.notifier).refresh(),
      ]);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bank account details updated successfully.'),
          backgroundColor: Color(0xFF1A817F),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) {
        await ref.read(profileProvider.notifier).refreshProfile();
      }
    });
  }

  void _showEditProfileModal(PartnerProfile profile) {
    final nameController = TextEditingController(text: profile.fullName);
    final phoneController = TextEditingController(text: profile.phoneNumber);
    final emailController = TextEditingController(text: profile.email);
    final cityController = TextEditingController(text: profile.city);
    final originalEmail = profile.email.trim();
    var isSaving = false;

    showLiquidGlassBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      backgroundColor: Colors.white,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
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
                    const Text(
                      'Edit Partner Profile',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppColors.textSecondary),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildEditField('Full Name', nameController),
                const SizedBox(height: 12),
                _buildEditField(
                  'Phone Number',
                  phoneController,
                  readOnly: true,
                  labelTrailing: TextButton(
                    onPressed: isSaving
                        ? null
                        : () => _showPhoneChangeFlow(
                              initialPhone: phoneController.text,
                              onPhoneChanged: (newPhone) {
                                if (ctx.mounted) {
                                  setModalState(() {
                                    phoneController.text = newPhone;
                                  });
                                }
                              },
                            ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Change',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _buildEditField(
                  'Email Address',
                  emailController,
                  keyboardType: TextInputType.emailAddress,
                  hintText: 'Verified via 6-digit OTP on change',
                ),
                const SizedBox(height: 12),
                _buildEditField(
                  'City',
                  cityController,
                  hintText: 'Enter your operating city',
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: isSaving
                        ? null
                        : () async {
                            final name = nameController.text.trim();
                            final email = emailController.text.trim();
                            final city = cityController.text.trim();
                            if (name.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please enter your full name.'),
                                  backgroundColor: Color(0xFFD94B45),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                              return;
                            }
                            setModalState(() => isSaving = true);
                            try {
                              final emailChanged = email.isNotEmpty &&
                                  email.toLowerCase() !=
                                      originalEmail.toLowerCase();
                              if (emailChanged) {
                                final otpSent = await ref
                                    .read(profileProvider.notifier)
                                    .sendEmailOtp(newEmail: email);
                                if (!otpSent) {
                                  throw const AuthException(
                                    'Could not send email verification OTP. Please try again.',
                                  );
                                }
                                if (!mounted) return;
                                final verified = await _showOtpDialog(
                                  title: 'Verify New Email',
                                  subtitle:
                                      'Enter the 6-digit verification code sent to $email.',
                                  onResend: () => ref
                                      .read(profileProvider.notifier)
                                      .sendEmailOtp(newEmail: email),
                                  onVerify: (otp) => ref
                                      .read(profileProvider.notifier)
                                      .verifyAndSaveEmail(
                                        newEmail: email,
                                        otp: otp,
                                      ),
                                );
                                if (!verified) {
                                  if (ctx.mounted) {
                                    setModalState(() => isSaving = false);
                                  }
                                  return;
                                }
                              }

                              await ref
                                  .read(profileProvider.notifier)
                                  .updateDetails(
                                    fullName: name,
                                    email: email,
                                    city: city,
                                  );
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content:
                                        Text('Profile updated successfully!'),
                                    backgroundColor: Color(0xFF2A2720),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            } catch (e) {
                              if (ctx.mounted) {
                                setModalState(() => isSaving = false);
                              }
                              if (mounted) {
                                final msg = e
                                    .toString()
                                    .replaceFirst('AuthException: ', '');
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(msg),
                                    backgroundColor: const Color(0xFFD94B45),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD5E24A),
                      foregroundColor: const Color(0xFF2A2720),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Color(0xFF2A2720),
                            ),
                          )
                        : const Text(
                            'SAVE CHANGES',
                            style: TextStyle(
                                fontFamily: 'HelveticaNeue',
                                fontWeight: FontWeight.w700,
                                fontSize: 15),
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

  Widget _buildEditField(
    String label,
    TextEditingController controller, {
    bool readOnly = false,
    Widget? labelTrailing,
    TextInputType? keyboardType,
    String? hintText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2A2720)),
            ),
            ?labelTrailing,
          ],
        ),
        const SizedBox(height: 6),
        Container(
          decoration: AppColors.formCardDecoration(radius: 10),
          child: TextFormField(
            controller: controller,
            readOnly: readOnly,
            keyboardType: keyboardType,
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 13,
              color: readOnly ? const Color(0xFF78857F) : const Color(0xFF2A2720),
            ),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 11,
                color: Color(0xFF78857F),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showPhoneChangeFlow({
    required String initialPhone,
    required ValueChanged<String> onPhoneChanged,
  }) async {
    final result = await showDialog<_PhoneChangeResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PhoneChangeDialog(
        onSendWhatsAppOtp: (rawPhone) => ref
            .read(profileProvider.notifier)
            .sendPhoneOtp(newPhoneNumber: rawPhone, channel: 'WHATSAPP'),
        onAutoVerifiedFirebase: (rawPhone, idToken) => ref
            .read(profileProvider.notifier)
            .verifyAndSavePhone(
              newPhoneNumber: rawPhone,
              channel: 'FIREBASE',
              firebaseIdToken: idToken,
            ),
      ),
    );

    if (result == null || !mounted) return;

    var updated = result.autoVerified;
    if (!updated) {
      if (result.channel == 'WHATSAPP') {
        updated = await _showOtpDialog(
          title: 'Verify WhatsApp OTP',
          subtitle:
              'Enter the 6-digit OTP sent to ${result.newPhone} via WhatsApp.',
          onResend: () => ref.read(profileProvider.notifier).sendPhoneOtp(
                newPhoneNumber: result.newPhone,
                channel: 'WHATSAPP',
              ),
          onVerify: (otp) =>
              ref.read(profileProvider.notifier).verifyAndSavePhone(
                    newPhoneNumber: result.newPhone,
                    channel: 'WHATSAPP',
                    otp: otp,
                  ),
        );
      } else {
        var currentVerificationId = result.verificationId!;
        int? resendToken = result.resendToken;
        final e164Phone = result.e164Phone!;

        updated = await _showOtpDialog(
          title: 'Verify Phone via SMS',
          subtitle: 'Enter the 6-digit SMS code sent to $e164Phone.',
          onResend: () async {
            final resendCompleter = Completer<bool>();
            await FirebaseAuth.instance.verifyPhoneNumber(
              phoneNumber: e164Phone,
              forceResendingToken: resendToken,
              timeout: const Duration(seconds: 60),
              verificationCompleted: (_) {},
              verificationFailed: (_) {
                if (!resendCompleter.isCompleted) {
                  resendCompleter.complete(false);
                }
              },
              codeSent: (String nextId, int? nextToken) {
                currentVerificationId = nextId;
                resendToken = nextToken;
                if (!resendCompleter.isCompleted) {
                  resendCompleter.complete(true);
                }
              },
              codeAutoRetrievalTimeout: (_) {},
            );
            return resendCompleter.future;
          },
          onVerify: (smsCode) async {
            try {
              final credential = PhoneAuthProvider.credential(
                verificationId: currentVerificationId,
                smsCode: smsCode,
              );
              final userCredential =
                  await FirebaseAuth.instance.signInWithCredential(credential);
              final idToken = await userCredential.user?.getIdToken();
              if (idToken == null || idToken.isEmpty) {
                throw const AuthException(
                  'Failed to obtain Firebase authorization token.',
                );
              }
              return await ref
                  .read(profileProvider.notifier)
                  .verifyAndSavePhone(
                    newPhoneNumber: result.newPhone,
                    channel: 'FIREBASE',
                    firebaseIdToken: idToken,
                  );
            } on FirebaseAuthException catch (e) {
              if (e.code == 'invalid-verification-code') {
                throw const AuthException(
                  'Invalid OTP. Please check and retry.',
                );
              } else if (e.code == 'session-expired') {
                throw const AuthException(
                  'OTP expired. Please resend a new code.',
                );
              }
              throw AuthException(e.message ?? 'SMS verification failed.');
            }
          },
        );
      }
    }

    if (updated && mounted) {
      final latestPhone = ref.read(profileProvider).phoneNumber;
      onPhoneChanged(latestPhone);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Phone number updated successfully!'),
          backgroundColor: Color(0xFF2A2720),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<bool> _showOtpDialog({
    required String title,
    required String subtitle,
    required Future<bool> Function() onResend,
    required Future<bool> Function(String otp) onVerify,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => _OtpVerificationDialog(
        title: title,
        subtitle: subtitle,
        onResend: onResend,
        onVerify: onVerify,
      ),
    );
    return result == true;
  }

  void _showAvatarPhotoPicker() {
    final profile = ref.read(profileProvider);

    showLiquidGlassBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      backgroundColor: Colors.white,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Change Profile Photo',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2A2720),
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: Color(0xFF2A2720)),
              title: const Text('Take a new photo', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 14)),
              onTap: () async {
                Navigator.pop(ctx);
                final success = await ref
                    .read(profileProvider.notifier)
                    .pickAndSetAvatar(fromCamera: true);
                if (success && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Profile photo updated successfully!'),
                      backgroundColor: Color(0xFF2A2720),
                    ),
                  );
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: Color(0xFF2A2720)),
              title: const Text('Choose from gallery', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 14)),
              onTap: () async {
                Navigator.pop(ctx);
                final success = await ref
                    .read(profileProvider.notifier)
                    .pickAndSetAvatar(fromCamera: false);
                if (success && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Profile photo updated successfully!'),
                      backgroundColor: Color(0xFF2A2720),
                    ),
                  );
                }
              },
            ),
            if (profile.hasCustomAvatar)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: Color(0xFFD94B45)),
                title: const Text(
                  'Remove photo',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 14,
                    color: Color(0xFFD94B45),
                  ),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await ref.read(profileProvider.notifier).removeAvatar();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Profile photo removed'),
                        backgroundColor: Color(0xFF2A2720),
                      ),
                    );
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showSafetyCenterModal() {
    showLiquidGlassBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      backgroundColor: Colors.white,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Partner Safety Center',
              style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF2A2720)),
            ),
            const SizedBox(height: 6),
            const Text(
              'Your safety is our top priority. Access emergency tools and 24/7 on-road assistance.',
              style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 11.5, color: Color(0xFF78857F), height: 1.4),
            ),
            const SizedBox(height: 18),
            ListTile(
              leading: const Icon(Icons.emergency_rounded, color: Color(0xFFD94B45)),
              title: const Text('Emergency SOS Button', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFFD94B45))),
              subtitle: const Text('Alert police and emergency contacts', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 10.5)),
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Emergency SOS Activated!')));
              },
            ),
            ListTile(
              leading: const Icon(Icons.shield_outlined, color: Color(0xFF2A2720)),
              title: const Text('On-Road Assistance', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 14, fontWeight: FontWeight.bold)),
              subtitle: const Text('Mechanical or medical assistance team', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 10.5)),
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Contacting On-Road Assistance...')));
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffoldCanvas,
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          6,
          16,
          obcrewNavBottomPadding(context),
        ),
        child: Column(
          children: [
            // 1. Profile Hero Card
            _buildProfileHeroCard(profile),
            const SizedBox(height: 16),

            // 2. 4-Column Unified Telemetry Card
            _buildTelemetryCard(profile),
            const SizedBox(height: 16),

            // 3. Settings & Verification Menu List
            _buildSettingsMenuList(profile),
            const SizedBox(height: 24),

            // 4. Logout Button
            _buildLogoutButton(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: Color(0xFF263431),
          size: 20,
        ),
        onPressed: () {
          if (widget.onBack != null) {
            widget.onBack!();
          } else if (Navigator.canPop(context)) {
            Navigator.pop(context);
          } else if (widget.onNavigateToTab != null) {
            widget.onNavigateToTab!(0);
          }
        },
      ),
      centerTitle: true,
      title: const Text(
        'Profile',
        style: TextStyle(
          fontFamily: 'HelveticaNeue',
          color: Color(0xFF263431),
          fontWeight: FontWeight.w500,
          fontSize: 19,
          letterSpacing: 0.3,
        ),
      ),
      actions: [
        Consumer(
          builder: (context, ref, _) {
            final unreadCount = ref.watch(unreadNotificationCountProvider);
            return Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.notifications_none_rounded,
                    color: Color(0xFF263431),
                    size: 24,
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotificationsScreen(),
                      ),
                    );
                  },
                ),
                if (unreadCount > 0)
                  Positioned(
                    top: 10,
                    right: 12,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFD94B45),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(width: 6),
      ],
    );
  }

  // ── 1. Profile Hero Card ──────────────────────────────────────────────────
  Widget _buildProfileHeroCard(PartnerProfile profile) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.primaryBannerGradient,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppColors.primaryCardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Avatar with white circular border and camera badge
          UserAvatar(
            size: 74,
            showEditBadge: true,
            onTap: _showAvatarPhotoPicker,
            border: Border.all(color: Colors.white, width: 2.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          const SizedBox(width: 14),

          // Partner Name, ID, and 3-Metric Stats Row
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        (widget.partnerName.trim().isNotEmpty &&
                                widget.partnerName != 'Nikhil' &&
                                widget.partnerName != 'Nikhil Pathak')
                            ? widget.partnerName.trim()
                            : profile.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2A2720),
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text('👋', style: TextStyle(fontSize: 16)),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${profile.partnerTypeLabel} ID: ${profile.partnerId.isNotEmpty ? profile.partnerId : '—'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 9.5,
                    color: Color(0xFF263431),
                  ),
                ),
                const SizedBox(height: 10),

                // 3-Metric Stats Row with vertical dividers
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Rating
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star_rounded, color: Color(0xFF2A2720), size: 14),
                              const SizedBox(width: 2),
                              Text(
                                '${profile.rating}',
                                style: const TextStyle(
                                  fontFamily: 'HelveticaNeue',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF2A2720),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 1),
                          Text(
                            '(${profile.ratingTripsCount} Trips)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 7.5,
                              color: Color(0xFF263431),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 20, color: const Color(0xFF2A2720).withValues(alpha: 0.22)),

                    // Tier Level
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.military_tech_rounded, color: Color(0xFF2A2720), size: 14),
                                const SizedBox(width: 2),
                                Text(
                                  profile.tierLevel,
                                  style: const TextStyle(
                                    fontFamily: 'HelveticaNeue',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF2A2720),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 1),
                            const Text(
                              'Partner Level',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'HelveticaNeue',
                                fontSize: 7.5,
                                color: Color(0xFF263431),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(width: 1, height: 20, color: const Color(0xFF2A2720).withValues(alpha: 0.22)),

                    // Experience Level
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.calendar_today_rounded, color: Color(0xFF2A2720), size: 11),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    profile.experienceLevel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'HelveticaNeue',
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF2A2720),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 1),
                            const Text(
                              'Experience Level',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'HelveticaNeue',
                                fontSize: 7.5,
                                color: Color(0xFF263431),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── 2. Unified 4-Column Telemetry Card ────────────────────────────────────
  Widget _buildTelemetryCard(PartnerProfile profile) {
    final earnings = ref.watch(earningsProvider);
    final bookingsState = ref.watch(myBookingsProvider);
    final allBookings = bookingsState.bookings;
    final completedCount = allBookings.where((b) => b.isCompleted).length;
    final cancelledCount = allBookings
        .where((b) => b.status == BookingStatus.cancelled)
        .length;
    final totalTrips =
        allBookings.isNotEmpty ? completedCount : profile.telemetry.totalTrips;
    final denominator = completedCount + cancelledCount;
    final completionPct =
        denominator > 0 ? ((completedCount / denominator) * 100).round() : 0;
    final walletAmount =
        earnings.wallet?.pendingBalance ?? earnings.totalEarnings;
    final walletBalanceText = '₹${walletAmount.toInt()}';
    final ratingValue = profile.rating;
    final ratingText = ratingValue > 0 ? ratingValue.toStringAsFixed(1) : '—';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: AppColors.neumorphicDecoration(radius: 12),
      child: Row(
        children: [
          // 1. Wallet Balance
          Expanded(
            child: _buildTelemetryColumn(
              icon: Icons.account_balance_wallet_outlined,
              value: walletBalanceText,
              label: 'Wallet Balance',
              actionText: 'Withdraw',
              onActionTap: () {
                if (widget.onNavigateToTab != null) {
                  widget.onNavigateToTab!(3); // Navigate to Earnings
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Opening Earnings Payout...')),
                  );
                }
              },
            ),
          ),

          // 2. Total Trips
          Expanded(
            child: _buildTelemetryColumn(
              icon: Icons.access_time_rounded,
              value: '$totalTrips',
              label: 'Total Trips',
              actionText: 'View Trips',
              onActionTap: () {
                if (widget.onNavigateToTab != null) {
                  widget.onNavigateToTab!(2); // Navigate to My Trips
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Opening My Trips...')),
                  );
                }
              },
            ),
          ),

          // 3. Ratings
          Expanded(
            child: _buildTelemetryColumn(
              icon: Icons.star_outline_rounded,
              value: ratingText,
              label: 'Ratings',
              actionText: 'View Reviews',
              onActionTap: () {
                _showReviewsModal(ratingValue, profile.ratingTripsCount);
              },
            ),
          ),

          // 4. Completion
          Expanded(
            child: _buildTelemetryColumn(
              icon: Icons.task_alt_rounded,
              value: '$completionPct%',
              label: 'Completion',
              actionText: 'View Stats',
              onActionTap: () {
                _showCompletionStatsModal(
                  completionPct,
                  completedCount,
                  cancelledCount,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTelemetryColumn({
    required IconData icon,
    required String value,
    required String label,
    required String actionText,
    required VoidCallback onActionTap,
  }) {
    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: AppColors.primarySoftBg,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.primary, size: 16),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 8.5,
            color: AppColors.textBrandMuted,
          ),
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: onActionTap,
          child: Text(
            actionText,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF263431),
            ),
          ),
        ),
      ],
    );
  }

  void _showReviewsModal(double rating, int ratingCount) {
    final displayRating = rating > 0 ? rating.toStringAsFixed(1) : '—';
    showLiquidGlassBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      backgroundColor: Colors.white,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Partner Reviews & Ratings ($displayRating★)',
              style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF2A2720)),
            ),
            const SizedBox(height: 12),
            Text(
              ratingCount > 0
                  ? 'Average rating of $displayRating based on $ratingCount rated jobs.'
                  : 'No ratings received yet. Complete jobs to build your rating.',
              style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 12.5, color: Color(0xFF78857F)),
            ),
            const SizedBox(height: 10),
            const Text(
              'Detailed written customer reviews are not available yet.',
              style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 11.5, color: Color(0xFF78857F)),
            ),
          ],
        ),
      ),
    );
  }

  void _showCompletionStatsModal(int completion, int completed, int cancelled) {
    final progress = (completion / 100.0).clamp(0.0, 1.0);
    showLiquidGlassBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      backgroundColor: Colors.white,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Completion Performance ($completion%)',
              style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF2A2720)),
            ),
            const SizedBox(height: 12),
            Text(
              (completed + cancelled) > 0
                  ? '$completed completed · $cancelled cancelled from your live booking history.'
                  : 'No completed or cancelled jobs recorded yet.',
              style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 12.5, color: Color(0xFF78857F)),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: const Color(0x38839D92),
                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF23865A)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── 3. Settings & Verification Menu List ──────────────────────────────────
  Widget _buildSettingsMenuList(PartnerProfile profile) {
    return Container(
      decoration: AppColors.claymorphicDecoration(radius: 12),
      child: Column(
        children: [
          // 1. Personal Information
          _buildMenuItem(
            icon: Icons.person_outline_rounded,
            title: 'Personal Information',
            trailing: _buildVerifiedBadge(),
            onTap: () => _showEditProfileModal(profile),
          ),
          const Divider(height: 1, indent: 52, color: Color(0x38839D92)),

          // 2. Documents
          _buildMenuItem(
            icon: Icons.assignment_outlined,
            title: 'Documents',
            trailing: _buildKycStatusBadge(profile.kycStatus),
            onTap: () => _showKycDocumentsModal(profile),
          ),
          const Divider(height: 1, indent: 52, color: Color(0x38839D92)),

          // 3. Bank Account
          _buildMenuItem(
            icon: Icons.account_balance_outlined,
            title: 'Bank Account',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  profile.bankAccountMasked,
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10.5,
                    color: profile.bankAccountMasked == 'Not linked'
                        ? const Color(0xFFB45309)
                        : const Color(0xFF78857F),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: Color(0xFF78857F),
                ),
              ],
            ),
            onTap: () => _openBankDetailsSheet(profile),
          ),
          const Divider(height: 1, indent: 52, color: Color(0x38839D92)),

          // 4. Agency Fleet Invitations
          _buildMenuItem(
            icon: Icons.business_center_outlined,
            title: 'Agency Invitations',
            trailing: Consumer(
              builder: (context, ref, _) {
                final invites = ref.watch(agencyInvitesProvider).items;
                if (invites.isEmpty) {
                  return const Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: Color(0xFFB0C4DE),
                  );
                }
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2A2720),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${invites.length} NEW',
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 10.5,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              },
            ),
            onTap: () => AgencyInvitesBottomSheet.show(context),
          ),
          const Divider(height: 1, indent: 52, color: Color(0x38839D92)),

          // 5. Earning & Payouts
          _buildMenuItem(
            icon: Icons.currency_rupee_rounded,
            title: 'Earning & Payouts',
            onTap: () {
              if (widget.onNavigateToTab != null) {
                widget.onNavigateToTab!(3); // Tab 3 = Earnings
              }
            },
          ),
          const Divider(height: 1, indent: 52, color: Color(0x38839D92)),

          // 5. Notifications
          _buildMenuItem(
            icon: Icons.notifications_none_rounded,
            title: 'Notifications',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NotificationsScreen(),
                ),
              );
            },
          ),
          const Divider(height: 1, indent: 52, color: Color(0x38839D92)),

          // 6. Help & Support
          _buildMenuItem(
            icon: Icons.headset_mic_outlined,
            title: 'Help & Support',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HelpCenterScreen(partnerType: widget.partnerType),
                ),
              );
            },
          ),
          const Divider(height: 1, indent: 52, color: Color(0x38839D92)),

          // 7. Safety Center
          _buildMenuItem(
            icon: Icons.shield_outlined,
            title: 'Safety Center',
            onTap: _showSafetyCenterModal,
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF2A2720), size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF263431),
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }

  Widget _buildVerifiedBadge() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: const [
        Text(
          'Verified',
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF23865A),
          ),
        ),
        SizedBox(width: 4),
        Icon(
          Icons.check_circle_rounded,
          color: Color(0xFF23865A),
          size: 14,
        ),
      ],
    );
  }

  Widget _buildKycStatusBadge(String status) {
    final upper = status.trim().toUpperCase();
    final bool isApproved = upper == 'APPROVED' || upper == 'VERIFIED';
    final bool isUnderReview = upper == 'UNDER_REVIEW' ||
        upper == 'SUBMITTED' ||
        upper == 'PENDING' ||
        upper == 'IN_PROGRESS';
    final bool isRejected = upper == 'REJECTED';

    final Color color;
    final IconData icon;
    final String label;

    if (isApproved) {
      color = const Color(0xFF23865A);
      icon = Icons.check_circle_rounded;
      label = 'Verified';
    } else if (isUnderReview) {
      color = const Color(0xFFE99A35);
      icon = Icons.access_time_rounded;
      label = 'Under Review';
    } else if (isRejected) {
      color = const Color(0xFFD94B45);
      icon = Icons.cancel_rounded;
      label = 'Action Needed';
    } else {
      color = const Color(0xFF78857F);
      icon = Icons.pending_actions_rounded;
      label = 'Pending';
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
        const SizedBox(width: 4),
        Icon(
          icon,
          color: color,
          size: 14,
        ),
      ],
    );
  }

  void _showKycDocumentsModal(PartnerProfile profile) {
    final upper = profile.kycStatus.trim().toUpperCase();
    final bool isApproved = upper == 'APPROVED' || upper == 'VERIFIED';

    showLiquidGlassBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      backgroundColor: Colors.white,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'KYC Documents',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
                _buildKycStatusBadge(profile.kycStatus),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Required Partner Verification Documents:',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 11,
                color: Color(0xFF78857F),
              ),
            ),
            const SizedBox(height: 12),
            _buildDocStatusTile('Aadhaar Card', isApproved),
            _buildDocStatusTile('Driving License / Trade Certificate', isApproved),
            _buildDocStatusTile('Bank Passbook / Cheque', isApproved),
            _buildDocStatusTile('Profile Photo', isApproved),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF2A2720), width: 1.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Close',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocStatusTile(String title, bool isVerified) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(
            isVerified ? Icons.check_circle_rounded : Icons.access_time_rounded,
            size: 16,
            color: isVerified ? const Color(0xFF23865A) : const Color(0xFFE99A35),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2D3748),
              ),
            ),
          ),
          Text(
            isVerified ? 'Verified' : 'Submitted',
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: isVerified ? const Color(0xFF23865A) : const Color(0xFFE99A35),
            ),
          ),
        ],
      ),
    );
  }

  // ── 4. Inline Expandable Logout Pill ──────────────────────────────────────
  Widget _buildLogoutButton() {
    return Container(
      width: double.infinity,
      decoration: AppColors.claymorphicDecoration(radius: 22),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () {
                  setState(() => _isLogoutExpanded = !_isLogoutExpanded);
                },
                borderRadius: BorderRadius.circular(22),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.logout_rounded,
                        size: 18,
                        color: AppColors.error,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Logout',
                        style: TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.error,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(width: 6),
                      AnimatedRotation(
                        turns: _isLogoutExpanded ? 0.5 : 0.0,
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        child: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_isLogoutExpanded)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  padding: const EdgeInsets.all(14),
                  decoration: AppColors.formCardDecoration(radius: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Are you sure you want to log out of your OBCREW partner account?',
                        style: TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 12.5,
                          color: AppColors.textPrimary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _isLoggingOut
                                  ? null
                                  : () => setState(
                                        () => _isLogoutExpanded = false,
                                      ),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppColors.textPrimary,
                                side: const BorderSide(
                                  color: AppColors.formBorder,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 11,
                                ),
                              ),
                              child: const Text(
                                'Cancel',
                                style: TextStyle(
                                  fontFamily: 'HelveticaNeue',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _isLoggingOut ? null : _performLogout,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.error,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 11,
                                ),
                              ),
                              child: _isLoggingOut
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Confirm Logout',
                                      style: TextStyle(
                                        fontFamily: 'HelveticaNeue',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OtpVerificationDialog extends StatefulWidget {
  final String title;
  final String subtitle;
  final Future<bool> Function() onResend;
  final Future<bool> Function(String otp) onVerify;

  const _OtpVerificationDialog({
    required this.title,
    required this.subtitle,
    required this.onResend,
    required this.onVerify,
  });

  @override
  State<_OtpVerificationDialog> createState() => _OtpVerificationDialogState();
}

class _OtpVerificationDialogState extends State<_OtpVerificationDialog> {
  final _otpController = TextEditingController();
  Timer? _timer;
  int _secondsLeft = 60;
  bool _isSubmitting = false;
  bool _isResending = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _secondsLeft = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft -= 1);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final otp = _otpController.text.trim();
    if (otp.length < 4) {
      setState(() => _errorText = 'Please enter the 6-digit OTP.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    try {
      final ok = await widget.onVerify(otp);
      if (!mounted) return;
      if (ok) {
        Navigator.pop(context, true);
      } else {
        setState(() {
          _isSubmitting = false;
          _errorText = 'Invalid or expired OTP. Please try again.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = e.toString().replaceFirst('AuthException: ', '');
      });
    }
  }

  Future<void> _resend() async {
    setState(() {
      _isResending = true;
      _errorText = null;
    });
    try {
      final ok = await widget.onResend();
      if (!mounted) return;
      setState(() => _isResending = false);
      if (ok) {
        _startCooldown();
      } else {
        setState(() => _errorText = 'Failed to resend OTP. Try again.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isResending = false;
        _errorText = e.toString().replaceFirst('AuthException: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        widget.title,
        style: const TextStyle(
          fontFamily: 'HelveticaNeue',
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: Color(0xFF2A2720),
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.subtitle,
            style: const TextStyle(fontSize: 13, color: Color(0xFF78857F)),
          ),
          const SizedBox(height: 14),
          Container(
            decoration: AppColors.formCardDecoration(radius: 10),
            child: TextField(
              controller: _otpController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                letterSpacing: 6,
                fontWeight: FontWeight.bold,
              ),
              decoration: const InputDecoration(
                counterText: '',
                hintText: '••••••',
                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: _secondsLeft > 0
                ? Text(
                    'Resend in ${_secondsLeft}s',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF78857F),
                    ),
                  )
                : TextButton(
                    onPressed: _isResending ? null : _resend,
                    child: _isResending
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Resend OTP'),
                  ),
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 4),
            Text(
              _errorText!,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFFD94B45),
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFD5E24A),
            foregroundColor: const Color(0xFF2A2720),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF2A2720),
                  ),
                )
              : const Text('Verify'),
        ),
      ],
    );
  }
}

class _PhoneChangeResult {
  final String newPhone;
  final String channel;
  final String? verificationId;
  final int? resendToken;
  final String? e164Phone;
  final bool autoVerified;

  const _PhoneChangeResult({
    required this.newPhone,
    required this.channel,
    this.verificationId,
    this.resendToken,
    this.e164Phone,
    this.autoVerified = false,
  });
}

class _PhoneChangeDialog extends StatefulWidget {
  final Future<bool> Function(String rawPhone) onSendWhatsAppOtp;
  final Future<bool> Function(String rawPhone, String idToken)
      onAutoVerifiedFirebase;

  const _PhoneChangeDialog({
    required this.onSendWhatsAppOtp,
    required this.onAutoVerifiedFirebase,
  });

  @override
  State<_PhoneChangeDialog> createState() => _PhoneChangeDialogState();
}

class _PhoneChangeDialogState extends State<_PhoneChangeDialog> {
  final _phoneController = TextEditingController();
  String _selectedChannel = 'WHATSAPP';
  bool _isSending = false;
  String? _errorText;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _onContinue() async {
    final raw = _phoneController.text.trim();
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) {
      setState(() => _errorText = 'Enter a valid 10-digit mobile number.');
      return;
    }

    setState(() {
      _isSending = true;
      _errorText = null;
    });

    if (_selectedChannel == 'WHATSAPP') {
      try {
        final sent = await widget.onSendWhatsAppOtp(raw);
        if (!mounted) return;
        if (!sent) {
          setState(() {
            _isSending = false;
            _errorText = 'Could not send WhatsApp OTP. Please try again.';
          });
          return;
        }
        Navigator.pop(
          context,
          _PhoneChangeResult(newPhone: raw, channel: 'WHATSAPP'),
        );
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _isSending = false;
          _errorText = e.toString().replaceFirst('AuthException: ', '');
        });
      }
      return;
    }

    // FIREBASE SMS path
    final e164Phone = digits.startsWith('91') && digits.length == 12
        ? '+$digits'
        : '+91${digits.length >= 10 ? digits.substring(digits.length - 10) : digits}';

    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: e164Phone,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            final cred =
                await FirebaseAuth.instance.signInWithCredential(credential);
            final idToken = await cred.user?.getIdToken();
            if (idToken != null && idToken.isNotEmpty) {
              final ok = await widget.onAutoVerifiedFirebase(raw, idToken);
              if (ok && mounted) {
                Navigator.pop(
                  context,
                  _PhoneChangeResult(
                    newPhone: raw,
                    channel: 'FIREBASE',
                    e164Phone: e164Phone,
                    autoVerified: true,
                  ),
                );
              }
            }
          } catch (_) {}
        },
        verificationFailed: (FirebaseAuthException e) {
          if (!mounted) return;
          setState(() {
            _isSending = false;
            _errorText =
                e.message ?? 'Failed to send SMS verification code.';
          });
        },
        codeSent: (String verificationId, int? resendToken) {
          if (!mounted) return;
          Navigator.pop(
            context,
            _PhoneChangeResult(
              newPhone: raw,
              channel: 'FIREBASE',
              verificationId: verificationId,
              resendToken: resendToken,
              e164Phone: e164Phone,
            ),
          );
        },
        codeAutoRetrievalTimeout: (_) {},
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _errorText = e.toString().replaceFirst('AuthException: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text(
        'Change Phone Number',
        style: TextStyle(
          fontFamily: 'HelveticaNeue',
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: Color(0xFF2A2720),
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Enter your new 10-digit mobile number and choose how you want to verify it.',
            style: TextStyle(fontSize: 13, color: Color(0xFF78857F)),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: AppColors.formCardDecoration(radius: 10),
            child: TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              enabled: !_isSending,
              decoration: const InputDecoration(
                labelText: 'New Phone Number',
                hintText: 'e.g. 9876543210 or +919876543210',
                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Verification Method',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
            ),
          ),
          const SizedBox(height: 6),
          RadioGroup<String>(
            groupValue: _selectedChannel,
            onChanged: (v) {
              if (!_isSending && v != null) {
                setState(() => _selectedChannel = v);
              }
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                RadioListTile<String>(
                  value: 'WHATSAPP',
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  activeColor: Color(0xFF2A2720),
                  title: Text('WhatsApp OTP', style: TextStyle(fontSize: 15)),
                  subtitle: Text(
                    'Receive 6-digit code on WhatsApp',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                RadioListTile<String>(
                  value: 'FIREBASE',
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  activeColor: Color(0xFF263431),
                  title:
                      Text('SMS via Firebase', style: TextStyle(fontSize: 15)),
                  subtitle: Text(
                    'Receive verification SMS on device',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorText!,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFFD94B45),
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSending ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSending ? null : _onContinue,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFD5E24A),
            foregroundColor: const Color(0xFF2A2720),
          ),
          child: _isSending
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF2A2720),
                  ),
                )
              : const Text('Continue'),
        ),
      ],
    );
  }
}
