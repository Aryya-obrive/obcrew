import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/obcrew_loading_view.dart';
import '../../domain/entities/incentive_models.dart';
import '../../providers/incentive_provider.dart';
import 'widgets/incentive_card.dart';
import 'widgets/incentive_hero_banner.dart';
import 'widgets/incentive_history_tab.dart';
import 'widgets/incentive_leaderboard_tab.dart';

class IncentivesScreen extends ConsumerWidget {
  const IncentivesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(incentiveProvider);
    final selectedTab = ref.watch(incentiveSelectedTabProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffoldCanvas,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Color(0xFF1F2937),
            size: 20,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: const Text(
          'Incentives',
          style: TextStyle(
            fontFamily: 'Microgramma',
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1A817F),
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.card_giftcard_rounded,
              color: Color(0xFF1A817F),
              size: 24,
            ),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('All active incentives are synced with weekly payout.'),
                  backgroundColor: const Color(0xFF1A817F),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        color: const Color(0xFF1A817F),
        onRefresh: () => ref.read(incentiveProvider.notifier).loadIncentives(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 1. Hero Banner: Drive More. Earn More. ────────────────────
              const IncentiveHeroBanner(),
              const SizedBox(height: 18),

              // ── 2. Filter Pills: Active | History | Leaderboard ───────────
              _buildFilterPills(ref, selectedTab),
              const SizedBox(height: 18),

              // ── 3. Dynamic Content By Tab ─────────────────────────────────
              if (state.isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: ObCrewLoadingView(
                    backgroundColor: Colors.transparent,
                  ),
                )
              else if (selectedTab == IncentiveFilterTab.active)
                ...state.activeBonuses.map(
                  (bonus) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: IncentiveCard(bonus: bonus),
                  ),
                )
              else if (selectedTab == IncentiveFilterTab.history)
                IncentiveHistoryTab(items: state.historyItems)
              else
                IncentiveLeaderboardTab(drivers: state.leaderboard),

              const SizedBox(height: 12),

              // ── 4. Bottom Informational Card (Matching Figma) ─────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4FBF8),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFD3EFE5),
                    width: 1.1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE6F5F1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.headset_mic_rounded,
                        color: Color(0xFF1A817F),
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Note',
                            style: TextStyle(
                              fontFamily: 'Microgramma',
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A817F),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Incentives are updated weekly.',
                            style: TextStyle(
                              fontFamily: 'Michroma',
                              fontSize: 9,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterPills(WidgetRef ref, IncentiveFilterTab selectedTab) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          _buildPill(
            ref: ref,
            label: 'Active',
            tab: IncentiveFilterTab.active,
            isSelected: selectedTab == IncentiveFilterTab.active,
          ),
          const SizedBox(width: 8),
          _buildPill(
            ref: ref,
            label: 'History',
            tab: IncentiveFilterTab.history,
            isSelected: selectedTab == IncentiveFilterTab.history,
          ),
          const SizedBox(width: 8),
          _buildPill(
            ref: ref,
            label: 'Leaderboard',
            tab: IncentiveFilterTab.leaderboard,
            isSelected: selectedTab == IncentiveFilterTab.leaderboard,
          ),
        ],
      ),
    );
  }

  Widget _buildPill({
    required WidgetRef ref,
    required String label,
    required IncentiveFilterTab tab,
    required bool isSelected,
  }) {
    return InkWell(
      onTap: () {
        ref.read(incentiveSelectedTabProvider.notifier).selectTab(tab);
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF1A817F) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFF1A817F),
            width: 1.2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Michroma',
            fontSize: 9.5,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF1A817F),
          ),
        ),
      ),
    );
  }
}
