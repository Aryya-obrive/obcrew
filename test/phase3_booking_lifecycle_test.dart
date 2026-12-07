import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/domain/entities/booking_models.dart';

void main() {
  group('Phase 3 Booking Lifecycle Entity Tests', () {
    test('BookingStatus parses enum strings correctly', () {
      expect(BookingStatus.fromString('PENDING'), BookingStatus.pending);
      expect(BookingStatus.fromString('DISPATCHED'), BookingStatus.dispatched);
      expect(BookingStatus.fromString('ACCEPTED'), BookingStatus.accepted);
      expect(BookingStatus.fromString('ARRIVED'), BookingStatus.arrived);
      expect(BookingStatus.fromString('IN_PROGRESS'), BookingStatus.inProgress);
      expect(BookingStatus.fromString('COMPLETED'), BookingStatus.completed);
      expect(BookingStatus.fromString('CANCELLED'), BookingStatus.cancelled);
      expect(BookingStatus.fromString('SOMETHING_ELSE'), BookingStatus.unknown);
    });

    test('BookingItem gates allow correct state progression', () {
      const baseItem = BookingItem(
        id: 'test-booking-1',
        status: BookingStatus.dispatched,
        serviceType: BookingServiceType.driver,
        pickupAddress: 'Sector 62, Noida',
        dropoffAddress: 'Cyber City, Gurugram',
        fare: BookingFare(estimatedFare: 500.0),
      );

      // DISPATCHED state
      expect(baseItem.canAccept, isTrue);
      expect(baseItem.canArrive, isFalse);
      expect(baseItem.canStart, isFalse);
      expect(baseItem.canComplete, isFalse);

      // ACCEPTED state
      final acceptedItem = baseItem.copyWith(status: BookingStatus.accepted);
      expect(acceptedItem.canAccept, isFalse);
      expect(acceptedItem.canArrive, isTrue);
      expect(acceptedItem.canStart, isFalse);

      // ARRIVED state
      final arrivedItem = baseItem.copyWith(status: BookingStatus.arrived);
      expect(arrivedItem.canArrive, isFalse);
      expect(arrivedItem.canStart, isTrue);
      expect(arrivedItem.canComplete, isFalse);

      // IN_PROGRESS state
      final inProgressItem = baseItem.copyWith(status: BookingStatus.inProgress);
      expect(inProgressItem.canStart, isFalse);
      expect(inProgressItem.canComplete, isTrue);

      // COMPLETED state
      final completedItem = baseItem.copyWith(
        status: BookingStatus.completed,
        fare: const BookingFare(
          finalFare: 1000.0,
          crewEarning: 850.0,
          platformFee: 150.0,
        ),
      );
      expect(completedItem.isCompleted, isTrue);
      expect(completedItem.fare.formattedFare, contains('1,000.00'));
      expect(completedItem.fare.formattedCrewEarning, contains('850.00'));
    });

    test('BookingVehicle handles null-aware display name', () {
      const v1 = BookingVehicle(make: 'Hyundai', model: 'Creta');
      expect(v1.displayName, 'Hyundai Creta');

      const v2 = BookingVehicle(make: 'Maruti');
      expect(v2.displayName, 'Maruti');

      const v3 = BookingVehicle();
      expect(v3.displayName, 'Vehicle');
    });

    test('BookingCustomer constructs full name correctly', () {
      const c1 = BookingCustomer(id: '1', firstName: 'Rahul', lastName: 'Verma');
      expect(c1.fullName, 'Rahul Verma');

      const c2 = BookingCustomer(id: '2', firstName: 'Pooja');
      expect(c2.fullName, 'Pooja');
    });

    test('BookingItem parses string-encoded numbers from PostgreSQL', () {
      final json = {
        'id': 'test-123',
        'bookingCode': 'OB-965676',
        'status': 'ACCEPTED',
        'serviceType': 'MECHANIC',
        'pickupAddress': 'Koramangala 4th Block, Bangalore',
        'pickupLat': '12.9352',
        'pickupLng': '77.6245',
        'estimatedFare': '250',
      };

      final item = BookingItem.fromJson(json);
      expect(item.id, 'test-123');
      expect(item.shortId, 'OB-965676');
      expect(item.pickupLat, 12.9352);
      expect(item.pickupLng, 77.6245);
      expect(item.fare.effectiveFare, 250.0);
    });
  });
}
