import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/core/utils/map_navigation_helper.dart';
import 'package:obcrew_app/domain/entities/booking_models.dart';

void main() {
  group('Part 3A - Booking Coordinates & Navigation Target Resolution', () {
    test('BookingItem.fromJson parses coordinates, distanceKm, and durationMinutes', () {
      final json = {
        'id': 'b7891cf2-e325-4fc1-a987-9876543210ab',
        'bookingCode': 'OB-2026-0042',
        'status': 'ACCEPTED',
        'serviceType': 'DRIVER',
        'pickupAddress': 'Gate 2, Connaught Place, New Delhi',
        'pickupLat': 28.6315,
        'pickupLng': 77.2167,
        'dropoffAddress': 'Terminal 3, IGI Airport, New Delhi',
        'dropoffLat': 28.5562,
        'dropoffLng': 77.1000,
        'distanceKm': 18.5,
        'durationMinutes': 35,
        'estimatedFare': 450.00,
      };

      final booking = BookingItem.fromJson(json);

      expect(booking.pickupLat, 28.6315);
      expect(booking.pickupLng, 77.2167);
      expect(booking.dropoffLat, 28.5562);
      expect(booking.dropoffLng, 77.1000);
      expect(booking.distanceKm, 18.5);
      expect(booking.durationMinutes, 35);
      expect(booking.fare.estimatedFare, 450.0);
    });

    test('MapNavigationHelper.resolveTarget targets pickup when ACCEPTED/ARRIVED and dropoff when IN_PROGRESS', () {
      const acceptedBooking = BookingItem(
        id: '1',
        status: BookingStatus.accepted,
        serviceType: BookingServiceType.driver,
        pickupLat: 28.6315,
        pickupLng: 77.2167,
        dropoffLat: 28.5562,
        dropoffLng: 77.1000,
        fare: BookingFare(),
      );

      final beforeStart = MapNavigationHelper.resolveTarget(acceptedBooking);
      expect(beforeStart.isDropoff, false);
      expect(beforeStart.lat, 28.6315);
      expect(beforeStart.lng, 77.2167);

      final inProgressBooking = acceptedBooking.copyWith(status: BookingStatus.inProgress);
      final duringTrip = MapNavigationHelper.resolveTarget(inProgressBooking);
      expect(duringTrip.isDropoff, true);
      expect(duringTrip.lat, 28.5562);
      expect(duringTrip.lng, 77.1000);
    });

    test('MapNavigationHelper.resolveTarget falls back to pickup when dropoff is null (Mechanic)', () {
      const mechanicBooking = BookingItem(
        id: '2',
        status: BookingStatus.inProgress,
        serviceType: BookingServiceType.mechanic,
        pickupLat: 19.0596,
        pickupLng: 72.8295,
        fare: BookingFare(),
      );

      final target = MapNavigationHelper.resolveTarget(mechanicBooking);
      expect(target.isDropoff, false);
      expect(target.lat, 19.0596);
      expect(target.lng, 72.8295);
    });
  });
}
