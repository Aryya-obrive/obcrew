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
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Color(0xFF263431),
            size: 20,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: const Text(
          'Notification',
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2A2720),
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          if (state.unreadCount > 0)
            TextButton(
              onPressed: () {
                ref.read(notificationProvider.notifier).markAllAsRead();
              },
              child: const Text(
                'Read All',
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2A2720),
                ),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // ── Tabs Row (All (12) | Updates | Offers) ──────────────────────────
          _buildTabBar(context, ref, selectedTab, state.allCount),
          const Divider(
            height: 1,
            thickness: 1,
            color: Color(0xFFA3B197),
          ),

          // ── Notification Items Scrollable List ────────────────────────────
          Expanded(
            child: RefreshIndicator(
              color: const Color(0xFF2A2720),
              onRefresh: () =>
                  ref.read(notificationProvider.notifier).loadNotifications(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                children: [
                  if (state.isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: ObCrewLoadingView(
                        backgroundColor: Colors.transparent,
                      ),
                    )
                  else if (filteredItems.isEmpty)
                    _buildEmptyState(selectedTab)
                  else
                    ...filteredItems.map(
                      (item) => Padding(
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
                                  builder: (_) => const IncentivesScreen(),
                                ),
                              );
                            } else if (item.deepLink == 'service_area') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ServiceAreaScreen(),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    ),

                  const SizedBox(height: 12),

                  // ── Bottom Frame / Empty Box Container (Matching Figma) ───
                  Container(
                    height: 110,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFF2A2720).withValues(alpha: 0.5),
                        width: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(
    BuildContext context,
    WidgetRef ref,
    NotificationCategory selectedTab,
    int allCount,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _buildTabItem(
            ref: ref,
            title: 'All ($allCount)',
            category: NotificationCategory.all,
            isSelected: selectedTab == NotificationCategory.all,
          ),
          const SizedBox(width: 24),
          _buildTabItem(
            ref: ref,
            title: 'Updates',
            category: NotificationCategory.updates,
            isSelected: selectedTab == NotificationCategory.updates,
          ),
          const SizedBox(width: 24),
          _buildTabItem(
            ref: ref,
            title: 'Offers',
            category: NotificationCategory.offers,
            isSelected: selectedTab == NotificationCategory.offers,
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem({
    required WidgetRef ref,
    required String title,
    required NotificationCategory category,
    required bool isSelected,
  }) {
    return InkWell(
      onTap: () {
        ref.read(notificationSelectedTabProvider.notifier).selectTab(category);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? const Color(0xFF2A2720) : Colors.transparent,
              width: 2.2,
            ),
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? const Color(0xFF2A2720) : const Color(0xFF78857F),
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
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: Color(0x38839D92),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_off_outlined,
              color: Color(0xFF2A2720),
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'No notifications here',
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'We will alert you when new updates arrive.',
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 11,
              color: Color(0xFF78857F),
            ),
          ),
        ],
      ),
    );
  }
}
