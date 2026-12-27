import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/entities/booking_models.dart';
import '../domain/entities/partner_type.dart';

/// Shared play-once registry preventing start-of-job header animations from
/// replaying across tab switches, pushed routes, or widget rebuilds.
class StartJobPlaybackRegistry {
  StartJobPlaybackRegistry._();

  static final Set<String> _playedKeys = <String>{};

  static bool hasPlayed(String onceKey) => _playedKeys.contains(onceKey);

  static void markPlayed(String onceKey) {
    if (onceKey.isNotEmpty) {
      _playedKeys.add(onceKey);
    }
  }

  @visibleForTesting
  static void resetForTest() {
    _playedKeys.clear();
  }
}

/// Payload describing an active global start-of-job header animation.
@immutable
class StartJobBannerEvent {
  final String bookingId;
  final String bookingCode;
  final String? customerName;
  final PartnerType partnerType;
  final String onceKey;

  const StartJobBannerEvent({
    required this.bookingId,
    required this.bookingCode,
    required this.partnerType,
    required this.onceKey,
    this.customerName,
  });

  factory StartJobBannerEvent.fromBooking(BookingItem booking) {
    final isMechanic = booking.serviceType == BookingServiceType.mechanic;
    final prefix = isMechanic ? 'mech_start_' : 'driver_start_';
    final code = (booking.bookingCode != null &&
            booking.bookingCode!.trim().isNotEmpty)
        ? booking.bookingCode!.trim()
        : booking.shortId;
    final rawCustomer = booking.customer?.fullName.trim();
    return StartJobBannerEvent(
      bookingId: booking.id,
      bookingCode: code,
      customerName: (rawCustomer != null && rawCustomer.isNotEmpty)
          ? rawCustomer
          : null,
      partnerType: isMechanic ? PartnerType.mechanic : PartnerType.driver,
      onceKey: '$prefix${booking.id}',
    );
  }
}

/// Manages the active global start-of-job animation banner in `MaterialApp.builder`.
class StartJobBannerNotifier extends Notifier<StartJobBannerEvent?> {
  @override
  StartJobBannerEvent? build() => null;

  void triggerForBooking(BookingItem booking) {
    final event = StartJobBannerEvent.fromBooking(booking);
    if (StartJobPlaybackRegistry.hasPlayed(event.onceKey)) return;
    if (state?.onceKey == event.onceKey) return;
    state = event;
  }

  void dismissCurrent() {
    final current = state;
    if (current != null) {
      StartJobPlaybackRegistry.markPlayed(current.onceKey);
    }
    state = null;
  }
}

final startJobBannerProvider =
    NotifierProvider<StartJobBannerNotifier, StartJobBannerEvent?>(
  StartJobBannerNotifier.new,
);

/// Notifier used by global overlays (e.g. tapping [SeatBeltRideHeader] or
/// [MechanicTorqueHeader]) to switch [MainShellScreen] to a specific tab index.
class ShellTabJumpNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void jumpTo(int tabIndex) {
    state = tabIndex;
  }

  void clear() {
    state = null;
  }
}

final shellTabJumpProvider =
    NotifierProvider<ShellTabJumpNotifier, int?>(
  ShellTabJumpNotifier.new,
);
