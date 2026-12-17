import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/referral_provider.dart';
import '../mechanic/common/mechanic_support_sheet.dart';

class ReferAndEarnScreen extends ConsumerWidget {
  const ReferAndEarnScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final referralData = ref.watch(referralProvider);
    final notifier = ref.read(referralProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.scaffoldCanvas,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Color(0xFF2A2720),
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Refer & Earn',
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2A2720),
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.support_agent_rounded,
              color: Color(0xFF2A2720),
              size: 24,
            ),
            onPressed: () => showMechanicSupportSheet(
              context,
              title: 'Referral Program Desk',
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 1. Hero Banner: "Refer Friends Earn Rewards" ──────────────
              _buildHeroBanner(referralData.formattedPerReferralBonus),
              const SizedBox(height: 16),

              // ── 2. Incentive Highlight Card: "₹1,000 per referral" ────────
              _buildIncentiveShowcaseCard(referralData.formattedPerReferralBonus),
              const SizedBox(height: 20),

              // ── 3. Section: "How It Works?" ───────────────────────────────
              _buildHowItWorksSection(),
              const SizedBox(height: 20),

              // ── 4. Referral Code & Copy Box ───────────────────────────────
              _buildReferralCodeCard(context, referralData.referralCode, notifier),
              const SizedBox(height: 14),

              // ── 5. Primary CTA: "Share Referral Link ->" ──────────────────
              _buildShareButton(context, referralData.referralLink, notifier),
              const SizedBox(height: 22),

              // ── 6. Section: "Your Referral Stats" ─────────────────────────
              _buildReferralStatsCard(referralData),
              const SizedBox(height: 14),

              // ── 7. Need Help? Card ────────────────────────────────────────
              _buildNeedHelpCard(context),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }

  // ── 1. Hero Banner ────────────────────────────────────────────────────────
  Widget _buildHeroBanner(String bonusText) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            // Banner background image covering the entire container
            Positioned.fill(
              child: Image.asset(
                'assets/images/Refer and gift.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Image.asset(
                    'assets/images/Refer and gift.png',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        decoration: const BoxDecoration(
                          gradient: AppColors.primaryBannerGradient,
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            // Subtle dark overlay to ensure maximum text contrast & legibility
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.35),
                      Colors.transparent,
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
              ),
            ),

            // Foreground Text content positioned above the banner image
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
              child: Row(
                children: [
                  Expanded(
                    flex: 7,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.20),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.stars_rounded,
                                size: 11,
                                color: Color(0xFFB9F1DC),
                              ),
                              SizedBox(width: 4),
                              Text(
                                'UNLIMITED CASHBACK',
                                style: TextStyle(
                                  fontFamily: 'HelveticaNeue',
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFB9F1DC),
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Refer Friends\nEarn Rewards',
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            height: 1.25,
                            letterSpacing: 0.3,
                            shadows: [
                              Shadow(
                                color: Colors.black45,
                                offset: Offset(0, 1),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Share OBCrew and get\nup to $bonusText for each friend!',
                          style: const TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 10.5,
                            color: Color(0xFFD1FAE5),
                            height: 1.35,
                            shadows: [
                              Shadow(
                                color: Colors.black38,
                                offset: Offset(0, 1),
                                blurRadius: 3,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(flex: 3),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── 2. Incentive Highlight Card ───────────────────────────────────────────
  Widget _buildIncentiveShowcaseCard(String bonusText) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x38839D92), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0x38839D92),
            ),
            child: const Icon(
              Icons.groups_rounded,
              color: Color(0xFF2A2720),
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Community Referral',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Invite drivers & mechanics to expand our verified partner network.',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10,
                    color: Color(0xFF78857F),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFB9F1DC)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  bonusText,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'per referral',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF263431),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── 3. How It Works? Section ──────────────────────────────────────────────
  Widget _buildHowItWorksSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'How It Works?',
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2A2720),
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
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
            children: [
              _buildStepItem(
                stepNumber: '1',
                title: 'Share your referral link',
                subtitle: 'with friends & family.',
                isLast: false,
              ),
              _buildStepItem(
                stepNumber: '2',
                title: 'They register and book a service.',
                subtitle: 'Fast onboarding and KYC verification.',
                isLast: false,
              ),
              _buildStepItem(
                stepNumber: '3',
                title: 'You earn rewards!',
                subtitle: 'Cash bonus credited directly to your account.',
                isLast: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepItem({
    required String stepNumber,
    required String title,
    required String subtitle,
    required bool isLast,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF2A2720),
              ),
              child: Center(
                child: Text(
                  stepNumber,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 38,
                color: const Color(0xFF2A2720),
              ),
          ],
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10.5,
                    color: Color(0xFF78857F),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── 4. Referral Code Card ─────────────────────────────────────────────────
  Widget _buildReferralCodeCard(
    BuildContext context,
    String code,
    ReferralNotifier notifier,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFB9F1DC), width: 1.2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'YOUR REFERRAL CODE',
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF263431),
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                code,
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2A2720),
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          InkWell(
            onTap: () async {
              await notifier.copyCodeToClipboard();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Referral code copied to clipboard!'),
                    backgroundColor: Color(0xFF2A2720),
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF2A2720)),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.copy_rounded,
                    size: 14,
                    color: Color(0xFF2A2720),
                  ),
                  SizedBox(width: 5),
                  Text(
                    'Copy',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF263431),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── 5. Primary Share Button ───────────────────────────────────────────────
  Widget _buildShareButton(
    BuildContext context,
    String link,
    ReferralNotifier notifier,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: () async {
          await notifier.copyLinkToClipboard();
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Referral link copied! Share with your friends on WhatsApp or SMS.',
                ),
                backgroundColor: Color(0xFF2A2720),
                duration: Duration(seconds: 2),
              ),
            );
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFD5E24A),
          foregroundColor: const Color(0xFF2A2720),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.share_rounded, size: 18),
            SizedBox(width: 10),
            Text(
              'Share Referral Link',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
            SizedBox(width: 8),
            Icon(Icons.arrow_forward_rounded, size: 16),
          ],
        ),
      ),
    );
  }

  // ── 6. Referral Stats Card ────────────────────────────────────────────────
  Widget _buildReferralStatsCard(dynamic referralData) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0x38839D92).withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFB9F1DC), width: 1.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your Referral Stats',
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              // Total Referrals
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${referralData.totalReferrals}',
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Total Referrals',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 9.5,
                        color: Color(0xFF78857F),
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                width: 1,
                height: 36,
                color: const Color(0xFFA3B197),
              ),

              // Successful
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${referralData.successfulReferrals}',
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Successful',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 9.5,
                        color: Color(0xFF78857F),
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                width: 1,
                height: 36,
                color: const Color(0xFFA3B197),
              ),

              // Earned
              Expanded(
                child: Column(
                  children: [
                    Text(
                      referralData.formattedTotalEarned,
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Earned',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 9.5,
                        color: Color(0xFF78857F),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── 7. Need Help? Card ────────────────────────────────────────────────────
  Widget _buildNeedHelpCard(BuildContext context) {
    return InkWell(
      onTap: () => showMechanicSupportSheet(
        context,
        title: 'Referral Support Desk',
      ),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x38839D92)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2A2720).withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x38839D92),
              ),
              child: const Icon(
                Icons.support_agent_rounded,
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
                    'Need Help?',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2A2720),
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Contact Support',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 10.5,
                      color: Color(0xFF78857F),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF78857F),
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}

