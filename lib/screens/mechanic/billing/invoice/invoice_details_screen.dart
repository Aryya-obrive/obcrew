import 'package:flutter/material.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../../data/services/receipt_service.dart';
import '../../../../domain/entities/billing/billed_item.dart';
import '../../../../domain/entities/billing/invoice_model.dart';

class InvoiceDetailsScreen extends StatelessWidget {
  final InvoiceModel invoice;

  const InvoiceDetailsScreen({
    super.key,
    required this.invoice,
  });

  @override
  Widget build(BuildContext context) {
    final customer = invoice.customer;
    final vehicle = invoice.vehicle;

    return Scaffold(
      backgroundColor: const Color(0xFFD0DDD4),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: const Color(0xFF2A2720),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Invoice',
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2A2720),
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Card 1: Customer Details ──────────────────────────────────
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Customer Details',
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2A2720),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: const Color(0xFFB9F1DC),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            invoice.invoiceNumber,
                            style: const TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF263431),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Customer Row
                    Row(
                      children: [
                        UserAvatar(
                          size: 44,
                          name: customer.name,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                customer.name,
                                style: const TextStyle(
                                  fontFamily: 'HelveticaNeue',
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF2A2720),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                customer.phoneNumber,
                                style: const TextStyle(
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
                                  fontFamily: 'HelveticaNeue',
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF2A2720),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${vehicle.brand ?? 'Maruti Suzuki'} ${vehicle.model ?? 'Baleno'} - ${vehicle.year ?? '2022'} - ${vehicle.fuelType ?? 'Petrol'}',
                                style: const TextStyle(
                                  fontFamily: 'HelveticaNeue',
                                  fontSize: 10,
                                  color: Color(0xFF78857F),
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

              // ── Card 2: Mechanic Details ──────────────────────────────────
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Mechanic Details',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        UserAvatar(
                          size: 44,
                          name: invoice.mechanicName,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                invoice.mechanicName,
                                style: const TextStyle(
                                  fontFamily: 'HelveticaNeue',
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF2A2720),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                invoice.mechanicPhone,
                                style: const TextStyle(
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
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // ── Card 3: Bill Items ────────────────────────────────────────
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Bill Items',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Services
                    Text(
                      'Services (${invoice.services.length})',
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...invoice.services.asMap().entries.map((entry) {
                      final idx = entry.key + 1;
                      final it = entry.value;
                      return _buildLineItemRow(idx, it);
                    }),

                    const Divider(height: 22, color: Color(0x38839D92)),

                    // Parts
                    Text(
                      'Parts (${invoice.parts.length})',
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...invoice.parts.asMap().entries.map((entry) {
                      final idx = entry.key + 1;
                      final it = entry.value;
                      return _buildLineItemRow(idx, it);
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // ── Card 4: Price Summary ─────────────────────────────────────
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Price Summary',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildSummaryRow(
                      label: 'Subtotal',
                      amount: invoice.formattedSubtotal,
                    ),
                    const SizedBox(height: 6),
                    _buildSummaryRow(
                      label: 'Discount',
                      amount: invoice.formattedDiscount,
                      valueColor: const Color(0xFF23865A),
                    ),
                    const SizedBox(height: 6),
                    _buildSummaryRow(
                      label: 'GST (18%)',
                      amount: invoice.formattedGst,
                    ),
                    const Divider(height: 18, color: Color(0x38839D92)),
                    _buildSummaryRow(
                      label: 'Total Amount',
                      amount: invoice.formattedTotal,
                      isBold: true,
                      valueColor: const Color(0xFF2A2720),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // ── Card 5: Payment Method ────────────────────────────────────
              _buildCard(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Payment Method',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                    Text(
                      invoice.paymentMethod.label,
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // ── Bottom Action Buttons: Download & Share ───────────────────
              Builder(
                builder: (_) {
                  final receiptData = ReceiptData(
                    title: 'MECHANIC SERVICE INVOICE',
                    referenceId: invoice.invoiceNumber,
                    rows: [
                      ReceiptRow(label: 'Invoice No.', value: invoice.invoiceNumber),
                      ReceiptRow(label: 'Mechanic', value: invoice.mechanicName),
                      ReceiptRow(label: 'Customer', value: customer.name),
                      ReceiptRow(
                        label: 'Vehicle',
                        value: '${vehicle.brand ?? ''} ${vehicle.model ?? ''} (${vehicle.vehicleNumber})'.trim(),
                      ),
                      ReceiptRow(label: 'Services', value: '${invoice.services.length} item(s)'),
                      ReceiptRow(label: 'Parts', value: '${invoice.parts.length} item(s)'),
                      ReceiptRow(label: 'Subtotal', value: invoice.formattedSubtotal),
                      ReceiptRow(label: 'Discount', value: invoice.formattedDiscount),
                      ReceiptRow(label: 'GST', value: invoice.formattedGst),
                      ReceiptRow(label: 'Payment Mode', value: invoice.paymentMethod.label),
                    ],
                    totalLabel: 'Total Bill',
                    totalValue: invoice.formattedTotal,
                    shareText:
                        'OBCREW Service Invoice\nInvoice: ${invoice.invoiceNumber}\nCustomer: ${customer.name}\nTotal: ${invoice.formattedTotal}',
                  );
                  return Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => ReceiptService.downloadReceipt(
                            context,
                            receiptData,
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: const BorderSide(color: Color(0xFF2A2720), width: 1.2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Download',
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2A2720),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => ReceiptService.shareReceipt(
                            context,
                            receiptData,
                          ),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            backgroundColor: const Color(0xFFD5E24A),
                            foregroundColor: const Color(0xFF2A2720),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Share',
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2A2720),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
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
        border: Border.all(color: const Color(0x38839D92), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.03),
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
                fontFamily: 'HelveticaNeue',
                fontSize: 10.5,
                color: Color(0xFF263431),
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
                fontFamily: 'HelveticaNeue',
                fontSize: 10,
                color: Color(0xFF78857F),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              '₹ ${item.grossTotal.toStringAsFixed(2)}',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF263431),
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
            color: isBold ? const Color(0xFF2A2720) : const Color(0xFF78857F),
          ),
        ),
        Text(
          amount,
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: isBold ? 13.5 : 10.5,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
            color: valueColor ?? (isBold ? const Color(0xFF2A2720) : const Color(0xFF2A2720)),
          ),
        ),
      ],
    );
  }
}
