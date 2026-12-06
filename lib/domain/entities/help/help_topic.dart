import 'package:flutter/material.dart';
import '../partner_type.dart';
import 'help_faq_item.dart';

class HelpTopic {
  final String id;
  final String title;
  final String subtitle;
  final IconData iconData;
  final List<HelpFaqItem> faqs;

  const HelpTopic({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.iconData,
    required this.faqs,
  });

  static List<HelpTopic> getTopicsForRole(PartnerType partnerType) {
    final isMechanic = partnerType == PartnerType.mechanic;

    return [
      HelpTopic(
        id: 'topic_getting_started',
        title: 'Getting Started',
        subtitle: 'Learn how to get started.',
        iconData: Icons.help_outline_rounded,
        faqs: isMechanic
            ? const [
                HelpFaqItem(
                  id: 'faq_m_gs_1',
                  topicId: 'topic_getting_started',
                  question: 'How do I accept new service requests?',
                  answer:
                      'When an owner books a car or bike service in your service area, a real-time job card will appear in your "Jobs" tab. Tap "Accept Request" to confirm bay assignment and dispatch instructions.',
                ),
                HelpFaqItem(
                  id: 'faq_m_gs_2',
                  topicId: 'topic_getting_started',
                  question: 'How does workshop check-in work?',
                  answer:
                      'When the customer vehicle arrives at your workshop or roadside spot, tap "Vehicle Received" to log inspection photos, current odometer km, and initial diagnostics.',
                ),
                HelpFaqItem(
                  id: 'faq_m_gs_3',
                  topicId: 'topic_getting_started',
                  question: 'How to create a bill for completed jobs?',
                  answer:
                      'Go to the "Billing" tab or select "Create Bill" from Quick Actions. Select vehicle details, add services and spare parts from catalog, and generate an itemized invoice for the customer.',
                ),
              ]
            : const [
                HelpFaqItem(
                  id: 'faq_d_gs_1',
                  topicId: 'topic_getting_started',
                  question: 'How do I go online and start accepting trips?',
                  answer:
                      'Toggle the "Go Online" switch on your home dashboard. Make sure GPS location and mobile data are enabled to receive pickup requests in your vicinity.',
                ),
                HelpFaqItem(
                  id: 'faq_d_gs_2',
                  topicId: 'topic_getting_started',
                  question: 'What documents are required to begin driving?',
                  answer:
                      'You need a valid Commercial Driving License, Vehicle Registration Certificate (RC), Commercial Insurance, and Fitness Certificate verified via DigiLocker or physical upload.',
                ),
                HelpFaqItem(
                  id: 'faq_d_gs_3',
                  topicId: 'topic_getting_started',
                  question: 'How do I navigate to the rider\'s pickup point?',
                  answer:
                      'Once you accept a trip, tap "Navigate" to open turn-by-turn routing directly inside OBCrew or via Google Maps.',
                ),
              ],
      ),
      HelpTopic(
        id: 'topic_earnings',
        title: isMechanic ? 'Jobs & Billing' : 'Trip & Earnings',
        subtitle: isMechanic
            ? 'FAQs about service jobs and invoices.'
            : 'FAQs about trips and payments.',
        iconData: isMechanic
            ? Icons.receipt_long_rounded
            : Icons.directions_car_rounded,
        faqs: isMechanic
            ? const [
                HelpFaqItem(
                  id: 'faq_m_earn_1',
                  topicId: 'topic_earnings',
                  question: 'When are service payouts settled?',
                  answer:
                      'Customer payments via UPI, card, or wallet are settled directly into your verified bank account within 24 hours. Cash collections are automatically tracked in your ledger.',
                ),
                HelpFaqItem(
                  id: 'faq_m_earn_2',
                  topicId: 'topic_earnings',
                  question: 'How is GST and spare parts markup handled?',
                  answer:
                      'OBCrew automatically applies standard GST (18%) on service labor and calculates OEM spare parts prices with full breakdown on the tax invoice.',
                ),
                HelpFaqItem(
                  id: 'faq_m_earn_3',
                  topicId: 'topic_earnings',
                  question: 'What if a customer disputes a billed item?',
                  answer:
                      'Customer disputes are reviewed by our partner mediation team within 4 hours. Ensure you attach before/after photos and diagnostic notes to avoid chargebacks.',
                ),
              ]
            : const [
                HelpFaqItem(
                  id: 'faq_d_earn_1',
                  topicId: 'topic_earnings',
                  question: 'How are trip fares calculated?',
                  answer:
                      'Trip fares comprise Base Fare + Per KM Rate + Time Charges + Tolls/Taxes, plus dynamic surge multipliers during peak hours.',
                ),
                HelpFaqItem(
                  id: 'faq_d_earn_2',
                  topicId: 'topic_earnings',
                  question: 'When do I receive my weekly earnings payout?',
                  answer:
                      'Earnings are automatically transferred to your registered bank account every Tuesday morning without any transfer fee.',
                ),
                HelpFaqItem(
                  id: 'faq_d_earn_3',
                  topicId: 'topic_earnings',
                  question: 'How do cash trips work?',
                  answer:
                      'Collect the exact amount shown on the trip completion screen from the rider. The platform commission is automatically deducted from your digital wallet balance.',
                ),
              ],
      ),
      HelpTopic(
        id: 'topic_service_area',
        title: 'Service Area',
        subtitle: 'Check coverage and zones.',
        iconData: Icons.location_on_rounded,
        faqs: const [
          HelpFaqItem(
            id: 'faq_sa_1',
            topicId: 'topic_service_area',
            question: 'How do I view active demand zones?',
            answer:
                'Navigate to the "Service Area" screen from your dashboard or profile to see high-demand surge bubbles, airport corridors, and low-wait zones updated in real-time.',
          ),
          HelpFaqItem(
            id: 'faq_sa_2',
            topicId: 'topic_service_area',
            question: 'Can I operate outside my home city or district?',
            answer:
                'Yes, inter-city and suburban trips or highway emergency repair requests are eligible as long as your state commercial permit and vehicle fitness are valid.',
          ),
          HelpFaqItem(
            id: 'faq_sa_3',
            topicId: 'topic_service_area',
            question: 'What if I encounter an out-of-coverage dead zone?',
            answer:
                'The OBCrew app stores trip and service telemetry offline. Once your phone reconnects to cellular data, all progress and billing will sync automatically.',
          ),
        ],
      ),
      HelpTopic(
        id: 'topic_incentives',
        title: 'Incentives',
        subtitle: 'Know about bonuses and rewards.',
        iconData: Icons.emoji_events_rounded,
        faqs: const [
          HelpFaqItem(
            id: 'faq_inc_1',
            topicId: 'topic_incentives',
            question: 'How do daily and weekly milestones work?',
            answer:
                'Complete a specified target of jobs or trips (e.g. 15 trips in a week) with a rating of 4.5+ to unlock milestone cash bonuses directly credited to your wallet.',
          ),
          HelpFaqItem(
            id: 'faq_inc_2',
            topicId: 'topic_incentives',
            question: 'How does the Refer & Earn program reward me?',
            answer:
                'Share your referral link or code. When a referred partner completes onboarding and their first 5 services or trips, you receive up to ₹1,000 bonus cash.',
          ),
          HelpFaqItem(
            id: 'faq_inc_3',
            topicId: 'topic_incentives',
            question: 'Where can I track my active tier and leaderboard rank?',
            answer:
                'Open the "Incentives" tab from the home screen to view your active progress bars, streak multipliers, and partner tier status (Silver, Gold, Platinum).',
          ),
        ],
      ),
      HelpTopic(
        id: 'topic_account',
        title: 'Account & Profile',
        subtitle: 'Manage your account.',
        iconData: Icons.person_rounded,
        faqs: const [
          HelpFaqItem(
            id: 'faq_acc_1',
            topicId: 'topic_account',
            question: 'How do I update my bank account details?',
            answer:
                'Go to Profile > Bank Account Details. Provide your updated Account Number and IFSC Code. A micro-deposit verification will confirm the account within 15 minutes.',
          ),
          HelpFaqItem(
            id: 'faq_acc_2',
            topicId: 'topic_account',
            question: 'How can I change my profile photo or registered mobile number?',
            answer:
                'Tap the camera icon on your avatar in the Profile screen to select a new camera selfie or gallery photo. For phone number updates, OTP verification on both numbers is required for security.',
          ),
          HelpFaqItem(
            id: 'faq_acc_3',
            topicId: 'topic_account',
            question: 'How do I renew expired KYC documents?',
            answer:
                'Navigate to Profile > Document Verification. Documents nearing expiry (within 30 days) will show an alert pill allowing one-tap DigiLocker sync or fresh photo upload.',
          ),
        ],
      ),
      HelpTopic(
        id: 'topic_technical',
        title: 'Technical Issues',
        subtitle: 'Fix app and technical problems.',
        iconData: Icons.settings_suggest_rounded,
        faqs: const [
          HelpFaqItem(
            id: 'faq_tech_1',
            topicId: 'topic_technical',
            question: 'My GPS location is inaccurate or not updating.',
            answer:
                '1. Check that "Precise Location" is enabled in phone settings.\n2. Turn Airplane mode ON for 5 seconds and OFF.\n3. Ensure battery saver mode is disabled for the OBCrew app.',
          ),
          HelpFaqItem(
            id: 'faq_tech_2',
            topicId: 'topic_technical',
            question: 'The app says "Network Timeout" during job updates.',
            answer:
                'Ensure mobile data is active. If in an underground parking or low-signal area, move to an open space. The app will automatically retry pending transactions.',
          ),
          HelpFaqItem(
            id: 'faq_tech_3',
            topicId: 'topic_technical',
            question: 'How do I clear app cache and ensure latest version?',
            answer:
                'Go to Android Settings > Apps > OBCrew > Storage > Clear Cache. Always keep your app updated to the latest Google Play Store release for optimal stability.',
          ),
        ],
      ),
    ];
  }
}

