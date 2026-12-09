import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/data/services/crew_socket_service.dart';
import 'package:obcrew_app/domain/entities/booking_models.dart';
import 'package:obcrew_app/domain/entities/location_models.dart';
import 'package:obcrew_app/providers/booking_provider.dart';
import 'package:socket_io_client/socket_io_client.dart' as socket_io;
// ignore: implementation_imports
import 'package:socket_io_client/src/manager.dart';

class _FakeManager extends Fake implements Manager {
  @override
  Map<dynamic, dynamic>? options;
  _FakeManager([this.options]);

  @override
  Function() on(String event, dynamic Function(dynamic data) handler) => () {};
}

class _FakeCrewSocket extends Fake implements socket_io.Socket {
  final String url;
  final Map<dynamic, dynamic> opts;
  final Map<String, List<Function(dynamic)>> _handlers = {};
  late final _FakeManager _manager;

  @override
  Manager get io => _manager;

  @override
  bool connected = false;

  @override
  bool active = true;

  @override
  dynamic auth;

  int connectCalls = 0;
  int disposeCalls = 0;

  _FakeCrewSocket(this.url, this.opts) {
    auth = opts['auth'];
    _manager = _FakeManager(opts);
  }

  @override
  Function() on(String event, dynamic Function(dynamic data) handler) {
    _handlers.putIfAbsent(event, () => []).add(handler);
    return () => _handlers[event]?.remove(handler);
  }

  Function() onConnect(dynamic Function(dynamic data) handler) =>
      on('connect', handler);

  Function() onConnectError(dynamic Function(dynamic data) handler) =>
      on('connect_error', handler);

  Function() onDisconnect(dynamic Function(dynamic data) handler) =>
      on('disconnect', handler);

  Function() onReconnect(dynamic Function(dynamic data) handler) =>
      on('reconnect', handler);

  @override
  socket_io.Socket onAny(dynamic Function(String event, dynamic data) handler) =>
      this;

  @override
  socket_io.Socket connect() {
    connectCalls++;
    return this;
  }

  @override
  void dispose() {
    connected = false;
    active = false;
    disposeCalls++;
  }

  void trigger(String event, [dynamic data]) {
    for (final h in List<Function(dynamic)>.from(_handlers[event] ?? const [])) {
      h(data);
    }
  }
}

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

  group('Crew socket auth & reconnect resilience', () {
    test('CrewLocationSocketService reconnects when token changes and refreshes on connect_error', () async {
      final created = <_FakeCrewSocket>[];
      var refreshCalls = 0;

      final service = CrewLocationSocketService(
        socketFactory: (url, opts) {
          final sock = _FakeCrewSocket(url, opts);
          created.add(sock);
          return sock;
        },
        onUnauthorizedRefresh: () async {
          refreshCalls++;
          return 'refreshed.jwt.token';
        },
      );

      service.connect(crewId: 'crew-1', accessToken: 'first.jwt.token');
      expect(created, hasLength(1));
      expect(created.first.auth, {'token': 'first.jwt.token'});
      expect(
        created.first.opts['extraHeaders'],
        {'Authorization': 'Bearer first.jwt.token'},
      );

      // Same crewId and same token stays connected without rebuilding
      service.connect(crewId: 'crew-1', accessToken: 'first.jwt.token');
      expect(created, hasLength(1));

      // Updated token triggers clean reconnect
      service.connect(crewId: 'crew-1', accessToken: 'second.jwt.token');
      expect(created, hasLength(2));
      expect(created.first.disposeCalls, 1);
      expect(created[1].auth, {'token': 'second.jwt.token'});

      // Auth connect_error triggers token refresh and updates auth + header
      created[1].trigger('connect_error', '401 Unauthorized: jwt expired');
      await Future<void>.delayed(Duration.zero);

      expect(refreshCalls, 1);
      expect(created[1].auth, {'token': 'refreshed.jwt.token'});
      expect(created[1].connectCalls, 1);
    });

    test('CrewNotificationSocketService refreshes token on auth connect_error', () async {
      final created = <_FakeCrewSocket>[];
      var refreshCalls = 0;

      final service = CrewNotificationSocketService(
        socketFactory: (url, opts) {
          final sock = _FakeCrewSocket(url, opts);
          created.add(sock);
          return sock;
        },
        onUnauthorizedRefresh: () async {
          refreshCalls++;
          return 'fresh-notif.jwt.token';
        },
      );

      service.connect(
        userId: 'crew-1',
        accessToken: 'stale-notif.jwt.token',
        onNewJobOffer: (_) {},
      );
      expect(created, hasLength(1));

      created.first.trigger('connect_error', 'Unauthorized: token expired');
      await Future<void>.delayed(Duration.zero);

      expect(refreshCalls, 1);
      expect(created.first.auth, {'token': 'fresh-notif.jwt.token'});
      expect(created.first.connectCalls, 1);
    });
  });
}
