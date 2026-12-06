import '../entities/trip_models.dart';

/// Contract defining real-time and REST operations for partner trips and details
abstract class TripsRepository {
  /// Fetches trip telemetry and history
  Future<MyTripsTelemetry> getTrips({
    required String partnerId,
    String? partnerName,
    TripStatus? filter,
  });

  /// Real-time stream of live trip logs and metric counts
  Stream<MyTripsTelemetry> watchTrips({
    required String partnerId,
    String? partnerName,
  });

  /// Fetches granular ride receipt and breakdown for a completed trip
  Future<TripCompletedDetails> getTripCompletedDetails({
    required String tripId,
    String? partnerName,
  });

  /// Refreshes trips telemetry from backend
  Future<MyTripsTelemetry> refreshTrips({
    required String partnerId,
    String? partnerName,
  });
}

