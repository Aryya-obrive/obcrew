import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/obcrew_loading_view.dart';
import '../../domain/entities/notification_models.dart';
import '../../providers/notification_provider.dart';
import '../incentives/incentives_screen.dart';
import '../service_area/service_area_screen.dart';
import 'widgets/notification_item_card.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(notificationProvider);
    final selectedTab = ref.watch(notificationSelectedTabProvider);
    final filteredItems = state.getFiltered(selectedTab);

    return Scaffold(
      backgroundColor: AppColors.scaffoldCanvas,
      body: Stack(
        children: [
          // Soft Apple-style ambient radial glows for glass refraction depth
          Positioned(
            top: -70,
            right: -50,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFFD5E24A).withValues(alpha: 0.30),
                    const Color(0xFFD5E24A).withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 220,
            left: -80,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF839D92).withValues(alpha: 0.28),
                    const Color(0xFF839D92).withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            bottom: false,
            child: Column(
              children: [
                // ── Apple Liquid Glass Top Bar ────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Row(
                    children: [
                      _buildGlassCircleButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const Expanded(
                        child: Text(
                          'Notifications',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF263431),
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      if (state.unreadCount > 0) ...[
                        _buildGlassActionPill(
                          label: 'Read All',
                          onTap: () => ref
                              .read(notificationProvider.notifier)
                              .markAllAsRead(),
                        ),
                        const SizedBox(width: 6),
                      ],
                      if (state.items.isNotEmpty)
                        _buildGlassActionPill(
                          label: 'Clear All',
                          onTap: () => ref
                              .read(notificationProvider.notifier)
                              .clearAll(),
                        )
                      else if (state.unreadCount == 0)
                        const SizedBox(width: 40),
                    ],
                  ),
                ),

                // ── Apple Liquid Glass Segmented Tab Pill ──────────────────
                _buildLiquidTabBar(context, ref, selectedTab, state.allCount),

                // ── Notification Items Scrollable List ────────────────────
                Expanded(
                  child: RefreshIndicator(
                    color: const Color(0xFF2A2720),
                    onRefresh: () => ref
                        .read(notificationProvider.notifier)
                        .loadNotifications(),
                    child: state.isLoading
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 40,
                            ),
                            children: const [
                              ObCrewLoadingView(
                                backgroundColor: Colors.transparent,
                              ),
                            ],
                          )
                        : filteredItems.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(
                                  parent: BouncingScrollPhysics(),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                children: [_buildEmptyState(selectedTab)],
                              )
                            : ListView.builder(
                                physics: const AlwaysScrollableScrollPhysics(
                                  parent: BouncingScrollPhysics(),
                                ),
                                padding: EdgeInsets.fromLTRB(
                                  16,
                                  14,
                                  16,
                                  MediaQuery.of(context).padding.bottom + 24,
                                ),
                                itemCount: filteredItems.length,
                                itemBuilder: (context, index) {
                                  final item = filteredItems[index];
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: NotificationItemCard(
                                      notification: item,
                                      onTap: () {
                                        ref
                                            .read(notificationProvider.notifier)
                                            .markAsRead(item.id);
                                        if (item.deepLink == 'incentives') {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const IncentivesScreen(),
                                            ),
                                          );
                                        } else if (item.deepLink ==
                                            'service_area') {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const ServiceAreaScreen(),
                                            ),
                                          );
                                        }
                                      },
                                    ),
                                  );
                                },
                              ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassCircleButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.68),
                  const Color(0xFFD0DDD4).withValues(alpha: 0.45),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.88),
                width: 1.2,
              ),
            ),
            child: Icon(icon, color: const Color(0xFF263431), size: 18),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassActionPill({
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.72),
                  const Color(0xFFD0DDD4).withValues(alpha: 0.48),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.88),
                width: 1.1,
              ),
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF263431),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLiquidTabBar(
    BuildContext context,
    WidgetRef ref,
    NotificationCategory selectedTab,
    int allCount,
  ) {
    final tabs = [
      (title: 'All ($allCount)', category: NotificationCategory.all),
      (title: 'Updates', category: NotificationCategory.updates),
      (title: 'Offers', category: NotificationCategory.offers),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.62),
                  const Color(0xFFD0DDD4).withValues(alpha: 0.44),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.88),
                width: 1.2,
              ),
            ),
            child: Row(
              children: tabs.map((tab) {
                final isSelected = selectedTab == tab.category;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => ref
                        .read(notificationSelectedTabProvider.notifier)
                        .selectTab(tab.category),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: isSelected
                            ? LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  const Color(0xFFD5E24A)
                                      .withValues(alpha: 0.96),
                                  const Color(0xFFD5E24A)
                                      .withValues(alpha: 0.82),
                                ],
                              )
                            : null,
                        border: isSelected
                            ? Border.all(
                                color: Colors.white.withValues(alpha: 0.7),
                                width: 1.0,
                              )
                            : null,
                      ),
                      child: Text(
                        tab.title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 13,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? const Color(0xFF263431)
                              : const Color(0xFF78857F),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(NotificationCategory tab) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: [
          ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.72),
                      const Color(0xFFD0DDD4).withValues(alpha: 0.45),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.88),
                    width: 1.2,
                  ),
                ),
                child: const Icon(
                  Icons.notifications_off_outlined,
                  color: Color(0xFF263431),
                  size: 28,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No notifications here',
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF263431),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'We will alert you when new updates arrive.',
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 13,
              color: Color(0xFF78857F),
            ),
          ),
        ],
      ),
    );
  }
}
