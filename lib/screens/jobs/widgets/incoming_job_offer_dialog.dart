import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/booking_models.dart';
import '../../../providers/booking_provider.dart';

/// Animated incoming job request popup shown for both Driver & Mechanic offers.
class IncomingJobOfferDialog extends ConsumerStatefulWidget {
  final BookingItem booking;
  final VoidCallback onViewMap;
  final VoidCallback onAccepted;

  const IncomingJobOfferDialog({
    super.key,
    required this.booking,
    required this.onViewMap,
    required this.onAccepted,
  });

  @override
  ConsumerState<IncomingJobOfferDialog> createState() =>
      _IncomingJobOfferDialogState();
}

class _IncomingJobOfferDialogState extends ConsumerState<IncomingJobOfferDialog>
    with SingleTickerProviderStateMixin {
  static const int _totalSeconds = 45;
  int _secondsLeft = _totalSeconds;
  Timer? _countdownTimer;
  bool _isAccepting = false;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        ref.read(activeBookingProvider.notifier).dismiss();
        Navigator.of(context, rootNavigator: true).pop();
      } else {
        setState(() => _secondsLeft -= 1);
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _handleAccept() async {
    if (_isAccepting) return;
    setState(() => _isAccepting = true);
    final ok = await ref
        .read(activeBookingProvider.notifier)
        .accept(widget.booking.id);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context, rootNavigator: true).pop();
      widget.onAccepted();
    } else {
      setState(() => _isAccepting = false);
      final err =
          ref.read(activeBookingProvider).errorMessage ?? 'Could not accept job.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          backgroundColor: const Color(0xFFD94B45),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _handleDecline() {
    ref.read(activeBookingProvider.notifier).dismiss();
    Navigator.of(context, rootNavigator: true).pop();
  }

  @override
  Widget build(BuildContext context) {
    final liveBooking = ref.watch(activeBookingProvider).booking;
    final booking = (liveBooking != null && liveBooking.id == widget.booking.id)
        ? liveBooking
        : widget.booking;
    final isMechanic = booking.serviceType == BookingServiceType.mechanic;
    final progress = (_secondsLeft / _totalSeconds).clamp(0.0, 1.0);
    final distanceText = booking.distanceKm != null
        ? '${booking.distanceKm!.toStringAsFixed(1)} km'
        : '-- km';
    final etaText =
        booking.durationMinutes != null ? '${booking.durationMinutes} min' : 'Live';

    return Material(
      color: Colors.transparent,
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 18),
          constraints: const BoxConstraints(maxWidth: 420),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.22),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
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
                child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Animated Gradient Header ─────────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                decoration: const BoxDecoration(
                  gradient: AppColors.primaryBannerGradient,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ScaleTransition(
                          scale: Tween<double>(begin: 0.94, end: 1.08).animate(
                            CurvedAnimation(
                              parent: _pulseController,
                              curve: Curves.easeInOut,
                            ),
                          ),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: const Color(0xFF2A2720).withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isMechanic
                                  ? Icons.build_circle_rounded
                                  : Icons.directions_car_rounded,
                              color: const Color(0xFF2A2720),
                              size: 22,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isMechanic
                                    ? 'NEW SERVICE REQUEST'
                                    : 'NEW RIDE REQUEST',
                                style: const TextStyle(
                                  fontFamily: 'HelveticaNeue',
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF2A2720),
                                  letterSpacing: 0.4,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                booking.shortId,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'HelveticaNeue',
                                  fontSize: 10.5,
                                  color: Color(0xFF2A2720),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _secondsLeft <= 10
                                ? const Color(0xFFD94B45)
                                : const Color(0xFF2A2720).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_secondsLeft}s',
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _secondsLeft <= 10
                                  ? Colors.white
                                  : const Color(0xFF2A2720),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 4,
                        backgroundColor: Colors.white.withValues(alpha: 0.22),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _secondsLeft <= 10
                              ? const Color(0xFFFCA5A5)
                              : Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Body: Locations, Vehicle/Dropoff & Metrics ───────────────
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _LocationRow(
                      icon: isMechanic
                          ? Icons.location_on_rounded
                          : Icons.my_location_rounded,
                      iconColor: AppColors.primary,
                      title: isMechanic ? 'Service Location' : 'Pickup',
                      address: booking.displayPickup,
                    ),
                    if (!isMechanic &&
                        booking.dropoffAddress != null &&
                        booking.dropoffAddress!.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _LocationRow(
                        icon: Icons.flag_rounded,
                        iconColor: const Color(0xFFD94B45),
                        title: 'Drop-off',
                        address: booking.displayDropoff,
                      ),
                    ] else if (isMechanic) ...[
                      const SizedBox(height: 10),
                      _LocationRow(
                        icon: Icons.home_repair_service_rounded,
                        iconColor: AppColors.primaryDeep,
                        title: 'Vehicle / Issue',
                        address: booking.vehicle?.displayName ??
                            (booking.notes?.trim().isNotEmpty == true
                                ? booking.notes!.trim()
                                : 'On-Site Vehicle Breakdown'),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.scaffoldCanvas,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _MetricTile(
                              label: 'Distance',
                              value: distanceText,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 26,
                            color: AppColors.cardBorder,
                          ),
                          Expanded(
                            child: _MetricTile(label: 'ETA', value: etaText),
                          ),
                          Container(
                            width: 1,
                            height: 26,
                            color: AppColors.cardBorder,
                          ),
                          Expanded(
                            child: _MetricTile(
                              label: 'Est. Earn',
                              value: booking.fare.formattedCrewEarning,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── Action Buttons ─────────────────────────────────────
                    SizedBox(
                      width: double.infinity,
                      height: 38,
                      child: OutlinedButton.icon(
                        onPressed: _isAccepting
                            ? null
                            : () {
                                Navigator.of(context, rootNavigator: true)
                                    .pop();
                                widget.onViewMap();
                              },
                        icon: const Icon(
                          Icons.map_outlined,
                          size: 15,
                          color: AppColors.primary,
                        ),
                        label: const Text(
                          'VIEW ON MAP',
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          side: const BorderSide(
                            color: AppColors.primary,
                            width: 1.2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: SizedBox(
                            height: 44,
                            child: OutlinedButton(
                              onPressed: _isAccepting ? null : _handleDecline,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFD94B45),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                side: const BorderSide(
                                  color: Color(0xFFFCA5A5),
                                  width: 1.2,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'DECLINE',
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontFamily: 'HelveticaNeue',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 3,
                          child: SizedBox(
                            height: 44,
                            child: ElevatedButton(
                              onPressed: _isAccepting ? null : _handleAccept,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.brandLime,
                                foregroundColor: AppColors.brandTeal,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: _isAccepting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.brandTeal,
                                      ),
                                    )
                                  : FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        isMechanic
                                            ? 'ACCEPT JOB'
                                            : 'ACCEPT TRIP',
                                        maxLines: 1,
                                        style: const TextStyle(
                                          fontFamily: 'HelveticaNeue',
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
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
          ),
        ),
      ),
    );
  }
}

class _LocationRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String address;

  const _LocationRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.address,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: iconColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textBrandMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                address,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 11,
                  color: AppColors.textPrimary,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;

  const _MetricTile({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 9.5,
            color: AppColors.textBrandMuted,
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }
}
