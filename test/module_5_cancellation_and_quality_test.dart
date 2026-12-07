import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/domain/entities/booking_models.dart';
import 'package:obcrew_app/domain/entities/trip_models.dart';

void main() {
  group('Module 5: Cancellation & Quality Loop Entity Tests', () {
    test('BookingItem.canCancel correctly restricts cancellation to pre-trip states', () {
      const baseItem = BookingItem(
        id: 'test-booking-id',
        status: BookingStatus.pending,
        serviceType: BookingServiceType.mechanic,
        fare: BookingFare(estimatedFare: 450.0),
      );

      // Pre-trip states: CAN cancel
      expect(baseItem.copyWith(status: BookingStatus.pending).canCancel, isTrue);
      expect(baseItem.copyWith(status: BookingStatus.dispatched).canCancel, isTrue);
      expect(baseItem.copyWith(status: BookingStatus.accepted).canCancel, isTrue);
      expect(baseItem.copyWith(status: BookingStatus.arrived).canCancel, isTrue);

      // Trip started / finished: CANNOT cancel
      expect(baseItem.copyWith(status: BookingStatus.inProgress).canCancel, isFalse);
      expect(baseItem.copyWith(status: BookingStatus.completed).canCancel, isFalse);
      expect(baseItem.copyWith(status: BookingStatus.cancelled).canCancel, isFalse);
    });

    test('IncidentType maps correctly between API string and display names', () {
      expect(IncidentType.fromString('PROPERTY_DAMAGE'), IncidentType.propertyDamage);
      expect(IncidentType.fromString('MISCONDUCT'), IncidentType.misconduct);
      expect(IncidentType.fromString('FRAUD'), IncidentType.fraud);
      expect(IncidentType.fromString('SAFETY_CONCERN'), IncidentType.safetyConcern);
      expect(IncidentType.fromString('SERVICE_QUALITY'), IncidentType.serviceQuality);
      expect(IncidentType.fromString('OVERCHARGING'), IncidentType.overcharging);
      expect(IncidentType.fromString('OTHER'), IncidentType.other);
      expect(IncidentType.fromString('UNKNOWN_VALUE'), IncidentType.other);

      expect(IncidentType.propertyDamage.apiValue, 'PROPERTY_DAMAGE');
      expect(IncidentType.misconduct.apiValue, 'MISCONDUCT');
      expect(IncidentType.fraud.apiValue, 'FRAUD');
      expect(IncidentType.safetyConcern.apiValue, 'SAFETY_CONCERN');
      expect(IncidentType.serviceQuality.apiValue, 'SERVICE_QUALITY');
      expect(IncidentType.overcharging.apiValue, 'OVERCHARGING');
      expect(IncidentType.other.apiValue, 'OTHER');

      expect(IncidentType.propertyDamage.displayName, 'Vehicle / Property Damage');
      expect(IncidentType.safetyConcern.displayName, 'Safety Concern / Threat');
    });

    test('CrewRatingResult parses backend response correctly', () {
      final json = {
        'message': 'Customer behaviour rating submitted.',
        'score': 5,
        'bookingId': '73f03ae1-d90c-47b1-ba44-d1bb1d8e7eed',
      };
      final result = CrewRatingResult.fromJson(json);
      expect(result.success, isTrue);
      expect(result.score, 5);
      expect(result.message, 'Customer behaviour rating submitted.');
      expect(result.bookingId, '73f03ae1-d90c-47b1-ba44-d1bb1d8e7eed');
    });

    test('IncidentReportResult parses backend response with incidentId correctly', () {
      final json = {
        'id': 'incident-uuid-1234',
        'status': 'OPEN',
        'createdAt': '2026-11-26T18:00:00.000Z',
        'message': 'Incident reported successfully.',
      };
      final result = IncidentReportResult.fromJson(json);
      expect(result.success, isTrue);
      expect(result.incidentId, 'incident-uuid-1234');
      expect(result.status, 'OPEN');
      expect(result.message, 'Incident reported successfully.');
    });

    test('TripCompletedDetails supports bookingId and customerName for ratings/incidents', () {
      const details = TripCompletedDetails(
        tripId: 'OB123456',
        bookingId: 'real-uuid-7890',
        customerName: 'Priya Patel',
        partnerName: 'Crew Partner',
        earnedAmount: 850.0,
        pickupLocation: 'Prahlad Nagar, Ahmedabad',
        dropLocation: 'Vastrapur Lake, Ahmedabad',
        timestampText: 'Today\n04:30 PM',
        rideCategory: 'Mechanic Service',
        distanceKm: 6.5,
        durationText: '45 mins',
        tripFare: 1000.0,
        platformFee: 150.0,
        paymentMethod: 'UPI',
      );

      expect(details.bookingId, 'real-uuid-7890');
      expect(details.customerName, 'Priya Patel');
      expect(details.formattedEarnedAmount, contains('850.00'));
      expect(details.formattedTripFare, contains('1,000.00'));
      expect(details.formattedPlatformFee, '-₹ 150.00');
    });
  });
}
