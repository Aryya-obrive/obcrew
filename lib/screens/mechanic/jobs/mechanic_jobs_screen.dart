import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/obcrew_bottom_nav.dart';
import '../../../core/widgets/obcrew_loading_view.dart';
import '../../../core/utils/map_navigation_helper.dart';
import '../../../domain/entities/booking_models.dart';
import '../../../domain/entities/earnings_models.dart';
import '../../../domain/entities/partner_type.dart';
import '../../../domain/entities/trip_models.dart';
import '../../../providers/booking_provider.dart';
import '../../../providers/earnings_provider.dart';
import '../../../providers/profile_provider.dart';
import '../../jobs/widgets/booking_cancel_bottom_sheet.dart';
import '../../jobs/widgets/booking_otp_dialog.dart';
import '../../jobs/widgets/job_interactive_map_widget.dart';
import '../../jobs/widgets/mechanic_contact_bottom_sheet.dart';
import '../../jobs/widgets/mechanic_quote_bottom_sheet.dart';
import '../../jobs/widgets/report_incident_bottom_sheet.dart';
import '../../my_trips/trip_completed_screen.dart';

/// Mechanic Jobs Screen — wired to live booking lifecycle.
/// Shows active/dispatched jobs with accept → arrive → OTP → complete state machine.
class MechanicJobsScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;

  const MechanicJobsScreen({super.key, this.onBack});

  @override
  ConsumerState<MechanicJobsScreen> createState() => _MechanicJobsScreenState();
}

class _MechanicJobsScreenState extends ConsumerState<MechanicJobsScreen> {
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _scheduleRefresh();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _scheduleRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (mounted) {
        ref.read(myBookingsProvider.notifier).refresh();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeState = ref.watch(activeBookingProvider);
    final bookingsState = ref.watch(myBookingsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: const Color(0xFF2A2720),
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
            fontSize: 19,
            fontWeight: FontWeight.w500,
            color: Color(0xFF263431),
            letterSpacing: 0.3,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF2A2720)),
            onPressed: () {
              ref.read(myBookingsProvider.notifier).refresh();
              ref.read(earningsProvider.notifier).refresh();
            },
            tooltip: 'Refresh jobs',
          ),
        ],
      ),
      body: activeState.isLoading && activeState.booking == null
          ? const ObCrewLoadingView()
          : RefreshIndicator(
              color: const Color(0xFF2A2720),
              onRefresh: () async {
                await Future.wait([
                  ref.read(myBookingsProvider.notifier).refresh(),
                  ref.read(earningsProvider.notifier).refresh(),
                ]);
              },
              child: _buildBody(context, ref, activeState, bookingsState),
            ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WidgetRef ref,
    ActiveBookingState activeState,
    MyBookingsState bookingsState,
  ) {
    final activeBooking = activeState.booking;
    final visiblePendingBookings = bookingsState.pendingBookings
        .where((b) => !activeState.declinedOfferIds.contains(b.id))
        .toList();

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        obcrewNavBottomPadding(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Error banner
          if (activeState.errorMessage != null)
            _buildErrorBanner(activeState.errorMessage!),

          // Active booking card + route map (topmost priority)
          if (activeBooking != null && activeBooking.isActive) ...[
            JobInteractiveMapWidget(
              key: ValueKey('mech-map-${activeBooking.id}'),
              height: 220,
              pickupLat: activeBooking.pickupLat,
              pickupLng: activeBooking.pickupLng,
              pickupAddress: activeBooking.displayPickup,
              distanceKm: activeBooking.distanceKm,
              durationMinutes: activeBooking.durationMinutes,
              pickupMarkerTitle: 'Service Location',
            ),
            const SizedBox(height: 14),
            _buildActiveJobCard(context, ref, activeBooking),
            const SizedBox(height: 20),
          ] else if (visiblePendingBookings.isNotEmpty) ...[
            // Pending dispatched jobs + route map to first request
            JobInteractiveMapWidget(
              key: ValueKey('mech-pending-map-${visiblePendingBookings.first.id}'),
              height: 220,
              pickupLat: visiblePendingBookings.first.pickupLat,
              pickupLng: visiblePendingBookings.first.pickupLng,
              pickupAddress: visiblePendingBookings.first.displayPickup,
              distanceKm: visiblePendingBookings.first.distanceKm,
              durationMinutes: visiblePendingBookings.first.durationMinutes,
              pickupMarkerTitle: 'Service Location',
            ),
            const SizedBox(height: 14),
            const Text(
              'INCOMING REQUESTS',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2A2720),
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 10),
            ...visiblePendingBookings.map(
              (b) => _buildDispatchedJobCard(context, ref, b),
            ),
            const SizedBox(height: 16),
          ] else ...[
            // Idle state: show live mechanic GPS map + waiting card
            _buildEmptyState(),
            const SizedBox(height: 16),
            const JobInteractiveMapWidget(
              height: 270,
              pickupMarkerTitle: 'Service Location',
            ),
          ],

          const SizedBox(height: 28),
        ],
      ),
    );
  }

  // ── Active Job Card (shows current state + action) ────────────────────────
  Widget _buildActiveJobCard(BuildContext context, WidgetRef ref, BookingItem booking) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.primaryBannerGradient,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppColors.primaryCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.build_circle_outlined, color: Color(0xFF2A2720), size: 20),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: Text(
                  booking.status.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    color: Color(0xFF2A2720),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2A2720).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    booking.shortId,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      color: Color(0xFF263431),
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            booking.displayPickup,
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              color: Color(0xFF263431),
              fontSize: 10.5,
              height: 1.4,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (booking.customer != null) ...[
            const SizedBox(height: 4),
            Text(
              'Customer: ${booking.customer!.fullName}',
              style: const TextStyle(
                fontFamily: 'HelveticaNeue',
                color: Color(0xFF2A2720),
                fontSize: 10,
              ),
            ),
          ],

          // Customer Contact & Navigate Actions (Module 6 + Part 3A)
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => showMechanicContactBottomSheet(
                    context,
                    bookingId: booking.id,
                    ref: ref,
                    initialCustomer: booking.customer,
                    bookingCode: booking.shortId,
                  ),
                  icon: const Icon(Icons.phone_in_talk_rounded, size: 15, color: Color(0xFF2A2720)),
                  label: const Text(
                    'CONTACT',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2A2720),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF2A2720), width: 1.2),
                    backgroundColor: const Color(0xFF2A2720).withValues(alpha: 0.08),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              if (booking.pickupLat != null && booking.pickupLng != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final ok = await MapNavigationHelper.openTurnByTurn(
                        lat: booking.pickupLat!,
                        lng: booking.pickupLng!,
                      );
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Could not open Google Maps navigation.'),
                            backgroundColor: Color(0xFFD94B45),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.navigation_rounded, size: 15, color: Colors.white),
                    label: const Text(
                      'NAVIGATE',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ],
          ),

          // Submitted Quote Summary Card (Module 6)
          if (booking.activeQuote != null) ...[
            const SizedBox(height: 10),
            Builder(
              builder: (context) {
                final quote = booking.activeQuote!;
                final isApproved = quote.isApproved;
                final isRejected = quote.isRejected;
                final badgeBg = isApproved
                    ? const Color(0xFFDCFCE7)
                    : (isRejected
                        ? const Color(0xFFFEE2E2)
                        : const Color(0xFFFEF3C7));
                final badgeFg = isApproved
                    ? const Color(0xFF23865A)
                    : (isRejected
                        ? const Color(0xFFD94B45)
                        : const Color(0xFFE99A35));
                final badgeLabel = isApproved
                    ? 'Approved'
                    : (isRejected ? 'Rejected' : 'Awaiting Response');
                final titleLabel = isApproved
                    ? 'QUOTE APPROVED'
                    : (isRejected ? 'QUOTE REJECTED' : 'QUOTE SUBMITTED');
                final borderColor = isApproved
                    ? const Color(0xFF86EFAC)
                    : (isRejected
                        ? const Color(0xFFFCA5A5)
                        : const Color(0xFFA3B197));

                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor, width: 1.1),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isApproved
                              ? Icons.verified_rounded
                              : (isRejected
                                  ? Icons.cancel_rounded
                                  : Icons.receipt_long_rounded),
                          size: 18,
                          color: isRejected
                              ? const Color(0xFFD94B45)
                              : const Color(0xFF2A2720),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      titleLabel,
                                      style: const TextStyle(
                                        fontFamily: 'HelveticaNeue',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: badgeBg,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        badgeLabel,
                                        style: TextStyle(
                                          fontFamily: 'HelveticaNeue',
                                          fontSize: 9,
                                          fontWeight: FontWeight.w600,
                                          color: badgeFg,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Total: ₹${quote.totalQuoteAmount.toStringAsFixed(2)} (Parts: ₹${quote.totalPartsCost.toStringAsFixed(0)} • Labor: ₹${quote.totalLaborCost.toStringAsFixed(0)})',
                              style: TextStyle(
                                fontFamily: 'HelveticaNeue',
                                fontSize: 9,
                                decoration: isRejected
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: isRejected
                                    ? const Color(0xFFFECACA)
                                    : const Color(0xFFA3B197),
                              ),
                            ),
                            if (isRejected) ...[
                              if (quote.rejectionReason != null &&
                                  quote.rejectionReason!.trim().isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Reason: ${quote.rejectionReason}',
                                  style: const TextStyle(
                                    fontFamily: 'HelveticaNeue',
                                    fontSize: 9.5,
                                    color: Color(0xFFFEE2E2),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 4),
                              const Text(
                                'Submit a revised quote or complete with base service only.',
                                style: TextStyle(
                                  fontFamily: 'HelveticaNeue',
                                  fontSize: 9.5,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: 14),
          _buildActiveActionButton(context, ref, booking),
          const SizedBox(height: 8),
          Row(
            children: [
              if (!booking.canAccept && booking.canCancel) ...[
                Expanded(
                  child: SizedBox(
                    height: 38,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final reason = await showBookingCancelBottomSheet(
                          context,
                          bookingCode: booking.shortId,
                          bookingId: booking.id,
                        );
                        if (reason == null || !context.mounted) return;
                        final ok = await ref.read(activeBookingProvider.notifier).cancel(booking.id, reason);
                        if (context.mounted) {
                          if (ok) {
                            _showSnack(context, 'Booking cancelled successfully', isError: false);
                          } else {
                            _showSnack(context, ref.read(activeBookingProvider).errorMessage ?? 'Cancellation failed');
                          }
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        side: const BorderSide(
                          color: Color(0xFFD94B45),
                          width: 1.2,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(
                        Icons.cancel_outlined,
                        size: 14,
                        color: Color(0xFFD94B45),
                      ),
                      label: const Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'CANCEL JOB',
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFD94B45),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await showReportIncidentBottomSheet(
                        context,
                        bookingId: booking.id,
                        bookingCode: booking.shortId,
                      );
                    },
                    icon: const Icon(
                      Icons.shield_outlined,
                      size: 14,
                      color: Color(0xFFB45309),
                    ),
                    label: const Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'REPORT ISSUE',
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB45309),
                          ),
                        ),
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(
                        color: Color(0xFFD97706),
                        width: 1.2,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActiveActionButton(BuildContext context, WidgetRef ref, BookingItem booking) {
    final activeState = ref.watch(activeBookingProvider);
    final isLoading = activeState.isLoading;
    String label;
    IconData icon;
    VoidCallback action;

    if (booking.canAccept) {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 44,
              child: OutlinedButton(
                onPressed: isLoading
                    ? null
                    : () {
                        ref
                            .read(activeBookingProvider.notifier)
                            .declineOffer(booking.id);
                        _showSnack(
                          context,
                          'Request declined. Looking for next job...',
                          isError: false,
                        );
                      },
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF2A2720),
                  side: const BorderSide(color: Color(0xFF2A2720), width: 1.2),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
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
              child: ElevatedButton.icon(
                onPressed: isLoading
                    ? null
                    : () async {
                        final ok = await ref
                            .read(activeBookingProvider.notifier)
                            .accept(booking.id);
                        if (!ok && context.mounted) {
                          _showSnack(
                            context,
                            ref.read(activeBookingProvider).errorMessage ??
                                'Failed to accept job',
                          );
                        }
                      },
                icon: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF2A2720),
                        ),
                      )
                    : const Icon(Icons.check_circle_rounded, size: 18),
                label: Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      isLoading ? 'ACCEPTING...' : 'ACCEPT JOB',
                      maxLines: 1,
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF2A2720),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    } else if (booking.canArrive) {
      label = 'MARK ARRIVED';
      icon = Icons.location_on_rounded;
      action = () async {
        final ok = await ref.read(activeBookingProvider.notifier).arrive(booking.id);
        if (!ok && context.mounted) {
          _showSnack(context, ref.read(activeBookingProvider).errorMessage ?? 'Failed');
        }
      };
    } else if (booking.canStart) {
      label = 'ENTER CUSTOMER OTP';
      icon = Icons.lock_open_rounded;
      action = () async {
        final otp = await showBookingOtpDialog(context);
        if (otp == null || !context.mounted) return;
        final ok = await ref.read(activeBookingProvider.notifier).startWithOtp(booking.id, otp);
        if (!ok && context.mounted) {
          _showSnack(context, ref.read(activeBookingProvider).errorMessage ?? 'Invalid OTP');
        }
      };
    } else if (booking.canComplete) {
      return Column(
        children: [
          // If no quote submitted yet, offer the mechanic the option to submit quote first
          if (booking.canQuote) ...[
            SizedBox(
              width: double.infinity,
              height: 42,
              child: ElevatedButton.icon(
                onPressed: isLoading ? null : () async {
                  final quote = await showMechanicQuoteBottomSheet(
                    context,
                    bookingId: booking.id,
                    bookingCode: booking.shortId,
                  );
                  if (quote != null && context.mounted) {
                    _showSnack(
                      context,
                      'Repair quote submitted for customer authorization',
                      isError: false,
                    );
                  }
                },
                icon: const Icon(Icons.request_quote_rounded, size: 18),
                label: Text(
                  booking.activeQuote?.isRejected == true
                      ? 'SUBMIT REVISED ESTIMATE'
                      : 'SUBMIT REPAIR ESTIMATE',
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD5E24A),
                  foregroundColor: const Color(0xFF2A2720),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              onPressed: isLoading ? null : () async {
                final ok = await ref.read(activeBookingProvider.notifier).complete(booking.id);
                if (context.mounted) {
                  if (ok) {
                    final completed =
                        ref.read(activeBookingProvider).booking ?? booking;
                    final rawQuote =
                        completed.activeQuote ?? booking.activeQuote;
                    final approvedQuote =
                        (rawQuote != null && rawQuote.isApproved)
                            ? rawQuote
                            : null;
                    double? pos(double? v) => (v != null && v > 0) ? v : null;
                    final walletHistory =
                        ref.read(earningsProvider).walletHistory ??
                            const <WalletEarningItem>[];
                    WalletEarningItem? matchedWallet;
                    for (final item in walletHistory) {
                      if (item.matchesBooking(
                        id: completed.id,
                        code: completed.bookingCode,
                        shortId: completed.shortId,
                      )) {
                        matchedWallet = item;
                        break;
                      }
                    }
                    final totalFare = pos(completed.fare.finalFare) ??
                        pos(approvedQuote?.totalQuoteAmount) ??
                        pos(completed.fare.estimatedFare) ??
                        pos(booking.fare.finalFare) ??
                        pos(booking.fare.estimatedFare) ??
                        pos(matchedWallet?.totalFare) ??
                        0.0;
                    final earned = pos(completed.fare.crewEarning) ??
                        pos(booking.fare.crewEarning) ??
                        pos(matchedWallet?.netEarnings) ??
                        (totalFare * 0.85);
                    final fee = pos(completed.fare.platformFee) ??
                        pos(booking.fare.platformFee) ??
                        pos(matchedWallet?.platformFee) ??
                        (totalFare * 0.15);
                    final partnerName = ref.read(profileProvider).fullName;
                    final durText = completed.durationMinutes != null
                        ? '${completed.durationMinutes}m'
                        : 'Completed';

                    ref
                        .read(activeBookingProvider.notifier)
                        .clearCompletedIfBooking(completed.id);

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TripCompletedScreen(
                          partnerType: PartnerType.mechanic,
                          partnerName: partnerName.isNotEmpty
                              ? partnerName
                              : 'Mechanic Partner',
                          details: TripCompletedDetails(
                            tripId: completed.shortId,
                            bookingId: completed.id,
                            customerName: completed.customer?.fullName,
                            customerPhone: completed.customer?.phoneNumber,
                            vehicleInfo: completed.vehicle?.licensePlate != null
                                ? '${completed.vehicle!.displayName} • ${completed.vehicle!.licensePlate}'
                                : completed.vehicle?.displayName,
                            partnerName: partnerName.isNotEmpty
                                ? partnerName
                                : 'Mechanic Partner',
                            earnedAmount: earned,
                            pickupLocation: completed.displayPickup,
                            dropLocation: completed.vehicle?.displayName ??
                                'On-Site Breakdown Repair',
                            timestampText: 'Just now',
                            rideCategory: 'Mechanic Service',
                            distanceKm: completed.distanceKm ?? 0.0,
                            durationText: durText,
                            tripFare: totalFare,
                            platformFee: fee,
                            paymentMethod: completed.fare.paymentMethod ??
                                'Wallet Transfer',
                            isMechanicService: true,
                            partsCost: approvedQuote?.totalPartsCost,
                            laborCost: approvedQuote?.totalLaborCost,
                          ),
                        ),
                      ),
                    );
                  } else {
                    _showSnack(context, ref.read(activeBookingProvider).errorMessage ?? 'Failed');
                  }
                }
              },
              icon: isLoading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2A2720)))
                  : const Icon(Icons.check_circle_outline_rounded, size: 18),
              label: Text(
                isLoading
                    ? 'COMPLETING...'
                    : (booking.activeQuote?.isRejected == true
                        ? 'COMPLETE (BASE SERVICE)'
                        : 'COMPLETE JOB'),
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF2A2720),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      );
    } else {
      return const SizedBox.shrink();
    }

    return SizedBox(
      width: double.infinity,
      height: 44,
      child: ElevatedButton.icon(
        onPressed: isLoading ? null : action,
        icon: isLoading
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2A2720)))
            : Icon(icon, size: 18),
        label: Text(
          isLoading ? 'PROCESSING...' : label,
          style: const TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF2A2720),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }

  // ── Dispatched Job Card (waiting to be accepted) ──────────────────────────
  Widget _buildDispatchedJobCard(BuildContext context, WidgetRef ref, BookingItem booking) {
    final vehicle = booking.vehicle;
    final customer = booking.customer;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: AppColors.neumorphicDecoration(radius: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'NEW REQUEST',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFD94B45),
                  ),
                ),
              ),
              Text(
                booking.fare.formattedFare,
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2A2720),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            booking.displayPickup,
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (customer != null) ...[
            const SizedBox(height: 4),
            Text(
              customer.fullName,
              style: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 10.5,
                color: Color(0xFF78857F),
              ),
            ),
          ],
          if (vehicle != null) ...[
            const SizedBox(height: 2),
            Text(
              vehicle.licensePlate != null
                  ? '${vehicle.displayName} • ${vehicle.licensePlate}'
                  : vehicle.displayName,
              style: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 10,
                color: Color(0xFF78857F),
              ),
            ),
          ],
          const Divider(height: 20, thickness: 1, color: Color(0x38839D92)),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    ref
                        .read(activeBookingProvider.notifier)
                        .declineOffer(booking.id);
                    _showSnack(
                      context,
                      'Request declined. Looking for next job...',
                      isError: false,
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    side: const BorderSide(color: Color(0xFFA3B197)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Decline',
                      style: TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF78857F))),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () async {
                    ref.read(activeBookingProvider.notifier).setDispatched(booking);
                    final ok = await ref.read(activeBookingProvider.notifier).accept(booking.id);
                    if (!ok && context.mounted) {
                      _showSnack(context,
                          ref.read(activeBookingProvider).errorMessage ?? 'Failed to accept');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD5E24A),
                    foregroundColor: const Color(0xFF2A2720),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Accept Job',
                      style: TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Empty State ───────────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      decoration: AppColors.neumorphicDecoration(radius: 12),
      child: const Column(
        children: [
          Icon(Icons.search_off_rounded, color: Color(0xFFA3B197), size: 44),
          SizedBox(height: 12),
          Text(
            'No Jobs Right Now',
            style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF78857F)),
          ),
          SizedBox(height: 6),
          Text(
            'Make sure you are ONLINE to receive incoming service requests.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: 'HelveticaNeue', fontSize: 11, color: Color(0xFF78857F), height: 1.4),
          ),
        ],
      ),
    );
  }

  // ── Error Banner ──────────────────────────────────────────────────────────
  Widget _buildErrorBanner(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFECACA), width: 1),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFD94B45), size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style: const TextStyle(
                    fontFamily: 'HelveticaNeue', fontSize: 11.5, color: Color(0xFFD94B45))),
          ),
        ],
      ),
    );
  }

  void _showSnack(BuildContext context, String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? const Color(0xFFD94B45) : const Color(0xFF2A2720),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
