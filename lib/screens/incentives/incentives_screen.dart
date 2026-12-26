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
            color: Color(0xFF263431),
            size: 20,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: const Text(
          'Incentives',
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2A2720),
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.card_giftcard_rounded,
              color: Color(0xFF2A2720),
              size: 24,
            ),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('All active incentives are synced with weekly payout.'),
                  backgroundColor: const Color(0xFF2A2720),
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
        color: const Color(0xFF2A2720),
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
                if (state.activeBonuses.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 28,
                    ),
                    decoration: AppColors.frostedDecoration(radius: 20),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.card_giftcard_rounded,
                          size: 36,
                          color: Color(0xFF78857F),
                        ),
                        SizedBox(height: 10),
                        Text(
                          'No active incentive campaigns',
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF2A2720),
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Live bonus campaigns will appear here when available.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 12,
                            color: Color(0xFF78857F),
                          ),
                        ),
                      ],
                    ),
                  )
                else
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
                        color: Color(0x38839D92),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.headset_mic_rounded,
                        color: Color(0xFF2A2720),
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
                              fontFamily: 'HelveticaNeue',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2A2720),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Incentives are updated weekly.',
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 10,
                              color: Color(0xFF78857F),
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
          color: isSelected ? const Color(0xFF2A2720) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFF2A2720),
            width: 1.2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 10.5,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF2A2720),
          ),
        ),
      ),
    );
  }
}
