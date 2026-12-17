import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/obcrew_loading_view.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../data/services/quote_persistence_service.dart';
import '../../../domain/entities/billing/invoice_model.dart';
import '../../../domain/entities/booking_models.dart';
import '../../../domain/entities/earnings_models.dart';
import '../../../domain/entities/partner_type.dart';
import '../../../domain/entities/trip_models.dart';
import '../../../providers/billing_provider.dart';
import '../../../providers/booking_provider.dart';
import '../../../providers/earnings_provider.dart';
import '../../../providers/profile_provider.dart';
import '../../my_trips/trip_completed_screen.dart';
import 'create_bill/create_bill_screen.dart';
import 'invoice/invoice_details_screen.dart';

enum _BillingSortOrder { newest, oldest, highestAmount, lowestAmount }

class MechanicBillingScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;

  const MechanicBillingScreen({super.key, this.onBack});

  @override
  ConsumerState<MechanicBillingScreen> createState() =>
      _MechanicBillingScreenState();
}

class _MechanicBillingScreenState extends ConsumerState<MechanicBillingScreen> {
  int _selectedTabIndex = 0;
  _BillingSortOrder _sortOrder = _BillingSortOrder.newest;

  final List<String> _tabs = const [
    'All Bills',
    'Completed',
    'Pending',
    'Paid',
  ];

  ({double earned, double gross, double fee, RepairQuoteResult? quote})
      _resolveCompletedPricing(
    BookingItem booking,
    EarningsData earnings,
  ) {
    final resolvedQuote =
        booking.activeQuote ?? QuotePersistenceService.getQuoteSync(booking.id);
    final approvedQuote =
        (resolvedQuote != null && resolvedQuote.isApproved)
            ? resolvedQuote
            : null;
    final quoteTotal = approvedQuote?.totalQuoteAmount ?? 0.0;

    final history = earnings.walletHistory ?? const <WalletEarningItem>[];
    WalletEarningItem? matchedWallet;
    for (final item in history) {
      if (item.matchesBooking(
        id: booking.id,
        code: booking.bookingCode,
        shortId: booking.shortId,
      )) {
        matchedWallet = item;
        break;
      }
    }

    if (matchedWallet != null &&
        matchedWallet.netEarnings > 0 &&
        !(matchedWallet.totalFare == 250.0 && quoteTotal > 250.0)) {
      final gross = matchedWallet.totalFare > 0
          ? matchedWallet.totalFare
          : (matchedWallet.netEarnings + matchedWallet.platformFee);
      return (
        earned: matchedWallet.netEarnings,
        gross: gross,
        fee: matchedWallet.platformFee,
        quote: resolvedQuote,
      );
    }

    if (quoteTotal > 0 &&
        (booking.fare.finalFare == null ||
            booking.fare.finalFare == booking.fare.estimatedFare)) {
      return (
        earned: quoteTotal * 0.85,
        gross: quoteTotal,
        fee: quoteTotal * 0.15,
        quote: resolvedQuote,
      );
    }

    if (booking.fare.crewEarning != null && booking.fare.crewEarning! > 0) {
      final gross = booking.fare.effectiveFare > 0
          ? booking.fare.effectiveFare
          : (booking.fare.crewEarning! / 0.85);
      final fee = (booking.fare.platformFee != null &&
              booking.fare.platformFee! > 0)
          ? booking.fare.platformFee!
          : (gross * 0.15);
      return (
        earned: booking.fare.crewEarning!,
        gross: gross,
        fee: fee,
        quote: resolvedQuote,
      );
    }

    if (booking.fare.finalFare != null && booking.fare.finalFare! > 0) {
      final gross = booking.fare.finalFare!;
      final fee = (booking.fare.platformFee != null &&
              booking.fare.platformFee! > 0)
          ? booking.fare.platformFee!
          : (gross * 0.15);
      return (
        earned: gross * 0.85,
        gross: gross,
        fee: fee,
        quote: resolvedQuote,
      );
    }

    if (quoteTotal > 0) {
      return (
        earned: quoteTotal * 0.85,
        gross: quoteTotal,
        fee: quoteTotal * 0.15,
        quote: resolvedQuote,
      );
    }

    final fallbackGross = booking.fare.effectiveFare;
    final fallbackFee = (booking.fare.platformFee != null &&
            booking.fare.platformFee! > 0)
        ? booking.fare.platformFee!
        : (fallbackGross * 0.15);
    return (
      earned: fallbackGross * 0.85,
      gross: fallbackGross,
      fee: fallbackFee,
      quote: resolvedQuote,
    );
  }

  @override
  Widget build(BuildContext context) {
    final invoicesAsync = ref.watch(allInvoicesProvider);
    final bookingsState = ref.watch(myBookingsProvider);
    final earnings = ref.watch(earningsProvider);
    final partnerName = ref.watch(profileProvider).fullName;

    return Scaffold(
      backgroundColor: AppColors.scaffoldCanvas,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: const Color(0xFF2A2720),
          onPressed: () {
            if (widget.onBack != null) {
              widget.onBack!();
            } else if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          },
        ),
        title: const Text(
          'Billing',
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
          PopupMenuButton<_BillingSortOrder>(
            icon: const Icon(
              Icons.filter_alt_outlined,
              size: 22,
              color: Color(0xFF2A2720),
            ),
            tooltip: 'Sort bills & jobs',
            onSelected: (order) => setState(() => _sortOrder = order),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _BillingSortOrder.newest,
                child: Text('Newest First', style: TextStyle(fontSize: 14)),
              ),
              PopupMenuItem(
                value: _BillingSortOrder.oldest,
                child: Text('Oldest First', style: TextStyle(fontSize: 14)),
              ),
              PopupMenuItem(
                value: _BillingSortOrder.highestAmount,
                child: Text('Highest Amount', style: TextStyle(fontSize: 14)),
              ),
              PopupMenuItem(
                value: _BillingSortOrder.lowestAmount,
                child: Text('Lowest Amount', style: TextStyle(fontSize: 14)),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(
              Icons.add_circle_outline_rounded,
              color: Color(0xFF263431),
              size: 24,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreateBillScreen()),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ── Underlined Filter Tabs: All Bills, Pending, Paid, Completed ──
            Container(
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Color(0x38839D92), width: 1.0),
                ),
              ),
              child: Row(
                children: List.generate(_tabs.length, (idx) {
                  final isSelected = _selectedTabIndex == idx;
                  return Expanded(
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _selectedTabIndex = idx;
                        });
                        if (idx == 0 || idx == 1) {
                          ref.read(invoiceFilterProvider.notifier).setFilter(null);
                        } else if (idx == 2) {
                          ref
                              .read(invoiceFilterProvider.notifier)
                              .setFilter(InvoiceStatus.pending);
                        } else if (idx == 3) {
                          ref
                              .read(invoiceFilterProvider.notifier)
                              .setFilter(InvoiceStatus.paid);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 4,
                        ),
                        decoration: BoxDecoration(
                          border: isSelected
                              ? const Border(
                                  bottom: BorderSide(
                                    color: Color(0xFF2A2720),
                                    width: 2.5,
                                  ),
                                )
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _tabs[idx],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 11,
                            fontWeight:
                                isSelected ? FontWeight.w800 : FontWeight.w500,
                            color: isSelected
                                ? const Color(0xFF2A2720)
                                : const Color(0xFF78857F),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),

            // ── Invoices & Completed Jobs List ──────────────────────────────
            Expanded(
              child: invoicesAsync.when(
                data: (invoices) {
                  final showCompletedJobs =
                      _selectedTabIndex == 0 ||
                      _selectedTabIndex == 1 ||
                      _selectedTabIndex == 3;
                  final showInvoices = _selectedTabIndex != 1;

                  final entries = <_BillingEntry>[
                    if (showCompletedJobs)
                      ...bookingsState.completedBookings.map((b) {
                        final pricing = _resolveCompletedPricing(b, earnings);
                        return _BillingEntry.job(
                          booking: b,
                          pricing: pricing,
                          timestamp: b.completedAt ?? b.createdAt ?? DateTime(2000),
                          sortAmount: pricing.earned,
                        );
                      }),
                    if (showInvoices)
                      ...invoices.map((inv) => _BillingEntry.invoice(
                            invoice: inv,
                            timestamp: DateTime(2026, 1, 1),
                            sortAmount: inv.totalAmount,
                          )),
                  ];

                  entries.sort((a, b) {
                    switch (_sortOrder) {
                      case _BillingSortOrder.newest:
                        return b.timestamp.compareTo(a.timestamp);
                      case _BillingSortOrder.oldest:
                        return a.timestamp.compareTo(b.timestamp);
                      case _BillingSortOrder.highestAmount:
                        return b.sortAmount.compareTo(a.sortAmount);
                      case _BillingSortOrder.lowestAmount:
                        return a.sortAmount.compareTo(b.sortAmount);
                    }
                  });

                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async {
                      await Future.wait([
                        ref.read(myBookingsProvider.notifier).refresh(),
                        ref.read(earningsProvider.notifier).refresh(),
                      ]);
                    },
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Column(
                        children: [
                          if (entries.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(40),
                              child: Text(
                                'No bills or completed jobs found in this category',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'HelveticaNeue',
                                  fontSize: 11,
                                  color: Color(0xFF78857F),
                                ),
                              ),
                            )
                          else
                            ...entries.map((e) => e.invoice != null
                                ? _buildInvoiceCard(e.invoice!)
                                : _buildCompletedJobBillCard(
                                    e.booking!,
                                    e.pricing!,
                                    partnerName,
                                  )),

                        const SizedBox(height: 24),

                        // ── Support Footer Card: "Need help with a trip?" ───
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0x38839D92),
                              width: 1.1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFDCFCE7),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.headset_mic_rounded,
                                  color: Color(0xFF2A2720),
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: const [
                                    Text(
                                      'Need help with Billing?',
                                      style: TextStyle(
                                        fontFamily: 'HelveticaNeue',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF2A2720),
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Our support team is here to help you 24/7.',
                                      style: TextStyle(
                                        fontFamily: 'HelveticaNeue',
                                        fontSize: 9.5,
                                        color: Color(0xFF78857F),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              OutlinedButton(
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Connecting to 24/7 Mechanic Support...'),
                                      backgroundColor: Color(0xFF2A2720),
                                    ),
                                  );
                                },
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  side: const BorderSide(
                                    color: Color(0xFF2A2720),
                                    width: 1.1,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    Text(
                                      'Contact Support',
                                      style: TextStyle(
                                        fontFamily: 'HelveticaNeue',
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF2A2720),
                                      ),
                                    ),
                                    SizedBox(width: 2),
                                    Icon(
                                      Icons.chevron_right,
                                      size: 14,
                                      color: Color(0xFF2A2720),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                    ),
                  );
                },
                loading: () => const ObCrewLoadingView(),
                error: (err, _) => Center(child: Text('Error: $err')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletedJobBillCard(
    BookingItem booking,
    ({double earned, double gross, double fee, RepairQuoteResult? quote})
        pricing,
    String partnerName,
  ) {
    final customerName =
        booking.customer?.fullName ?? 'Walk-in / App Customer';
    final vehicleOrIssue = booking.vehicle != null
        ? booking.vehicle!.displayName
        : (booking.notes?.trim().isNotEmpty == true
            ? booking.notes!.trim()
            : 'On-Site Vehicle Repair');

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TripCompletedScreen(
              partnerType: PartnerType.mechanic,
              partnerName:
                  partnerName.isNotEmpty ? partnerName : 'Mechanic Partner',
              details: TripCompletedDetails(
                tripId: booking.shortId,
                bookingId: booking.id,
                customerName: booking.customer?.fullName,
                customerPhone: booking.customer?.phoneNumber,
                vehicleInfo: booking.vehicle?.licensePlate != null
                    ? '${booking.vehicle!.displayName} • ${booking.vehicle!.licensePlate}'
                    : vehicleOrIssue,
                partnerName:
                    partnerName.isNotEmpty ? partnerName : 'Mechanic Partner',
                earnedAmount: pricing.earned,
                pickupLocation: booking.displayPickup,
                dropLocation: vehicleOrIssue,
                timestampText: booking.relativeTime,
                rideCategory: 'Mechanic Service',
                distanceKm: booking.distanceKm ?? 0.0,
                durationText: booking.durationMinutes != null
                    ? '${booking.durationMinutes} min'
                    : 'Completed',
                tripFare: pricing.gross,
                platformFee: pricing.fee,
                paymentMethod: booking.fare.paymentMethod ?? 'Wallet',
                isMechanicService: true,
                partsCost: (pricing.quote != null && pricing.quote!.isApproved)
                    ? pricing.quote!.totalPartsCost
                    : null,
                laborCost: (pricing.quote != null && pricing.quote!.isApproved)
                    ? pricing.quote!.totalLaborCost
                    : null,
              ),
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder, width: 1.1),
          boxShadow: AppColors.subtleCardShadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            UserAvatar(
              size: 44,
              name: customerName,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    booking.shortId,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    customerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    booking.displayPickup,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 9.5,
                      color: AppColors.textLight,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  booking.relativeTime,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 9.5,
                    color: AppColors.textLight,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  BookingFare.formatRupee(pricing.earned),
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Completed',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF23865A),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInvoiceCard(InvoiceModel inv) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => InvoiceDetailsScreen(invoice: inv),
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Left: Avatar
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                image: DecorationImage(
                  image: AssetImage('assets/images/driver_avatar.png'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Middle: Invoice # + Mechanic / Customer + Phone
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    inv.invoiceNumber,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2A2720),
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    inv.mechanicName,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 10.5,
                      color: Color(0xFF78857F),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    inv.mechanicPhone,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 10,
                      color: Color(0xFF78857F),
                    ),
                  ),
                ],
              ),
            ),

            // Right: Date + Total + Status Badge
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  inv.dateFormatted,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 9.5,
                    color: Color(0xFF78857F),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  inv.formattedTotal,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
                const SizedBox(height: 4),
                _buildStatusBadge(inv.status),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(InvoiceStatus status) {
    Color bg;
    Color textColor;
    String label;

    switch (status) {
      case InvoiceStatus.paid:
        bg = const Color(0xFFDCFCE7);
        textColor = const Color(0xFF23865A);
        label = 'Paid';
        break;
      case InvoiceStatus.pending:
        bg = const Color(0xFFFEF3C7);
        textColor = const Color(0xFFE99A35);
        label = 'Pending';
        break;
      case InvoiceStatus.cancelled:
        bg = const Color(0xFFFEE2E2);
        textColor = const Color(0xFFD94B45);
        label = 'Cancelled';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'HelveticaNeue',
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

class _BillingEntry {
  final InvoiceModel? invoice;
  final BookingItem? booking;
  final ({double earned, double gross, double fee, RepairQuoteResult? quote})?
      pricing;
  final DateTime timestamp;
  final double sortAmount;

  const _BillingEntry.invoice({
    required this.invoice,
    required this.timestamp,
    required this.sortAmount,
  })  : booking = null,
        pricing = null;

  const _BillingEntry.job({
    required this.booking,
    required this.pricing,
    required this.timestamp,
    required this.sortAmount,
  }) : invoice = null;
}
