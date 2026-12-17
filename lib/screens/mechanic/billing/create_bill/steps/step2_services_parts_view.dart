import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../domain/entities/billing/catalog_item.dart';
import '../../../../../providers/billing_provider.dart';
import '../../service_requirement/service_requirement_screen.dart';
import '../modals/add_part_modal.dart';
import '../modals/add_service_modal.dart';

class Step2ServicesPartsView extends ConsumerStatefulWidget {
  final VoidCallback onNext;

  const Step2ServicesPartsView({
    super.key,
    required this.onNext,
  });

  @override
  ConsumerState<Step2ServicesPartsView> createState() =>
      _Step2ServicesPartsViewState();
}

class _Step2ServicesPartsViewState
    extends ConsumerState<Step2ServicesPartsView> {
  int _activeTabIndex = 0; // 0: Services, 1: Products & Parts
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final servicesAsync = ref.watch(servicesCatalogProvider);
    final partsAsync = ref.watch(partsCatalogProvider);
    final draft = ref.watch(billDraftProvider);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Top Segmented Controls: Services vs Products & Parts ─────────
          Row(
            children: [
              Expanded(
                child: _buildTabPill(
                  label: 'Services',
                  isSelected: _activeTabIndex == 0,
                  onTap: () {
                    setState(() {
                      _activeTabIndex = 0;
                    });
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTabPill(
                  label: _activeTabIndex == 1 ? 'Parts & Products' : 'Products & Parts',
                  isSelected: _activeTabIndex == 1,
                  onTap: () {
                    setState(() {
                      _activeTabIndex = 1;
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ── Service Requirement Shortcut Row ────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  draft.serviceRequirement != null &&
                          draft.serviceRequirement!.selectedCategories.isNotEmpty
                      ? '${draft.serviceRequirement!.selectedCategories.length} Requirements Selected'
                      : 'Check Repair Requirements',
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10.5,
                    color: Color(0xFF263431),
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ServiceRequirementScreen(),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    children: const [
                      Icon(Icons.checklist_rounded, size: 16, color: Color(0xFF2A2720)),
                      SizedBox(width: 4),
                      Text(
                        'Requirements',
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
          const SizedBox(height: 8),

          // ── Search Input ─────────────────────────────────────────────────
          Container(
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFA3B197), width: 1.1),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (val) {
                setState(() {
                  _searchQuery = val.trim().toLowerCase();
                });
              },
              style: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 11.5,
                color: Color(0xFF263431),
              ),
              decoration: InputDecoration(
                hintText: _activeTabIndex == 0
                    ? 'Search services by name...'
                    : 'Search parts by name...',
                hintStyle: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 11,
                  color: Color(0xFF78857F),
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: Color(0xFF78857F),
                  size: 20,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 16),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // ── Catalog Body (Services or Parts) ─────────────────────────────
          if (_activeTabIndex == 0)
            servicesAsync.when(
              data: (items) => _buildCatalogSection(
                items: items,
                selectedItemIds: draft.selectedServices.map((e) => e.catalogItemId).toSet(),
                onAddTapped: (item) {
                  AddServiceModal.show(
                    context: context,
                    item: item,
                    onAdd: (billed) {
                      ref.read(billDraftProvider.notifier).addOrUpdateService(billed);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${billed.name} added to bill'),
                          backgroundColor: const Color(0xFF2A2720),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                  );
                },
              ),
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(color: Color(0xFF2A2720)),
                ),
              ),
              error: (err, _) => Center(child: Text('Error: $err')),
            )
          else
            partsAsync.when(
              data: (items) => _buildCatalogSection(
                items: items,
                selectedItemIds: draft.selectedParts.map((e) => e.catalogItemId).toSet(),
                onAddTapped: (item) {
                  AddPartModal.show(
                    context: context,
                    item: item,
                    onAdd: (billed) {
                      ref.read(billDraftProvider.notifier).addOrUpdatePart(billed);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${billed.name} added to bill'),
                          backgroundColor: const Color(0xFF2A2720),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                  );
                },
              ),
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(color: Color(0xFF2A2720)),
                ),
              ),
              error: (err, _) => Center(child: Text('Error: $err')),
            ),

          const SizedBox(height: 28),

          // ── Bottom Next CTA ──────────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                if (draft.selectedServices.isEmpty && draft.selectedParts.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please add at least one service or part'),
                      backgroundColor: Color(0xFFD94B45),
                    ),
                  );
                  return;
                }
                widget.onNext();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD5E24A),
                foregroundColor: const Color(0xFF2A2720),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Next',
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2A2720),
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildTabPill({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2A2720) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF2A2720),
            width: 1.2,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: isSelected ? Colors.white : const Color(0xFF2A2720),
          ),
        ),
      ),
    );
  }

  Widget _buildCatalogSection({
    required List<CatalogItem> items,
    required Set<String> selectedItemIds,
    required ValueChanged<CatalogItem> onAddTapped,
  }) {
    final filtered = _searchQuery.isEmpty
        ? items
        : items.where((it) {
            return it.name.toLowerCase().contains(_searchQuery) ||
                (it.description != null &&
                    it.description!.toLowerCase().contains(_searchQuery));
          }).toList();

    final popular = filtered.where((it) => it.isPopular).toList();
    final all = filtered.where((it) => !it.isPopular).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (popular.isNotEmpty) ...[
          const Text(
            'Popular Services',
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
            ),
          ),
          const SizedBox(height: 10),
          _buildGroupedCard(
            items: popular,
            selectedItemIds: selectedItemIds,
            onAddTapped: onAddTapped,
          ),
          const SizedBox(height: 20),
        ],
        if (all.isNotEmpty) ...[
          const Text(
            'All Services',
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
            ),
          ),
          const SizedBox(height: 10),
          _buildGroupedCard(
            items: all,
            selectedItemIds: selectedItemIds,
            onAddTapped: onAddTapped,
          ),
        ],
      ],
    );
  }

  Widget _buildGroupedCard({
    required List<CatalogItem> items,
    required Set<String> selectedItemIds,
    required ValueChanged<CatalogItem> onAddTapped,
  }) {
    return Container(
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
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (context, index) => const Divider(
          height: 1,
          thickness: 1,
          color: Color(0x38839D92),
        ),
        itemBuilder: (ctx, index) {
          final it = items[index];
          final isAdded = selectedItemIds.contains(it.id);

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                // Briefcase/Toolbag icon in mint circle
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF0FDF4),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.business_center_rounded,
                    color: Color(0xFF2A2720),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),

                // Name & Price Range
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        it.name,
                        style: const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2A2720),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        it.priceRangeFormatted,
                        style: const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 10.5,
                          color: Color(0xFF78857F),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Add Button
                OutlinedButton(
                  onPressed: () => onAddTapped(it),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    side: BorderSide(
                      color: isAdded
                          ? const Color(0xFF2A2720)
                          : const Color(0xFF99F6E4),
                      width: 1.2,
                    ),
                    backgroundColor: isAdded
                        ? const Color(0xFFF0FDF4)
                        : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isAdded) ...[
                        const Icon(
                          Icons.check_rounded,
                          size: 13,
                          color: Color(0xFF2A2720),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        isAdded ? 'Added' : 'Add',
                        style: TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: isAdded
                              ? const Color(0xFF2A2720)
                              : const Color(0xFF2A2720),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
