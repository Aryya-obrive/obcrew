import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/data/services/crew_socket_service.dart';
import 'package:obcrew_app/domain/entities/booking_models.dart';
import 'package:obcrew_app/domain/entities/location_models.dart';
import 'package:obcrew_app/providers/booking_provider.dart';

void main() {
  group('parseNewJobOfferNotification', () {
    test('parses valid NEW_JOB_OFFER payload into actionable BookingItem', () {
      final offer = parseNewJobOfferNotification({
        'type': 'NEW_JOB_OFFER',
        'data': {
          'bookingId': 'bk-12345',
          'bookingCode': 'OB-110498',
          'serviceType': 'DRIVER',
          'pickupAddress': 'Connaught Place, New Delhi',
          'estimatedFare': 420.5,
        },
      });

      expect(offer, isNotNull);
      expect(offer!.id, 'bk-12345');
      expect(offer.bookingCode, 'OB-110498');
      expect(offer.shortId, 'OB-110498');
      expect(offer.serviceType, BookingServiceType.driver);
      expect(offer.pickupAddress, 'Connaught Place, New Delhi');
      expect(offer.fare.estimatedFare, 420.5);
      expect(offer.canAccept, isTrue);
      expect(offer.isActive, isTrue);
    });

    test('returns null for other notification types or missing bookingId', () {
      expect(
        parseNewJobOfferNotification({
          'type': 'PAYMENT_CREDITED',
          'data': {'bookingId': 'bk-1'},
        }),
        isNull,
      );
      expect(
        parseNewJobOfferNotification({
          'type': 'NEW_JOB_OFFER',
          'data': {'bookingCode': 'OB-999'},
        }),
        isNull,
      );
    });
  });

  group('buildLocationPingPayload', () {
    test('formats crew:location_ping payload with and without jobId', () {
      final loc = DriverLocation(
        latitude: 28.6304,
        longitude: 77.2177,
        heading: 90.0,
        speed: 12.5,
        accuracy: 5.0,
        timestamp: DateTime.utc(2026, 11, 28, 9, 0, 0),
      );

      final idlePayload = buildLocationPingPayload(
        crewId: 'crew_101',
        location: loc,
        timestamp: DateTime.utc(2026, 11, 28, 9, 0, 0),
      );
      expect(idlePayload['crewId'], 'crew_101');
      expect(idlePayload['latitude'], 28.6304);
      expect(idlePayload['longitude'], 77.2177);
      expect(idlePayload['heading'], 90.0);
      expect(idlePayload['speed'], 12.5);
      expect(idlePayload.containsKey('jobId'), isFalse);

      final activePayload = buildLocationPingPayload(
        crewId: 'crew_101',
        location: loc,
        jobId: 'bk-12345',
        timestamp: DateTime.utc(2026, 11, 28, 9, 0, 0),
      );
      expect(activePayload['jobId'], 'bk-12345');
    });
  });

  group('ActiveBookingNotifier.receiveJobOffer', () {
    test('accepts offer when idle and protects active trip from overwrite', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(activeBookingProvider.notifier);

      const offer1 = BookingItem(
        id: 'bk-offer-1',
        bookingCode: 'OB-110498',
        status: BookingStatus.dispatched,
        serviceType: BookingServiceType.driver,
        pickupAddress: 'Pickup A',
        fare: BookingFare(estimatedFare: 300),
      );
      notifier.receiveJobOffer(offer1);
      expect(container.read(activeBookingProvider).booking?.id, 'bk-offer-1');

      const activeTrip = BookingItem(
        id: 'bk-active-2',
        bookingCode: 'OB-222',
        status: BookingStatus.accepted,
        serviceType: BookingServiceType.driver,
        pickupAddress: 'Pickup B',
        fare: BookingFare(estimatedFare: 500),
      );
      notifier.setDispatched(activeTrip);

      const offer3 = BookingItem(
        id: 'bk-offer-3',
        bookingCode: 'OB-333',
        status: BookingStatus.dispatched,
        serviceType: BookingServiceType.driver,
        pickupAddress: 'Pickup C',
        fare: BookingFare(estimatedFare: 400),
      );
      notifier.receiveJobOffer(offer3);
      expect(container.read(activeBookingProvider).booking?.id, 'bk-active-2');
    });
  });
}
