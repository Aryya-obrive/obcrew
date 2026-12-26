import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/mock_trips_repository.dart';
import '../domain/entities/booking_models.dart';
import '../domain/entities/trip_models.dart';
import '../domain/repositories/trips_repository.dart';
import 'booking_provider.dart';
import 'profile_provider.dart';

/// Dependency injection provider kept for backwards compatibility.
final tripsRepositoryProvider = Provider<TripsRepository>((ref) {
  final repo = MockTripsRepository();
  ref.onDispose(repo.dispose);
  return repo;
});

/// Filter state for My Trips screen tabs (null = All Trips, upcoming, completed, cancelled)
class TripFilterNotifier extends Notifier<TripStatus?> {
  @override
  TripStatus? build() => null;

  void select(TripStatus? filter) {
    state = filter;
  }
}

final activeTripFilterProvider =
    NotifierProvider<TripFilterNotifier, TripStatus?>(
  TripFilterNotifier.new,
);

/// Reactive Notifier deriving My Trips telemetry directly from live
/// `myBookingsProvider` (GET /bookings/my) and `profileProvider`.
class MyTripsNotifier extends Notifier<MyTripsTelemetry> {
  String? _nameOverride;

  @override
  MyTripsTelemetry build() {
    final profile = ref.watch(profileProvider);
    final bookingsState = ref.watch(myBookingsProvider);
    final bookings = bookingsState.bookings;

    final trips = bookings.map(_mapBookingToTrip).toList();
    final completed = trips.where((t) => t.status == TripStatus.completed).length;
    final upcoming = trips.where((t) => t.status == TripStatus.upcoming).length;
    final cancelled = trips.where((t) => t.status == TripStatus.cancelled).length;

    final resolvedName = (_nameOverride != null && _nameOverride!.isNotEmpty)
        ? _nameOverride!
        : (profile.fullName.trim().isNotEmpty ? profile.fullName.trim() : 'Partner');

    return MyTripsTelemetry(
      partnerId: profile.partnerId,
      partnerName: resolvedName,
      totalTrips: trips.length,
      completedTrips: completed,
      upcomingTrips: upcoming,
      cancelledTrips: cancelled,
      incentiveBannerTitle: 'Keep going, $resolvedName!',
      incentiveBannerSubtitle:
          '$completed completed · $upcoming upcoming trips in your history.',
      dateGroupTitle: trips.isNotEmpty ? trips.first.dateGroup : '',
      trips: trips,
    );
  }

  static TripItem _mapBookingToTrip(BookingItem b) {
    final status = b.isCompleted
        ? TripStatus.completed
        : (b.status == BookingStatus.cancelled
            ? TripStatus.cancelled
            : TripStatus.upcoming);
    final dt = (b.completedAt ?? b.createdAt)?.toLocal();
    final timeStr = dt != null
        ? '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}'
        : '';
    final dateStr = dt != null
        ? '${dt.day}/${dt.month}/${dt.year}'
        : 'Recent';
    final tripCode =
        (b.bookingCode != null && b.bookingCode!.isNotEmpty) ? b.bookingCode! : b.id;
    final fare = b.fare.finalFare ?? b.fare.estimatedFare ?? 0.0;

    return TripItem(
      id: tripCode,
      time: timeStr,
      pickup: b.pickupAddress ?? '',
      drop: b.dropoffAddress ?? '',
      tripType: b.serviceType == BookingServiceType.mechanic
          ? 'Mechanic Service'
          : 'Driver Trip',
      fare: fare,
      status: status,
      dateGroup: dateStr,
    );
  }

  void setPartner({required String name}) {
    final cleaned = name.trim();
    if (cleaned.isNotEmpty && cleaned != 'Rajesh' && cleaned != 'Partner') {
      _nameOverride = cleaned;
      state = state.copyWith(
        partnerName: cleaned,
        incentiveBannerTitle: 'Keep going, $cleaned!',
      );
    }
  }

  Future<void> refresh() async {
    await ref.read(myBookingsProvider.notifier).refresh();
  }
}

final myTripsProvider =
    NotifierProvider<MyTripsNotifier, MyTripsTelemetry>(
  MyTripsNotifier.new,
);

/// FutureProvider resolving completed trip details from live bookings.
final tripCompletedDetailsProvider =
    FutureProvider.family<TripCompletedDetails, String>((ref, tripId) async {
  final profile = ref.read(profileProvider);
  final bookings = ref.read(myBookingsProvider).bookings;
  BookingItem? match;
  for (final b in bookings) {
    if (b.id == tripId || b.bookingCode == tripId) {
      match = b;
      break;
    }
  }
  final fetched =
      match ?? await ref.read(bookingRepositoryProvider).getBookingById(tripId);
  final fare = fetched.fare.finalFare ?? fetched.fare.estimatedFare ?? 0.0;
  final netEarned = fetched.fare.crewEarning ?? fare;
  final tripCode =
      (fetched.bookingCode != null && fetched.bookingCode!.isNotEmpty)
          ? fetched.bookingCode!
          : fetched.id;
  final cName = fetched.customer != null
      ? '${fetched.customer!.firstName} ${fetched.customer!.lastName ?? ''}'.trim()
      : null;
  final vInfo = fetched.vehicle != null
      ? '${fetched.vehicle!.make ?? ''} ${fetched.vehicle!.model ?? ''}'.trim()
      : null;

  return TripCompletedDetails(
    tripId: tripCode,
    bookingId: fetched.id,
    customerName: cName,
    customerPhone: fetched.customer?.phoneNumber,
    vehicleInfo: (vInfo != null && vInfo.isNotEmpty) ? vInfo : null,
    partnerName: profile.fullName,
    earnedAmount: netEarned,
    pickupLocation: fetched.pickupAddress ?? '',
    dropLocation: fetched.dropoffAddress ?? '',
    timestampText: '',
    rideCategory: fetched.serviceType == BookingServiceType.mechanic
        ? 'Mechanic Service'
        : 'Driver Trip',
    distanceKm: fetched.distanceKm ?? 0.0,
    durationText: fetched.durationMinutes != null
        ? '${fetched.durationMinutes} min'
        : '',
    tripFare: fare,
    platformFee: fetched.fare.platformFee ?? 0.0,
    paymentMethod: fetched.fare.paymentMethod ?? 'Cash',
    milestoneCurrent: 0,
    milestoneTarget: 0,
    isMechanicService: fetched.serviceType == BookingServiceType.mechanic,
  );
});

