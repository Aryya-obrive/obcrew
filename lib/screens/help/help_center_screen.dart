import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/entities/help/help_topic.dart';
import '../../domain/entities/partner_type.dart';
import '../../providers/help_center_provider.dart';
import 'widgets/contact_support_modal.dart';
import 'widgets/help_topic_detail_sheet.dart';

class HelpCenterScreen extends ConsumerStatefulWidget {
  final PartnerType partnerType;

  const HelpCenterScreen({
    super.key,
    this.partnerType = PartnerType.driver,
  });

  @override
  ConsumerState<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends ConsumerState<HelpCenterScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(helpCenterProvider.notifier).setRole(widget.partnerType);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(helpCenterProvider);
    final notifier = ref.read(helpCenterProvider.notifier);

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
          'Help Center',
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
            onPressed: () => showContactSupportModal(context),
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
              // ── 1. Hero Banner: "How can we help you?" with helpcenter.png ──
              _buildHeroBanner(context),
              const SizedBox(height: 16),

              // ── 2. Search Bar: "Search for help..." ───────────────────────
              _buildSearchBar(notifier),
              const SizedBox(height: 20),

              // ── 3. Popular Topics Section ─────────────────────────────────
              const Text(
                'Popular Topics',
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2A2720),
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 12),

              if (state.filteredTopics.isEmpty)
                _buildNoSearchResultsView()
              else
                ...state.filteredTopics.map(
                  (topic) => _buildTopicCard(context, topic),
                ),

              const SizedBox(height: 18),

              // ── 4. Need More Help? Card ───────────────────────────────────
              _buildNeedMoreHelpCard(context),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }

  // ── Hero Banner ────────────────────────────────────────────────────────────
  Widget _buildHeroBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: AspectRatio(
          aspectRatio: 629 / 291,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1. Full Banner Image (assets/images/helpcenter.png)
              Image.asset(
                'assets/images/help center.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    decoration: const BoxDecoration(
                      gradient: AppColors.primaryBannerGradient,
                    ),
                  );
                },
              ),

              // 2. Text Content overlay on the left matching 1st image
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'How can we\nhelp you?',
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              height: 1.25,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Find answers, get support\nand resolve issues.',
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 10.5,
                              color: Colors.white.withValues(alpha: 0.95),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(flex: 4), // Space for headphones on the right
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Search Bar ─────────────────────────────────────────────────────────────
  Widget _buildSearchBar(HelpCenterNotifier notifier) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x38839D92), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (val) => notifier.setSearchQuery(val),
        style: const TextStyle(
          fontFamily: 'HelveticaNeue',
          fontSize: 12,
          color: Color(0xFF263431),
        ),
        decoration: InputDecoration(
          hintText: 'Search for help...',
          hintStyle: const TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 11.5,
            color: Color(0xFF78857F),
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: Color(0xFF263431),
            size: 22,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Color(0xFF78857F),
                    size: 18,
                  ),
                  onPressed: () {
                    _searchController.clear();
                    notifier.setSearchQuery('');
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
      ),
    );
  }

  // ── Topic Card ─────────────────────────────────────────────────────────────
  Widget _buildTopicCard(BuildContext context, HelpTopic topic) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => showHelpTopicDetailSheet(context, topic),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x38839D92),
                ),
                child: Center(
                  child: Icon(
                    topic.iconData,
                    color: const Color(0xFF2A2720),
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topic.title,
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      topic.subtitle,
                      style: const TextStyle(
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
      ),
    );
  }

  // ── Need More Help? Card ───────────────────────────────────────────────────
  Widget _buildNeedMoreHelpCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0x38839D92).withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFB9F1DC), width: 1.1),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
                child: const Icon(
                  Icons.headset_mic_rounded,
                  color: Color(0xFF2A2720),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Need More Help?',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Our support team is here for you.',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 10.5,
                        color: Color(0xFF78857F),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: () => showContactSupportModal(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD5E24A),
                foregroundColor: const Color(0xFF2A2720),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Contact Support',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoSearchResultsView() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x38839D92)),
      ),
      child: Column(
        children: const [
          Icon(
            Icons.search_off_rounded,
            color: Color(0xFF78857F),
            size: 32,
          ),
          SizedBox(height: 12),
          Text(
            'No matching help topics found.',
            textAlign: TextAlign.center,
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

