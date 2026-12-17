import 'package:flutter/material.dart';
import 'package:obcrew_app/core/widgets/liquid_glass_bottom_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/obcrew_loading_view.dart';
import '../../domain/entities/booking_models.dart';
import '../../domain/entities/partner_type.dart';
import '../../domain/entities/trip_models.dart';
import '../../providers/booking_provider.dart';
import '../../providers/trips_provider.dart';
import 'trip_completed_screen.dart';

/// Custom Painter that renders the 3D isometric geometric cube matching the reference mockup
class IsometricCubePainter extends CustomPainter {
  final Color primaryColor;
  final Color secondaryColor;
  final Color topColor;

  const IsometricCubePainter({
    this.primaryColor = AppColors.primary,
    this.secondaryColor = AppColors.primaryDeep,
    this.topColor = const Color(0xFF34D399),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final w = size.width * 0.44;
    final h = size.height * 0.26;

    // Top rhombus face
    final topPath = Path()
      ..moveTo(cx, cy - h * 1.5)
      ..lineTo(cx + w, cy - h * 0.5)
      ..lineTo(cx, cy + h * 0.5)
      ..lineTo(cx - w, cy - h * 0.5)
      ..close();

    // Left parallelogram face
    final leftPath = Path()
      ..moveTo(cx - w, cy - h * 0.5)
      ..lineTo(cx, cy + h * 0.5)
      ..lineTo(cx, cy + h * 1.5)
      ..lineTo(cx - w, cy + h * 0.5)
      ..close();

    // Right parallelogram face
    final rightPath = Path()
      ..moveTo(cx, cy + h * 0.5)
      ..lineTo(cx + w, cy - h * 0.5)
      ..lineTo(cx + w, cy + h * 0.5)
      ..lineTo(cx, cy + h * 1.5)
      ..close();

    final fillPaint = Paint()..style = PaintingStyle.fill;

    // 1. Top face
    fillPaint.color = topColor;
    canvas.drawPath(topPath, fillPaint);

    // 2. Left face
    fillPaint.color = primaryColor;
    canvas.drawPath(leftPath, fillPaint);

    // 3. Right face
    fillPaint.color = secondaryColor;
    canvas.drawPath(rightPath, fillPaint);

    // Subtle edge highlight lines
    final strokePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawPath(topPath, strokePaint);
    canvas.drawPath(leftPath, strokePaint);
    canvas.drawPath(rightPath, strokePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class MyTripsScreen extends ConsumerStatefulWidget {
  final PartnerType partnerType;
  final String partnerName;
  final VoidCallback? onBack;

  const MyTripsScreen({
    super.key,
    this.partnerType = PartnerType.driver,
    this.partnerName = 'Rajesh',
    this.onBack,
  });

  @override
  ConsumerState<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends ConsumerState<MyTripsScreen> {
  int _selectedTabIndex = 0; // 0: All Trips, 1: Upcoming, 2: Completed, 3: Cancelled
  bool _isSectionExpanded = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(myTripsProvider.notifier).setPartner(name: widget.partnerName);
    });
  }

  void _onTabSelected(int index) {
    setState(() {
      _selectedTabIndex = index;
    });

    TripStatus? statusFilter;
    switch (index) {
      case 1:
        statusFilter = TripStatus.upcoming;
        break;
      case 2:
        statusFilter = TripStatus.completed;
        break;
      case 3:
        statusFilter = TripStatus.cancelled;
        break;
      default:
        statusFilter = null;
    }
    ref.read(activeTripFilterProvider.notifier).select(statusFilter);
  }

  List<BookingItem> _filterBookings(List<BookingItem> bookings) {
    switch (_selectedTabIndex) {
      case 1:
        return bookings.where((b) => b.isActive || b.canAccept).toList();
      case 2:
        return bookings.where((b) => b.status == BookingStatus.completed).toList();
      case 3:
        return bookings.where((b) => b.status == BookingStatus.cancelled).toList();
      default:
        return bookings;
    }
  }

  void _navigateToBookingDetails(BookingItem booking) {
    if (booking.status != BookingStatus.completed) return;
    final earned = booking.fare.crewEarning ?? (booking.fare.effectiveFare * 0.85);
    final fee = booking.fare.platformFee ?? (booking.fare.effectiveFare * 0.15);
    final details = TripCompletedDetails(
      tripId: booking.shortId,
      bookingId: booking.id,
      customerName: booking.customer?.fullName,
      partnerName: widget.partnerName,
      earnedAmount: earned,
      pickupLocation: booking.displayPickup,
      dropLocation: booking.dropoffAddress ?? 'Customer Drop-off',
      timestampText: booking.relativeTime.isNotEmpty ? booking.relativeTime : 'Completed',
      rideCategory: booking.serviceType == BookingServiceType.driver
          ? 'Driver Trip'
          : 'Mechanic Service',
      distanceKm: booking.distanceKm ?? 0.0,
      durationText: booking.durationMinutes != null && booking.durationMinutes! > 0
          ? '${booking.durationMinutes} min'
          : 'Completed',
      tripFare: booking.fare.effectiveFare,
      platformFee: fee,
      paymentMethod: booking.fare.paymentMethod ?? 'Wallet Transfer',
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TripCompletedScreen(
          partnerType: widget.partnerType,
          partnerName: widget.partnerName,
          details: details,
        ),
      ),
    );
  }

  void _showFilterModal() {
    showLiquidGlassBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Colors.white,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Filter Trips',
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
            const SizedBox(height: 12),
            const Text(
              'Trip Type',
              style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF2A2720)),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _buildFilterChip('All Types', true),
                _buildFilterChip('One Way', false),
                _buildFilterChip('Round Trip', false),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Vehicle Category',
              style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF2A2720)),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _buildFilterChip('All Vehicles', true),
                _buildFilterChip('Sedan', false),
                _buildFilterChip('SUV', false),
                _buildFilterChip('Hatchback', false),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD5E24A),
                  foregroundColor: const Color(0xFF2A2720),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('APPLY FILTERS', style: TextStyle(fontFamily: 'HelveticaNeue', fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isSelected) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {},
      selectedColor: const Color(0x38839D92),
      labelStyle: TextStyle(
        fontFamily: 'HelveticaNeue',
        fontSize: 11,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected ? const Color(0xFF2A2720) : AppColors.textSecondary,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? const Color(0xFF2A2720) : const Color(0xFFA3B197),
        ),
      ),
    );
  }

  void _showSupportModal() {
    showLiquidGlassBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Colors.white,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Trip Support & Assistance',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2A2720),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Have an issue with route, payment, or passenger behavior? Connect with our 24/7 dedicated support desk.',
              style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 11.5, color: Color(0xFF78857F), height: 1.4),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: Color(0x38839D92),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.phone_rounded, color: Color(0xFF2A2720)),
              ),
              title: const Text('Call Partner Helpline', style: TextStyle(fontFamily: 'HelveticaNeue', fontWeight: FontWeight.bold, fontSize: 14.5)),
              subtitle: const Text('Toll Free: 1800-209-4455', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 10.5)),
              trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Connecting to Partner Helpline: 1800-209-4455')),
                );
              },
            ),
            const Divider(height: 1),
            ListTile(
              leading: Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: Color(0x38839D92),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF2A2720)),
              ),
              title: const Text('Live Support Chat', style: TextStyle(fontFamily: 'HelveticaNeue', fontWeight: FontWeight.bold, fontSize: 14.5)),
              subtitle: const Text('Average response time: 2 mins', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 10.5)),
              trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Starting Live Support Session...')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final liveBookings = ref.watch(myBookingsProvider);
    final allBookings = liveBookings.bookings;
    final filteredBookings = _filterBookings(allBookings);
    final completedCount =
        allBookings.where((b) => b.status == BookingStatus.completed).length;
    final upcomingCount =
        allBookings.where((b) => b.isActive || b.canAccept).length;
    final cancelledCount =
        allBookings.where((b) => b.status == BookingStatus.cancelled).length;

    return Scaffold(
      backgroundColor: const Color(0xFFD0DDD4),
      appBar: _buildAppBar(),
      body: RefreshIndicator(
        onRefresh: () => ref.read(myBookingsProvider.notifier).refresh(),
        color: const Color(0xFF2A2720),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Tab Bar
              _buildTabBar(),
              const SizedBox(height: 14),

              // 2. 4 Live Telemetry Metrics Cards
              _buildLiveSummaryStatsRow(
                total: allBookings.length,
                completed: completedCount,
                upcoming: upcomingCount,
                cancelled: cancelledCount,
              ),
              const SizedBox(height: 14),

              // 3. Motivation Incentive Banner (Live Count)
              _buildLiveMotivationBanner(completedCount),
              const SizedBox(height: 16),

              // 4. Live Bookings Section (Synced with GET /bookings/my)
              _buildLiveBookingsSectionGroup(
                title: _selectedTabIndex == 0
                    ? 'Recent Trips'
                    : ['All Trips', 'Upcoming Trips', 'Completed Trips', 'Cancelled Trips'][_selectedTabIndex],
                tripCountText: '${filteredBookings.length} Trips',
                isExpanded: _isSectionExpanded,
                onToggle: () {
                  setState(() {
                    _isSectionExpanded = !_isSectionExpanded;
                  });
                },
                bookings: filteredBookings,
                isLoading: liveBookings.isLoading,
              ),
              const SizedBox(height: 16),

              // 5. Bottom Support Card
              _buildSupportCard(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ── Live Bookings Section (Phase 3) ────────────────────────────────────────
  Widget _buildLiveBookingsSectionGroup({
    required String title,
    required String tripCountText,
    required bool isExpanded,
    required VoidCallback onToggle,
    required List<BookingItem> bookings,
    required bool isLoading,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tripCountText,
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF23865A),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      isExpanded ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                      size: 18,
                      color: const Color(0xFF23865A),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (isExpanded) ...[
          const SizedBox(height: 8),
          if (isLoading && bookings.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: ObCrewLoadingView(
                backgroundColor: Colors.transparent,
              ),
            )
          else if (bookings.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0x38839D92), width: 1.1),
              ),
              child: const Center(
                child: Text(
                  'No trips found for this category',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 11,
                    color: Color(0xFF78857F),
                  ),
                ),
              ),
            )
          else
            ...bookings.map((b) => _buildLiveBookingCard(b)),
        ],
      ],
    );
  }

  Widget _buildLiveBookingCard(BookingItem booking) {
    final isCancelled = booking.status == BookingStatus.cancelled;
    final isCompleted = booking.status == BookingStatus.completed;
    final statusColor = isCancelled
        ? const Color(0xFFD94B45)
        : (isCompleted ? const Color(0xFF23865A) : const Color(0xFF2563EB));
    final statusBg = isCancelled
        ? const Color(0xFFFEE2E2)
        : (isCompleted ? const Color(0xFFE8F8F0) : const Color(0xFFEFF6FF));

    return InkWell(
      onTap: () => _navigateToBookingDetails(booking),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x38839D92), width: 1.1),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2A2720).withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(color: statusBg, shape: BoxShape.circle),
                  child: Icon(
                    isCancelled
                        ? Icons.cancel_outlined
                        : (isCompleted
                            ? Icons.check_circle_outline_rounded
                            : Icons.access_time_rounded),
                    color: statusColor,
                    size: 17,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  booking.shortId,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    booking.status.displayName,
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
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
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF263431),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (booking.dropoffAddress != null && booking.dropoffAddress!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '→ ${booking.dropoffAddress!}',
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 10.5,
                  color: Color(0xFF78857F),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  booking.relativeTime.isNotEmpty
                      ? booking.relativeTime
                      : booking.serviceType.rawValue,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10,
                    color: Color(0xFF78857F),
                  ),
                ),
                Text(
                  isCompleted
                      ? booking.fare.formattedCrewEarning
                      : booking.fare.formattedFare,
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
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF263431), size: 19),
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
        'My Trip',
        style: TextStyle(
          fontFamily: 'HelveticaNeue',
          color: Color(0xFF263431),
          fontWeight: FontWeight.w900,
          fontSize: 18,
          letterSpacing: 0.5,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.filter_alt_outlined, color: Color(0xFF2A2720), size: 24),
          onPressed: _showFilterModal,
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildTabBar() {
    final tabs = ['All Trips', 'Upcoming', 'Completed', 'Cancelled'];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.transparent,
        border: Border(
          bottom: BorderSide(color: Color(0x38839D92), width: 1.2),
        ),
      ),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final isSelected = _selectedTabIndex == index;
          return Expanded(
            child: InkWell(
              onTap: () => _onTabSelected(index),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isSelected ? const Color(0xFF2A2720) : Colors.transparent,
                      width: 2.5,
                    ),
                  ),
                ),
                child: Center(
                  child: Text(
                    tabs[index],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 11.5,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                      color: isSelected ? const Color(0xFF2A2720) : const Color(0xFF78857F),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildLiveSummaryStatsRow({
    required int total,
    required int completed,
    required int upcoming,
    required int cancelled,
  }) {
    final successRate = total > 0 ? ((completed / total) * 100).round() : 0;
    final cancelRate = total > 0 ? ((cancelled / total) * 100).round() : 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - 24) / 4;

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildStatCard(
              width: cardWidth,
              cubeColor: const Color(0xFF2A2720),
              value: '$total',
              label: 'Total Trips',
              footer: 'All bookings',
              footerColor: const Color(0xFF23865A),
            ),
            _buildStatCard(
              width: cardWidth,
              cubeColor: const Color(0xFF2A2720),
              value: '$completed',
              label: 'Completed',
              footer: '$successRate% Success rate',
              footerColor: const Color(0xFF23865A),
            ),
            _buildStatCard(
              width: cardWidth,
              cubeColor: const Color(0xFF2A2720),
              value: '$upcoming',
              label: 'Upcoming',
              footer: upcoming > 0 ? 'Active now' : 'None active',
              footerColor: const Color(0xFF23865A),
            ),
            _buildStatCard(
              width: cardWidth,
              cubeColor: const Color(0xFFD94B45),
              value: '$cancelled',
              label: 'Cancelled',
              footer: '$cancelRate% cancel rate',
              footerColor: const Color(0xFFD94B45),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard({
    required double width,
    required Color cubeColor,
    required String value,
    required String label,
    required String footer,
    required Color footerColor,
  }) {
    final isCancelled = cubeColor == const Color(0xFFD94B45);

    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0x38839D92),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // 3D Isometric Cube badge
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: isCancelled ? const Color(0xFFFEE2E2) : const Color(0x38839D92),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: CustomPaint(
                size: const Size(18, 18),
                painter: IsometricCubePainter(
                  primaryColor: isCancelled ? const Color(0xFFD94B45) : const Color(0xFF2A2720),
                  secondaryColor: isCancelled ? const Color(0xFFD94B45) : const Color(0xFF2A2720),
                  topColor: isCancelled ? const Color(0xFFFCA5A5) : const Color(0xFF34D399),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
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
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: Color(0xFF78857F),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            footer,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 7.8,
              fontWeight: FontWeight.w600,
              color: footerColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveMotivationBanner(int completedCount) {
    final name = widget.partnerName.trim().isNotEmpty ? widget.partnerName.trim() : 'Partner';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFD5E24A), Color(0xFFC6D43B)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.18),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Crown circle badge
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFF2A2720).withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.military_tech_rounded,
              color: Color(0xFF2A2720),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Keep going, $name!',
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    color: Color(0xFF2A2720),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  completedCount == 0
                      ? 'Go online to accept your first trip and start earning.'
                      : 'You have completed $completedCount ${completedCount == 1 ? 'trip' : 'trips'} on OBCREW.',
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    color: Color(0xFF263431),
                    fontSize: 8.5,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFF2A2720).withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.emoji_events_rounded,
              color: Color(0xFF2A2720),
              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupportCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x38839D92), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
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
              Icons.headset_mic_outlined,
              color: Color(0xFF2A2720),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Need help with a trip?',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Our support team is here to help you.',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 9.5,
                    color: Color(0xFF78857F),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: _showSupportModal,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF2A2720), width: 1.1),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text(
                  'Contact Support',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2A2720),
                  ),
                ),
                SizedBox(width: 3),
                Icon(
                  Icons.chevron_right,
                  size: 14,
                  color: Color(0xFF2A2720),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
