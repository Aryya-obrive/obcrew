import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/obcrew_pressable.dart';
import '../../core/widgets/user_avatar.dart';
import '../../data/services/receipt_service.dart';
import '../../domain/entities/booking_models.dart';
import '../../domain/entities/earnings_models.dart';
import '../../domain/entities/partner_type.dart';
import '../../domain/entities/trip_models.dart';
import '../../providers/booking_provider.dart';
import '../../providers/earnings_provider.dart';
import '../../providers/notification_provider.dart';
import '../jobs/widgets/customer_rating_bottom_sheet.dart';
import '../jobs/widgets/report_incident_bottom_sheet.dart';
import '../notifications/notifications_screen.dart';

class TripCompletedScreen extends ConsumerWidget {
  final TripCompletedDetails details;
  final PartnerType partnerType;
  final String partnerName;

  const TripCompletedScreen({
    super.key,
    required this.details,
    this.partnerType = PartnerType.driver,
    this.partnerName = 'Nikhil',
  });

  TripCompletedDetails _resolveLiveDetails(WidgetRef ref) {
    final bookings = ref.watch(myBookingsProvider).bookings;
    final walletHistory =
        ref.watch(earningsProvider).walletHistory ??
            const <WalletEarningItem>[];

    BookingItem? liveBooking;
    for (final b in bookings) {
      if ((details.bookingId != null && b.id == details.bookingId) ||
          b.bookingCode == details.tripId ||
          b.shortId == details.tripId) {
        liveBooking = b;
        break;
      }
    }

    WalletEarningItem? matchedWallet;
    for (final w in walletHistory) {
      if (w.matchesBooking(
        id: details.bookingId ?? '',
        code: liveBooking?.bookingCode,
        shortId: details.tripId,
      )) {
        matchedWallet = w;
        break;
      }
    }

    double? pos(double? v) => (v != null && v > 0) ? v : null;

    final liveTotal = pos(liveBooking?.fare.finalFare) ??
        pos(liveBooking?.fare.estimatedFare) ??
        pos(matchedWallet?.totalFare) ??
        pos(details.tripFare) ??
        0.0;
    final liveEarned = pos(liveBooking?.fare.crewEarning) ??
        pos(matchedWallet?.netEarnings) ??
        pos(details.earnedAmount) ??
        (liveTotal * 0.85);
    final liveFee = pos(liveBooking?.fare.platformFee) ??
        pos(matchedWallet?.platformFee) ??
        pos(details.platformFee) ??
        (liveTotal * 0.15);
    final liveDist =
        pos(liveBooking?.distanceKm) ?? pos(details.distanceKm) ?? 0.0;

    return details.copyWith(
      tripFare: liveTotal,
      earnedAmount: liveEarned,
      platformFee: liveFee,
      distanceKm: liveDist,
      paymentMethod:
          liveBooking?.fare.paymentMethod ?? details.paymentMethod,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liveDetails = _resolveLiveDetails(ref);
    return Scaffold(
      backgroundColor: AppColors.scaffoldCanvas,
      appBar: _buildAppBar(context, ref),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Hero Header with 3D Car Graphic
            _buildHeroHeader(liveDetails),
            const SizedBox(height: 16),

            // 2. Route & Trip ID Card with Map Thumbnail Placeholder
            _buildRouteAndIdCard(context, liveDetails),
            const SizedBox(height: 18),

            // 3. Trip Summary (4-Column Metric Card)
            _buildTripSummaryCard(liveDetails),
            const SizedBox(height: 18),

            // 4. Earnings Breakdown Card
            _buildEarningsBreakdownCard(liveDetails),
            const SizedBox(height: 16),

            // 5. Rate Your Experience Card
            _buildRateExperienceCard(context, liveDetails),
            const SizedBox(height: 18),

            // 6. Helpful Actions Section
            _buildHelpfulActionsSection(context, liveDetails),
            const SizedBox(height: 16),

            // 7. Bottom Incentive Banner
            _buildIncentiveBanner(liveDetails),
            const SizedBox(height: 18),

            // 8. Return to Jobs / Next Request CTA
            ObcrewPressable(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: double.infinity,
                height: 48,
                decoration: AppColors.skeuomorphicCtaDecoration(radius: 10),
                alignment: Alignment.center,
                child: const Text(
                  'Done • Ready for Next Job',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.brandContrast,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  bool get _isMechanic =>
      details.isMechanicService || partnerType == PartnerType.mechanic;

  // ── AppBar: < Trip Completed / Service Completed + Bell ───────────────────
  PreferredSizeWidget _buildAppBar(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(unreadNotificationCountProvider);
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: Color(0xFF263431),
          size: 20,
        ),
        onPressed: () => Navigator.pop(context),
      ),
      centerTitle: true,
      title: Text(
        _isMechanic ? 'Service Completed' : 'Trip Completed',
        style: const TextStyle(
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
              icon: const Icon(
                Icons.notifications_none_rounded,
                color: Color(0xFF263431),
                size: 24,
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                );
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
                    color: Color(0xFFD94B45),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 6),
      ],
    );
  }

  // ── 1. Hero Header with 3D Car Graphic ────────────────────────────────────
  Widget _buildHeroHeader(TripCompletedDetails details) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Left text block
        Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(
                      color: Color(0x38839D92),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.person, color: Color(0xFF2A2720), size: 18),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        details.isMechanicService
                            ? 'Service Completed!'
                            : 'Trip Completed!',
                        maxLines: 1,
                        style: const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2A2720),
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Great Job, ${details.partnerName}!',
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF78857F),
                ),
              ),
              const SizedBox(height: 3),
              const Text(
                "You've earned",
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 11,
                  color: Color(0xFF78857F),
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  details.formattedEarnedAmount,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF2A2720),
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Right: Role Graphic (Mechanic Wrench Badge vs Driver Car)
        Expanded(
          flex: 5,
          child: _isMechanic
              ? Center(
                  child: Container(
                    width: 86,
                    height: 86,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0x38839D92), Color(0xFFD0EFE6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF2A2720).withValues(alpha: 0.25),
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.build_circle_rounded,
                      size: 46,
                      color: Color(0xFF2A2720),
                    ),
                  ),
                )
              : Image.asset(
                  'assets/images/driver_trip_complete.png',
                  height: 112,
                  fit: BoxFit.contain,
                ),
        ),
      ],
    );
  }

  // ── 2. Route & Trip ID Card with Map Thumbnail Placeholder ────────────────
  Widget _buildRouteAndIdCard(BuildContext context, TripCompletedDetails details) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: AppColors.neumorphicDecoration(radius: 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final mapBoxSize = (constraints.maxWidth * 0.21).clamp(58.0, 78.0);
          return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Left: Demo-Invoice-style Customer & Service Location (Mechanic) or Pickup -> Drop Route (Driver)
          Expanded(
            flex: 4,
            child: _isMechanic
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          UserAvatar(
                            size: 36,
                            name: details.customerName ?? 'Customer',
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  details.customerName?.trim().isNotEmpty == true
                                      ? details.customerName!.trim()
                                      : 'Customer',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'HelveticaNeue',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                                if (details.customerPhone != null &&
                                    details.customerPhone!.trim().isNotEmpty)
                                  Text(
                                    details.customerPhone!.trim(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'HelveticaNeue',
                                      fontSize: 9.5,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.directions_car_filled_rounded,
                              size: 13,
                              color: AppColors.primaryDeep,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              details.vehicleInfo ?? details.dropLocation,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'HelveticaNeue',
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.location_on_rounded,
                              size: 13,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              details.pickupLocation,
                              style: const TextStyle(
                                fontFamily: 'HelveticaNeue',
                                fontSize: 9.5,
                                color: AppColors.textBrandMuted,
                                height: 1.25,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(top: 4),
                      decoration: const BoxDecoration(
                        color: Color(0xFF23865A),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pickup',
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF23865A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            details.pickupLocation,
                            style: const TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 9.5,
                              color: Color(0xFF78857F),
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Container(
                  width: 1.5,
                  height: 18,
                  margin: const EdgeInsets.only(left: 3),
                  color: const Color(0xFFA3B197),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(top: 4),
                      decoration: const BoxDecoration(
                        color: Color(0xFFD94B45),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Drop',
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFD94B45),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            details.dropLocation,
                            style: const TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 9.5,
                              color: Color(0xFF78857F),
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Center: Role Visual (Mechanic Workshop Pin vs Map Thumbnail Box)
          if (!_isMechanic) ...[
            Container(
              width: mapBoxSize,
              height: mapBoxSize,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFF2A2720),
                  width: 1.2,
                ),
              ),
            ),
            const SizedBox(width: 10),
          ] else ...[
            const SizedBox(width: 6),
          ],

          // Right: Job/Trip ID & Timestamp
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _isMechanic ? 'Job ID' : 'Trip ID',
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF263431),
                  ),
                ),
                const SizedBox(height: 3),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: details.tripId));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Trip ID ${details.tripId} copied to clipboard!'),
                        backgroundColor: const Color(0xFF2A2720),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F9F6),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFA3B197)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              details.tripId,
                              style: const TextStyle(
                                fontFamily: 'HelveticaNeue',
                                fontSize: 9.5,
                                color: Color(0xFF78857F),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 3),
                        const Icon(Icons.copy_rounded, size: 11, color: Color(0xFF78857F)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  details.timestampText,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 9,
                    color: Color(0xFF78857F),
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: const Color(0x38839D92),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      details.rideCategory,
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 8.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF263431),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
        },
      ),
    );
  }

  // ── 3. Trip Summary (4-Column Metric Card) ────────────────────────────────
  Widget _buildTripSummaryCard(TripCompletedDetails details) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          details.isMechanicService ? 'Service Summary' : 'Trip Summary',
          style: const TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2A2720),
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          decoration: AppColors.neumorphicDecoration(radius: 12),
          child: Row(
            children: [
              if (_isMechanic) ...[
                Expanded(
                  child: _buildSummaryMetric(
                    icon: Icons.build_outlined,
                    value: '₹${(details.partsCost ?? 0).toInt()}',
                    label: 'Parts',
                  ),
                ),
                Expanded(
                  child: _buildSummaryMetric(
                    icon: Icons.handyman_outlined,
                    value: '₹${(details.laborCost ?? 0).toInt()}',
                    label: 'Labor',
                  ),
                ),
              ] else ...[
                Expanded(
                  child: _buildSummaryMetric(
                    icon: Icons.alt_route_rounded,
                    value: details.formattedDistance,
                    label: 'Distance',
                  ),
                ),
                Expanded(
                  child: _buildSummaryMetric(
                    icon: Icons.access_time_rounded,
                    value: details.durationText,
                    label: 'Duration',
                  ),
                ),
              ],
              Expanded(
                child: _buildSummaryMetric(
                  icon: Icons.currency_rupee_rounded,
                  value: details.tripFare >= 1000
                      ? details.tripFare.toInt().toString().replaceAllMapped(
                            RegExp(r'(\d+?)(?=(\d\d)+(\d)(?!\d))'),
                            (Match m) => '${m[1]},',
                          )
                      : details.tripFare.toInt().toString(),
                  label: details.isMechanicService ? 'Total Bill' : 'Trip Fare',
                ),
              ),
              Expanded(
                child: _buildSummaryMetric(
                  icon: Icons.account_balance_wallet_rounded,
                  value: details.paymentMethod,
                  label: 'Payment',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryMetric({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: const BoxDecoration(
            color: Color(0x38839D92),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: const Color(0xFF2A2720), size: 18),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 9.5,
            color: Color(0xFF78857F),
          ),
        ),
      ],
    );
  }

  // ── 4. Earnings Breakdown Card ────────────────────────────────────────────
  Widget _buildEarningsBreakdownCard(TripCompletedDetails details) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppColors.neumorphicDecoration(radius: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _isMechanic ? 'Invoice & Earnings Summary' : 'Earnings Breakdown',
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
            ),
          ),
          const SizedBox(height: 12),
          if (_isMechanic &&
              (details.partsCost != null || details.laborCost != null)) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Parts Cost',
                    style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 11,
                        color: AppColors.textBrandMuted)),
                Text('₹ ${(details.partsCost ?? 0).toStringAsFixed(2)}',
                    style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Labor & Service',
                    style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 11,
                        color: AppColors.textBrandMuted)),
                Text('₹ ${(details.laborCost ?? 0).toStringAsFixed(2)}',
                    style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary)),
              ],
            ),
            const SizedBox(height: 8),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _isMechanic ? 'Total Service Bill' : 'Trip Fare',
                style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 11,
                    color: AppColors.textBrandMuted),
              ),
              Text(details.formattedTripFare, style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Platform Fee', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 11, color: AppColors.textBrandMuted)),
              Text(details.formattedPlatformFee, style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF2A2720))),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(color: Color(0x38839D92), thickness: 1),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'You Earned',
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF263431),
                ),
              ),
              Text(
                details.formattedEarnedAmount,
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2A2720),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── 5. Rate Your Experience Card ──────────────────────────────────────────
  Widget _buildRateExperienceCard(BuildContext context, TripCompletedDetails details) {
    return InkWell(
      onTap: () {
        showCustomerRatingBottomSheet(
          context,
          bookingId: details.bookingId ?? details.tripId,
          bookingCode: details.tripId,
          customerName: details.customerName,
        );
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: AppColors.claymorphicDecoration(radius: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: Color(0xFF2A2720),
                shape: BoxShape.circle,
              ),
              child:
                  const Icon(Icons.star_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rate your experience',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2A2720),
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Tap to submit customer feedback & rating',
                    style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 10.5,
                        color: Color(0xFF78857F)),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: Color(0xFF2A2720), size: 20),
          ],
        ),
      ),
    );
  }

  ReceiptData _buildReceiptData(TripCompletedDetails details) {
    final typeLabel = _isMechanic ? 'Mechanic Service Receipt' : 'Driver Trip Receipt';
    final totalBill = details.tripFare > 0 ? details.tripFare : details.earnedAmount;
    final rows = <ReceiptRow>[
      ReceiptRow(label: _isMechanic ? 'Job ID' : 'Trip ID', value: details.tripId),
      ReceiptRow(label: 'Date & Time', value: details.timestampText),
      ReceiptRow(label: 'Partner', value: partnerName),
      if (details.customerName != null && details.customerName!.trim().isNotEmpty)
        ReceiptRow(label: 'Customer', value: details.customerName!.trim()),
      ReceiptRow(label: _isMechanic ? 'Service Location' : 'Pickup', value: details.pickupLocation),
      if (!_isMechanic && details.dropLocation.trim().isNotEmpty)
        ReceiptRow(label: 'Dropoff', value: details.dropLocation),
      ReceiptRow(label: 'Category', value: details.rideCategory),
      if (details.distanceKm > 0)
        ReceiptRow(label: 'Distance', value: '${details.distanceKm.toStringAsFixed(1)} km'),
      ReceiptRow(label: 'Payment Method', value: details.paymentMethod),
      ReceiptRow(
        label: _isMechanic ? 'Total Service Bill' : 'Trip Fare',
        value: '₹${totalBill.toStringAsFixed(2)}',
      ),
      if (details.platformFee > 0)
        ReceiptRow(
          label: 'Platform Fee',
          value: '- ₹${details.platformFee.toStringAsFixed(2)}',
        ),
    ];
    final shareText =
        'OBCREW $typeLabel\nID: ${details.tripId}\nPartner: $partnerName\nDate: ${details.timestampText}\nNet Earned: ₹${details.earnedAmount.toStringAsFixed(2)}';
    return ReceiptData(
      title: typeLabel.toUpperCase(),
      referenceId: details.tripId,
      rows: rows,
      totalLabel: 'Net Earnings',
      totalValue: '₹${details.earnedAmount.toStringAsFixed(2)}',
      shareText: shareText,
    );
  }

  // ── 6. Helpful Actions Section (4 Buttons) ────────────────────────────────
  Widget _buildHelpfulActionsSection(BuildContext context, TripCompletedDetails details) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Helpful Actions',
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2A2720),
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildActionButton(
              icon: Icons.receipt_long_outlined,
              label: 'Invoice\nDownload',
              onTap: () => ReceiptService.downloadReceipt(
                context,
                _buildReceiptData(details),
              ),
            ),
            _buildActionButton(
              icon: Icons.share_outlined,
              label: 'Share\nReceipt',
              onTap: () => ReceiptService.shareReceipt(
                context,
                _buildReceiptData(details),
              ),
            ),
            _buildActionButton(
              icon: Icons.headset_mic_outlined,
              label: 'Help\nCenter',
              onTap: () {},
            ),
            _buildActionButton(
              icon: Icons.flag_outlined,
              label: 'Report an\nissue',
              onTap: () {
                showReportIncidentBottomSheet(
                  context,
                  bookingId: details.bookingId ?? details.tripId,
                  bookingCode: details.tripId,
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ObcrewPressable(
      onTap: onTap,
      child: Container(
        width: 72,
        height: 72,
        decoration: AppColors.neumorphicDecoration(radius: 12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xFF2A2720), size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 8.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF263431),
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── 7. Bottom Incentive Banner ────────────────────────────────────────────
  Widget _buildIncentiveBanner(TripCompletedDetails details) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: AppColors.frostedDecoration(radius: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: Color(0xFF2A2720),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.emoji_events_rounded, color: Color(0xFFE99A35), size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Keep it up, ${details.partnerName}',
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Complete 5 more trips this week...',
                  style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 10, color: Color(0xFF78857F)),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('This Week', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 9.5, color: Color(0xFF78857F))),
              const SizedBox(height: 2),
              Text(
                '${details.milestoneCurrent}/${details.milestoneTarget}',
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF263431),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
