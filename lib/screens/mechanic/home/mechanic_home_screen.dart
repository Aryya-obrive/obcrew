import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/location_permission_helper.dart';
import '../../../core/widgets/obcrew_bottom_nav.dart';
import '../../../core/widgets/obcrew_pressable.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../domain/entities/booking_models.dart';
import '../../../domain/entities/mechanic_dashboard_data.dart';
import '../../../providers/booking_provider.dart';
import '../../../providers/duty_provider.dart';
import '../../../providers/earnings_provider.dart';
import '../../../providers/mechanic_dashboard_provider.dart';
import '../../../providers/notification_provider.dart';
import '../../notifications/notifications_screen.dart';
import '../billing/create_bill/create_bill_screen.dart';
import '../history/mechanic_history_screen.dart';
import '../inventory/mechanic_inventory_screen.dart';
import '../jobs/mechanic_jobs_screen.dart';
import '../services/mechanic_services_screen.dart';
import '../../referral/refer_and_earn_screen.dart';

class MechanicHomeScreen extends ConsumerStatefulWidget {
  final String partnerName;
  final VoidCallback? onViewProfile;
  final ValueChanged<int>? onNavigateToTab;

  const MechanicHomeScreen({
    super.key,
    this.partnerName = 'Nikhil',
    this.onViewProfile,
    this.onNavigateToTab,
  });

  @override
  ConsumerState<MechanicHomeScreen> createState() => _MechanicHomeScreenState();
}

class _MechanicHomeScreenState extends ConsumerState<MechanicHomeScreen> {
  bool _showAdBanner = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(mechanicDashboardProvider.notifier)
          .setPartnerName(widget.partnerName);
      ref.read(myBookingsProvider.notifier).refresh();
    });
  }

  Future<void> _handleDutyToggle() async {
    final isCurrentlyOnline = ref.read(dutyStateProvider).isOnline;
    if (!isCurrentlyOnline) {
      final ready = await LocationPermissionHelper.ensureLocationReady(
        context,
        ref,
      );
      if (!ready || !mounted) return;
    }
    await ref.read(dutyStateProvider.notifier).toggleDutyStatus();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<DutyState>(dutyStateProvider, (previous, next) {
      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.errorMessage!),
            backgroundColor: const Color(0xFFE53E3E),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });

    final telemetry = ref.watch(mechanicDashboardProvider);
    final isPrivacyHidden = ref.watch(mechanicEarningsPrivacyProvider);
    final unreadCount = ref.watch(unreadNotificationCountProvider);
    final activeBooking = ref.watch(activeBookingProvider).booking;

    return Scaffold(
      backgroundColor: AppColors.scaffoldCanvas,
      appBar: _buildAppBar(unreadCount),
      body: RefreshIndicator(
        color: const Color(0xFF2A2720),
        onRefresh: () async {
          await Future.wait([
            ref
                .read(dutyStateProvider.notifier)
                .fetchDutyStatus()
                .catchError((_) {}),
            ref.read(myBookingsProvider.notifier).refresh().catchError((_) {}),
            ref
                .read(mechanicDashboardProvider.notifier)
                .refresh()
                .catchError((_) {}),
            ref.read(earningsProvider.notifier).refresh().catchError((_) {}),
          ]);
          if (context.mounted) {
            final active = ref.read(activeBookingProvider).booking;
            final bookingsState = ref.read(myBookingsProvider);
            final message = active != null && active.isActive
                ? 'Active job: ${active.shortId} (${active.status.displayName})'
                : (bookingsState.errorMessage != null
                    ? bookingsState.errorMessage!
                    : 'Jobs refreshed: No active requests');
            final isErr = bookingsState.errorMessage != null && active == null;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  message,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                backgroundColor:
                    isErr ? const Color(0xFFD94B45) : const Color(0xFF2A2720),
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            obcrewNavBottomPadding(context),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Profile & Status Header (Mechanic)
              _buildProfileHeader(telemetry),
              const SizedBox(height: 14),

              // Active Booking Floating Card (Phase 3)
              if (activeBooking != null && activeBooking.isActive) ...[
                _buildActiveJobBanner(activeBooking),
                const SizedBox(height: 14),
              ],

              // Advertisement Banner (Sponsored Partner Perk)
              if (_showAdBanner) ...[
                _buildAdvertisementBanner(),
                const SizedBox(height: 14),
              ],

              // 2. Total Earnings Hero Card (Maskable with eye toggle)
              _buildEarningsHeroCard(telemetry, isPrivacyHidden),
              const SizedBox(height: 14),

              // 3. Milestone Banner Card (Golden Trophy)
              _buildMilestoneBannerCard(telemetry.milestone),
              const SizedBox(height: 20),

              // 4. Today's Overview (4-Sensor Grid with Wrench)
              _buildTodayOverviewSection(telemetry.overviewMetrics),
              const SizedBox(height: 20),

              // 5. "Get Nearby Service Requests" Hero Banner (Workshop scene)
              _buildServiceRequestsHeroBanner(ref.watch(dutyStateProvider).isOnline),
              const SizedBox(height: 22),

              // 6. Quick Actions Section (5 Action Cards)
              _buildQuickActionsSection(),
              const SizedBox(height: 16),

              // 7. Refer & Earn Card
              _buildReferAndEarnCard(telemetry.referralMaxBonus),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }

  // ── 1. Top AppBar ──────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(int unreadCount) {
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 16,
      title: const Text(
        'OBCREW',
        style: TextStyle(
          fontFamily: 'Microgramma',
          color: Color(0xFF2A2720),
          fontWeight: FontWeight.w900,
          fontSize: 20,
          letterSpacing: 1.2,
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
                size: 26,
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
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  // ── Active Booking Banner (Phase 3) ───────────────────────────────────────
  Widget _buildActiveJobBanner(BookingItem booking) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0x38839D92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF2A2720),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: Color(0xFFD5E24A),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.build_circle_rounded,
              color: Color(0xFF2A2720),
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD5E24A),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          booking.status.displayName.toUpperCase(),
                          style: const TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF2A2720),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    if (booking.hasSubmittedQuote) ...[
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Text(
                          'QUOTE: ₹${booking.activeQuote!.totalQuoteAmount.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 8.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFE99A35),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        booking.shortId,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 10,
                          color: Color(0xFF78857F),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  booking.displayPickup,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => widget.onNavigateToTab?.call(1),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD5E24A),
              foregroundColor: const Color(0xFF2A2720),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'VIEW',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── 2. Profile & Status Header ─────────────────────────────────────────────
  Widget _buildProfileHeader(MechanicDashboardData telemetry) {
    final givenName = widget.partnerName.trim();
    final telemetryName = telemetry.partnerName.trim();
    final name = (givenName.isNotEmpty && givenName != 'Nikhil')
        ? givenName
        : (telemetryName.isNotEmpty && telemetryName != 'Nikhil'
            ? telemetryName
            : 'Partner');
    final isOnline = ref.watch(dutyStateProvider).isOnline;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Driver / Mechanic Avatar
        UserAvatar(
          size: 48,
          onTap: widget.onViewProfile ??
              () => widget.onNavigateToTab?.call(4),
        ),
        const SizedBox(width: 12),

        // Text Info Column
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      'Good Morning, $name',
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                        letterSpacing: 0.1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text('👋', style: TextStyle(fontSize: 15)),
                ],
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: Color(0xFF23865A),
                      size: 15,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      telemetry.rating.toStringAsFixed(1),
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 5),
                      child: Text(
                        '|',
                        style: TextStyle(color: Color(0xFFA3B197), fontSize: 10),
                      ),
                    ),
                    Text(
                      '${telemetry.totalJobsCount} Trips',
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 5),
                      child: Text(
                        '|',
                        style: TextStyle(color: Color(0xFFA3B197), fontSize: 10),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        if (widget.onViewProfile != null) {
                          widget.onViewProfile!();
                        } else if (widget.onNavigateToTab != null) {
                          widget.onNavigateToTab!(4); // Tab 4 is Profile for Mechanic
                        }
                      },
                      child: const Text(
                        'View Profile',
                        style: TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2A2720),
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),

        // Online / Offline Capsule Pill
        InkWell(
          onTap: _handleDutyToggle,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: isOnline ? const Color(0xFFD5E24A) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isOnline
                    ? const Color(0xFF2A2720)
                    : const Color(0xFFA3B197),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: isOnline
                        ? const Color(0xFF23865A)
                        : const Color(0xFFD94B45),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  isOnline ? 'Online' : 'Offline',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isOnline
                        ? const Color(0xFF2A2720)
                        : const Color(0xFF78857F),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Advertisement / Sponsor Banner ────────────────────────────────────────
  Widget _buildAdvertisementBanner() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.16),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // 1. Background Banner Image covering the entire card
            Positioned.fill(
              child: Image.asset(
                'assets/images/Refer and gift.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFFD5E24A), Color(0xFFC6D43B)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  );
                },
              ),
            ),

            // 2. Soft gradient overlay to ensure text contrast over artwork
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.45),
                      Colors.transparent,
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
              ),
            ),

            // 3. Foreground Content layered above the banner image
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ReferAndEarnScreen(),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        flex: 7,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Sponsored Tag
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'AD • SPONSORED',
                                    style: TextStyle(
                                      fontFamily: 'HelveticaNeue',
                                      fontSize: 7.8,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFFB9F1DC),
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Flexible(
                                  child: Text(
                                    'OBCrew Partner Perks',
                                    style: TextStyle(
                                      fontFamily: 'HelveticaNeue',
                                      fontSize: 8.8,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFFD1FAE5),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),

                            // Main Headline
                            const Text(
                              'Invite Mechanics • Get ₹1,000',
                              style: TextStyle(
                                fontFamily: 'HelveticaNeue',
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: 0.2,
                                shadows: [
                                  Shadow(
                                    color: Colors.black45,
                                    offset: Offset(0, 1),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),

                            // Subtitle
                            const Text(
                              'Instant cash rewards for every mechanic who joins OBCrew',
                              style: TextStyle(
                                fontFamily: 'HelveticaNeue',
                                fontSize: 9,
                                color: Color(0xFFA3B197),
                                height: 1.2,
                                shadows: [
                                  Shadow(
                                    color: Colors.black38,
                                    offset: Offset(0, 1),
                                    blurRadius: 3,
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Trailing Dismiss & CTA
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _showAdBanner = false;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.black.withValues(alpha: 0.35),
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 11,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Claim',
                                  style: TextStyle(
                                    fontFamily: 'HelveticaNeue',
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF263431),
                                    letterSpacing: 0.3,
                                  ),
                                ),
                                SizedBox(width: 2),
                                Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 8,
                                  color: Color(0xFF2A2720),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── 3. Total Earnings Hero Card ───────────────────────────────────────────
  Widget _buildEarningsHeroCard(
    MechanicDashboardData telemetry,
    bool isPrivacyHidden,
  ) {
    final liveEarnings = ref.watch(earningsProvider);
    final completedList = ref.watch(myBookingsProvider).completedBookings;

    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final startOfWeek = DateTime(monday.year, monday.month, monday.day);
    final weekJobsCount = completedList.where((b) {
      final ts = b.completedAt ?? b.createdAt;
      return ts != null && !ts.toLocal().isBefore(startOfWeek);
    }).length;

    final totalAmount = liveEarnings.formattedTotalEarnings;
    final weekAmount = liveEarnings.formattedThisWeekEarnings;
    final tripsCount = liveEarnings.walletHistory != null
        ? (liveEarnings.walletHistory!.length > completedList.length
            ? liveEarnings.walletHistory!.length
            : completedList.length)
        : completedList.length;

    final todayText =
        isPrivacyHidden ? '₹ ••••••' : totalAmount;
    final weekText =
        isPrivacyHidden ? '₹ ••••••' : weekAmount;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        gradient: AppColors.primaryBannerGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.primaryCardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Left: Total Earnings
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Total Earnings',
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 10.5,
                            color: Color(0xFF263431),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    GestureDetector(
                      onTap: () => ref
                          .read(mechanicEarningsPrivacyProvider.notifier)
                          .toggle(),
                      child: Icon(
                        isPrivacyHidden
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: const Color(0xFF2A2720),
                        size: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    todayText,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2A2720),
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '$tripsCount Trips Completed',
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 10,
                      color: Color(0xFF263431),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Translucent Divider
          Container(
            height: 44,
            width: 1,
            color: const Color(0xFF2A2720).withValues(alpha: 0.22),
            margin: const EdgeInsets.symmetric(horizontal: 10),
          ),

          // Middle: This Week
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'This Week',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10.5,
                    color: Color(0xFF263431),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    weekText,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2A2720),
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '$weekJobsCount ${weekJobsCount == 1 ? 'Job' : 'Jobs'}',
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 10,
                      color: Color(0xFF263431),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Right: Wallet Card Icon Badge
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFF2A2720).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: const Color(0xFF2A2720).withValues(alpha: 0.22),
                width: 1.2,
              ),
            ),
            child: const Icon(
              Icons.account_balance_wallet_rounded,
              color: Color(0xFF2A2720),
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  // ── 4. Milestone Banner Card ──────────────────────────────────────────────
  Widget _buildMilestoneBannerCard(MechanicMilestoneData milestone) {
    final completedCount = ref.watch(myBookingsProvider).completedBookings.length;
    final targetTrips = milestone.targetTrips > 0 ? milestone.targetTrips : 20;
    final capped = completedCount.clamp(0, targetTrips);
    final remaining = (targetTrips - capped).clamp(0, targetTrips);
    final progressRatio = (capped / targetTrips).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.72),
            const Color(0xFFEAF2EF).withValues(alpha: 0.86),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.84),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF263431).withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Golden Trophy Circular Badge
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: Color(0xFF2A2720),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.emoji_events_rounded,
              color: Color(0xFFE99A35),
              size: 22,
            ),
          ),
          const SizedBox(width: 10),

          // Milestone Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Great going! You're on a roll.",
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  remaining == 0
                      ? 'Milestone target reached! Bonus unlocked.'
                      : 'Complete $remaining more ${remaining == 1 ? 'job' : 'jobs'} to earn ${milestone.bonusAmount.toInt()} extra bonus.',
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 9.5,
                    color: Color(0xFF78857F),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // Progress Ratio & Bar
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Progress',
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 9.5,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF78857F),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$capped/$targetTrips',
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF263431),
                ),
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  width: 68,
                  height: 5,
                  color: const Color(0xFFA3B197),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progressRatio,
                    child: Container(color: const Color(0xFF2A2720)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── 5. Today's Overview Section (4 Sensor Cards) ──────────────────────────
  Widget _buildTodayOverviewSection(MechanicOverviewMetrics metrics) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final completedList = ref.watch(myBookingsProvider).completedBookings;
    final liveEarnings = ref.watch(earningsProvider);

    final todayCompleted = completedList.where((b) {
      final ts = b.completedAt ?? b.createdAt;
      return ts != null && !ts.toLocal().isBefore(todayStart);
    }).toList();

    double todayEarned = 0.0;
    if (liveEarnings.walletHistory != null) {
      for (final h in liveEarnings.walletHistory!) {
        final ts = h.completedAt;
        if (ts != null && !ts.toLocal().isBefore(todayStart)) {
          todayEarned += h.netEarnings;
        }
      }
    } else {
      for (final b in todayCompleted) {
        todayEarned += b.fare.crewEarning ?? (b.fare.effectiveFare * 0.85);
      }
    }

    final isOnline = ref.watch(dutyStateProvider).isOnline;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Today's Overview",
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2A2720),
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 12),

        Row(
          children: [
            // Card 1: Completed Jobs (Wrench Icon)
            Expanded(
              child: _buildMetricCard(
                icon: Icons.handyman_rounded,
                value: todayCompleted.length.toString(),
                label: 'Jobs Done',
                delta: 'Today',
              ),
            ),
            const SizedBox(width: 5),

            // Card 2: Duty Status (Clock Icon)
            Expanded(
              child: _buildMetricCard(
                icon: Icons.access_time_rounded,
                value: isOnline ? 'Online' : 'Offline',
                label: 'Duty Status',
                delta: isOnline ? 'Active' : 'Idle',
              ),
            ),
            const SizedBox(width: 5),

            // Card 3: Earnings (Rupee Icon)
            Expanded(
              child: _buildMetricCard(
                icon: Icons.currency_rupee_rounded,
                value: '₹${todayEarned.toStringAsFixed(0)}',
                label: 'Earnings',
                delta: 'Today',
              ),
            ),
            const SizedBox(width: 5),

            // Card 4: Rating (Star Icon)
            Expanded(
              child: _buildMetricCard(
                icon: Icons.star_rounded,
                value: metrics.rating.value.toStringAsFixed(1),
                label: 'Rating',
                delta: metrics.rating.deltaText,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required String value,
    required String label,
    required String delta,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.72),
            const Color(0xFFEAF2EF).withValues(alpha: 0.86),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.84),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF263431).withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: const BoxDecoration(
              color: Color(0x38839D92),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 15,
              color: const Color(0xFF2A2720),
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2A2720),
              ),
            ),
          ),
          const SizedBox(height: 3),
          SizedBox(
            height: 22,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF78857F),
                    height: 1.15,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.arrow_outward_rounded,
                  size: 11,
                  color: Color(0xFF23865A),
                ),
                const SizedBox(width: 2),
                Text(
                  delta,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF23865A),
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── 6. "Get Nearby Service Requests" Hero Banner ───────────────────────────
  Widget _buildServiceRequestsHeroBanner(bool isOnline) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.76),
            const Color(0xFFEAF2EF).withValues(alpha: 0.88),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.84),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF263431).withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Text Content
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Get Nearby\nService Requests',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                        height: 1.3,
                        letterSpacing: 0.2,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Receive car & bike repair jobs in your area.',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 11,
                        color: Color(0xFF78857F),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),

              // 3D Mechanic Workshop Graphic
              Expanded(
                flex: 4,
                child: Image.asset(
                  'assets/images/mechanic_home.png',
                  height: 100,
                  fit: BoxFit.contain,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Primary "Go Online" Full-Width Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _handleDutyToggle,
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    isOnline ? const Color(0xFF101817) : const Color(0xFFD5E24A),
                foregroundColor:
                    isOnline ? Colors.white : const Color(0xFF2A2720),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: Text(
                isOnline ? 'Go Offline' : 'Go Online',
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── 7. Quick Actions Section (5 Action Cards) ─────────────────────────────
  Widget _buildQuickActionsSection() {
    final actions = [
      (
        icon: Icons.work_rounded,
        label: 'Job Request',
        onTap: () {
          if (widget.onNavigateToTab != null) {
            widget.onNavigateToTab!(1); // Tab 1: Jobs
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MechanicJobsScreen()),
            );
          }
        },
      ),
      (
        icon: Icons.handyman_rounded,
        label: 'My Services',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MechanicServicesScreen()),
          );
        },
      ),
      (
        icon: Icons.receipt_long_rounded,
        label: 'Create Bill',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateBillScreen()),
          );
        },
      ),
      (
        icon: Icons.inventory_2_rounded,
        label: 'Inventory Request',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MechanicInventoryScreen()),
          );
        },
      ),
      (
        icon: Icons.history_rounded,
        label: 'Service History',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MechanicHistoryScreen()),
          );
        },
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2A2720),
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          clipBehavior: Clip.none,
          child: Row(
            children: [
              for (int i = 0; i < actions.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                _buildQuickActionCard(
                  icon: actions[i].icon,
                  label: actions[i].label,
                  onTap: actions[i].onTap,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionCard({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ObcrewPressable(
      onTap: onTap,
      child: Container(
        width: 88,
        height: 88,
        decoration: AppColors.frostedDecoration(radius: 20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: const Color(0xFF2A2720),
                size: 26,
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 24,
                child: Center(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF263431),
                      letterSpacing: -0.2,
                      height: 1.15,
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

  // ── 8. Refer & Earn Card ──────────────────────────────────────────────────
  Widget _buildReferAndEarnCard(double maxBonus) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ReferAndEarnScreen()),
        );
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.72),
              const Color(0xFFEAF2EF).withValues(alpha: 0.86),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.84),
            width: 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF263431).withValues(alpha: 0.06),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: Color(0x38839D92),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.people_alt_rounded,
                color: Color(0xFF2A2720),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Refer & Earn',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2A2720),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Refer other drivers and earn up to ₹ ${maxBonus.toInt()}',
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 9.5,
                      color: Color(0xFF78857F),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF2A2720),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
