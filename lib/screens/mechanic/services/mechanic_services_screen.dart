import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../domain/entities/mechanic/mechanic_service_item.dart';
import '../../../providers/mechanic_services_provider.dart';
import '../billing/create_bill/create_bill_screen.dart';
import '../common/mechanic_support_sheet.dart';
import 'widgets/service_status_stepper.dart';
import 'widgets/service_track_modal.dart';

class MechanicServicesScreen extends ConsumerWidget {
  const MechanicServicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mechanicServicesProvider);
    final notifier = ref.read(mechanicServicesProvider.notifier);

    final tabs = [
      'Active (${state.activeServices.length})',
      'Completed (${state.completedServices.length})',
      'Cancelled (${state.cancelledServices.length})',
    ];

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
          'My Service',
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
            onPressed: () => showMechanicSupportSheet(context),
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
              // ── 1. Hero Banner: "Your Vehicle Our Priority" ────────────────
              _buildHeroBanner(context),
              const SizedBox(height: 16),

              // ── 2. Filter Tabs: Active, Completed, Cancelled ───────────────
              _buildFilterTabs(state.selectedTabIndex, tabs, notifier),
              const SizedBox(height: 18),

              // ── 3. Tab Content ─────────────────────────────────────────────
              if (state.selectedTabIndex == 0) ...[
                if (state.activeServices.isEmpty)
                  _buildEmptyState('No active service requests right now.')
                else
                  ...state.activeServices.map(
                    (service) => _buildActiveServiceCard(context, service, ref),
                  ),
              ] else if (state.selectedTabIndex == 1) ...[
                if (state.completedServices.isEmpty)
                  _buildEmptyState('No completed service requests yet.')
                else
                  ...state.completedServices.map(
                    (service) => _buildPastServiceCard(context, service),
                  ),
              ] else ...[
                if (state.cancelledServices.isEmpty)
                  _buildEmptyState('No cancelled requests. Everything is running smoothly!')
                else
                  ...state.cancelledServices.map(
                    (service) => _buildPastServiceCard(context, service),
                  ),
              ],

              const SizedBox(height: 22),

              // ── 4. Quick Actions: "Need a New Service?" ────────────────────
              _buildNeedNewServiceSection(context),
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
          // Background soft circle glow
          Positioned(
            right: -20,
            bottom: -20,
            child: Container(
              width: 110,
              height: 110,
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
                            Icons.shield_rounded,
                            size: 11,
                            color: Color(0xFF2A2720),
                          ),
                          SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'GUARANTEED QUALITY',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'HelveticaNeue',
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF2A2720),
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Your Vehicle\nOur Priority',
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
                      'Book, Track and Manage your service requests seamlessly.',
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
                  child: Image.asset(
                    'assets/images/header_car_graphic.png',
                    height: 80,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF2A2720).withValues(alpha: 0.14),
                        ),
                        child: const Icon(
                          Icons.directions_car_filled_rounded,
                          color: Color(0xFF2A2720),
                          size: 40,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Filter Tabs ────────────────────────────────────────────────────────────
  Widget _buildFilterTabs(
    int selectedIndex,
    List<String> tabs,
    MechanicServicesNotifier notifier,
  ) {
    return Row(
      children: List.generate(tabs.length, (idx) {
        final isSelected = selectedIndex == idx;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: idx < tabs.length - 1 ? 8 : 0,
            ),
            child: InkWell(
              onTap: () => notifier.setTab(idx),
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF2A2720)
                      : Colors.white,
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
                child: Center(
                  child: Text(
                    tabs[idx],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 10.5,
                      fontWeight:
                          isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF78857F),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  // ── Active Service Card (Screen 1 Main Card) ───────────────────────────────
  Widget _buildActiveServiceCard(
    BuildContext context,
    MechanicServiceItem service,
    WidgetRef ref,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x38839D92), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Status Badge & Request ID
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFE99A35),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      service.status.label,
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFE99A35),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                service.id,
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF78857F),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Row 2: Service Title
          Text(
            service.title,
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 6),

          // Row 3: Vehicle details with car icon
          Row(
            children: [
              const Icon(
                Icons.directions_car_rounded,
                color: Color(0xFF2A2720),
                size: 16,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${service.vehicleName} • ${service.vehiclePlate}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF78857F),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Linear Progress Stepper: Request Received -> Service In Progress -> Ready Soon
          ServiceStatusStepper(
            currentStep: service.currentStepIndex,
            steps: service.stepTitles,
          ),
          const SizedBox(height: 16),

          // Estimated Completion Box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFB9F1DC)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.access_time_rounded,
                  color: Color(0xFF2A2720),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      text: 'Estimated Completion: ',
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 10.5,
                        color: Color(0xFF263431),
                      ),
                      children: [
                        TextSpan(
                          text: service.estimatedCompletion,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF2A2720),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Primary CTA: Track Service ->
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: () => showServiceTrackModal(context, service),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD5E24A),
                foregroundColor: const Color(0xFF2A2720),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Track Service',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Past Service Card (Completed / Cancelled) ──────────────────────────────
  Widget _buildPastServiceCard(
    BuildContext context,
    MechanicServiceItem service,
  ) {
    final isCompleted = service.status == ServiceRequestStatus.completed;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(
                  color: isCompleted
                      ? const Color(0xFFF0FDF4)
                      : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isCompleted
                        ? const Color(0xFFB9F1DC)
                        : const Color(0xFFFECACA),
                  ),
                ),
                child: Text(
                  service.status.label,
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: isCompleted
                        ? const Color(0xFF2A2720)
                        : const Color(0xFFD94B45),
                  ),
                ),
              ),
              Text(
                service.dateFormatted,
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 10,
                  color: Color(0xFF78857F),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            service.title,
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${service.vehicleName} • ${service.vehiclePlate}',
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 10.5,
              color: Color(0xFF78857F),
            ),
          ),
        ],
      ),
    );
  }

  // ── "Need a New Service?" Section ──────────────────────────────────────────
  Widget _buildNeedNewServiceSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Need a New Service?',
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2A2720),
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 12),

        // Action Card 1: Book a Service
        _buildActionCard(
          icon: Icons.build_circle_outlined,
          title: 'Book a Service',
          subtitle: 'Schedule your next service in just a few taps.',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CreateBillScreen()),
            );
          },
        ),
        const SizedBox(height: 10),

        // Action Card 2: Need Help?
        _buildActionCard(
          icon: Icons.headset_mic_outlined,
          title: 'Need Help?',
          subtitle: 'Chat with our support team.',
          onTap: () => showMechanicSupportSheet(context),
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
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
              child: Icon(
                icon,
                color: const Color(0xFF2A2720),
                size: 22,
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
              Icons.chevron_right_rounded,
              color: Color(0xFF78857F),
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x38839D92)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0x38839D92),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.inbox_rounded,
              color: Color(0xFF2A2720),
              size: 28,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 11,
              color: Color(0xFF78857F),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
