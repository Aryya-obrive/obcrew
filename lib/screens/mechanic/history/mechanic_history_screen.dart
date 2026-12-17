import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../domain/entities/mechanic/service_history_record.dart';
import '../../../providers/mechanic_services_provider.dart';
import '../billing/invoice/invoice_details_screen.dart';
import '../common/mechanic_support_sheet.dart';

class MechanicHistoryScreen extends ConsumerWidget {
  const MechanicHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(serviceHistoryProvider);
    final notifier = ref.read(serviceHistoryProvider.notifier);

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
          'Service History',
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
              title: 'Records & Billing Desk',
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
              // ── 1. Hero Banner: "Your Service Journey" ────────────────────
              _buildHeroBanner(context),
              const SizedBox(height: 16),

              // ── 2. Category Filter Tabs: All, Services, Repairs, Inventory
              _buildCategoryTabs(state.activeCategory, notifier),
              const SizedBox(height: 18),

              // ── 3. History List ───────────────────────────────────────────
              if (state.filteredRecords.isEmpty)
                _buildEmptyCategoryView()
              else
                ...state.filteredRecords.map(
                  (record) => _buildHistoryCard(context, record),
                ),

              const SizedBox(height: 14),

              // ── 4. Bottom Analytics Banner: "View All Service History" ────
              _buildViewAllHistoryBanner(context, notifier),
              const SizedBox(height: 24),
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
                            Icons.history_rounded,
                            size: 11,
                            color: Color(0xFF2A2720),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'AUDITED RECORDS',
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
                      'Your Service\nJourney',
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
                      'Track all your past service records and verified tax invoices.',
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
                  child: Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF2A2720).withValues(alpha: 0.14),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.calendar_month_rounded,
                        color: Color(0xFF2A2720),
                        size: 38,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Category Filter Pills ──────────────────────────────────────────────────
  Widget _buildCategoryTabs(
    ServiceHistoryCategory activeCategory,
    ServiceHistoryNotifier notifier,
  ) {
    const categories = ServiceHistoryCategory.values;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: categories.map((cat) {
          final isSelected = activeCategory == cat;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => notifier.setCategory(cat),
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF2A2720) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF2A2720)
                        : const Color(0x38839D92),
                    width: 1.2,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: const Color(0xFF2A2720).withValues(alpha: 0.22),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  cat.label,
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? Colors.white : const Color(0xFF78857F),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── History Item Card ──────────────────────────────────────────────────────
  Widget _buildHistoryCard(BuildContext context, ServiceHistoryRecord record) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Vehicle Icon + Status Badge + Date
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0x38839D92),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  record.vehicleIcon,
                  color: const Color(0xFF2A2720),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFB9F1DC)),
                  ),
                  child: Text(
                    record.status,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF263431),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  record.dateFormatted,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10,
                    color: Color(0xFF78857F),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Row 2: Service Title & Invoice Reference + Chevron
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => InvoiceDetailsScreen(
                    invoice: record.invoiceModel,
                  ),
                ),
              );
            },
            borderRadius: BorderRadius.circular(8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.title,
                        style: const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2A2720),
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        record.invoiceNumber,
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
          const SizedBox(height: 14),

          // Divider
          const Divider(height: 1, color: Color(0x38839D92)),
          const SizedBox(height: 12),

          // Row 3: Total Price + "View Invoice" CTA Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                record.formattedPrice,
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2A2720),
                  letterSpacing: 0.3,
                ),
              ),
              OutlinedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => InvoiceDetailsScreen(
                        invoice: record.invoiceModel,
                      ),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  backgroundColor: const Color(0xFFF0FDF4),
                  foregroundColor: const Color(0xFF2A2720),
                  side: const BorderSide(
                    color: Color(0xFF2A2720),
                    width: 1.2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                ),
                child: const Text(
                  'View Invoice',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── "View All Service History" Banner ──────────────────────────────────────
  Widget _buildViewAllHistoryBanner(
    BuildContext context,
    ServiceHistoryNotifier notifier,
  ) {
    return InkWell(
      onTap: () {
        notifier.setCategory(ServiceHistoryCategory.all);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Showing all recorded service history.'),
            backgroundColor: Color(0xFF2A2720),
            duration: Duration(seconds: 2),
          ),
        );
      },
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
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0x38839D92),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.bar_chart_rounded,
                color: Color(0xFF2A2720),
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'View All Service History',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2A2720),
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Access complete service records.',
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

  Widget _buildEmptyCategoryView() {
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
            Icons.history_edu_rounded,
            color: Color(0xFF78857F),
            size: 32,
          ),
          SizedBox(height: 12),
          Text(
            'No history found for this category.',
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
