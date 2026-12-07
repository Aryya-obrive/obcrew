import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'package:obcrew_app/data/services/crew_socket_service.dart';
import 'package:obcrew_app/data/services/routing_service.dart';
import 'package:obcrew_app/domain/entities/booking_models.dart';
import 'package:obcrew_app/domain/repositories/booking_repository.dart';
import 'package:obcrew_app/providers/booking_provider.dart';

class _SpyBookingRepo implements BookingRepository {
  String? lastCalled;

  BookingItem _stub(BookingStatus status, BookingServiceType type) => BookingItem(
        id: 'b-1',
        bookingCode: 'OB-1001',
        status: status,
        serviceType: type,
        fare: const BookingFare(estimatedFare: 300),
      );

  @override
  Future<BookingItem> acceptBooking(String id) async {
    lastCalled = 'driver_accept';
    return _stub(BookingStatus.accepted, BookingServiceType.driver);
  }

  @override
  Future<BookingItem> acceptMechanicJob(
    String id, {
    int? estimatedArrivalMinutes,
  }) async {
    lastCalled = 'mechanic_accept:$estimatedArrivalMinutes';
    return _stub(BookingStatus.accepted, BookingServiceType.mechanic);
  }

  @override
  Future<BookingItem> arriveAtPickup(String id) async {
    lastCalled = 'driver_arrive';
    return _stub(BookingStatus.arrived, BookingServiceType.driver);
  }

  @override
  Future<BookingItem> arriveMechanicAtSite(String id) async {
    lastCalled = 'mechanic_arrive';
    return _stub(BookingStatus.arrived, BookingServiceType.mechanic);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Phase 4 Integration Tests', () {
    test('RoutingService.parseDirectionsJson swaps [lng, lat] to LatLng(lat, lng)', () {
      final result = RoutingService.parseDirectionsJson({
        'status': 'success',
        'distanceKm': 18.5,
        'durationMinutes': 35,
        'geometry': {
          'type': 'LineString',
          'coordinates': [
            [77.2167, 28.6315],
            [77.1000, 28.5562],
          ],
        },
      });

      expect(result, isNotNull);
      expect(result!.points.length, 2);
      expect(result.points.first, const LatLng(28.6315, 77.2167));
      expect(result.points.last, const LatLng(28.5562, 77.1000));
      expect(result.distanceKm, 18.5);
      expect(result.durationMinutes, 35);
    });

    test('RoutingService.parseDirectionsJson returns null on malformed geometry', () {
      expect(RoutingService.parseDirectionsJson({'geometry': null}), isNull);
      expect(
        RoutingService.parseDirectionsJson({
          'geometry': {
            'type': 'LineString',
            'coordinates': [
              [77.2167, 28.6315]
            ],
          },
        }),
        isNull,
      );
    });

    test('CrewLocationSocketService.emitGoOffline is safe when disconnected', () {
      final service = CrewLocationSocketService();
      expect(() => service.emitGoOffline(), returnsNormally);
      service.disconnect();
    });

    test('IncidentReportResult.fromJson parses adminNotes and resolvedAt', () {
      final res = IncidentReportResult.fromJson({
        'success': true,
        'data': {
          'id': 'inc-123',
          'bookingCode': 'OB-777',
          'type': 'SAFETY_CONCERN',
          'description': 'Issue description',
          'status': 'RESOLVED',
          'adminNotes': 'Reviewed and resolved.',
          'resolvedAt': '2026-12-02T10:00:00.000Z',
        },
      });

      expect(res.incidentId, 'inc-123');
      expect(res.status, 'RESOLVED');
      expect(res.adminNotes, 'Reviewed and resolved.');
      expect(res.resolvedAt, isNotNull);
    });

    test('ActiveBookingNotifier routes MECHANIC accept/arrive to mechanic dispatch endpoints', () async {
      final spy = _SpyBookingRepo();
      final container = ProviderContainer(
        overrides: [bookingRepositoryProvider.overrideWithValue(spy)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(activeBookingProvider.notifier);
      notifier.setDispatched(const BookingItem(
        id: 'b-1',
        status: BookingStatus.dispatched,
        serviceType: BookingServiceType.mechanic,
        fare: BookingFare(estimatedFare: 300),
      ));

      expect(await notifier.accept('b-1', estimatedArrivalMinutes: 20), isTrue);
      expect(spy.lastCalled, 'mechanic_accept:20');

      expect(await notifier.arrive('b-1'), isTrue);
      expect(spy.lastCalled, 'mechanic_arrive');
    });
  });
}
