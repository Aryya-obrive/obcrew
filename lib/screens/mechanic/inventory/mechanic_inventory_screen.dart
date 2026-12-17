import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/mechanic_services_provider.dart';
import '../common/mechanic_support_sheet.dart';
import 'widgets/inventory_part_card.dart';
import 'widgets/inventory_success_dialog.dart';

class MechanicInventoryScreen extends ConsumerStatefulWidget {
  const MechanicInventoryScreen({super.key});

  @override
  ConsumerState<MechanicInventoryScreen> createState() =>
      _MechanicInventoryScreenState();
}

class _MechanicInventoryScreenState
    extends ConsumerState<MechanicInventoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(inventoryRequestProvider);
    final notifier = ref.read(inventoryRequestProvider.notifier);
    final selectedCount = state.totalSelectedCount;
    final hasSelection = selectedCount > 0;

    return Scaffold(
      backgroundColor: const Color(0xFFD0DDD4),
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
          'Inventory Request',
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
              title: 'Inventory Support Desk',
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── 1. Hero Banner: "Request Spare Parts Instantly" ─────
                    _buildHeroBanner(context),
                    const SizedBox(height: 18),

                    // ── 2. Section Title & Subtitle ─────────────────────────
                    const Text(
                      'Request New Inventory',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Select the items you need',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 11,
                        color: Color(0xFF78857F),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // ── 3. Search Bar ─────────────────────────────────────────
                    _buildSearchBar(notifier),
                    const SizedBox(height: 16),

                    // ── 4. Inventory Catalog List ─────────────────────────────
                    if (state.filteredCatalog.isEmpty)
                      _buildNoResultsView()
                    else
                      ...state.filteredCatalog.map(
                        (item) => InventoryPartCard(
                          item: item,
                          onToggleSelect: () =>
                              notifier.toggleItemSelection(item.id),
                          onIncrement: () =>
                              notifier.incrementQuantity(item.id),
                          onDecrement: () =>
                              notifier.decrementQuantity(item.id),
                        ),
                      ),

                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),

            // ── 5. Bottom Sticky Action Area ────────────────────────────────
            _buildBottomActionBar(context, state, notifier, hasSelection, selectedCount),
          ],
        ),
      ),
    );
  }

  // ── Hero Banner ────────────────────────────────────────────────────────────
  Widget _buildHeroBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFD5E24A), Color(0xFFC6D43B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      child: Stack(
        children: [
          Positioned(
            right: -25,
            bottom: -25,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF2A2720).withValues(alpha: 0.08),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2A2720).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            size: 11,
                            color: Color(0xFF2A2720),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'OEM CERTIFIED SPARES',
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2A2720),
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Request Spare\nParts Instantly',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                        height: 1.25,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Get genuine parts for your vehicle delivered direct to bay.',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF263431),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 4,
                child: Center(
                  child: Image.asset(
                    'assets/images/mechanic_hero_graphic.png',
                    height: 82,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF2A2720).withValues(alpha: 0.14),
                        ),
                        child: const Icon(
                          Icons.inventory_2_rounded,
                          color: Color(0xFF2A2720),
                          size: 40,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Search Bar ─────────────────────────────────────────────────────────────
  Widget _buildSearchBar(InventoryRequestNotifier notifier) {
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
          hintText: 'Search for parts...',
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

  // ── Bottom Sticky Action Bar ───────────────────────────────────────────────
  Widget _buildBottomActionBar(
    BuildContext context,
    InventoryRequestState state,
    InventoryRequestNotifier notifier,
    bool hasSelection,
    int selectedCount,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0x38839D92), width: 1.1),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x0C2A2720),
            blurRadius: 10,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Primary Submit Request Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: hasSelection && !state.isSubmitting
                  ? () async {
                      final count = state.totalSelectedCount;
                      final reqId = await notifier.submitRequest();
                      if (context.mounted) {
                        showInventorySuccessDialog(
                          context,
                          requestId: reqId,
                          itemCount: count,
                        );
                      }
                    }
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD5E24A),
                disabledBackgroundColor: const Color(0xFFA3B197),
                foregroundColor: const Color(0xFF2A2720),
                disabledForegroundColor: const Color(0xFF78857F),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: state.isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF2A2720),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          hasSelection
                              ? 'Submit Request ($selectedCount ${selectedCount == 1 ? 'item' : 'items'})'
                              : 'Submit Request',
                          style: const TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_rounded, size: 16),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 10),

          // Help / Support Card
          InkWell(
            onTap: () => showMechanicSupportSheet(
              context,
              title: 'Inventory Support',
            ),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFD0DDD4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0x38839D92)),
              ),
              child: Row(
                children: const [
                  Icon(
                    Icons.info_outline_rounded,
                    color: Color(0xFF2A2720),
                    size: 18,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Need help with inventory? Our team is here to assist you.',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 10,
                        color: Color(0xFF78857F),
                        height: 1.3,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF78857F),
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsView() {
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
            'No spare parts match your search.',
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
