import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../providers/help_center_provider.dart';

void showContactSupportModal(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return const _ContactSupportModalContent();
    },
  );
}

class _ContactSupportModalContent extends ConsumerStatefulWidget {
  const _ContactSupportModalContent();

  @override
  ConsumerState<_ContactSupportModalContent> createState() =>
      _ContactSupportModalContentState();
}

class _ContactSupportModalContentState
    extends ConsumerState<_ContactSupportModalContent> {
  bool _isTicketFormOpen = false;
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  String _selectedCategory = 'Trip & Earnings';

  final List<String> _categories = const [
    'Trip & Earnings',
    'Jobs & Billing',
    'Service Area & Map',
    'Incentives & Payouts',
    'Account & Verification',
    'Technical App Bug',
  ];

  @override
  void dispose() {
    _subjectController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _makeCall(String phoneNumber) async {
    final uri = Uri.parse('tel:$phoneNumber');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      await Clipboard.setData(ClipboardData(text: phoneNumber));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Helpline number $phoneNumber copied to clipboard!'),
            backgroundColor: const Color(0xFF1A817F),
          ),
        );
      }
    }
  }

  Future<void> _openWhatsApp(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
    final uri = Uri.parse(
      'https://wa.me/$cleanPhone?text=${Uri.encodeComponent('Hello OBCrew Support Desk, I need assistance with my partner account.')}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      await Clipboard.setData(ClipboardData(text: phone));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Opening WhatsApp Desk or copied support contact.'),
            backgroundColor: Color(0xFF1A817F),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(helpCenterProvider);
    final notifier = ref.read(helpCenterProvider.notifier);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      padding: EdgeInsets.fromLTRB(
        22,
        16,
        22,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Color(0x201A817F),
            blurRadius: 20,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2EFEA),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Title Row
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6F5F1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.support_agent_rounded,
                      color: Color(0xFF1A817F),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'OBCrew Support Desk',
                          style: TextStyle(
                            fontFamily: 'Microgramma',
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF1A817F),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Dedicated assistance for drivers & mechanics',
                          style: TextStyle(
                            fontFamily: 'Michroma',
                            fontSize: 9.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Color(0xFF94A3B8),
                      size: 22,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (!_isTicketFormOpen) ...[
                // Channel 1: Phone
                _buildChannelTile(
                  icon: Icons.phone_in_talk_rounded,
                  title: 'Call Partner Helpline',
                  subtitle: '+91 1800 202 8899 (Toll-Free • 24/7)',
                  badge: 'Instant',
                  onTap: () => _makeCall('18002028899'),
                ),
                const SizedBox(height: 12),

                // Channel 2: WhatsApp
                _buildChannelTile(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: 'WhatsApp Partner Desk',
                  subtitle: '+91 98765 43210 • Replies in <2 mins',
                  badge: 'Fast',
                  onTap: () => _openWhatsApp('+919876543210'),
                ),
                const SizedBox(height: 12),

                // Channel 3: Raise Ticket / Callback Form
                _buildChannelTile(
                  icon: Icons.confirmation_number_outlined,
                  title: 'Submit Ticket / Request Callback',
                  subtitle: 'Report specific issues with screenshots',
                  badge: 'Trackable',
                  onTap: () {
                    setState(() {
                      _isTicketFormOpen = true;
                    });
                  },
                ),
              ] else ...[
                // In-App Support Ticket Form
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded, size: 20),
                      color: const Color(0xFF1A817F),
                      onPressed: () {
                        setState(() {
                          _isTicketFormOpen = false;
                        });
                      },
                    ),
                    const Text(
                      'Raise Support Ticket',
                      style: TextStyle(
                        fontFamily: 'Microgramma',
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1A817F),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Category Dropdown
                const Text(
                  'Select Issue Category',
                  style: TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A817F),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2EFEA)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedCategory,
                      isExpanded: true,
                      style: const TextStyle(
                        fontFamily: 'Michroma',
                        fontSize: 10.5,
                        color: Color(0xFF1A817F),
                      ),
                      items: _categories.map((c) {
                        return DropdownMenuItem(
                          value: c,
                          child: Text(c),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedCategory = val;
                          });
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Subject Field
                const Text(
                  'Subject',
                  style: TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A817F),
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _subjectController,
                  style: const TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: 11,
                    color: Color(0xFF1A817F),
                  ),
                  decoration: InputDecoration(
                    hintText: 'e.g. Fare discrepancy on trip #TR-8821',
                    hintStyle: const TextStyle(
                      fontFamily: 'Michroma',
                      fontSize: 10,
                      color: Color(0xFF94A3B8),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE2EFEA)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE2EFEA)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF1A817F), width: 1.4),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Description Field
                const Text(
                  'Description',
                  style: TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A817F),
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _descController,
                  maxLines: 3,
                  style: const TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: 11,
                    color: Color(0xFF1A817F),
                  ),
                  decoration: InputDecoration(
                    hintText: 'Explain the issue in detail...',
                    hintStyle: const TextStyle(
                      fontFamily: 'Michroma',
                      fontSize: 10,
                      color: Color(0xFF94A3B8),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE2EFEA)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE2EFEA)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF1A817F), width: 1.4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Submit Button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: state.isSubmittingTicket
                        ? null
                        : () async {
                            final subject = _subjectController.text.trim();
                            final desc = _descController.text.trim();
                            if (subject.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please enter a ticket subject.'),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                              return;
                            }

                            final tktId = await notifier.submitSupportTicket(
                              category: _selectedCategory,
                              subject: subject,
                              description: desc,
                            );

                            if (!context.mounted) return;
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Ticket $tktId submitted! Our support team will call you within 2 hours.',
                                ),
                                backgroundColor: const Color(0xFF1A817F),
                                duration: const Duration(seconds: 4),
                              ),
                            );
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A817F),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: state.isSubmittingTicket
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Submit Ticket',
                            style: TextStyle(
                              fontFamily: 'Microgramma',
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.3,
                            ),
                          ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChannelTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required String badge,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2EFEA)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1A817F).withValues(alpha: 0.03),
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
                color: const Color(0xFFE6F5F1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: const Color(0xFF1A817F), size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontFamily: 'Microgramma',
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1A817F),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFB9F1DC)),
                        ),
                        child: Text(
                          badge,
                          style: const TextStyle(
                            fontFamily: 'Michroma',
                            fontSize: 7.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A817F),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: 'Michroma',
                      fontSize: 9.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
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

