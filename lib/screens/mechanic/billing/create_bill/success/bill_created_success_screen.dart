import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../domain/entities/billing/invoice_model.dart';
import '../../../../../providers/billing_provider.dart';
import '../../invoice/invoice_details_screen.dart';
import '../../mechanic_billing_screen.dart';
import '../create_bill_screen.dart';

class BillCreatedSuccessScreen extends ConsumerWidget {
  final InvoiceModel invoice;

  const BillCreatedSuccessScreen({
    super.key,
    required this.invoice,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0FDF4),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 36),

              // Title
              const Text(
                'Bill Created Successfully!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Microgramma',
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1A817F),
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 10),

              // Invoice Number
              Text(
                'Invoice ${invoice.invoiceNumber}',
                style: const TextStyle(
                  fontFamily: 'Michroma',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A817F),
                ),
              ),
              const SizedBox(height: 8),

              // Added to Job Notice
              Text(
                '${invoice.formattedTotal} has been added to this job.',
                style: const TextStyle(
                  fontFamily: 'Michroma',
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF16A34A),
                ),
              ),
              const SizedBox(height: 32),

              // ── Primary Action: View Invoice ──────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => InvoiceDetailsScreen(invoice: invoice),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1A817F),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'View Invoice',
                    style: TextStyle(
                      fontFamily: 'Microgramma',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // ── 3 Action Buttons with + Icon ──────────────────────────────
              _buildSecondaryPillButton(
                label: 'Share Invoice',
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Sharing Invoice ${invoice.invoiceNumber}...'),
                      backgroundColor: const Color(0xFF1A817F),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              _buildSecondaryPillButton(
                label: 'Download Pdf',
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Downloading Invoice ${invoice.invoiceNumber} PDF...'),
                      backgroundColor: const Color(0xFF1A817F),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              _buildSecondaryPillButton(
                label: 'Send to Customer',
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Invoice sent to ${invoice.customer.name} via SMS/WhatsApp!'),
                      backgroundColor: const Color(0xFF1A817F),
                    ),
                  );
                },
              ),
              const SizedBox(height: 36),

              // ── Next Actions Section ─────────────────────────────────────
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Next Actions',
                  style: TextStyle(
                    fontFamily: 'Microgramma',
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF1A817F),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Card 1: Start New Bill
              _buildNextActionCard(
                title: 'Start New Bill',
                onTap: () {
                  ref.read(billDraftProvider.notifier).resetDraft();
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CreateBillScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),

              // Card 2: View All Bills
              _buildNextActionCard(
                title: 'View All Bills',
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const MechanicBillingScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),

              // Card 3: Go to Home
              _buildNextActionCard(
                title: 'Go to Home',
                onTap: () {
                  ref.read(billDraftProvider.notifier).resetDraft();
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSecondaryPillButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFF99F6E4), width: 1.2),
          backgroundColor: const Color(0xFFF0FDF4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add, size: 16, color: Color(0xFF1A817F)),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Michroma',
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A817F),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNextActionCard({
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2EFEA), width: 1.1),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1A817F).withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: Color(0xFFE6F4EA),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.receipt_rounded,
                color: Color(0xFF1A817F),
                size: 18,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Microgramma',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A817F),
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF94A3B8),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

