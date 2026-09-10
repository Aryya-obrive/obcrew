import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/entities/partner_type.dart';

enum TripStatus {
  upcoming,
  completed,
  cancelled,
}

class TripItem {
  final String id;
  final String time;
  final String pickup;
  final String drop;
  final String tripType; // 'One Way' or 'Round Trip'
  final String vehicleType; // 'Sedan', 'SUV', 'Hatchback'
  final double fare;
  final bool isPaid;
  final TripStatus status;
  final String dateGroup;

  const TripItem({
    required this.id,
    required this.time,
    required this.pickup,
    required this.drop,
    required this.tripType,
    required this.vehicleType,
    required this.fare,
    required this.isPaid,
    required this.status,
    required this.dateGroup,
  });
}

class MyTripsScreen extends StatefulWidget {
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
  State<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends State<MyTripsScreen> {
  int _selectedTabIndex = 0; // 0: All Trips, 1: Upcoming, 2: Completed, 3: Cancelled
  bool _isTodayExpanded = true;
  bool _isYesterdayExpanded = true;

  late final List<TripItem> _allTrips;

  @override
  void initState() {
    super.initState();
    _allTrips = [
      // Today, 16 May 2026
      const TripItem(
        id: 'TRIP-8021',
        time: '10:30 AM',
        pickup: 'S.G. Highway, Ahmedabad',
        drop: 'Vadodara Station',
        tripType: 'One Way',
        vehicleType: 'Sedan',
        fare: 1250.00,
        isPaid: false,
        status: TripStatus.upcoming,
        dateGroup: 'Today, 16 May 2026',
      ),
      const TripItem(
        id: 'TRIP-8020',
        time: '08:15 AM',
        pickup: 'Satellite, Ahmedabad',
        drop: 'Airport T1, Ahmedabad',
        tripType: 'Round Trip',
        vehicleType: 'SUV',
        fare: 2850.00,
        isPaid: true,
        status: TripStatus.completed,
        dateGroup: 'Today, 16 May 2026',
      ),
      const TripItem(
        id: 'TRIP-8019',
        time: 'Yesterday, 07:45 PM',
        pickup: 'Gandhinagar',
        drop: 'Sola, Ahmedabad',
        tripType: 'One Way',
        vehicleType: 'Sedan',
        fare: 1150.00,
        isPaid: true,
        status: TripStatus.completed,
        dateGroup: 'Today, 16 May 2026',
      ),
      // Yesterday, 15 May 2026
      const TripItem(
        id: 'TRIP-8018',
        time: '09:20 PM',
        pickup: 'Prahlad Nagar, Ahmedabad',
        drop: 'Motera Stadium',
        tripType: 'One Way',
        vehicleType: 'Hatchback',
        fare: 980.00,
        isPaid: true,
        status: TripStatus.completed,
        dateGroup: 'Yesterday, 15 May 2026',
      ),
      const TripItem(
        id: 'TRIP-8017',
        time: '05:10 PM',
        pickup: 'Bopal, Ahmedabad',
        drop: 'Airport T2, Ahmedabad',
        tripType: 'Round Trip',
        vehicleType: 'SUV',
        fare: 0.00,
        isPaid: false,
        status: TripStatus.cancelled,
        dateGroup: 'Yesterday, 15 May 2026',
      ),
    ];
  }

  List<TripItem> _getFilteredTrips(String dateGroup) {
    return _allTrips.where((trip) {
      if (trip.dateGroup != dateGroup) return false;
      if (_selectedTabIndex == 1) return trip.status == TripStatus.upcoming;
      if (_selectedTabIndex == 2) return trip.status == TripStatus.completed;
      if (_selectedTabIndex == 3) return trip.status == TripStatus.cancelled;
      return true;
    }).toList();
  }

  String _formatCurrency(double amount) {
    final parts = amount.toStringAsFixed(2).split('.');
    final whole = parts[0];
    final dec = parts[1];
    final reg = RegExp(r'(\d+?)(?=(\d{3})+(?!\d))');
    final formattedWhole = whole.replaceAllMapped(reg, (Match m) => '${m[1]},');
    return '₹$formattedWhole.$dec';
  }

  void _showFilterModal() {
    showModalBottomSheet(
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
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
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
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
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
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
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
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('APPLY FILTERS', style: TextStyle(fontWeight: FontWeight.bold)),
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
      selectedColor: const Color(0xFFE8F5F1),
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected ? AppColors.primaryMedium : AppColors.textSecondary,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? AppColors.primaryMedium : const Color(0xFFE5E7EB),
        ),
      ),
    );
  }

  void _showSupportModal() {
    showModalBottomSheet(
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
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Have an issue with route, payment, or passenger behavior? Connect with our 24/7 dedicated support desk.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: Color(0xFFE8F5F1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.phone_rounded, color: AppColors.primaryMedium),
              ),
              title: const Text('Call Partner Helpline', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              subtitle: const Text('Toll Free: 1800-209-4455', style: TextStyle(fontSize: 12)),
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
                  color: Color(0xFFE8F5F1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.chat_bubble_outline_rounded, color: AppColors.primaryMedium),
              ),
              title: const Text('Live Support Chat', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              subtitle: const Text('Average response time: 2 mins', style: TextStyle(fontSize: 12)),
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

  void _showTripDetails(TripItem trip) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Trip Details (${trip.id})',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      trip.dateGroup,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: Color(0xFF10B981),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Pickup Location', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                            const SizedBox(height: 2),
                            Text(trip.pickup, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 4.5, top: 4, bottom: 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 1,
                        height: 22,
                        color: const Color(0xFFCBD5E1),
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: Color(0xFFEF4444),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Drop Location', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                            const SizedBox(height: 2),
                            Text(trip.drop, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Vehicle & Service', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                Text('${trip.vehicleType} • ${trip.tripType}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Fare Breakdown', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                Text(
                  _formatCurrency(trip.fare),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF0D5341)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Payment Status', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                Text(
                  trip.isPaid ? 'Paid via Cash' : (trip.status == TripStatus.cancelled ? 'Cancelled' : 'Pending Payment'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: trip.isPaid ? const Color(0xFF10B981) : (trip.status == TripStatus.cancelled ? const Color(0xFFEF4444) : AppColors.textPrimary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Downloading receipt for ${trip.id}...')),
                  );
                },
                icon: const Icon(Icons.download_rounded, size: 18, color: AppColors.primary),
                label: const Text('DOWNLOAD RECEIPT', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final todayTrips = _getFilteredTrips('Today, 16 May 2026');
    final yesterdayTrips = _getFilteredTrips('Yesterday, 15 May 2026');

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF8),
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTabBar(),
            const SizedBox(height: 14),
            _buildSummaryStatsRow(),
            const SizedBox(height: 14),
            _buildMotivationBanner(),
            const SizedBox(height: 16),
            if (todayTrips.isNotEmpty || _selectedTabIndex == 0)
              _buildTripSection(
                title: 'Today, 16 May 2026',
                tripCountText: '${todayTrips.length} Trips',
                isExpanded: _isTodayExpanded,
                onToggle: () {
                  setState(() {
                    _isTodayExpanded = !_isTodayExpanded;
                  });
                },
                trips: todayTrips,
              ),
            if (todayTrips.isNotEmpty || _selectedTabIndex == 0)
              const SizedBox(height: 14),
            if (yesterdayTrips.isNotEmpty || _selectedTabIndex == 0)
              _buildTripSection(
                title: 'Yesterday, 15 May 2026',
                tripCountText: '${yesterdayTrips.length} Trips',
                isExpanded: _isYesterdayExpanded,
                onToggle: () {
                  setState(() {
                    _isYesterdayExpanded = !_isYesterdayExpanded;
                  });
                },
                trips: yesterdayTrips,
              ),
            if (yesterdayTrips.isNotEmpty || _selectedTabIndex == 0)
              const SizedBox(height: 16),
            _buildSupportCard(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary, size: 24),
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
        'My Trips',
        style: TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.filter_alt_outlined, color: AppColors.textPrimary, size: 24),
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
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE5E7EB), width: 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(tabs.length, (index) {
          final isSelected = _selectedTabIndex == index;
          return InkWell(
            onTap: () {
              setState(() {
                _selectedTabIndex = index;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: isSelected ? const Color(0xFF0D5341) : Colors.transparent,
                    width: 2.5,
                  ),
                ),
              ),
              child: Text(
                tabs[index],
                style: TextStyle(
                  color: isSelected ? const Color(0xFF0D5341) : const Color(0xFF6B7280),
                  fontSize: 13.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildSummaryStatsRow() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - 24) / 4;

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildStatCard(
              width: cardWidth,
              icon: Icons.work_outline_rounded,
              iconColor: const Color(0xFF0D5341),
              iconBgColor: const Color(0xFFE8F5F1),
              value: '350',
              label: 'Total Trips',
              footer: '↗ 18% vs last month',
              footerColor: const Color(0xFF10B981),
            ),
            _buildStatCard(
              width: cardWidth,
              icon: Icons.check_circle_outline_rounded,
              iconColor: const Color(0xFF0D5341),
              iconBgColor: const Color(0xFFE8F5F1),
              value: '325',
              label: 'Completed',
              footer: '92% Success rate',
              footerColor: const Color(0xFF10B981),
            ),
            _buildStatCard(
              width: cardWidth,
              icon: Icons.access_time_rounded,
              iconColor: const Color(0xFF0D5341),
              iconBgColor: const Color(0xFFE8F5F1),
              value: '18',
              label: 'Upcoming',
              footer: 'Next: 10:30 AM',
              footerColor: const Color(0xFF10B981),
            ),
            _buildStatCard(
              width: cardWidth,
              icon: Icons.cancel_outlined,
              iconColor: const Color(0xFFEF4444),
              iconBgColor: const Color(0xFFFEE2E2),
              value: '7',
              label: 'Cancelled',
              footer: '↓ 12% vs last month',
              footerColor: const Color(0xFFEF4444),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard({
    required double width,
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String value,
    required String label,
    required String footer,
    required Color footerColor,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconBgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 17),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            footer,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              color: footerColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMotivationBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF00392F), Color(0xFF064E3B)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00392F).withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.military_tech_rounded,
              color: Color(0xFF6EE7B7),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Keep going, ${widget.partnerName}!',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Complete 5 more trips this week and earn ₹500 extra bonus.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  color: Color(0xFFFBBF24),
                  size: 20,
                ),
              ),
              const SizedBox(width: 2),
              const Icon(
                Icons.chevron_right,
                color: Colors.white70,
                size: 20,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTripSection({
    required String title,
    required String tripCountText,
    required bool isExpanded,
    required VoidCallback onToggle,
    required List<TripItem> trips,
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
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tripCountText,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0D5341),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: const Color(0xFF0D5341),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (isExpanded) ...[
          const SizedBox(height: 8),
          ...trips.map((trip) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildTripCard(trip),
              )),
        ],
      ],
    );
  }

  Widget _buildTripCard(TripItem trip) {
    Color statusBg;
    Color statusTextColor;
    String statusLabel;
    IconData iconData;
    Color iconColor;
    Color iconBgColor;

    switch (trip.status) {
      case TripStatus.upcoming:
        statusBg = const Color(0xFFE0F2FE);
        statusTextColor = const Color(0xFF0369A1);
        statusLabel = 'Upcoming';
        iconData = Icons.access_time_rounded;
        iconColor = const Color(0xFF0D5341);
        iconBgColor = const Color(0xFFE8F5F1);
        break;
      case TripStatus.completed:
        statusBg = const Color(0xFFE8F5F1);
        statusTextColor = const Color(0xFF0D5341);
        statusLabel = 'Completed';
        iconData = Icons.check_circle_outline_rounded;
        iconColor = const Color(0xFF0D5341);
        iconBgColor = const Color(0xFFE8F5F1);
        break;
      case TripStatus.cancelled:
        statusBg = const Color(0xFFFEE2E2);
        statusTextColor = const Color(0xFFEF4444);
        statusLabel = 'Cancelled';
        iconData = Icons.cancel_outlined;
        iconColor = const Color(0xFFEF4444);
        iconBgColor = const Color(0xFFFEE2E2);
        break;
    }

    return InkWell(
      onTap: () => _showTripDetails(trip),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE5E7EB)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            // Top Row: Status Icon + Time + Status Badge
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(iconData, color: iconColor, size: 17),
                ),
                const SizedBox(width: 10),
                Text(
                  trip.time,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: statusTextColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Route points (Pickup & Drop)
            Row(
              children: [
                const SizedBox(width: 11),
                Column(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Container(
                      width: 1.5,
                      height: 16,
                      color: const Color(0xFFCBD5E1),
                    ),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEF4444),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        trip.pickup,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        trip.drop,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Bottom Row: Trip Type • Vehicle Type | Fare + Paid Badge + Chevron
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${trip.tripType} • ${trip.vehicleType}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF6B7280),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          _formatCurrency(trip.fare),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (trip.isPaid) ...[
                          const SizedBox(height: 1),
                          const Text(
                            'Paid',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: Color(0xFF9CA3AF),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSupportCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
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
              color: Color(0xFFE8F5F1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.support_agent_rounded,
              color: Color(0xFF0D5341),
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
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Our support team is here to help you.',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: _showSupportModal,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFFCBD5E1)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text(
                  'Contact Support',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0D5341),
                  ),
                ),
                SizedBox(width: 2),
                Icon(
                  Icons.chevron_right,
                  size: 16,
                  color: Color(0xFF0D5341),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

