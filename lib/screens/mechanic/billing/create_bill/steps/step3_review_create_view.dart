import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/widgets/user_avatar.dart';
import '../../../../../domain/entities/billing/billed_item.dart';
import '../../../../../domain/entities/billing/payment_method.dart';
import '../../../../../providers/billing_provider.dart';
import '../success/bill_created_success_screen.dart';

class Step3ReviewCreateView extends ConsumerWidget {
  final VoidCallback onEditStep1;
  final VoidCallback onEditStep2;
  final VoidCallback onCreateNewBill;

  const Step3ReviewCreateView({
    super.key,
    required this.onEditStep1,
    required this.onEditStep2,
    required this.onCreateNewBill,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(billDraftProvider);
    final customer = draft.customer;
    final vehicle = draft.vehicle;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Card 1: Customer & Vehicle Details ──────────────────────────
          _buildCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Customer & Vehicle details',
                        style: TextStyle(
                          fontFamily: 'Microgramma',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1A817F),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: Color(0xFF1A817F),
                      ),
                      onPressed: onEditStep1,
                      visualDensity: VisualDensity.compact,
                      splashRadius: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Customer Row
                Row(
                  children: [
                    UserAvatar(
                      size: 44,
                      name: customer?.name ?? 'Nikhil Pathak',
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customer?.name ?? 'Nikhil Pathak',
                            style: const TextStyle(
                              fontFamily: 'Microgramma',
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A817F),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            customer?.phoneNumber ?? '+91 76006 20506',
                            style: const TextStyle(
                              fontFamily: 'Michroma',
                              fontSize: 9.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Vehicle Row
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 34,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        image: const DecorationImage(
                          image: AssetImage('assets/images/header_car_graphic.png'),
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            vehicle.vehicleNumber.isNotEmpty
                                ? vehicle.vehicleNumber
                                : 'MH 12 AB 1234',
                            style: const TextStyle(
                              fontFamily: 'Microgramma',
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1A817F),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${vehicle.brand ?? 'Maruti Suzuki'} ${vehicle.model ?? 'Baleno'} - ${vehicle.year ?? '2022'} - ${vehicle.fuelType ?? 'Petrol'}',
                            style: const TextStyle(
                              fontFamily: 'Michroma',
                              fontSize: 9,
                              color: Color(0xFF64748B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ── Card 2: Bill Items ──────────────────────────────────────────
          _buildCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Bill Items',
                        style: TextStyle(
                          fontFamily: 'Microgramma',
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1A817F),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: Color(0xFF1A817F),
                      ),
                      onPressed: onEditStep2,
                      visualDensity: VisualDensity.compact,
                      splashRadius: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Services List
                Text(
                  'Services (${draft.selectedServices.length})',
                  style: const TextStyle(
                    fontFamily: 'Microgramma',
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A817F),
                  ),
                ),
                const SizedBox(height: 8),
                if (draft.selectedServices.isEmpty)
                  const Text(
                    'No services selected',
                    style: TextStyle(
                      fontFamily: 'Michroma',
                      fontSize: 9.5,
                      color: Color(0xFF94A3B8),
                    ),
                  )
                else
                  ...draft.selectedServices.asMap().entries.map((entry) {
                    final idx = entry.key + 1;
                    final it = entry.value;
                    return _buildLineItemRow(idx, it);
                  }),

                const Divider(height: 22, color: Color(0xFFF1F5F9)),

                // Parts List
                Text(
                  'Parts (${draft.selectedParts.length})',
                  style: const TextStyle(
                    fontFamily: 'Microgramma',
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A817F),
                  ),
                ),
                const SizedBox(height: 8),
                if (draft.selectedParts.isEmpty)
                  const Text(
                    'No parts selected',
                    style: TextStyle(
                      fontFamily: 'Michroma',
                      fontSize: 9.5,
                      color: Color(0xFF94A3B8),
                    ),
                  )
                else
                  ...draft.selectedParts.asMap().entries.map((entry) {
                    final idx = entry.key + 1;
                    final it = entry.value;
                    return _buildLineItemRow(idx, it);
                  }),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ── Card 3: Price Summary ───────────────────────────────────────
          _buildCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Price Summary',
                  style: TextStyle(
                    fontFamily: 'Microgramma',
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1A817F),
                  ),
                ),
                const SizedBox(height: 12),
                _buildSummaryRow(
                  label: 'Subtotal',
                  amount: draft.formattedSubtotal,
                ),
                const SizedBox(height: 6),
                _buildSummaryRow(
                  label: 'Discount',
                  amount: draft.formattedDiscount,
                  valueColor: const Color(0xFF16A34A),
                ),
                const SizedBox(height: 6),
                _buildSummaryRow(
                  label: 'GST (18%)',
                  amount: draft.formattedGst,
                ),
                const Divider(height: 18, color: Color(0xFFF1F5F9)),
                _buildSummaryRow(
                  label: 'Total Amount',
                  amount: draft.formattedGrandTotal,
                  isBold: true,
                  valueColor: const Color(0xFF1A817F),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // ── Section 4: Payment Method ───────────────────────────────────
          const Text(
            'Payment Method',
            style: TextStyle(
              fontFamily: 'Microgramma',
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1A817F),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: PaymentMethod.values.map((method) {
              final isSelected = draft.paymentMethod == method;
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: GestureDetector(
                  onTap: () => ref
                      .read(billDraftProvider.notifier)
                      .setPaymentMethod(method),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF1A817F)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          method.icon,
                          size: 16,
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF1A817F),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          method.label,
                          style: TextStyle(
                            fontFamily: 'Microgramma',
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFF1A817F),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 28),

          // ── Bottom Action Buttons ────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onCreateNewBill,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Color(0xFF1A817F), width: 1.2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Create New Bill',
                    style: TextStyle(
                      fontFamily: 'Microgramma',
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A817F),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () async {
                    final invoice = await ref
                        .read(billDraftProvider.notifier)
                        .submitBill();
                    if (context.mounted) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              BillCreatedSuccessScreen(invoice: invoice),
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: const Color(0xFF1A817F),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Pay',
                    style: TextStyle(
                      fontFamily: 'Microgramma',
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2EFEA), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A817F).withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildLineItemRow(int index, BilledItem item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: Text(
              '$index. ${item.name}',
              style: const TextStyle(
                fontFamily: 'Michroma',
                fontSize: 9.5,
                color: Color(0xFF1A817F),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              '${item.quantity} x ${item.unitPrice.toInt()}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Michroma',
                fontSize: 9,
                color: Color(0xFF64748B),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              '₹ ${item.grossTotal.toStringAsFixed(2)}',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontFamily: 'Microgramma',
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A817F),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow({
    required String label,
    required String amount,
    bool isBold = false,
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: isBold ? 'Microgramma' : 'Michroma',
            fontSize: isBold ? 11.5 : 9.5,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w500,
            color: isBold ? const Color(0xFF1A817F) : const Color(0xFF64748B),
          ),
        ),
        Text(
          amount,
          style: TextStyle(
            fontFamily: 'Microgramma',
            fontSize: isBold ? 13.5 : 10.5,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
            color: valueColor ?? (isBold ? const Color(0xFF1A817F) : const Color(0xFF1A817F)),
          ),
        ),
      ],
    );
  }
}
