import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/mock_trips_repository.dart';
import '../domain/entities/trip_models.dart';
import '../domain/repositories/trips_repository.dart';

/// Dependency injection provider for the trips repository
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

/// Reactive Notifier managing real-time My Trips telemetry and trip logs
class MyTripsNotifier extends Notifier<MyTripsTelemetry> {
  StreamSubscription<MyTripsTelemetry>? _subscription;

  @override
  MyTripsTelemetry build() {
    ref.onDispose(() {
      _subscription?.cancel();
    });

    final repo = ref.watch(tripsRepositoryProvider);
    final initial = MyTripsTelemetry.initial();

    _subscription?.cancel();
    _subscription = repo
        .watchTrips(partnerId: initial.partnerId, partnerName: initial.partnerName)
        .listen((data) {
      state = data;
    });

    return initial;
  }

  void setPartner({required String name}) {
    if (state.partnerName == name) return;
    final repo = ref.read(tripsRepositoryProvider);
    final updated = state.copyWith(
      partnerName: name.trim().isNotEmpty ? name.trim() : 'Rajesh',
      incentiveBannerTitle: 'Keep going, ${name.trim().isNotEmpty ? name.trim() : "Rajesh"}!',
    );
    state = updated;

    _subscription?.cancel();
    _subscription = repo
        .watchTrips(partnerId: updated.partnerId, partnerName: updated.partnerName)
        .listen((data) {
      state = data;
    });
  }

  Future<void> refresh() async {
    final repo = ref.read(tripsRepositoryProvider);
    final refreshed = await repo.refreshTrips(
      partnerId: state.partnerId,
      partnerName: state.partnerName,
    );
    state = refreshed;
  }
}

final myTripsProvider =
    NotifierProvider<MyTripsNotifier, MyTripsTelemetry>(
  MyTripsNotifier.new,
);

/// FutureProvider to fetch full details for a completed trip
final tripCompletedDetailsProvider =
    FutureProvider.family<TripCompletedDetails, String>((ref, tripId) async {
  final repo = ref.watch(tripsRepositoryProvider);
  return await repo.getTripCompletedDetails(tripId: tripId);
});

