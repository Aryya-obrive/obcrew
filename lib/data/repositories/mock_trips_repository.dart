import 'dart:async';
import '../../domain/entities/trip_models.dart';
import '../../domain/repositories/trips_repository.dart';

/// Production-ready mock implementation for Partner Trips telemetry.
/// Broadcasts real-time events on trip status changes or completed rides.
class MockTripsRepository implements TripsRepository {
  MyTripsTelemetry? _currentData;
  final StreamController<MyTripsTelemetry> _streamController =
      StreamController<MyTripsTelemetry>.broadcast();

  MyTripsTelemetry _getOrCreateData({
    required String partnerId,
    String? partnerName,
  }) {
    if (_currentData != null &&
        (partnerName == null || _currentData!.partnerName == partnerName)) {
      return _currentData!;
    }
    _currentData = MyTripsTelemetry.initial(
      partnerName: (partnerName != null && partnerName.trim().isNotEmpty)
          ? partnerName.trim()
          : 'Rajesh',
    );
    return _currentData!;
  }

  @override
  Future<MyTripsTelemetry> getTrips({
    required String partnerId,
    String? partnerName,
    TripStatus? filter,
  }) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final data = _getOrCreateData(partnerId: partnerId, partnerName: partnerName);
    return data;
  }

  @override
  Stream<MyTripsTelemetry> watchTrips({
    required String partnerId,
    String? partnerName,
  }) async* {
    yield _getOrCreateData(partnerId: partnerId, partnerName: partnerName);
    yield* _streamController.stream;
  }

  @override
  Future<TripCompletedDetails> getTripCompletedDetails({
    required String tripId,
    String? partnerName,
  }) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return TripCompletedDetails.initial(
      partnerName: (partnerName != null && partnerName.trim().isNotEmpty)
          ? partnerName.trim()
          : 'Nikhil',
    );
  }

  @override
  Future<MyTripsTelemetry> refreshTrips({
    required String partnerId,
    String? partnerName,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final current = _getOrCreateData(partnerId: partnerId, partnerName: partnerName);
    _streamController.add(current);
    return current;
  }

  void dispose() {
    _streamController.close();
  }
}

