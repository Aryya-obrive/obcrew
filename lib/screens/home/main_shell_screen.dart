import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/location_permission_helper.dart';
import '../../core/widgets/liquid_glass_bottom_sheet.dart';
import '../../core/widgets/obcrew_bottom_nav.dart';
import '../../data/services/job_alert_sound_service.dart';
import '../../domain/entities/booking_models.dart';
import '../../domain/entities/partner_type.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../providers/duty_provider.dart';
import '../../providers/socket_provider.dart';
import '../../providers/start_job_banner_provider.dart';
import '../earnings/earnings_tab_screen.dart';
import '../jobs/jobs_screen.dart';
import '../jobs/widgets/incoming_job_offer_dialog.dart';
import '../mechanic/billing/mechanic_billing_screen.dart';
import '../mechanic/home/mechanic_home_screen.dart';
import '../mechanic/jobs/mechanic_jobs_screen.dart';
import '../my_trips/my_trips_screen.dart';
import '../onboarding_kyc/choose_partner_type_screen.dart';
import '../onboarding_kyc/verification_in_progress_screen.dart';
import '../onboarding_kyc/verify_documents_screen.dart';
import '../profile/profile_tab_screen.dart';
import 'home_screen.dart';

class MainShellScreen extends ConsumerStatefulWidget {
  final PartnerType partnerType;
  final String partnerName;
  final int initialIndex;

  const MainShellScreen({
    super.key,
    this.partnerType = PartnerType.driver,
    this.partnerName = 'Nikhil',
    this.initialIndex = 0,
  });

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen>
    with WidgetsBindingObserver {
  late int _currentIndex;
  String? _lastPopupBookingId;

  void _showIncomingJobPopup(BookingItem booking) {
    if (_lastPopupBookingId == booking.id || !mounted) return;
    _lastPopupBookingId = booking.id;
    final shellRoute = ModalRoute.of(context);
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Incoming Job Offer',
      barrierColor: Colors.black.withValues(alpha: 0.50),
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (ctx, _, _) => IncomingJobOfferDialog(
        booking: booking,
        onViewMap: () {
          if (!mounted) return;
          if (shellRoute != null && !shellRoute.isCurrent) {
            Navigator.of(context)
                .popUntil((route) => route == shellRoute || route.isFirst);
          }
          setState(() => _currentIndex = 1);
        },
        onAccepted: () {
          if (!mounted) return;
          if (shellRoute != null && !shellRoute.isCurrent) {
            Navigator.of(context)
                .popUntil((route) => route == shellRoute || route.isFirst);
          }
          setState(() => _currentIndex = 1);
        },
      ),
      transitionBuilder: (ctx, anim, _, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutBack,
        );
        return FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.14),
              end: Offset.zero,
            ).animate(curved),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
              child: child,
            ),
          ),
        );
      },
    ).whenComplete(() {
      JobAlertSoundService.stop();
      if (_lastPopupBookingId == booking.id) {
        _lastPopupBookingId = null;
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_initializeFreshSessionConnectivity());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(ref.read(crewSocketCoordinatorProvider.notifier).onAppResumed());
    }
  }

  Future<void> _initializeFreshSessionConnectivity() async {
    if (!mounted) return;

    // Defense-in-depth KYC gate: wait for session restore if still initializing,
    // then verify any authenticated session belongs to an approved/verified crew profile.
    var authState = ref.read(authNotifierProvider);
    if (authState.status == AuthStatus.initial ||
        authState.status == AuthStatus.loading) {
      authState =
          await ref.read(authNotifierProvider.notifier).restoreSession();
      if (!mounted) return;
    }
    final authUser = authState.user;
    if (authUser != null) {
      final liveCrew =
          await ref.read(authNotifierProvider.notifier).getCrewProfile();
      if (!mounted) return;
      final effectiveUser = liveCrew ?? authUser;
      final kycUpper = effectiveUser.kycStatus.trim().toUpperCase();
      if (!effectiveUser.isKycVerified) {
        final effectiveType = effectiveUser.isMechanic
            ? PartnerType.mechanic
            : PartnerType.driver;
        final partnerName = effectiveUser.fullName.trim().isNotEmpty
            ? effectiveUser.fullName.trim()
            : widget.partnerName;
        final Widget redirectScreen;
        if (kycUpper == 'PENDING' ||
            kycUpper == 'UNDER_REVIEW' ||
            kycUpper == 'IN_PROGRESS') {
          redirectScreen = VerificationInProgressScreen(
            partnerType: effectiveType,
            partnerName: partnerName,
          );
        } else if (kycUpper == 'DOCUMENTS_PENDING' ||
            kycUpper == 'REJECTED' ||
            kycUpper == 'ACTION_REQUIRED') {
          redirectScreen = VerifyDocumentsScreen(
            partnerType: effectiveType,
            partnerName: partnerName,
          );
        } else {
          redirectScreen = const ChoosePartnerTypeScreen();
        }
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => redirectScreen),
          (route) => false,
        );
        return;
      }
    }

    // Serialize Location and Notification OS permission dialogs so Android 13+
    // never suppresses one due to concurrent requests on fresh login/reinstall.
    await LocationPermissionHelper.ensureLocationReady(
      context,
      ref,
      showDialogOnDenied: false,
    );
    if (!mounted) return;
    await ref
        .read(crewSocketCoordinatorProvider.notifier)
        .syncPushNotifications(requestPermissions: true);
    if (!mounted) return;

    await ref.read(dutyStateProvider.notifier).fetchDutyStatus();
    if (!mounted) return;
    unawaited(ref.read(myBookingsProvider.notifier).refresh());

    final activeNotifier = ref.read(activeBookingProvider.notifier);
    final current = ref.read(activeBookingProvider).booking;
    final isTopRoute = ModalRoute.of(context)?.isCurrent ?? true;
    final isViewingJobsTabDirectly = _currentIndex == 1 && isTopRoute;

    if (current != null &&
        (current.status == BookingStatus.accepted ||
            current.status == BookingStatus.arrived ||
            current.status == BookingStatus.inProgress) &&
        _currentIndex == 0) {
      setState(() => _currentIndex = 1);
    } else if (current != null &&
        current.canAccept &&
        !activeNotifier.isDeclined(current.id) &&
        !isViewingJobsTabDirectly) {
      _showIncomingJobPopup(current);
    } else if (current == null) {
      final pending = ref
          .read(myBookingsProvider)
          .pendingBookings
          .where((b) => !activeNotifier.isDeclined(b.id))
          .toList();
      if (pending.isNotEmpty) {
        activeNotifier.receiveJobOffer(pending.first);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep backend job-offer & obpark-maps GPS sockets active across all tabs.
    ref.watch(crewSocketCoordinatorProvider);

    ref.listen<int?>(shellTabJumpProvider, (previous, next) {
      if (next != null && mounted) {
        setState(() => _currentIndex = next);
        Future.microtask(() {
          if (mounted) ref.read(shellTabJumpProvider.notifier).clear();
        });
      }
    });

    ref.listen<ActiveBookingState>(activeBookingProvider, (previous, next) {
      final prevId = previous?.booking?.id;
      final nextBooking = next.booking;
      if (nextBooking == null) return;

      // If an in-flight accepted/arrived/in-progress job is restored on startup
      // (e.g. after returning from Google Maps if Android killed the app),
      // switch straight to the Jobs tab so the partner doesn't lose their trip.
      if (prevId == null &&
          (nextBooking.status == BookingStatus.accepted ||
              nextBooking.status == BookingStatus.arrived ||
              nextBooking.status == BookingStatus.inProgress) &&
          _currentIndex == 0 &&
          mounted) {
        setState(() => _currentIndex = 1);
        return;
      }

      final isTopRoute = ModalRoute.of(context)?.isCurrent ?? true;
      final isViewingJobsTabDirectly = _currentIndex == 1 && isTopRoute;
      if (nextBooking.id != prevId &&
          nextBooking.canAccept &&
          !ref.read(activeBookingProvider.notifier).isDeclined(nextBooking.id) &&
          !isViewingJobsTabDirectly &&
          mounted) {
        _showIncomingJobPopup(nextBooking);
      }
    });

    ref.listen<MyBookingsState>(myBookingsProvider, (previous, next) {
      final activeNotifier = ref.read(activeBookingProvider.notifier);
      final eligible = next.pendingBookings
          .where((b) => !activeNotifier.isDeclined(b.id))
          .toList();
      if (eligible.isEmpty) return;
      final current = ref.read(activeBookingProvider).booking;
      if (current != null && current.isActive) return;
      if (current == null || (!current.isActive && !current.canAccept)) {
        activeNotifier.receiveJobOffer(eligible.first);
      }
    });

    final isMechanic = widget.partnerType == PartnerType.mechanic;

    final screens = isMechanic ? _buildMechanicScreens() : _buildDriverScreens();

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentIndex != 0) {
          setState(() {
            _currentIndex = 0;
          });
        }
      },
      child: Scaffold(
        extendBody: true,
        body: ObcrewNavScope(
          hasBottomNav: true,
          child: _ObcrewAnimatedTabHost(
            currentIndex: _currentIndex.clamp(0, screens.length - 1),
            children: screens,
          ),
        ),
        bottomNavigationBar: ObcrewBottomNav(
          currentIndex: _currentIndex.clamp(0, screens.length - 1),
          partnerType: widget.partnerType,
          onTap: (index) {
            if (index == _currentIndex) return;
            HapticFeedback.selectionClick();
            setState(() {
              _currentIndex = index;
            });
          },
        ),
      ),
    );
  }

  // ── Driver: 5 Tabs ────────────────────────────────────────────────────────
  List<Widget> _buildDriverScreens() {
    return [
      HomeScreen(
        partnerType: PartnerType.driver,
        partnerName: widget.partnerName,
        onViewProfile: () {
          setState(() {
            _currentIndex = 4;
          });
        },
        onNavigateToTab: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
      JobsScreen(
        partnerType: widget.partnerType,
        onBack: () {
          setState(() {
            _currentIndex = 0;
          });
        },
      ),
      MyTripsScreen(
        partnerType: widget.partnerType,
        partnerName: widget.partnerName,
        onBack: () {
          setState(() {
            _currentIndex = 0;
          });
        },
      ),
      EarningsTabScreen(
        partnerType: widget.partnerType,
        onBack: () {
          setState(() {
            _currentIndex = 0;
          });
        },
      ),
      ProfileTabScreen(
        partnerType: widget.partnerType,
        partnerName: widget.partnerName,
        onBack: () {
          setState(() {
            _currentIndex = 0;
          });
        },
        onNavigateToTab: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
    ];
  }

  // ── Mechanic: 5 Tabs ──────────────────────────────────────────────────────
  List<Widget> _buildMechanicScreens() {
    return [
      MechanicHomeScreen(
        partnerName: widget.partnerName,
        onViewProfile: () {
          setState(() {
            _currentIndex = 4; // Profile is Tab 4 for Mechanic
          });
        },
        onNavigateToTab: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
      MechanicJobsScreen(
        onBack: () {
          setState(() {
            _currentIndex = 0;
          });
        },
      ),
      MechanicBillingScreen(
        onBack: () {
          setState(() {
            _currentIndex = 0;
          });
        },
      ),
      EarningsTabScreen(
        partnerType: PartnerType.mechanic,
        onBack: () {
          setState(() {
            _currentIndex = 0;
          });
        },
      ),
      ProfileTabScreen(
        partnerType: PartnerType.mechanic,
        partnerName: widget.partnerName,
        onBack: () {
          setState(() {
            _currentIndex = 0;
          });
        },
        onNavigateToTab: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
    ];
  }
}

/// Preserves scroll/provider state across all tabs while smoothly cross-fading
/// and directionally gliding when switching between tabs.
class _ObcrewAnimatedTabHost extends StatefulWidget {
  final int currentIndex;
  final List<Widget> children;

  const _ObcrewAnimatedTabHost({
    required this.currentIndex,
    required this.children,
  });

  @override
  State<_ObcrewAnimatedTabHost> createState() => _ObcrewAnimatedTabHostState();
}

class _ObcrewAnimatedTabHostState extends State<_ObcrewAnimatedTabHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late int _activeIndex;
  late int _previousIndex;

  @override
  void initState() {
    super.initState();
    _activeIndex = widget.currentIndex;
    _previousIndex = widget.currentIndex;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant _ObcrewAnimatedTabHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex != _activeIndex) {
      _previousIndex = _activeIndex;
      _activeIndex = widget.currentIndex;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final direction = _activeIndex >= _previousIndex ? 1.0 : -1.0;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_controller.value);
        final isTransitioning = _controller.isAnimating &&
            _previousIndex != _activeIndex &&
            _previousIndex >= 0 &&
            _previousIndex < widget.children.length;

        return Stack(
          fit: StackFit.expand,
          children: List.generate(widget.children.length, (i) {
            final isActive = i == _activeIndex;
            final isExiting = isTransitioning && i == _previousIndex;

            if (!isActive && !isExiting) {
              return Offstage(
                offstage: true,
                child: TickerMode(
                  enabled: false,
                  child: widget.children[i],
                ),
              );
            }

            if (isExiting) {
              final exitOpacity = (1.0 - t * 1.4).clamp(0.0, 1.0);
              return IgnorePointer(
                child: Opacity(
                  opacity: exitOpacity,
                  child: Transform.translate(
                    offset: Offset(-12.0 * direction * t, 0),
                    child: widget.children[i],
                  ),
                ),
              );
            }

            final enterOpacity =
                isTransitioning ? t.clamp(0.0, 1.0) : 1.0;
            final enterDx =
                isTransitioning ? (1.0 - t) * 16.0 * direction : 0.0;

            return Opacity(
              opacity: enterOpacity,
              child: Transform.translate(
                offset: Offset(enterDx, 0),
                child: widget.children[i],
              ),
            );
          }),
        );
      },
    );
  }
}
