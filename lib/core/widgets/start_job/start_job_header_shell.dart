import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../providers/start_job_banner_provider.dart';
import '../../theme/app_colors.dart';

/// Shared physics, timing, meta-bar, haptic latch, and play-once auto-dismiss
/// wrapper for [SeatBeltRideHeader] and [MechanicTorqueHeader].
class StartJobHeaderShell extends StatefulWidget {
  static const double stripHeight = 62.0;
  static const Duration storyDuration = Duration(milliseconds: 1900);
  static const Duration dismissDelay = Duration(milliseconds: 1100);
  static const Duration dismissAnimDuration = Duration(milliseconds: 440);
  static const double latchThreshold = 0.75;

  final String onceKey;
  final String pendingLabel;
  final String lockedLabel;
  final String? customerName;
  final String? bookingCode;
  final VoidCallback? onTap;
  final VoidCallback? onDismissed;
  final CustomPainter Function(double progress) painterBuilder;

  const StartJobHeaderShell({
    super.key,
    required this.onceKey,
    required this.pendingLabel,
    required this.lockedLabel,
    required this.painterBuilder,
    this.customerName,
    this.bookingCode,
    this.onTap,
    this.onDismissed,
  });

  @override
  State<StartJobHeaderShell> createState() => _StartJobHeaderShellState();
}

class _StartJobHeaderShellState extends State<StartJobHeaderShell>
    with TickerProviderStateMixin {
  late final AnimationController _storyController;
  late final AnimationController _dismissController;
  Timer? _holdTimer;
  bool _hasLatched = false;
  bool _isDismissed = false;
  bool _didNotifyDismiss = false;

  @override
  void initState() {
    super.initState();

    _storyController = AnimationController(
      vsync: this,
      duration: StartJobHeaderShell.storyDuration,
    );
    _dismissController = AnimationController(
      vsync: this,
      duration: StartJobHeaderShell.dismissAnimDuration,
    );

    if (StartJobPlaybackRegistry.hasPlayed(widget.onceKey)) {
      _isDismissed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _finishDismiss();
      });
      return;
    }

    _storyController.addListener(_onStoryTick);
    _storyController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted && !_isDismissed) {
        _holdTimer?.cancel();
        _holdTimer = Timer(StartJobHeaderShell.dismissDelay, () {
          if (!mounted || _isDismissed) return;
          _dismissController.forward().whenComplete(() {
            if (!mounted) return;
            StartJobPlaybackRegistry.markPlayed(widget.onceKey);
            setState(() => _isDismissed = true);
            _finishDismiss();
          });
        });
      }
    });

    _storyController.forward();
  }

  void _onStoryTick() {
    if (!_hasLatched &&
        _storyController.value >= StartJobHeaderShell.latchThreshold) {
      _hasLatched = true;
      HapticFeedback.mediumImpact();
    }
  }

  void _finishDismiss() {
    if (_didNotifyDismiss) return;
    _didNotifyDismiss = true;
    widget.onDismissed?.call();
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _storyController.removeListener(_onStoryTick);
    _storyController.dispose();
    _dismissController.dispose();
    super.dispose();
  }

  String _buildSubtitle() {
    final name = widget.customerName?.trim() ?? '';
    final code = widget.bookingCode?.trim() ?? '';
    if (name.isNotEmpty && code.isNotEmpty) return '$name • $code';
    if (name.isNotEmpty) return name;
    return code;
  }

  @override
  Widget build(BuildContext context) {
    if (_isDismissed) return const SizedBox.shrink();

    final subtitle = _buildSubtitle();

    return Material(
      type: MaterialType.transparency,
      child: AnimatedBuilder(
        animation: _dismissController,
        builder: (context, child) {
          final exitT = Curves.easeInCubic.transform(_dismissController.value);
          return Opacity(
            opacity: (1.0 - exitT).clamp(0.0, 1.0),
            child: FractionalTranslation(
              translation: Offset(0, -exitT),
              child: child,
            ),
          );
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: AppColors.textPrimary.withValues(alpha: 0.12),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: AnimatedBuilder(
              animation: _storyController,
              builder: (context, _) {
                final r = _storyController.value.clamp(0.0, 1.0);
                final isLocked = r >= StartJobHeaderShell.latchThreshold;
                final dotColor =
                    isLocked ? AppColors.success : AppColors.warning;
                final statusLabel =
                    isLocked ? widget.lockedLabel : widget.pendingLabel;

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Top 62pt physics CustomPaint strip
                    SizedBox(
                      width: double.infinity,
                      height: StartJobHeaderShell.stripHeight,
                      child: CustomPaint(
                        painter: widget.painterBuilder(r),
                      ),
                    ),

                    // Meta bar below strip (white @ 0.94, 8px dot, label, subtitle)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        border: Border(
                          bottom: BorderSide(
                            color: AppColors.textPrimary.withValues(alpha: 0.10),
                            width: 0.8,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: dotColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            statusLabel,
                            style: const TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (subtitle.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                subtitle,
                                textAlign: TextAlign.right,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'HelveticaNeue',
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
