import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A 4-digit OTP verification dialog displayed when crew needs to confirm
/// physical presence with the customer before starting the job.
///
/// Returns the entered 4-character OTP string when confirmed, or null if dismissed.
Future<String?> showBookingOtpDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => const _BookingOtpDialog(),
  );
}

class _BookingOtpDialog extends StatefulWidget {
  const _BookingOtpDialog();

  @override
  State<_BookingOtpDialog> createState() => _BookingOtpDialogState();
}

class _BookingOtpDialogState extends State<_BookingOtpDialog> {
  final List<TextEditingController> _controllers =
      List.generate(4, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(4, (_) => FocusNode());
  String _error = '';

  @override
  void initState() {
    super.initState();
    // Auto-focus first field after frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNodes[0].requestFocus();
    });
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _otp => _controllers.map((c) => c.text).join();

  void _onDigitChanged(int index, String value) {
    setState(() => _error = '');
    if (value.length == 1 && index < 3) {
      _focusNodes[index + 1].requestFocus();
    }
    // If a full 4-digit value was pasted into the first field
    if (index == 0 && value.length == 4) {
      for (int i = 0; i < 4; i++) {
        _controllers[i].text = value[i];
      }
      _focusNodes[3].requestFocus();
      setState(() {});
    }
  }

  void _onKeyEvent(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _focusNodes[index - 1].requestFocus();
      _controllers[index - 1].clear();
    }
  }

  void _confirm() {
    final otp = _otp;
    if (otp.length < 4) {
      setState(() => _error = 'Please enter all 4 digits.');
      return;
    }
    Navigator.of(context).pop(otp);
  }

  void _cancel() {
    Navigator.of(context).pop(null);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.90),
                  const Color(0xFFEAF2EF).withValues(alpha: 0.84),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.92),
                width: 1.3,
              ),
            ),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
          // ── Icon ──────────────────────────────────────────────────────────
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: Color(0x38839D92),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lock_open_rounded,
              color: Color(0xFF2A2720),
              size: 30,
            ),
          ),
          const SizedBox(height: 14),

          // ── Title ─────────────────────────────────────────────────────────
          const Text(
            'Enter Customer OTP',
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Ask the customer for their 4-digit OTP to verify your presence.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 11.5,
              color: Color(0xFF78857F),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),

          // ── 4-Digit Input Grid (responsive) ──────────────────────────────
          LayoutBuilder(
            builder: (context, constraints) {
              // Fit 4 boxes + 8px gap each inside available width with 16px
              // total edge breathing room; clamp between 42 and 58 dp.
              final boxSize =
                  ((constraints.maxWidth - 16) / 4 - 8).clamp(42.0, 58.0);
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (i) {
                  return Container(
                    width: boxSize,
                    height: boxSize + 4,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FFFE),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _focusNodes[i].hasFocus
                            ? const Color(0xFF2A2720)
                            : const Color(0x38839D92),
                        width: 1.6,
                      ),
                    ),
                    child: KeyboardListener(
                      focusNode: FocusNode(),
                      onKeyEvent: (e) => _onKeyEvent(i, e),
                      child: TextField(
                        controller: _controllers[i],
                        focusNode: _focusNodes[i],
                        textAlign: TextAlign.center,
                        maxLength: 1,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        style: TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: boxSize * 0.40,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF2A2720),
                        ),
                        decoration: const InputDecoration(
                          counterText: '',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                        ),
                        onChanged: (val) => _onDigitChanged(i, val),
                      ),
                    ),
                  );
                }),
              );
            },
          ),

          // ── Error Message ─────────────────────────────────────────────────
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              _error,
              style: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 11,
                color: Color(0xFFD94B45),
              ),
            ),
          ],

          const SizedBox(height: 20),

          // ── Action Buttons ────────────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _cancel,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: const BorderSide(color: Color(0xFFA3B197)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF78857F),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: _confirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD5E24A),
                    foregroundColor: const Color(0xFF2A2720),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Verify',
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
      ),
      ),
      ),
      ),
    );
  }
}
