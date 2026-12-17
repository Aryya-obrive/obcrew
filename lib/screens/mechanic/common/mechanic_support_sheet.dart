import 'package:flutter/material.dart';
import 'package:obcrew_app/core/widgets/liquid_glass_bottom_sheet.dart';
import '../../help/help_center_screen.dart';
import '../../../domain/entities/partner_type.dart';

void showMechanicSupportSheet(BuildContext context, {String title = 'OBCrew Support Desk'}) {
  showLiquidGlassBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Color(0x1A2A2720),
              blurRadius: 16,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0x38839D92),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0x38839D92),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.support_agent_rounded,
                      color: Color(0xFF2A2720),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF2A2720),
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          '24/7 dedicated partner assistance',
                          style: TextStyle(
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
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFD0DDD4),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0x38839D92)),
                ),
                child: Column(
                  children: [
                    _buildSupportOption(
                      icon: Icons.phone_in_talk_rounded,
                      title: 'Direct Helpline',
                      subtitle: '+91 1800 202 8899 (Toll-Free)',
                      onTap: () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Dialing OBCrew Partner Helpline...'),
                            backgroundColor: Color(0xFF2A2720),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 20, color: Color(0x38839D92)),
                    _buildSupportOption(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'Instant WhatsApp Desk',
                      subtitle: 'Active now • Typical reply under 2 mins',
                      onTap: () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Connecting to OBCrew WhatsApp Support...'),
                            backgroundColor: Color(0xFF2A2720),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 20, color: Color(0x38839D92)),
                    _buildSupportOption(
                      icon: Icons.help_outline_rounded,
                      title: 'Browse Help Center & FAQs',
                      subtitle: 'Find answers, guides and technical support',
                      onTap: () {
                        Navigator.pop(ctx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HelpCenterScreen(
                              partnerType: PartnerType.mechanic,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF2A2720),
                    side: const BorderSide(color: Color(0xFF2A2720), width: 1.2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Close',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

Widget _buildSupportOption({
  required IconData icon,
  required String title,
  required String subtitle,
  required VoidCallback onTap,
}) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF2A2720), size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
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
            Icons.arrow_forward_ios_rounded,
            size: 14,
            color: Color(0xFF78857F),
          ),
        ],
      ),
    ),
  );
}

