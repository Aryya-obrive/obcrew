import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../domain/entities/auth/auth_models.dart';
import '../../../../providers/auth_provider.dart';

/// Modal bottom sheet for WhatsApp 6-digit OTP verification.
/// Matches the official OBCrew brand design (#1A817F) with WhatsApp accenting (#25D366).
class WhatsAppOtpBottomSheet extends ConsumerStatefulWidget {
  final String phoneNumber;
  final String role; // "DRIVER" or "MECHANIC"
  final bool startInSmsMode;
  final Future<void> Function(AuthUser user) onVerified;
  final void Function(String message)? onRoleConflict;

  const WhatsAppOtpBottomSheet({
    super.key,
    required this.phoneNumber,
    required this.role,
    this.startInSmsMode = false,
    required this.onVerified,
    this.onRoleConflict,
  });

  @override
  ConsumerState<WhatsAppOtpBottomSheet> createState() =>
      _WhatsAppOtpBottomSheetState();
}

class _WhatsAppOtpBottomSheetState
    extends ConsumerState<WhatsAppOtpBottomSheet> {
  static const int _otpLength = 6;
  final List<TextEditingController> _controllers =
      List.generate(_otpLength, (_) => TextEditingController());
  final List<FocusNode> _focusNodes =
      List.generate(_otpLength, (_) => FocusNode());

  int _resendCountdown = 60;
  Timer? _countdownTimer;
  bool _isVerifying = false;
  bool _isResending = false;
  bool _isSmsMode = false;
  String? _smsVerificationId;
  bool _isSendingSms = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _isSmsMode = widget.startInSmsMode;
    _startCountdown();
    if (widget.startInSmsMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _sendSmsOtp();
      });
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    setState(() {
      _resendCountdown = 60;
    });
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendCountdown > 1) {
        if (mounted) {
          setState(() {
            _resendCountdown--;
          });
        }
      } else {
        timer.cancel();
        if (mounted) {
          setState(() {
            _resendCountdown = 0;
          });
        }
      }
    });
  }

  String get _otpCode {
    return _controllers.map((c) => c.text).join();
  }

  String get _maskedPhone {
    final clean = widget.phoneNumber.replaceAll(RegExp(r'\D'), '');
    if (clean.length >= 10) {
      final last4 = clean.substring(clean.length - 4);
      return '+91 ••••• ••$last4';
    }
    return widget.phoneNumber;
  }

  void _onDigitChanged(int index, String value) {
    if (value.length > 1) {
      // Handle paste of full 6-digit code
      final digits = value.replaceAll(RegExp(r'\D'), '');
      if (digits.isNotEmpty) {
        for (int i = 0; i < _otpLength; i++) {
          if (i < digits.length) {
            _controllers[i].text = digits[i];
          }
        }
        final nextIndex = digits.length < _otpLength ? digits.length : _otpLength - 1;
        _focusNodes[nextIndex].requestFocus();
        setState(() {});
        if (digits.length >= _otpLength) {
          _verifyOtp();
        }
      }
      return;
    }

    if (value.isNotEmpty) {
      if (index < _otpLength - 1) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
        if (_otpCode.length == _otpLength) {
          _verifyOtp();
        }
      }
    }
    setState(() {});
  }

  Future<void> _sendSmsOtp() async {
    setState(() {
      _isSendingSms = true;
      _errorMessage = null;
    });

    await ref.read(authNotifierProvider.notifier).sendFirebasePhoneOtp(
          phone: widget.phoneNumber,
          role: widget.role,
          onCodeSent: (verificationId, resendToken) {
            if (!mounted) return;
            setState(() {
              _isSmsMode = true;
              _smsVerificationId = verificationId;
              _isSendingSms = false;
            });
            _startCountdown();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Firebase SMS OTP sent to your phone!'),
                backgroundColor: Color(0xFF2A2720),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          onError: (err) {
            if (!mounted) return;
            setState(() {
              _isSendingSms = false;
              _errorMessage = err;
            });
          },
          onAutoVerified: (user) async {
            if (!mounted) return;
            await widget.onVerified(user);
          },
        );
  }

  Future<void> _resendOtp() async {
    if (_resendCountdown > 0 || _isResending || _isSendingSms) return;

    if (_isSmsMode) {
      await _sendSmsOtp();
      return;
    }

    setState(() {
      _isResending = true;
      _errorMessage = null;
    });

    final success = await ref.read(authNotifierProvider.notifier).sendWhatsAppOtp(
          phone: widget.phoneNumber,
          role: widget.role,
        );

    if (!mounted) return;
    setState(() {
      _isResending = false;
    });

    if (success) {
      _startCountdown();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('New OTP sent to your WhatsApp!'),
          backgroundColor: const Color(0xFF2A2720),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } else {
      final authState = ref.read(authNotifierProvider);
      setState(() {
        _errorMessage = authState.errorMessage ?? 'Failed to resend OTP.';
      });
    }
  }

  Future<void> _verifyOtp() async {
    final otp = _otpCode.trim();
    if (otp.length != _otpLength || _isVerifying) return;

    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      bool success = false;
      if (_isSmsMode) {
        if (_smsVerificationId == null) {
          setState(() {
            _isVerifying = false;
            _errorMessage =
                'SMS session not ready yet. Please tap Resend SMS Code.';
          });
          return;
        }
        success = await ref
            .read(authNotifierProvider.notifier)
            .verifyFirebasePhoneOtp(
              verificationId: _smsVerificationId!,
              smsCode: otp,
              phone: widget.phoneNumber,
              role: widget.role,
            );
      } else {
        success = await ref
            .read(authNotifierProvider.notifier)
            .verifyWhatsAppOtp(
              phone: widget.phoneNumber,
              otp: otp,
              role: widget.role,
            );
      }

      if (!mounted) return;

      if (success) {
        final authUser = ref.read(authNotifierProvider).user;
        if (authUser != null) {
          await widget.onVerified(authUser);
        }
      } else {
        final authState = ref.read(authNotifierProvider);
        final err = authState.errorMessage ?? 'Invalid verification code.';
        if ((err.contains('registered as a') ||
                err.contains('different role')) &&
            widget.onRoleConflict != null) {
          Navigator.pop(context);
          widget.onRoleConflict!(err);
          return;
        }
        setState(() {
          _isVerifying = false;
          _errorMessage = err;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _errorMessage = e.toString().replaceFirst('AuthException: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isComplete = _otpCode.length == _otpLength;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 16,
        bottom: bottomInset > 0 ? bottomInset + 16 : 28,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFA3B197),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),

            // Channel Brand Icon Badge
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: _isSmsMode
                    ? const Color(0xFF2A2720).withValues(alpha: 0.12)
                    : const Color(0xFF25D366).withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  _isSmsMode
                      ? Icons.sms_rounded
                      : Icons.chat_bubble_rounded,
                  color: _isSmsMode
                      ? const Color(0xFF2A2720)
                      : const Color(0xFF25D366),
                  size: 28,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Title
            Text(
              _isSmsMode ? 'Verify SMS OTP' : 'Verify WhatsApp OTP',
              style: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2A2720),
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 8),

            // Subtitle with masked phone
            Text(
              _isSmsMode
                  ? 'Enter the 6-digit SMS code sent via Firebase to\n$_maskedPhone'
                  : 'Enter the 6-digit code sent to your WhatsApp at\n$_maskedPhone',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 12,
                color: Color(0xFF78857F),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 10),

            // Dev helper chip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF2A2720).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Test OTP: 123456',
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2A2720),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // 6-digit PIN Boxes
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(_otpLength, (index) {
                final isFilled = _controllers[index].text.isNotEmpty;

                return SizedBox(
                  width: 46,
                  height: 52,
                  child: KeyboardListener(
                    focusNode: FocusNode(),
                    onKeyEvent: (event) {
                      if (event is KeyDownEvent &&
                          event.logicalKey == LogicalKeyboardKey.backspace) {
                        if (_controllers[index].text.isEmpty && index > 0) {
                          _focusNodes[index - 1].requestFocus();
                          _controllers[index - 1].clear();
                        }
                      }
                    },
                    child: TextField(
                      controller: _controllers[index],
                      focusNode: _focusNodes[index],
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 1,
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2A2720),
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: InputDecoration(
                        counterText: '',
                        filled: true,
                        fillColor: isFilled
                            ? AppColors.formCard
                            : AppColors.background,
                        contentPadding: EdgeInsets.zero,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: isFilled
                                ? AppColors.brandContrast
                                : AppColors.formBorder,
                            width: 1.4,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: AppColors.brandContrast,
                            width: 1.8,
                          ),
                        ),
                      ),
                      onChanged: (val) => _onDigitChanged(index, val),
                    ),
                  ),
                );
              }),
            ),

            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFCA5A5)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: Color(0xFFD94B45),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 11.5,
                          color: Color(0xFFD94B45),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: (isComplete && !_isVerifying) ? _verifyOtp : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD5E24A),
                  foregroundColor: const Color(0xFF2A2720),
                  disabledBackgroundColor:
                      const Color(0xFFD5E24A).withValues(alpha: 0.45),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
                child: _isVerifying
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Color(0xFF2A2720),
                          strokeWidth: 2.2,
                        ),
                      )
                    : const Text(
                        'Verify & Continue',
                        style: TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2A2720),
                          letterSpacing: 0.5,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 18),

            // Resend Timer Row
            if (_resendCountdown > 0)
              Text(
                _isSmsMode
                    ? 'Resend SMS code in ${_resendCountdown}s'
                    : 'Resend WhatsApp code in ${_resendCountdown}s',
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 12,
                  color: Color(0xFF78857F),
                ),
              )
            else
              TextButton(
                onPressed: (_isResending || _isSendingSms) ? null : _resendOtp,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(50, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: (_isResending || _isSendingSms)
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.8,
                          color: Color(0xFF2A2720),
                        ),
                      )
                    : Text(
                        _isSmsMode ? 'Resend SMS Code' : 'Resend WhatsApp Code',
                        style: const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2A2720),
                          decoration: TextDecoration.underline,
                        ),
                      ),
              ),

            const SizedBox(height: 10),

            // Dual OTP Toggle: Switch between WhatsApp and SMS
            TextButton.icon(
              onPressed: (_isSendingSms || _isResending)
                  ? null
                  : () {
                      if (_isSmsMode) {
                        setState(() {
                          _isSmsMode = false;
                        });
                        _resendOtp();
                      } else {
                        _sendSmsOtp();
                      }
                    },
              icon: _isSendingSms
                  ? const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.6,
                        color: Color(0xFF2A2720),
                      ),
                    )
                  : Icon(
                      _isSmsMode
                          ? Icons.chat_bubble_outline_rounded
                          : Icons.sms_outlined,
                      size: 15,
                      color: const Color(0xFF2A2720),
                    ),
              label: Text(
                _isSmsMode
                    ? 'Send code via WhatsApp instead'
                    : "Didn't receive WhatsApp code? Send SMS",
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2A2720),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Cancel / Change Number Action
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(50, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Change Phone Number',
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 11.5,
                  color: Color(0xFF78857F),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
