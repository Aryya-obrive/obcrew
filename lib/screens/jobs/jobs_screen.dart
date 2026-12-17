import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/obcrew_loading_view.dart';
import '../../core/utils/map_navigation_helper.dart';
import '../../domain/entities/booking_models.dart';
import '../../domain/entities/partner_type.dart';
import '../../domain/entities/trip_models.dart';
import '../../providers/booking_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/notification_provider.dart';
import '../my_trips/trip_completed_screen.dart';
import '../notifications/notifications_screen.dart';
import 'widgets/booking_cancel_bottom_sheet.dart';
import 'widgets/booking_otp_dialog.dart';
import 'widgets/job_interactive_map_widget.dart';
import 'widgets/report_incident_bottom_sheet.dart';

class JobsScreen extends ConsumerStatefulWidget {
  final PartnerType partnerType;
  final VoidCallback? onBack;

  const JobsScreen({
    super.key,
    this.partnerType = PartnerType.driver,
    this.onBack,
  });

  @override
  ConsumerState<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends ConsumerState<JobsScreen> {
  // ── Countdown Timer for Incoming Dispatched Booking ───────────────────────
  int _secondsRemaining = 45;
  Timer? _countdownTimer;
  String? _lastDispatchedId;

  @override
  void initState() {
    super.initState();
    // Kick off background poll while this screen is open
    _scheduleRefresh();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _scheduleRefresh() {
    // Refresh the booking list every 12 seconds while the screen is open
    Future.delayed(const Duration(seconds: 12), () {
      if (mounted) {
        ref.read(myBookingsProvider.notifier).refresh();
        _scheduleRefresh();
      }
    });
  }

  /// Starts or resets the 30-second auto-decline countdown for dispatched bookings
  void _startCountdown(String bookingId) {
    if (_lastDispatchedId == bookingId) return; // Already counting for this booking
    _lastDispatchedId = bookingId;
    _countdownTimer?.cancel();
    setState(() => _secondsRemaining = 45);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        timer.cancel();
        // Auto-decline: just dismiss the active booking display
        ref.read(activeBookingProvider.notifier).dismiss();
      }
    });
  }

  // ── Accept Action ─────────────────────────────────────────────────────────
  Future<void> _handleAccept(BookingItem booking) async {
    _countdownTimer?.cancel();
    final success = await ref
        .read(activeBookingProvider.notifier)
        .accept(booking.id);
    if (mounted && !success) {
      final err = ref.read(activeBookingProvider).errorMessage ?? 'Failed to accept.';
      _showError(err);
    }
  }

  // ── Arrive Action ─────────────────────────────────────────────────────────
  Future<void> _handleArrive(BookingItem booking) async {
    final success = await ref
        .read(activeBookingProvider.notifier)
        .arrive(booking.id);
    if (mounted && !success) {
      final err = ref.read(activeBookingProvider).errorMessage ?? 'Failed to mark arrived.';
      _showError(err);
    }
  }

  // ── Start with OTP ────────────────────────────────────────────────────────
  Future<void> _handleStartOtp(BookingItem booking) async {
    if (!mounted) return;
    final otp = await showBookingOtpDialog(context);
    if (otp == null || !mounted) return;
    final success = await ref
        .read(activeBookingProvider.notifier)
        .startWithOtp(booking.id, otp);
    if (mounted && !success) {
      final err = ref.read(activeBookingProvider).errorMessage ?? 'OTP verification failed.';
      _showError(err);
    }
  }

  // ── Complete Action ───────────────────────────────────────────────────────
  Future<void> _handleComplete(BookingItem booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        title: const Text(
          'Complete Trip?',
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontWeight: FontWeight.w700,
            fontSize: 17,
            color: Color(0xFF2A2720),
          ),
        ),
        content: const Text(
          'Confirm that the service has been fully delivered to the customer.',
          style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 12, color: Color(0xFF78857F)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel',
                style: TextStyle(fontFamily: 'HelveticaNeue', color: Color(0xFF78857F))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD5E24A),
              foregroundColor: const Color(0xFF2A2720),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Complete',
                style: TextStyle(fontFamily: 'HelveticaNeue', fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final success = await ref
        .read(activeBookingProvider.notifier)
        .complete(booking.id);
    if (mounted) {
      if (success) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TripCompletedScreen(
              partnerType: widget.partnerType,
              partnerName: 'Crew Partner',
              details: TripCompletedDetails(
                tripId: booking.shortId,
                bookingId: booking.id,
                customerName: booking.customer?.fullName,
                partnerName: 'Crew Partner',
                earnedAmount: booking.fare.crewEarning ?? (booking.fare.effectiveFare * 0.85),
                pickupLocation: booking.displayPickup,
                dropLocation: booking.displayDropoff,
                timestampText: 'Just now',
                rideCategory: booking.serviceType == BookingServiceType.driver
                    ? 'Driver Trip'
                    : 'Mechanic Service',
                distanceKm: 5.0,
                durationText: 'Completed',
                tripFare: booking.fare.effectiveFare,
                platformFee: booking.fare.effectiveFare * 0.15,
                paymentMethod: 'Wallet Transfer',
              ),
            ),
          ),
        );
      } else {
        final err = ref.read(activeBookingProvider).errorMessage ?? 'Failed to complete.';
        _showError(err);
      }
    }
  }

  // ── Cancel Action ─────────────────────────────────────────────────────────
  Future<void> _handleCancel(BookingItem booking) async {
    final reason = await showBookingCancelBottomSheet(
      context,
      bookingCode: booking.shortId,
      bookingId: booking.id,
    );
    if (reason == null || !mounted) return;
    final success = await ref
        .read(activeBookingProvider.notifier)
        .cancel(booking.id, reason);
    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Booking cancelled successfully.'),
            backgroundColor: const Color(0xFF2A2720),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      } else {
        final err = ref.read(activeBookingProvider).errorMessage ?? 'Failed to cancel booking.';
        _showError(err);
      }
    }
  }

  // ── Decline (Dismiss) ─────────────────────────────────────────────────────
  void _handleDecline() {
    _countdownTimer?.cancel();
    ref.read(activeBookingProvider.notifier).dismiss();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Request declined. Looking for next trip...'),
          backgroundColor: const Color(0xFF374151),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFD94B45),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeState = ref.watch(activeBookingProvider);
    final bookingsState = ref.watch(myBookingsProvider);
    final isDriver = widget.partnerType == PartnerType.driver;
    final booking = activeState.booking;

    // If a dispatched booking appears, start the countdown
    if (booking != null && booking.canAccept) {
      _startCountdown(booking.id);
    } else if (booking == null || !booking.isActive) {
      _countdownTimer?.cancel();
    }

    return Scaffold(
      backgroundColor: const Color(0xFFD0DDD4),
      appBar: _buildAppBar(),
      body: activeState.isLoading && booking == null
          ? const ObCrewLoadingView(backgroundColor: Color(0xFFD0DDD4))
          : booking != null && booking.isActive
              ? _buildActiveJobView(booking, isDriver)
              : _buildIdleView(bookingsState, isDriver),
    );
  }

  // ── AppBar ────────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    final unreadCount = ref.watch(unreadNotificationCountProvider);
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            color: Color(0xFF263431), size: 20),
        onPressed: () {
          if (widget.onBack != null) {
            widget.onBack!();
          } else if (Navigator.canPop(context)) {
            Navigator.pop(context);
          }
        },
      ),
      centerTitle: true,
      title: const Text(
        'Jobs',
        style: TextStyle(
          fontFamily: 'HelveticaNeue',
          color: Color(0xFF263431),
          fontWeight: FontWeight.w900,
          fontSize: 18,
          letterSpacing: 0.5,
        ),
      ),
      actions: [
        Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.notifications_none_rounded,
                  color: Color(0xFF263431), size: 24),
              onPressed: () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const NotificationsScreen()));
              },
            ),
            if (unreadCount > 0)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                      color: Color(0xFFD94B45), shape: BoxShape.circle),
                ),
              ),
          ],
        ),
        const SizedBox(width: 6),
      ],
    );
  }

  // ── Idle State: No Active Booking ─────────────────────────────────────────
  Widget _buildIdleView(MyBookingsState bookingsState, bool isDriver) {
    return RefreshIndicator(
      color: const Color(0xFF2A2720),
      onRefresh: () => ref.read(myBookingsProvider.notifier).refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            // Error state
            if (bookingsState.errorMessage != null)
              _buildInfoBanner(
                icon: Icons.error_outline,
                message: bookingsState.errorMessage!,
                color: const Color(0xFFD94B45),
              ),

            // Waiting for dispatch
            const SizedBox(height: 20),
            _buildWaitingCard(isDriver),
            const SizedBox(height: 20),
            const JobInteractiveMapWidget(height: 270),
            const SizedBox(height: 20),
            _buildProTipCard(),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  Widget _buildWaitingCard(bool isDriver) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: const Color(0xFFD5E24A),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFF2A2720).withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.search_rounded, color: Color(0xFF2A2720), size: 28),
          ),
          const SizedBox(height: 14),
          const Text(
            'Waiting for Requests',
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              color: Color(0xFF2A2720),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isDriver
                ? 'Stay online. Trip requests will appear here.'
                : 'Stay online. Nearby service requests will appear here.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              color: Color(0xFF263431),
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // ── Active Job View: Status-Driven ────────────────────────────────────────
  Widget _buildActiveJobView(BookingItem booking, bool isDriver) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Status Banner
          _buildStatusBanner(booking),
          const SizedBox(height: 16),

          // 2. Map (live booking coordinates + route bounds)
          JobInteractiveMapWidget(
            height: 240,
            pickupLat: booking.pickupLat,
            pickupLng: booking.pickupLng,
            pickupAddress: booking.pickupAddress,
            dropoffLat: booking.dropoffLat,
            dropoffLng: booking.dropoffLng,
            dropoffAddress: booking.dropoffAddress,
            distanceKm: booking.distanceKm,
            durationMinutes: booking.durationMinutes,
          ),
          const SizedBox(height: 16),

          // 3. Trip Details
          _buildTripDetailsCard(booking, isDriver),
          const SizedBox(height: 16),

          // 4. Pro Tip or completion card
          if (booking.canComplete)
            _buildEarningsPreviewCard(booking)
          else
            _buildProTipCard(),
          const SizedBox(height: 20),

          // 5. Action Buttons
          _buildActionButtons(booking, isDriver),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  // ── Status Banner ─────────────────────────────────────────────────────────
  Widget _buildStatusBanner(BookingItem booking) {
    final isDeclined = !booking.isActive;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2720),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  booking.serviceType == BookingServiceType.driver
                      ? 'Driver Request'
                      : 'Mechanic Request',
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    color: Color(0xFF8CD8C9),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isDeclined ? 'Request Declined' : booking.status.displayName,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // Timer badge (only for dispatched state)
          if (booking.canAccept)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFA3B197),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.timer_outlined, color: Color(0xFF2A2720), size: 15),
                      const SizedBox(width: 4),
                      Text(
                        '${_secondsRemaining}s',
                        style: const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          color: Color(0xFF263431),
                          fontWeight: FontWeight.w900,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Auto decline in',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      color: Color(0xFF263431),
                      fontSize: 8,
                    ),
                  ),
                ],
              ),
            ),

          // Status icon badge for non-dispatched states
          if (!booking.canAccept)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFA3B197),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                _statusIcon(booking.status),
                color: const Color(0xFF2A2720),
                size: 22,
              ),
            ),
        ],
      ),
    );
  }

  IconData _statusIcon(BookingStatus status) {
    switch (status) {
      case BookingStatus.accepted:
        return Icons.navigation_rounded;
      case BookingStatus.arrived:
        return Icons.location_on_rounded;
      case BookingStatus.inProgress:
        return Icons.play_circle_fill_rounded;
      case BookingStatus.completed:
        return Icons.check_circle_rounded;
      default:
        return Icons.info_outline;
    }
  }

  // ── Trip Details Card ─────────────────────────────────────────────────────
  Widget _buildTripDetailsCard(BookingItem booking, bool isDriver) {
    final customer = booking.customer;
    final vehicle = booking.vehicle;

    String? pickupDistanceBadge;
    if (booking.pickupLat != null && booking.pickupLng != null) {
      final driverLoc = ref.watch(driverLocationStreamProvider).value;
      if (driverLoc != null) {
        final km = Geolocator.distanceBetween(
              driverLoc.latitude,
              driverLoc.longitude,
              booking.pickupLat!,
              booking.pickupLng!,
            ) /
            1000.0;
        final mins = (km * 3).round().clamp(1, 999);
        final kmText = km < 1.0
            ? '${(km * 1000).round()} m'
            : '${km.toStringAsFixed(1)} km';
        pickupDistanceBadge = '$kmText away • ~$mins min';
      }
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x38839D92), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Top estimate grid
          Row(
            children: [
              Expanded(
                child: _buildEstimateColumn(
                  label: 'Estimated Fare',
                  value: booking.fare.formattedFare,
                ),
              ),
              Container(height: 38, width: 1, color: const Color(0xFFA3B197), margin: const EdgeInsets.symmetric(horizontal: 4)),
              Expanded(
                child: _buildEstimateColumn(
                  label: 'Booking ID',
                  value: booking.shortId,
                ),
              ),
              Container(height: 38, width: 1, color: const Color(0xFFA3B197), margin: const EdgeInsets.symmetric(horizontal: 4)),
              Expanded(
                child: _buildEstimateColumn(
                  label: 'Your Earn',
                  value: booking.fare.formattedCrewEarning,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: Color(0x38839D92), thickness: 1, height: 1),
          const SizedBox(height: 10),

          // Location rows
          _buildDetailRow(
            icon: Icons.my_location_rounded,
            title: 'Pickup',
            value: booking.displayPickup,
            badgeText: pickupDistanceBadge,
            showDivider: true,
          ),
          if (booking.dropoffAddress != null)
            _buildDetailRow(
              icon: Icons.location_on_outlined,
              title: 'Dropoff',
              value: booking.displayDropoff,
              showDivider: true,
            ),

          // Customer info
          if (customer != null)
            _buildDetailRow(
              icon: Icons.person_outline_rounded,
              title: 'Customer',
              value: customer.fullName,
              showDivider: vehicle != null,
            ),

          // Vehicle info
          if (vehicle != null)
            _buildDetailRow(
              icon: Icons.directions_car_filled_outlined,
              title: 'Vehicle',
              value: vehicle.licensePlate != null
                  ? '${vehicle.displayName} • ${vehicle.licensePlate}'
                  : vehicle.displayName,
              showDivider: false,
            ),

          // Turn-by-Turn Google Maps Navigate Button (Part 3A)
          if (MapNavigationHelper.resolveTarget(booking).lat != null &&
              MapNavigationHelper.resolveTarget(booking).lng != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _handleNavigate(booking),
                icon: const Icon(Icons.navigation_rounded, size: 18, color: Colors.white),
                label: Text(
                  MapNavigationHelper.resolveTarget(booking).isDropoff
                      ? 'NAVIGATE TO DROP-OFF'
                      : 'NAVIGATE TO PICKUP',
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _handleNavigate(BookingItem booking) async {
    final target = MapNavigationHelper.resolveTarget(booking);
    if (target.lat == null || target.lng == null) {
      _showError('Location coordinates are not available for this booking.');
      return;
    }
    final opened = await MapNavigationHelper.openTurnByTurn(
      lat: target.lat!,
      lng: target.lng!,
    );
    if (!opened && mounted) {
      _showError('Could not launch Google Maps navigation.');
    }
  }

  Widget _buildEstimateColumn({required String label, required String value}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(label,
            style: const TextStyle(
                fontFamily: 'HelveticaNeue', fontSize: 10.5, color: AppColors.textBrandMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value,
              style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2A2720))),
        ),
      ],
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String title,
    required String value,
    String? badgeText,
    required bool showDivider,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                    color: Color(0x38839D92), shape: BoxShape.circle),
                child: Icon(icon, size: 19, color: const Color(0xFF2A2720)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF2A2720))),
                    const SizedBox(height: 2),
                    Text(value,
                        style: const TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 11,
                            color: Color(0xFF78857F)),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    if (badgeText != null) ...[
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0x38839D92),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          badgeText,
                          style: const TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF263431),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          const Divider(color: Color(0x38839D92), thickness: 1, height: 1),
      ],
    );
  }

  // ── Earnings Preview Card (shown before completion) ───────────────────────
  Widget _buildEarningsPreviewCard(BookingItem booking) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: AppColors.primaryBannerGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppColors.primaryCardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                color: const Color(0xFF2A2720).withValues(alpha: 0.14), shape: BoxShape.circle),
            child: const Icon(Icons.account_balance_wallet_rounded,
                color: Color(0xFF2A2720), size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Your Earnings',
                    style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        color: Color(0xFF2A2720),
                        fontSize: 10)),
                Text(booking.fare.formattedCrewEarning,
                    style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        color: Color(0xFF263431),
                        fontSize: 20,
                        fontWeight: FontWeight.w900)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('Platform Fee',
                  style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      color: Color(0xFF263431),
                      fontSize: 9)),
              Text(booking.fare.formattedPlatformFee,
                  style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      color: Color(0xFF263431),
                      fontSize: 11,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  // ── Pro Tip Card ──────────────────────────────────────────────────────────
  Widget _buildProTipCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0x38839D92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFA3B197), width: 1.1),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
                color: Color(0xFF2A2720), shape: BoxShape.circle),
            child: const Icon(Icons.star_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Pro Tip',
                    style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720))),
                SizedBox(height: 3),
                Text(
                  'Respond within 30 seconds to boost your acceptance rate and unlock bonuses.',
                  style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 10.5,
                      color: Color(0xFF78857F),
                      height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Info Banner ───────────────────────────────────────────────────────────
  Widget _buildInfoBanner({
    required IconData icon,
    required String message,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style: TextStyle(
                    fontFamily: 'HelveticaNeue', fontSize: 11.5, color: color)),
          ),
        ],
      ),
    );
  }

  // ── Action Buttons: Adapt to Current Status ───────────────────────────────
  Widget _buildActionButtons(BookingItem booking, bool isDriver) {
    final isActionBusy = ref.watch(activeBookingProvider).isLoading;

    if (booking.canAccept) {
      return _buildTwoButtonRow(
        leftLabel: 'DECLINE',
        leftSub: 'See other requests',
        leftOnTap: _handleDecline,
        rightLabel: isDriver ? 'ACCEPT TRIP' : 'ACCEPT JOB',
        rightSub: 'Start earning',
        rightOnTap: () => _handleAccept(booking),
      );
    }

    if (booking.canArrive) {
      return Column(
        children: [
          _buildSingleActionButton(
            label: 'MARK ARRIVED',
            subtitle: 'Confirm you reached the customer',
            icon: Icons.location_on_rounded,
            isLoading: isActionBusy,
            onTap: () => _handleArrive(booking),
          ),
          const SizedBox(height: 10),
          _buildCancelButton(booking),
        ],
      );
    }

    if (booking.canStart) {
      return Column(
        children: [
          _buildSingleActionButton(
            label: 'ENTER CUSTOMER OTP',
            subtitle: 'Verify 4-digit code to start',
            icon: Icons.lock_open_rounded,
            isLoading: isActionBusy,
            onTap: () => _handleStartOtp(booking),
          ),
          const SizedBox(height: 10),
          _buildCancelButton(booking),
        ],
      );
    }

    if (booking.canComplete) {
      return Column(
        children: [
          _buildSingleActionButton(
            label: 'COMPLETE TRIP',
            subtitle: 'Service delivered successfully',
            icon: Icons.check_circle_outline_rounded,
            isLoading: isActionBusy,
            onTap: () => _handleComplete(booking),
          ),
          const SizedBox(height: 10),
          _buildReportIssueButton(booking),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildTwoButtonRow({
    required String leftLabel,
    required String leftSub,
    required VoidCallback leftOnTap,
    required String rightLabel,
    required String rightSub,
    required VoidCallback rightOnTap,
  }) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: const Color(0xFF2A2720), width: 1.2),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 6,
                    offset: const Offset(0, 2)),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(26),
                onTap: leftOnTap,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(leftLabel,
                          style: const TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2A2720),
                              letterSpacing: 0.4)),
                      const SizedBox(height: 2),
                      Text(leftSub,
                          style: const TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 9.5,
                              color: Color(0xFF78857F))),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFD5E24A),
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                    color: const Color(0xFF2A2720).withValues(alpha: 0.22),
                    blurRadius: 12,
                    offset: const Offset(0, 5)),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(26),
                onTap: rightOnTap,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(rightLabel,
                          style: const TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2A2720),
                              letterSpacing: 0.4)),
                      const SizedBox(height: 2),
                      Text(rightSub,
                          style: const TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 9.5,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF2A2720))),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSingleActionButton({
    required String label,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
    bool isLoading = false,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: isLoading ? null : onTap,
        icon: isLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Color(0xFF2A2720),
                ),
              )
            : Icon(icon, size: 20),
        label: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4)),
            Text(subtitle,
                style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF2A2720))),
          ],
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFD5E24A),
          foregroundColor: const Color(0xFF2A2720),
          elevation: 4,
          shadowColor: const Color(0xFF2A2720).withValues(alpha: 0.35),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          padding: const EdgeInsets.symmetric(horizontal: 20),
        ),
      ),
    );
  }

  Widget _buildCancelButton(BookingItem booking) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: () => _handleCancel(booking),
        icon: const Icon(Icons.cancel_outlined, size: 18, color: Color(0xFFD94B45)),
        label: const Text(
          'CANCEL TRIP',
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFFD94B45),
            letterSpacing: 0.4,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFFD94B45), width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        ),
      ),
    );
  }

  Widget _buildReportIssueButton(BookingItem booking) {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: OutlinedButton.icon(
        onPressed: () => showReportIncidentBottomSheet(
          context,
          bookingId: booking.id,
          bookingCode: booking.shortId,
        ),
        icon: const Icon(Icons.flag_outlined, size: 17, color: Color(0xFFE99A35)),
        label: const Text(
          'REPORT ISSUE',
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFFE99A35),
            letterSpacing: 0.4,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFFE99A35), width: 1.1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        ),
      ),
    );
  }
}
