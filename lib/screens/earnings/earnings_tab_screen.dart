import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/entities/partner_type.dart';

enum TransactionType {
  credit,
  debit,
}

class EarningsTransaction {
  final String id;
  final String title;
  final String timestamp;
  final double amount;
  final TransactionType type;
  final String status; // 'Credited', 'Debited'

  const EarningsTransaction({
    required this.id,
    required this.title,
    required this.timestamp,
    required this.amount,
    required this.type,
    required this.status,
  });
}

class EarningsTabScreen extends StatefulWidget {
  final PartnerType partnerType;
  final VoidCallback? onMenuPressed;

  const EarningsTabScreen({
    super.key,
    this.partnerType = PartnerType.driver,
    this.onMenuPressed,
  });

  @override
  State<EarningsTabScreen> createState() => _EarningsTabScreenState();
}

class _EarningsTabScreenState extends State<EarningsTabScreen> {
  int _selectedPeriodIndex = 1; // 0: Daily, 1: Weekly, 2: Monthly, 3: Yearly
  int _currentWeekOffset = 0;

  final List<EarningsTransaction> _transactions = const [
    EarningsTransaction(
      id: 'TXN-9041',
      title: 'Trip Earnings',
      timestamp: '16 May 2026, 10:30 AM',
      amount: 1250.00,
      type: TransactionType.credit,
      status: 'Credited',
    ),
    EarningsTransaction(
      id: 'TXN-9040',
      title: 'Trip Earnings',
      timestamp: '16 May 2026, 08:15 AM',
      amount: 1600.00,
      type: TransactionType.credit,
      status: 'Credited',
    ),
    EarningsTransaction(
      id: 'TXN-9039',
      title: 'Withdrawal to Bank',
      timestamp: '15 May 2026, 06:40 PM',
      amount: -3000.00,
      type: TransactionType.debit,
      status: 'Debited',
    ),
    EarningsTransaction(
      id: 'TXN-9038',
      title: 'Trip Earnings',
      timestamp: '15 May 2026, 09:20 AM',
      amount: 980.00,
      type: TransactionType.credit,
      status: 'Credited',
    ),
  ];

  String get _weekRangeText {
    if (_currentWeekOffset == 0) return '11 May – 17 May 2026';
    if (_currentWeekOffset == -1) return '4 May – 10 May 2026';
    if (_currentWeekOffset == 1) return '18 May – 24 May 2026';
    return '11 May – 17 May 2026';
  }

  String _formatCurrency(double amount) {
    final isNegative = amount < 0;
    final absAmount = amount.abs();
    final parts = absAmount.toStringAsFixed(2).split('.');
    final whole = parts[0];
    final dec = parts[1];
    final reg = RegExp(r'(\d+?)(?=(\d{3})+(?!\d))');
    final formattedWhole = whole.replaceAllMapped(reg, (Match m) => '${m[1]},');
    final prefix = isNegative ? '-₹' : '₹';
    return '$prefix$formattedWhole.$dec';
  }

  void _showWithdrawModal() {
    final amountController = TextEditingController(text: '2450.00');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      backgroundColor: Colors.white,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Withdraw to Bank',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.textSecondary),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5F1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFD1EBE2)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    Text(
                      'Available for Withdrawal',
                      style: TextStyle(fontSize: 13, color: Color(0xFF0D5341)),
                    ),
                    Text(
                      '₹2,450.00',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0D5341)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Enter Amount',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  prefixText: '₹ ',
                  prefixStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: ['₹500', '₹1,000', '₹2,000', 'All'].map((chip) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: () {
                        setModalState(() {
                          if (chip == 'All') {
                            amountController.text = '2450.00';
                          } else {
                            amountController.text = chip.replaceAll('₹', '').replaceAll(',', '');
                          }
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: Text(
                          chip,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              const Text(
                'Transfer To',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFEF3C7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.account_balance_rounded, color: Color(0xFFD97706), size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('HDFC Bank •••• 4821', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                          SizedBox(height: 2),
                          Text('Primary Account • Free Instant Transfer', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 20),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Withdrawal request of ₹${amountController.text} submitted successfully!'),
                        backgroundColor: AppColors.primary,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('CONFIRM WITHDRAWAL', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTransactionDetails(EarningsTransaction tx) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      backgroundColor: Colors.white,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tx.title,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Center(
              child: Column(
                children: [
                  Text(
                    _formatCurrency(tx.amount),
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: tx.type == TransactionType.credit ? const Color(0xFF0D5341) : const Color(0xFFD97706),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: tx.type == TransactionType.credit ? const Color(0xFFE8F5F1) : const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      tx.status,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: tx.type == TransactionType.credit ? const Color(0xFF10B981) : const Color(0xFFD97706),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _buildTxRow('Transaction ID', tx.id),
            const Divider(height: 16),
            _buildTxRow('Date & Time', tx.timestamp),
            const Divider(height: 16),
            _buildTxRow('Payment Mode', tx.type == TransactionType.credit ? 'UPI / Cash Collection' : 'IMPS Bank Transfer'),
            const Divider(height: 16),
            _buildTxRow('Processing Fee', '₹0.00 (Waived)'),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Receipt downloaded for ${tx.id}')),
                  );
                },
                icon: const Icon(Icons.download_rounded, size: 18, color: AppColors.primary),
                label: const Text('DOWNLOAD RECEIPT', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTxRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDriver = widget.partnerType == PartnerType.driver;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF8),
      appBar: _buildAppBar(isDriver),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTitleAndIllustration(),
            const SizedBox(height: 14),
            _buildTopBalanceCard(),
            const SizedBox(height: 14),
            _buildChartCard(),
            const SizedBox(height: 18),
            _buildRecentTransactionsSection(),
            const SizedBox(height: 14),
            _buildNextPayoutCard(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isDriver) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.menu_rounded, color: AppColors.textPrimary, size: 24),
        onPressed: widget.onMenuPressed ?? () {},
      ),
      centerTitle: true,
      title: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'OBCREW',
            style: TextStyle(
              fontFamily: 'Microgramma',
              color: AppColors.primary,
              fontWeight: FontWeight.w900,
              fontSize: 16,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            isDriver ? 'DRIVER PARTNER' : 'MECHANIC PARTNER',
            style: const TextStyle(
              fontFamily: 'Microgramma',
              color: AppColors.primaryMedium,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
      actions: [
        Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.notifications_none_rounded, color: AppColors.textPrimary, size: 24),
              onPressed: () {},
            ),
            Positioned(
              top: 14,
              right: 14,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFFFF3B30),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildTitleAndIllustration() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Earnings',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Track your earnings and\nmanage your payouts',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF6B7280),
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        // Stylized Wallet & Upward Growth Illustration
        SizedBox(
          width: 130,
          height: 70,
          child: Stack(
            alignment: Alignment.centerRight,
            children: [
              // City skyline silhouette / backdrop
              Positioned(
                bottom: 4,
                right: 30,
                child: Container(
                  width: 70,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5F1).withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              // Upward trending arrow
              Positioned(
                top: 2,
                right: 10,
                child: Icon(
                  Icons.trending_up_rounded,
                  color: const Color(0xFF34D399).withValues(alpha: 0.8),
                  size: 38,
                ),
              ),
              // Coins stack
              Positioned(
                bottom: 6,
                left: 14,
                child: Row(
                  children: [
                    Container(
                      width: 14,
                      height: 18,
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Container(
                      width: 14,
                      height: 24,
                      decoration: BoxDecoration(
                        color: const Color(0xFF059669),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
              // Green Wallet
              Positioned(
                right: 8,
                bottom: 8,
                child: Container(
                  width: 60,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0D5341),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: const BoxDecoration(
                        color: Color(0xFF6EE7B7),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Text(
                          '₹',
                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF00392F)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTopBalanceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF00392F),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00392F).withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Column 1: Wallet Balance & Withdraw Button
          Expanded(
            flex: 7,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Wallet Balance',
                  style: TextStyle(color: Colors.white70, fontSize: 10.5),
                ),
                const SizedBox(height: 4),
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '₹2,450',
                    maxLines: 1,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: _showWithdrawModal,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Withdraw',
                      style: TextStyle(
                        color: Color(0xFF00392F),
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Column 2: Today's Earnings
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  "Today's Earnings",
                  style: TextStyle(color: Colors.white70, fontSize: 10.5),
                ),
                SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '₹1,250',
                    maxLines: 1,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '5 Trips',
                  style: TextStyle(color: Colors.white70, fontSize: 10.5),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Column 3: This Week
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'This Week',
                  style: TextStyle(color: Colors.white70, fontSize: 10.5),
                ),
                SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '₹12,680',
                    maxLines: 1,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '23 Trips',
                  style: TextStyle(color: Colors.white70, fontSize: 10.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard() {
    final periods = ['Daily', 'Weekly', 'Monthly', 'Yearly'];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Segmented Pill Selectors
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: List.generate(periods.length, (index) {
                final isSelected = _selectedPeriodIndex == index;
                return Expanded(
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _selectedPeriodIndex = index;
                      });
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF00392F) : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Text(
                          periods[index],
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected ? Colors.white : const Color(0xFF6B7280),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 12),

          // Date Navigator
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded, color: AppColors.textPrimary, size: 22),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () {
                  setState(() {
                    _currentWeekOffset--;
                  });
                },
              ),
              Text(
                _weekRangeText,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded, color: AppColors.textPrimary, size: 22),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () {
                  setState(() {
                    _currentWeekOffset++;
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 7-Day Bar Chart
          _buildWeeklyBarChart(),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFF3F4F6)),
          const SizedBox(height: 12),

          // Chart Footer Metrics
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: const [
              _ChartMetricItem(
                label: 'Total Earnings',
                value: '₹13,950.00',
                valueColor: Color(0xFF10B981),
              ),
              _ChartMetricItem(
                label: 'Total Trips',
                value: '28',
                valueColor: AppColors.textPrimary,
              ),
              _ChartMetricItem(
                label: 'Avg. per Trip',
                value: '₹498.21',
                valueColor: AppColors.textPrimary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyBarChart() {
    // 7 Days Data: Mon to Sun
    final days = [
      {'day': 'Mon', 'date': '11 May', 'val': 1450.0, 'label': '₹1,450'},
      {'day': 'Tue', 'date': '12 May', 'val': 1800.0, 'label': '₹1,800'},
      {'day': 'Wed', 'date': '13 May', 'val': 2350.0, 'label': '₹2,350'},
      {'day': 'Thu', 'date': '14 May', 'val': 2100.0, 'label': '₹2,100'},
      {'day': 'Fri', 'date': '15 May', 'val': 2550.0, 'label': '₹2,550'},
      {'day': 'Sat', 'date': '16 May', 'val': 1950.0, 'label': '₹1,950'},
      {'day': 'Sun', 'date': '17 May', 'val': 1750.0, 'label': '₹1,750'},
    ];

    const maxChartValue = 3000.0;
    const chartHeight = 150.0;

    return SizedBox(
      height: chartHeight + 42,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Y-Axis Labels
          SizedBox(
            width: 32,
            height: chartHeight,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('₹3K', style: TextStyle(fontSize: 8.5, color: Color(0xFF9CA3AF), fontWeight: FontWeight.bold)),
                Text('₹2.5K', style: TextStyle(fontSize: 8.5, color: Color(0xFF9CA3AF), fontWeight: FontWeight.bold)),
                Text('₹2K', style: TextStyle(fontSize: 8.5, color: Color(0xFF9CA3AF), fontWeight: FontWeight.bold)),
                Text('₹1.5K', style: TextStyle(fontSize: 8.5, color: Color(0xFF9CA3AF), fontWeight: FontWeight.bold)),
                Text('₹1K', style: TextStyle(fontSize: 8.5, color: Color(0xFF9CA3AF), fontWeight: FontWeight.bold)),
                Text('₹500', style: TextStyle(fontSize: 8.5, color: Color(0xFF9CA3AF), fontWeight: FontWeight.bold)),
                Text('0', style: TextStyle(fontSize: 8.5, color: Color(0xFF9CA3AF), fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(width: 4),

          // 7 Bar Columns
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: days.map((data) {
                final val = data['val'] as double;
                final barHeight = (val / maxChartValue) * (chartHeight - 20);

                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      data['label'] as String,
                      style: const TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      width: 22,
                      height: barHeight,
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(5)),
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFF0D5341),
                            Color(0xFF34D399),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      data['day'] as String,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF4B5563),
                      ),
                    ),
                    Text(
                      data['date'] as String,
                      style: const TextStyle(
                        fontSize: 8.5,
                        color: Color(0xFF9CA3AF),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentTransactionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent Transactions',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            InkWell(
              onTap: () {},
              borderRadius: BorderRadius.circular(6),
              child: Row(
                children: const [
                  Text(
                    'View All',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0D5341),
                    ),
                  ),
                  SizedBox(width: 2),
                  Icon(Icons.chevron_right, size: 16, color: Color(0xFF0D5341)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ..._transactions.map((tx) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _buildTransactionTile(tx),
            )),
      ],
    );
  }

  Widget _buildTransactionTile(EarningsTransaction tx) {
    final isCredit = tx.type == TransactionType.credit;

    return InkWell(
      onTap: () => _showTransactionDetails(tx),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5E7EB)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.015),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isCredit ? const Color(0xFFE8F5F1) : const Color(0xFFFEF3C7),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isCredit ? Icons.work_outline_rounded : Icons.account_balance_rounded,
                color: isCredit ? const Color(0xFF0D5341) : const Color(0xFFD97706),
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tx.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tx.timestamp,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _formatCurrency(tx.amount),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: isCredit ? AppColors.textPrimary : const Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tx.status,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isCredit ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, size: 18, color: Color(0xFF9CA3AF)),
          ],
        ),
      ),
    );
  }

  Widget _buildNextPayoutCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCFCE7)),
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
              Icons.event_available_rounded,
              color: Color(0xFF10B981),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Next Payout',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Payout will be processed on\n20 May 2026',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: Color(0xFF6B7280),
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: const [
              Text(
                'Estimated Amount',
                style: TextStyle(
                  fontSize: 10,
                  color: Color(0xFF6B7280),
                ),
              ),
              SizedBox(height: 2),
              Text(
                '₹2,450.00',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0D5341),
                ),
              ),
            ],
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right,
            size: 18,
            color: Color(0xFF10B981),
          ),
        ],
      ),
    );
  }
}

class _ChartMetricItem extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _ChartMetricItem({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            color: Color(0xFF6B7280),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

