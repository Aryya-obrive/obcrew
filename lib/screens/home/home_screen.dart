import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/entities/partner_type.dart';

class HomeScreen extends StatefulWidget {
  final PartnerType partnerType;
  final String partnerName;

  const HomeScreen({
    super.key,
    this.partnerType = PartnerType.driver,
    this.partnerName = 'Rajesh',
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isOnline = false;
  bool _hideEarnings = false;

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return 'Good Morning';
    if (hour >= 12 && hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final isDriver = widget.partnerType == PartnerType.driver;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF8),
      appBar: _buildAppBar(isDriver),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProfileHeader(isDriver),
            const SizedBox(height: 14),
            _buildEarningsHeroCard(),
            const SizedBox(height: 12),
            _buildMilestoneBannerCard(),
            const SizedBox(height: 18),
            _buildTodayOverviewSection(),
            const SizedBox(height: 18),
            _buildGoOnlineHeroBanner(isDriver),
            const SizedBox(height: 18),
            _buildQuickActionsSection(isDriver),
            const SizedBox(height: 14),
            _buildReferAndEarnCard(isDriver),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isDriver) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.menu_rounded, color: AppColors.textPrimary, size: 24),
        onPressed: () {},
      ),
      centerTitle: true,
      title: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'OBCREW',
            style: TextStyle(
              fontFamily: 'Microgramma',
              color: AppColors.primary,
              fontWeight: FontWeight.w900,
              fontSize: 15,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            isDriver ? 'DRIVER PARTNER' : 'MECHANIC PARTNER',
            style: const TextStyle(
              fontFamily: 'Microgramma',
              color: AppColors.primaryMedium,
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
      actions: [
        Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.notifications_none_rounded, color: AppColors.textPrimary, size: 24),
              onPressed: () {},
            ),
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Color(0xFFFF3B30),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  // ── Profile Header ────────────────────────────────────────────────────────
  Widget _buildProfileHeader(bool isDriver) {
    final name = widget.partnerName.trim().isNotEmpty ? widget.partnerName.trim() : 'Partner';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Avatar
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFD4EBE4), width: 2),
            color: AppColors.primary,
          ),
          child: const Icon(Icons.person, color: Colors.white, size: 24),
        ),
        const SizedBox(width: 10),
        // Name + subtitle
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_getGreeting()}, $name 👋',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  const Icon(Icons.star_rounded, color: Color(0xFF0D5341), size: 13),
                  const SizedBox(width: 2),
                  Text(
                    '4.8  ·  ${isDriver ? '350 Trips' : '350 Jobs'}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Online toggle pill
        GestureDetector(
          onTap: () => setState(() => _isOnline = !_isOnline),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: _isOnline ? const Color(0xFFE8F5F1) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isOnline ? AppColors.primaryMedium : const Color(0xFFE5E7EB),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: _isOnline ? const Color(0xFF10B981) : const Color(0xFF9CA3AF),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  _isOnline ? 'Online' : 'Offline',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: _isOnline ? AppColors.primaryMedium : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Earnings Hero Card ────────────────────────────────────────────────────
  Widget _buildEarningsHeroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF00392F), Color(0xFF0A4B3C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00392F).withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Today's earnings
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      "Today's Earnings",
                      style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(width: 5),
                    GestureDetector(
                      onTap: () => setState(() => _hideEarnings = !_hideEarnings),
                      child: Icon(
                        _hideEarnings ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: Colors.white70,
                        size: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _hideEarnings ? '₹ ••••••' : '₹2,450',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 2),
                const Text('5 Trips', style: TextStyle(color: Colors.white54, fontSize: 11)),
              ],
            ),
          ),
          // Divider
          Container(
            height: 44,
            width: 1,
            color: Colors.white.withValues(alpha: 0.15),
            margin: const EdgeInsets.symmetric(horizontal: 12),
          ),
          // This Week
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('This Week', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text(
                  _hideEarnings ? '₹ ••••••' : '₹12,680',
                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                const Text('23 Trips', style: TextStyle(color: Colors.white54, fontSize: 11)),
              ],
            ),
          ),
          // Wallet icon
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 18),
          ),
        ],
      ),
    );
  }

  // ── Milestone Banner ──────────────────────────────────────────────────────
  Widget _buildMilestoneBannerCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          const Icon(Icons.emoji_events_rounded, color: Color(0xFF0D5341), size: 22),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Complete 5 more trips to earn ₹250 bonus',
              style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 10),
          // Progress
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Container(
              width: 56,
              height: 5,
              color: const Color(0xFFD4EBE4),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: 0.75,
                child: Container(color: AppColors.primaryMedium),
              ),
            ),
          ),
          const SizedBox(width: 6),
          const Text(
            '15/20',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }

  // ── Today's Overview (2×2 grid) ───────────────────────────────────────────
  Widget _buildTodayOverviewSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Today's Overview",
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            GestureDetector(
              onTap: () {},
              child: const Text(
                'View All >',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.primaryMedium),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // 2 × 2 grid — uniform card sizes, no cramping
        Row(
          children: [
            Expanded(child: _buildMetricCard(icon: Icons.work_outline_rounded, value: '5', label: 'Trips', delta: '+20%')),
            const SizedBox(width: 10),
            Expanded(child: _buildMetricCard(icon: Icons.access_time_rounded, value: '7h 15m', label: 'Online', delta: '+15%')),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _buildMetricCard(icon: Icons.currency_rupee_rounded, value: '₹2,450', label: 'Earnings', delta: '+18%')),
            const SizedBox(width: 10),
            Expanded(child: _buildMetricCard(icon: Icons.star_rounded, value: '4.8 ★', label: 'Rating', delta: '+0.2')),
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(color: Color(0xFFE8F5F1), shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: AppColors.primaryMedium),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                Text(
                  label,
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  maxLines: 1,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5F1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              delta,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0D5341),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Go Online Banner ──────────────────────────────────────────────────────
  Widget _buildGoOnlineHeroBanner(bool isDriver) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                // Status icon
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _isOnline ? const Color(0xFFE8F5F1) : const Color(0xFFF3F4F6),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isDriver ? Icons.directions_car_filled_rounded : Icons.handyman_rounded,
                    size: 24,
                    color: _isOnline ? AppColors.primaryMedium : const Color(0xFF9CA3AF),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isOnline ? 'You are Online' : 'You are Offline',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: _isOnline ? AppColors.primaryMedium : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _isOnline
                            ? 'Searching for nearby requests...'
                            : 'Go online to start receiving jobs.',
                        style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // Location pill
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5F1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.location_on_rounded, size: 12, color: AppColors.primaryMedium),
                      SizedBox(width: 3),
                      Text('Ahmedabad', style: TextStyle(fontSize: 10.5, color: AppColors.primaryMedium, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () => setState(() => _isOnline = !_isOnline),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isOnline ? const Color(0xFF374151) : AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_isOnline ? Icons.power_settings_new_rounded : Icons.power_settings_new_rounded, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      _isOnline ? 'GO OFFLINE' : 'GO ONLINE',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Quick Actions ─────────────────────────────────────────────────────────
  Widget _buildQuickActionsSection(bool isDriver) {
    final actions = [
      (icon: isDriver ? Icons.directions_car_outlined : Icons.handyman_outlined, label: isDriver ? 'My Vehicle' : 'My Tools'),
      (icon: Icons.crop_free_rounded, label: 'Service Area'),
      (icon: Icons.bar_chart_rounded, label: 'Earnings'),
      (icon: Icons.card_giftcard_outlined, label: 'Incentives'),
      (icon: Icons.support_agent_outlined, label: 'Help'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: actions.map((a) => _buildActionItem(icon: a.icon, label: a.label)).toList(),
        ),
      ],
    );
  }

  Widget _buildActionItem({required IconData icon, required String label}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 50,
          height: 50,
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
          child: Icon(icon, color: AppColors.primaryMedium, size: 22),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          maxLines: 1,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  // ── Refer & Earn ──────────────────────────────────────────────────────────
  Widget _buildReferAndEarnCard(bool isDriver) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF5F1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD4EBE4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.people_alt_rounded, color: AppColors.primaryMedium, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isDriver
                  ? 'Refer drivers & earn up to ₹1,000'
                  : 'Refer mechanics & earn up to ₹1,000',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {},
            child: const Text(
              'REFER NOW >',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primaryMedium),
            ),
          ),
        ],
      ),
    );
  }
}
