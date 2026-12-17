import 'package:flutter/material.dart';
import 'package:obcrew_app/core/widgets/liquid_glass_bottom_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../data/services/receipt_service.dart';
import '../../domain/entities/earnings_models.dart';
import '../../domain/entities/partner_type.dart';
import '../../providers/earnings_provider.dart';
import '../../providers/notification_provider.dart';
import '../notifications/notifications_screen.dart';
import 'widgets/interactive_earnings_chart.dart';

class EarningsTabScreen extends ConsumerStatefulWidget {
  final PartnerType partnerType;
  final VoidCallback? onBack;

  const EarningsTabScreen({
    super.key,
    this.partnerType = PartnerType.driver,
    this.onBack,
  });

  @override
  ConsumerState<EarningsTabScreen> createState() => _EarningsTabScreenState();
}

class _EarningsTabScreenState extends ConsumerState<EarningsTabScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(earningsProvider.notifier).setPartnerType(widget.partnerType);
    });
  }

  @override
  void didUpdateWidget(covariant EarningsTabScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.partnerType != widget.partnerType) {
      ref.read(earningsProvider.notifier).setPartnerType(widget.partnerType);
    }
  }

  void _showWithdrawModal(
    BuildContext context,
    double availableBalance, [
    String? bankAccountMasked,
  ]) {
    final amountController = TextEditingController(
      text: availableBalance.toInt().toString(),
    );

    showLiquidGlassBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFA3B197),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Withdraw to Bank',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Color(0xFF78857F), size: 22),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0x38839D92),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFA3B197)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Available for Withdrawal',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 11.5,
                        color: Color(0xFF78857F),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '₹ ${availableBalance.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2A2720),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Enter Amount',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2A2720),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              style: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2A2720),
              ),
              decoration: InputDecoration(
                prefixText: '₹ ',
                prefixStyle: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2A2720),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFA3B197)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF2A2720), width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFEF3C7),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.account_balance_rounded, color: Color(0xFFE99A35), size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Linked Bank • ${bankAccountMasked ?? '•••• 5678'}',
                        style: const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2A2720),
                        ),
                      ),
                      const Text(
                        'Instant IMPS Transfer',
                        style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 10, color: Color(0xFF78857F)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () async {
                  final entered = double.tryParse(amountController.text) ?? availableBalance;
                  Navigator.pop(ctx);
                  await ref.read(earningsProvider.notifier).withdraw(entered);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Withdrawal request of ₹${entered.toStringAsFixed(2)} submitted!'),
                        backgroundColor: const Color(0xFF2A2720),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD5E24A),
                  foregroundColor: const Color(0xFF2A2720),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  elevation: 0,
                ),
                child: const Text(
                  'CONFIRM WITHDRAWAL',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTransactionDetails(
    BuildContext context,
    EarningsTransaction tx, [
    WalletEarningItem? historyItem,
  ]) {
    showLiquidGlassBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      backgroundColor: Colors.white,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFA3B197),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    tx.title,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2A2720),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Color(0xFF78857F), size: 22),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Booking Code', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 12, color: Color(0xFF78857F))),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    tx.id,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF2A2720)),
                  ),
                ),
              ],
            ),
            if (historyItem?.pickupAddress != null && historyItem!.pickupAddress!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Pickup', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 12, color: Color(0xFF78857F))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      historyItem.pickupAddress!,
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 11, color: Color(0xFF263431)),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Timestamp', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 12, color: Color(0xFF78857F))),
                Text(tx.timestamp, style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 12, color: Color(0xFF263431))),
              ],
            ),
            if (historyItem != null) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Customer Fare', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 12, color: Color(0xFF78857F))),
                  Text(historyItem.formattedTotalFare, style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF334155))),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Platform Fee (15%)', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 12, color: Color(0xFF78857F))),
                  Text('- ${historyItem.formattedPlatformFee}', style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFFD94B45))),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Net Payout (85%)', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 12, color: Color(0xFF78857F))),
                Text(tx.formattedAmount, style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF23865A))),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Status', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 12, color: Color(0xFF78857F))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: tx.isDebit
                        ? const Color(0xFFFEF3C7)
                        : (tx.status == 'Paid Out' ? const Color(0xFFDCFCE7) : const Color(0xFFE0F2FE)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    tx.status,
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: tx.isDebit
                          ? const Color(0xFFE99A35)
                          : (tx.status == 'Paid Out' ? const Color(0xFF23865A) : const Color(0xFF0284C7)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Builder(
              builder: (_) {
                final receiptData = ReceiptData(
                  title: tx.title.toUpperCase(),
                  referenceId: tx.id,
                  rows: [
                    ReceiptRow(label: 'Booking Code', value: tx.id),
                    if (historyItem?.pickupAddress != null &&
                        historyItem!.pickupAddress!.isNotEmpty)
                      ReceiptRow(
                        label: 'Pickup',
                        value: historyItem.pickupAddress!,
                      ),
                    ReceiptRow(label: 'Timestamp', value: tx.timestamp),
                    if (historyItem != null) ...[
                      ReceiptRow(
                        label: 'Customer Fare',
                        value: historyItem.formattedTotalFare,
                      ),
                      ReceiptRow(
                        label: 'Platform Fee (15%)',
                        value: '- ${historyItem.formattedPlatformFee}',
                      ),
                    ],
                    ReceiptRow(label: 'Status', value: tx.status),
                  ],
                  totalLabel: 'Net Payout (85%)',
                  totalValue: tx.formattedAmount,
                  shareText:
                      'OBCREW Receipt\n${tx.title}\nBooking: ${tx.id}\nDate: ${tx.timestamp}\nNet Payout: ${tx.formattedAmount}',
                );
                return Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            ReceiptService.downloadReceipt(context, receiptData);
                          },
                          icon: const Icon(
                            Icons.download_rounded,
                            size: 16,
                            color: Color(0xFF2A2720),
                          ),
                          label: const Text(
                            'DOWNLOAD',
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF2A2720),
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF2A2720)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            ReceiptService.shareReceipt(context, receiptData);
                          },
                          icon: const Icon(
                            Icons.share_rounded,
                            size: 16,
                            color: Color(0xFF2A2720),
                          ),
                          label: const Text(
                            'SHARE',
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2A2720),
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFD5E24A),
                            foregroundColor: const Color(0xFF2A2720),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final earnings = ref.watch(earningsProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffoldCanvas,
      appBar: _buildAppBar(),
      body: RefreshIndicator(
        color: const Color(0xFF2A2720),
        onRefresh: () => ref.read(earningsProvider.notifier).refresh(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Top 3-Column Earnings Hero Card
              _buildTopHeroCard(earnings),
              const SizedBox(height: 16),

              // 2. Period Selector & Chart Container Card
              _buildPeriodAndChartCard(earnings),
              const SizedBox(height: 20),

              // 3. Recent Transactions List Card
              _buildRecentTransactionsSection(earnings.transactions, earnings.walletHistory),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }

  // ── AppBar: < Earnings + Bell ─────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: Color(0xFF263431),
          size: 20,
        ),
        onPressed: () {
          if (widget.onBack != null) {
            widget.onBack!();
          } else if (Navigator.canPop(context)) {
            Navigator.pop(context);
          }
        },
      ),
      centerTitle: true,
      title: const Text(
        'Earnings',
        style: TextStyle(
          fontFamily: 'HelveticaNeue',
          color: Color(0xFF263431),
          fontWeight: FontWeight.w900,
          fontSize: 18,
          letterSpacing: 0.5,
        ),
      ),
      actions: [
        Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: const Icon(
                Icons.notifications_none_rounded,
                color: Color(0xFF263431),
                size: 24,
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                );
              },
            ),
            if (ref.watch(unreadNotificationCountProvider) > 0)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFFD94B45),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 6),
      ],
    );
  }

  // ── 1. Top 3-Column Hero Card ─────────────────────────────────────────────
  Widget _buildTopHeroCard(EarningsData earnings) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        gradient: AppColors.primaryBannerGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.primaryCardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Column 1: Estimated Fare + Withdraw Button
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Estimated Fare',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10.5,
                    color: Color(0xFF2A2720),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    earnings.formattedEstimatedFare,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2A2720),
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => _showWithdrawModal(
                    context,
                    earnings.estimatedFare,
                    earnings.wallet?.bankAccountMasked,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2A2720),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'Withdraw',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFD5E24A),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Divider 1
          Container(
            height: 60,
            width: 1,
            color: const Color(0xFF2A2720).withValues(alpha: 0.22),
            margin: const EdgeInsets.symmetric(horizontal: 8),
          ),

          // Column 2: Total Earning
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Total Earning',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10.5,
                    color: Color(0xFF263431),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    earnings.formattedTotalEarnings,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2A2720),
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Divider 2
          Container(
            height: 60,
            width: 1,
            color: const Color(0xFF2A2720).withValues(alpha: 0.22),
            margin: const EdgeInsets.symmetric(horizontal: 8),
          ),

          // Column 3: This Week
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'This Week',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10.5,
                    color: Color(0xFF263431),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    earnings.formattedThisWeekEarnings,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2A2720),
                      letterSpacing: 0.2,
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

  // ── 2. Period Selector & Chart Container Card ─────────────────────────────
  Widget _buildPeriodAndChartCard(EarningsData earnings) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0x38839D92),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // Segmented Time Period Selector
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: EarningsPeriod.values.map((period) {
                final isSelected = earnings.selectedPeriod == period;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => ref.read(earningsProvider.notifier).setPeriod(period),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFD5E24A) : Colors.transparent,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        period.displayName,
                        style: TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 11.5,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected ? const Color(0xFF2A2720) : const Color(0xFF78857F),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 16),

          // Date Range Navigation Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 15,
                  color: Color(0xFF2A2720),
                ),
                onPressed: () {
                  ref.read(earningsProvider.notifier).previousPeriod();
                },
              ),
              Text(
                earnings.selectedDateRange,
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2A2720),
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 15,
                  color: Color(0xFF2A2720),
                ),
                onPressed: () {
                  ref.read(earningsProvider.notifier).nextPeriod();
                },
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Interactive Earnings Chart Canvas
          InteractiveEarningsChart(
            points: earnings.chartPoints,
            partnerType: widget.partnerType,
          ),
        ],
      ),
    );
  }

  // ── 3. Recent Transactions List Card ──────────────────────────────────────
  Widget _buildRecentTransactionsSection(
    List<EarningsTransaction> transactions, [
    List<WalletEarningItem>? walletHistory,
  ]) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Transactions',
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2A2720),
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 12),
        if (transactions.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0x38839D92),
                width: 1.2,
              ),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.receipt_long_outlined,
                  size: 38,
                  color: Color(0xFF78857F),
                ),
                SizedBox(height: 10),
                Text(
                  'No transactions yet',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Completed trips will automatically credit earnings here',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 10.5,
                    color: Color(0xFF78857F),
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0x38839D92),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2A2720).withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: transactions.asMap().entries.map((entry) {
                final idx = entry.key;
                final tx = entry.value;
                final isLast = idx == transactions.length - 1;

                WalletEarningItem? matchingHistory;
                if (walletHistory != null && walletHistory.isNotEmpty) {
                  try {
                    matchingHistory = walletHistory.firstWhere(
                      (h) => h.bookingCode == tx.id,
                    );
                  } catch (_) {}
                }

                return Column(
                  children: [
                    InkWell(
                      onTap: () => _showTransactionDetails(context, tx, matchingHistory),
                      borderRadius: BorderRadius.vertical(
                        top: idx == 0 ? const Radius.circular(20) : Radius.zero,
                        bottom: isLast ? const Radius.circular(20) : Radius.zero,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            // Badge Icon (Teal Briefcase or Amber Bank)
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: tx.isDebit
                                    ? const Color(0xFFFEF3C7)
                                    : const Color(0x38839D92),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                tx.isDebit
                                    ? Icons.account_balance_rounded
                                    : Icons.work_outline_rounded,
                                size: 19,
                                color: tx.isDebit
                                    ? const Color(0xFFE99A35)
                                    : const Color(0xFF2A2720),
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Title & Timestamp
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tx.title,
                                    style: const TextStyle(
                                      fontFamily: 'HelveticaNeue',
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF2A2720),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    tx.timestamp,
                                    style: const TextStyle(
                                      fontFamily: 'HelveticaNeue',
                                      fontSize: 10.5,
                                      color: Color(0xFF78857F),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Amount & Status
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  tx.formattedAmount,
                                  style: TextStyle(
                                    fontFamily: 'HelveticaNeue',
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: tx.isDebit
                                        ? const Color(0xFF2A2720)
                                        : const Color(0xFF23865A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  tx.status,
                                  style: TextStyle(
                                    fontFamily: 'HelveticaNeue',
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: tx.isDebit
                                        ? const Color(0xFFE99A35)
                                        : (tx.status == 'Paid Out'
                                            ? const Color(0xFF23865A)
                                            : const Color(0xFF0284C7)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (!isLast)
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: Color(0x38839D92),
                      ),
                  ],
                );
              }).toList(),
            ),
          ),
      ],
    );
  }
}
