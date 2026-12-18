import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/location_permission_helper.dart';
import '../../core/widgets/obcrew_bottom_nav.dart';
import '../../core/widgets/obcrew_pressable.dart';
import '../../core/widgets/user_avatar.dart';
import '../../domain/entities/booking_models.dart';
import '../../domain/entities/dashboard_data.dart';
import '../../domain/entities/partner_type.dart';
import '../../providers/booking_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/duty_provider.dart';
import '../../providers/earnings_provider.dart';
import '../../providers/notification_provider.dart';
import '../help/help_center_screen.dart';
import '../incentives/incentives_screen.dart';
import '../notifications/notifications_screen.dart';
import '../referral/refer_and_earn_screen.dart';
import '../service_area/service_area_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final PartnerType partnerType;
  final String partnerName;
  final VoidCallback? onViewProfile;
  final ValueChanged<int>? onNavigateToTab;

  const HomeScreen({
    super.key,
    this.partnerType = PartnerType.driver,
    this.partnerName = 'Nikhil',
    this.onViewProfile,
    this.onNavigateToTab,
  });

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _showAdBanner = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(dashboardProvider.notifier).setPartner(
            name: widget.partnerName,
            type: widget.partnerType,
          );
      ref.read(myBookingsProvider.notifier).refresh();
    });
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.partnerName != widget.partnerName ||
        oldWidget.partnerType != widget.partnerType) {
      ref.read(dashboardProvider.notifier).setPartner(
            name: widget.partnerName,
            type: widget.partnerType,
          );
    }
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

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return 'Good Morning';
    if (hour >= 12 && hour < 17) return 'Good Afternoon';
    return 'Good Evening';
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

    final telemetry = ref.watch(dashboardProvider);
    final isPrivacyHidden = ref.watch(earningsPrivacyProvider);
    final isDriver = widget.partnerType == PartnerType.driver;
    final activeBooking = ref.watch(activeBookingProvider).booking;

    return Scaffold(
      backgroundColor: AppColors.scaffoldCanvas,
      appBar: _buildAppBar(),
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
                .read(dashboardProvider.notifier)
                .refresh()
                .catchError((_) {}),
            ref.read(earningsProvider.notifier).refresh().catchError((_) {}),
          ]);
          if (context.mounted) {
            final active = ref.read(activeBookingProvider).booking;
            final bookingsState = ref.read(myBookingsProvider);
            final message = active != null && active.isActive
                ? 'Active trip: ${active.shortId} (${active.status.displayName})'
                : (bookingsState.errorMessage != null
                    ? bookingsState.errorMessage!
                    : 'Trips refreshed: No active requests');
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
              // 1. Profile & Status Header (Live Telemetry)
              _buildProfileHeader(telemetry, isDriver),
              const SizedBox(height: 14),

              // Active Booking Floating Card (Phase 3)
              if (activeBooking != null && activeBooking.isActive) ...[
                _buildActiveJobBanner(activeBooking),
                const SizedBox(height: 14),
              ],

              // Advertisement Banner (Sponsored Partner Perk)
              if (_showAdBanner) ...[
                _buildAdvertisementBanner(isDriver: isDriver),
                const SizedBox(height: 14),
              ],

              // 2. Earnings Hero Card (Live Real-Time Telemetry)
              _buildEarningsHeroCard(telemetry, isPrivacyHidden),
              const SizedBox(height: 14),

              // 3. Milestone / Gamification Banner Card (Live Target Tracking)
              _buildMilestoneBannerCard(telemetry.milestone),
              const SizedBox(height: 20),

              // 4. Today's Overview (Live 4-Metric Sensor Grid)
              _buildTodayOverviewSection(telemetry.overviewMetrics),
              const SizedBox(height: 20),

              // 5. Go Online Hero Banner (Live Dispatch Toggle)
              _buildGoOnlineHeroBanner(ref.watch(dutyStateProvider).isOnline),
              const SizedBox(height: 22),

              // 6. Quick Actions Section
              _buildQuickActionsSection(isDriver),
              const SizedBox(height: 16),

              // 7. Refer & Earn Card
              _buildReferAndEarnCard(isDriver, telemetry.referralMaxBonus),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }

  // ── Top AppBar: OBCREW Brand & Bell ───────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    final unreadCount = ref.watch(unreadNotificationCountProvider);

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
        color: AppColors.primarySoftBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primary,
          width: 1.4,
        ),
        boxShadow: AppColors.subtleCardShadow,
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
              Icons.navigation_rounded,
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

  // ── 1. Profile Header with Online Pill ─────────────────────────────────────
  Widget _buildProfileHeader(DriverDashboardData telemetry, bool isDriver) {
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
        // Driver Avatar
        UserAvatar(
          size: 48,
          onTap: widget.onViewProfile ??
              () => widget.onNavigateToTab?.call(4),
        ),
        const SizedBox(width: 12),

        // Greeting & Sub-stats
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      '${_getGreeting()}, $name',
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
                      isDriver
                          ? '${telemetry.totalLifetimeTrips} Trips'
                          : '${telemetry.totalLifetimeTrips} Jobs',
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
                          widget.onNavigateToTab!(4);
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

        // Status Pill Toggle (Offline / Online) - Real-time connected
        GestureDetector(
          onTap: _handleDutyToggle,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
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
  Widget _buildAdvertisementBanner({required bool isDriver}) {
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
                            Text(
                              isDriver
                                  ? 'Refer Partners & Earn ₹1,000'
                                  : 'Invite Mechanics • Get ₹1,000',
                              style: const TextStyle(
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
                              'Instant cash rewards for every friend who joins OBCrew',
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

  // ── 2. Earnings Hero Card ─────────────────────────────────────────────────
  Widget _buildEarningsHeroCard(
    DriverDashboardData telemetry,
    bool isPrivacyHidden,
  ) {
    final liveEarnings = ref.watch(earningsProvider);
    final liveBookings = ref.watch(myBookingsProvider);
    final completedList = liveBookings.completedBookings;

    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final startOfWeek = DateTime(monday.year, monday.month, monday.day);
    final weekTripsCount = completedList.where((b) {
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
          // Total Earnings (Reactive)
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
                      onTap: () {
                        ref.read(earningsPrivacyProvider.notifier).toggle();
                      },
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
                    isPrivacyHidden
                        ? '₹ ••••••'
                        : totalAmount,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      color: Color(0xFF263431),
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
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
                      color: Color(0xFF263431),
                      fontSize: 9,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Thin Vertical Divider
          Container(
            height: 44,
            width: 1,
            color: const Color(0xFF2A2720).withValues(alpha: 0.22),
            margin: const EdgeInsets.symmetric(horizontal: 10),
          ),

          // This Week (Reactive)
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
                    isPrivacyHidden ? '₹ ••••••' : weekAmount,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      color: Color(0xFF263431),
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '$weekTripsCount ${weekTripsCount == 1 ? 'Trip' : 'Trips'}',
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      color: Color(0xFF263431),
                      fontSize: 9,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Wallet Action Icon Button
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

  // ── 3. Milestone Banner Card ──────────────────────────────────────────────
  Widget _buildMilestoneBannerCard(MilestoneProgress milestone) {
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
          // Circular Trophy Badge
          Container(
            width: 42,
            height: 42,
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

          // Trophy Description
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "Great going! You're on a roll.",
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  remaining == 0
                      ? 'Milestone target reached! Bonus unlocked.'
                      : 'Complete $remaining more ${remaining == 1 ? 'trip' : 'trips'} to earn ${milestone.bonusAmount.toInt()} extra bonus.',
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10,
                    color: Color(0xFF78857F),
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // Progress section
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Text(
                    'Progress  ',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF78857F),
                    ),
                  ),
                ],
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
              const SizedBox(height: 5),
              // Linear Track
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  width: 72,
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

  // ── 4. Today's Overview (4 Horizontal Metric Cards) ───────────────────────
  Widget _buildTodayOverviewSection(TodayOverviewMetrics metrics) {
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

        // 4 Uniform Cards across screen (Bound to live telemetry metrics)
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                icon: Icons.work_outline_rounded,
                value: todayCompleted.length.toString(),
                label: 'Trip Completed',
                delta: 'Today',
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: _buildMetricCard(
                icon: Icons.access_time_rounded,
                value: isOnline ? 'Online' : 'Offline',
                label: 'Duty Status',
                delta: isOnline ? 'Active' : 'Idle',
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: _buildMetricCard(
                icon: Icons.currency_rupee_rounded,
                value: '₹${todayEarned.toStringAsFixed(0)}',
                label: 'Earnings',
                delta: 'Today',
              ),
            ),
            const SizedBox(width: 5),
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
          // Circular Icon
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

          // Value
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

          // Label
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

          // Delta tag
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

  // ── 5. "Go Online to Start Receiving Jobs" Banner ────────────────────────
  Widget _buildGoOnlineHeroBanner(bool isOnline) {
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
                      'Go Online to\nStart Receiving Jobs',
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
                      'You will receive job requests in your nearby area.',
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

              // 3D Car & City Platform Graphic
              Expanded(
                flex: 4,
                child: Image.asset(
                  'assets/images/driver_home.png',
                  height: 100,
                  fit: BoxFit.contain,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Primary "Go Online" Full-Width Pill Button (Dispatches live online status)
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

  // ── 6. Quick Actions Section (5 Action Cards) ─────────────────────────────
  Widget _buildQuickActionsSection(bool isDriver) {
    final actions = [
      (
        icon: Icons.directions_car_filled_rounded,
        label: isDriver ? 'My Vehicle' : 'My Tools',
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isDriver
                    ? 'Active Vehicle: Toyota Etios (KA-01-MJ-4589)'
                    : 'Active Tools: Calibrated & Inspected',
              ),
              backgroundColor: const Color(0xFF2A2720),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        },
      ),
      (
        icon: Icons.location_searching_rounded,
        label: 'Service Areas',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const ServiceAreaScreen(),
            ),
          );
        },
      ),
      (
        icon: Icons.bar_chart_rounded,
        label: 'Earnings',
        onTap: () {
          if (widget.onNavigateToTab != null) {
            widget.onNavigateToTab!(3);
          }
        },
      ),
      (
        icon: Icons.card_giftcard_rounded,
        label: 'Incentives',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const IncentivesScreen(),
            ),
          );
        },
      ),
      (
        icon: Icons.headset_mic_rounded,
        label: 'Help Center',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => HelpCenterScreen(partnerType: widget.partnerType),
            ),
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

  // ── 7. Refer & Earn Card ──────────────────────────────────────────────────
  Widget _buildReferAndEarnCard(bool isDriver, double referralMaxBonus) {
    final bonusFormatted = referralMaxBonus.toInt().toString().replaceAllMapped(
          RegExp(r'(\d+?)(?=(\d\d)+(\d)(?!\d))(\.\d+)?'),
          (Match m) => '${m[1]},',
        );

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
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: AppColors.cardBorder,
            width: 1.2,
          ),
          boxShadow: AppColors.subtleCardShadow,
        ),
        child: Row(
          children: [
            // Circular People Icon
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: AppColors.primarySoftBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.groups_rounded,
                color: Color(0xFF2A2720),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),

            // Labels
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Refer & Earn',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2A2720),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isDriver
                        ? 'Refer other drivers and earn up to ₹ $bonusFormatted'
                        : 'Refer other mechanics and earn up to ₹ $bonusFormatted',
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 10.5,
                      color: Color(0xFF78857F),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Chevron Arrow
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
