import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/utility_app_bar.dart';
import '../../domain/entities/service_area_models.dart';
import '../../providers/notification_provider.dart';
import '../../providers/service_area_provider.dart';
import '../notifications/notifications_screen.dart';
import 'widgets/coverage_category_card.dart';
import 'widgets/service_area_map_card.dart';

class ServiceAreaScreen extends ConsumerStatefulWidget {
  const ServiceAreaScreen({super.key});

  @override
  ConsumerState<ServiceAreaScreen> createState() => _ServiceAreaScreenState();
}

class _ServiceAreaScreenState extends ConsumerState<ServiceAreaScreen> {
  bool _isCityExpanded = false;

  void _showExpandAreaDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Expand Operational Area',
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2A2720),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Suggest a neighborhood, town, or transit hub where you would like OBCrew to expand dispatch coverage:',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 11,
                color: Color(0xFF78857F),
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              decoration: AppColors.formCardDecoration(radius: 10),
              child: TextField(
                controller: controller,
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 14,
                  color: Color(0xFF263431),
                ),
                decoration: const InputDecoration(
                  hintText: 'e.g. Sarjapur Road, Bangalore',
                  hintStyle: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 12,
                    color: Color(0xFF78857F),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                color: Color(0xFF78857F),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              final loc = controller.text.trim();
              if (loc.isNotEmpty) {
                ref
                    .read(serviceAreaProvider.notifier)
                    .requestExpansion(locationName: loc);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Expansion request for "$loc" received!'),
                    backgroundColor: const Color(0xFF2A2720),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD5E24A),
              foregroundColor: const Color(0xFF2A2720),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Submit',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(serviceAreaProvider);
    final unreadCount = ref.watch(unreadNotificationCountProvider);
    final details = state.details;
    final city = state.selectedCity ??
        const ServiceCity(
          id: 'blr',
          name: 'Bangalore',
          state: 'Karnataka',
          isActive: true,
          latitude: 12.9716,
          longitude: 77.5946,
        );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: UtilityAppBar(
        title: 'Service Area',
        actions: [
          NeumorphicCircleButton(
            icon: Icons.notifications_none_rounded,
            badgeCount: unreadCount,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NotificationsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── 1. Inline Expandable City Selector Card ─────────────────────
            Container(
              decoration: AppColors.neumorphicDecoration(radius: 12),
              child: AnimatedSize(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () =>
                          setState(() => _isCityExpanded = !_isCityExpanded),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              color: Color(0xFF2A2720),
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                city.displayName,
                                style: const TextStyle(
                                  fontFamily: 'HelveticaNeue',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF2A2720),
                                ),
                              ),
                            ),
                            AnimatedRotation(
                              turns: _isCityExpanded ? 0.5 : 0.0,
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutCubic,
                              child: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: Color(0xFF78857F),
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_isCityExpanded)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: state.supportedCities.map((c) {
                            final isSelected = c.id == city.id;
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: InkWell(
                                onTap: () {
                                  ref
                                      .read(serviceAreaProvider.notifier)
                                      .selectCity(c.id);
                                  setState(() => _isCityExpanded = false);
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: isSelected
                                      ? AppColors.formCardDecoration(
                                          radius: 10,
                                          borderColor: AppColors.brandContrast,
                                          borderWidth: 1.3,
                                        )
                                      : AppColors.formCardDecoration(radius: 10),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          c.displayName,
                                          style: TextStyle(
                                            fontFamily: 'HelveticaNeue',
                                            fontSize: 12.5,
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                      if (isSelected)
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          size: 18,
                                          color: AppColors.brandContrast,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ── 2. Prominent Interactive Service Area Map Card ──────────────
            ServiceAreaMapCard(city: city),
            const SizedBox(height: 16),

            // ── 3. Currently Active in Your Area Status Card ─────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0x38839D92),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFBBE5D8),
                  width: 1.1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: Color(0xFF2A2720),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.star_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          details?.activeStatusTitle ??
                              'Currently Active in Your Area',
                          style: const TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF2A2720),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          details?.activeStatusSubtitle ??
                              'You can accept trips in this region.',
                          style: const TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 10,
                            color: Color(0xFF78857F),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // ── 4. "Service Coverage" Section Title ─────────────────────────
            const Text(
              'Service Coverage',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2A2720),
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 12),

            // ── 5. Five Category Cards Row ──────────────────────────────────
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: (details?.categories ??
                        const [
                          CoverageCategoryItem(
                            id: 'city',
                            label: 'City Area',
                            icon: Icons.directions_car_filled_rounded,
                          ),
                          CoverageCategoryItem(
                            id: 'airport',
                            label: 'Airport Zones',
                            icon: Icons.share_location_rounded,
                          ),
                          CoverageCategoryItem(
                            id: 'malls',
                            label: 'Shopping malls',
                            icon: Icons.signal_cellular_alt_rounded,
                          ),
                          CoverageCategoryItem(
                            id: 'hospitals',
                            label: 'Hospitals',
                            icon: Icons.card_giftcard_rounded,
                          ),
                          CoverageCategoryItem(
                            id: 'railway',
                            label: 'Railway Stations',
                            icon: Icons.headset_mic_rounded,
                          ),
                        ])
                    .map(
                      (cat) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: CoverageCategoryCard(category: cat),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 20),

            // ── 6. Two "Coverage Hours" Cards ───────────────────────────────
            ...(details?.coverageHours ??
                    const [
                      CoverageHoursSlot(
                        id: 'h1',
                        title: 'Coverage Hours',
                        timeRange: '8:00 AM - 11:00 AM',
                      ),
                      CoverageHoursSlot(
                        id: 'h2',
                        title: 'Coverage Hours',
                        timeRange: '5:00 PM - 11:00 PM',
                      ),
                    ])
                .map(
              (slot) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: AppColors.frostedDecoration(radius: 12),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: AppColors.flatIconBadgeDecoration(),
                      child: const Icon(
                        Icons.work_outline_rounded,
                        color: Color(0xFF2A2720),
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            slot.title,
                            style: const TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2A2720),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            slot.formattedDisplay,
                            style: const TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 10,
                              color: Color(0xFF78857F),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            // ── 7. "Expand your area" Action Card ───────────────────────────
            InkWell(
              onTap: () => _showExpandAreaDialog(context, ref),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4FBF8),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFD3EFE5),
                    width: 1.1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: Color(0x38839D92),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.headset_mic_rounded,
                        color: Color(0xFF2A2720),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Expand your area',
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2A2720),
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Help us grow in more locations.',
                            style: TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 10,
                              color: Color(0xFF78857F),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF2A2720),
                      size: 24,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }
}
