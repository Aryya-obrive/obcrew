import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as socket_io;
// ignore: implementation_imports
import 'package:socket_io_client/src/manager.dart';

import 'package:obcrew_app/data/repositories/http_auth_repository.dart';
import 'package:obcrew_app/data/repositories/http_booking_repository.dart';
import 'package:obcrew_app/data/services/crew_socket_service.dart';
import 'package:obcrew_app/domain/entities/agency_invite.dart';
import 'package:obcrew_app/domain/entities/auth/auth_models.dart';
import 'package:obcrew_app/domain/entities/booking_models.dart';
import 'package:obcrew_app/domain/entities/location_models.dart';
import 'package:obcrew_app/domain/entities/partner_type.dart';
import 'package:obcrew_app/domain/entities/trip_models.dart';
import 'package:obcrew_app/domain/repositories/auth_repository.dart';
import 'package:obcrew_app/domain/repositories/booking_repository.dart';
import 'package:obcrew_app/domain/repositories/duty_repository.dart';
import 'package:obcrew_app/domain/repositories/location_repository.dart';
import 'package:obcrew_app/providers/auth_provider.dart';
import 'package:obcrew_app/providers/booking_provider.dart';
import 'package:obcrew_app/providers/duty_provider.dart';
import 'package:obcrew_app/providers/location_provider.dart';
import 'package:obcrew_app/providers/socket_provider.dart';
import 'package:obcrew_app/screens/jobs/widgets/booking_otp_dialog.dart';
import 'package:obcrew_app/screens/jobs/widgets/incoming_job_offer_dialog.dart';
import 'package:obcrew_app/screens/my_trips/trip_completed_screen.dart';

class _InMemoryStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> _store = {};

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value != null) _store[key] = value;
  }

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async =>
      _store[key];

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _store.remove(key);
  }
}

class _PermissionReactiveLocationRepo implements LocationRepository {
  LocationPermissionStatus currentPermission = LocationPermissionStatus.denied;
  int streamCalls = 0;

  @override
  Future<LocationPermissionStatus> checkPermission() async => currentPermission;

  @override
  Future<LocationPermissionStatus> requestPermission() async =>
      currentPermission;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<bool> openLocationSettings() async => true;

  @override
  Future<DriverLocation> getCurrentLocation() async => DriverLocation(
        latitude: 23.0225,
        longitude: 72.5714,
        timestamp: DateTime(2026, 12, 27),
      );

  @override
  Stream<DriverLocation> getDriverLocationStream({
    int distanceFilterMetres = 5,
  }) {
    streamCalls++;
    return Stream.value(
      DriverLocation(
        latitude: 23.0225,
        longitude: 72.5714,
        timestamp: DateTime(2026, 12, 27),
      ),
    );
  }

  @override
  void dispose() {}
}

class _FakeManager extends Fake implements Manager {
  @override
  Map<dynamic, dynamic>? options;
  final Map<String, List<Function(dynamic)>> handlers = {};

  _FakeManager([this.options]);

  @override
  Function() on(String event, dynamic Function(dynamic data) handler) {
    handlers.putIfAbsent(event, () => []).add(handler);
    return () => handlers[event]?.remove(handler);
  }

  void trigger(String event, [dynamic data]) {
    for (final h in handlers[event] ?? const <Function(dynamic)>[]) {
      h(data);
    }
  }
}

class _FakeCrewSocket extends Fake implements socket_io.Socket {
  final Map<String, List<Function(dynamic)>> _handlers = {};
  final List<({String event, dynamic data})> emitted = [];
  int connectCalls = 0;
  late final _FakeManager _manager;

  @override
  Manager get io => _manager;

  @override
  bool connected = false;

  @override
  bool active = true;

  @override
  dynamic auth;

  _FakeCrewSocket(Map<dynamic, dynamic> opts) {
    auth = opts['auth'];
    _manager = _FakeManager(opts);
  }

  @override
  Function() on(String event, dynamic Function(dynamic data) handler) {
    _handlers.putIfAbsent(event, () => []).add(handler);
    return () => _handlers[event]?.remove(handler);
  }

  @override
  socket_io.Socket onAny(dynamic Function(String event, dynamic data) handler) =>
      this;

  @override
  socket_io.Socket connect() {
    connectCalls++;
    return this;
  }

  @override
  dynamic emit(String event, [dynamic data]) {
    emitted.add((event: event, data: data));
    return null;
  }

  @override
  void dispose() {
    connected = false;
    active = false;
  }

  void trigger(String event, [dynamic data]) {
    for (final h in _handlers[event] ?? const <Function(dynamic)>[]) {
      h(data);
    }
    _manager.trigger(event, data);
  }
}

class _FakeAuthRepository extends Fake implements AuthRepository {
  final AuthUser user;
  final String token;

  _FakeAuthRepository({required this.user, required this.token});

  @override
  Future<bool> isAuthenticated() async => true;

  @override
  Future<AuthUser?> getSavedUser() async => user;

  @override
  Future<AuthUser?> getCrewProfile() async => user;

  @override
  Future<String?> getSavedAccessToken() async => token;
}

class _FakeDutyRepository extends Fake implements DutyRepository {
  final bool online;

  _FakeDutyRepository({this.online = true});

  @override
  Future<bool> getDutyStatus() async => online;

  @override
  Future<List<AgencyInvite>> getAgencyInvites() async => const [];
}

class _FakeBookingRepository extends Fake implements BookingRepository {
  List<BookingItem> myBookings = const [];

  @override
  Future<List<BookingItem>> getMyBookings() async => myBookings;

  @override
  Future<BookingItem> getBookingById(String id) async {
    return myBookings.firstWhere(
      (b) => b.id == id,
      orElse: () => BookingItem(
        id: id,
        bookingCode: 'OB-$id',
        status: BookingStatus.dispatched,
        serviceType: BookingServiceType.driver,
        fare: const BookingFare(estimatedFare: 350),
      ),
    );
  }

  @override
  Future<BookingItem> completeBooking(String id) async {
    return BookingItem(
      id: id,
      bookingCode: 'OB-DONE-1',
      status: BookingStatus.completed,
      serviceType: BookingServiceType.mechanic,
      fare: const BookingFare(estimatedFare: 450, finalFare: 450),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Popup readability & button visibility', () {
    testWidgets(
      'IncomingJobOfferDialog renders high-opacity card and clear buttons for Driver and Mechanic',
      (tester) async {
        const driverOffer = BookingItem(
          id: 'bk-drv-1',
          bookingCode: 'OB-DRV-101',
          status: BookingStatus.dispatched,
          serviceType: BookingServiceType.driver,
          pickupAddress: 'SG Highway',
          dropoffAddress: 'Airport T1',
          distanceKm: 4.5,
          durationMinutes: 12,
          fare: BookingFare(estimatedFare: 320),
        );

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: IncomingJobOfferDialog(
                  booking: driverOffer,
                  onViewMap: () {},
                  onAccepted: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.text('NEW RIDE REQUEST'), findsOneWidget);
        expect(find.text('VIEW ON MAP'), findsOneWidget);
        expect(find.text('DECLINE'), findsOneWidget);
        expect(find.text('ACCEPT TRIP'), findsOneWidget);

        const mechOffer = BookingItem(
          id: 'bk-mech-1',
          bookingCode: 'OB-MECH-202',
          status: BookingStatus.dispatched,
          serviceType: BookingServiceType.mechanic,
          pickupAddress: 'Navrangpura',
          fare: BookingFare(estimatedFare: 550),
        );

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: IncomingJobOfferDialog(
                  booking: mechOffer,
                  onViewMap: () {},
                  onAccepted: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.text('NEW SERVICE REQUEST'), findsOneWidget);
        expect(find.text('ACCEPT JOB'), findsOneWidget);
        expect(find.text('DECLINE'), findsOneWidget);
      },
    );

    testWidgets(
      'BookingOtpDialog uses opaque card and submits 4-digit OTP cleanly',
      (tester) async {
        String? capturedOtp;

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    capturedOtp = await showBookingOtpDialog(ctx);
                  },
                  child: const Text('Open OTP'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open OTP'));
        await tester.pumpAndSettle();

        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.text('Enter Customer OTP'), findsOneWidget);
        expect(find.text('Cancel'), findsOneWidget);
        expect(find.text('Verify'), findsOneWidget);

        final fields = find.byType(TextField);
        expect(fields, findsNWidgets(4));
        await tester.enterText(fields.at(0), '1');
        await tester.enterText(fields.at(1), '2');
        await tester.enterText(fields.at(2), '3');
        await tester.enterText(fields.at(3), '4');
        await tester.tap(find.text('Verify'));
        await tester.pumpAndSettle();

        expect(capturedOtp, '1234');
      },
    );
  });

  group('Role conflict enforcement in HttpAuthRepository', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('rejects existing Mechanic logging in with DRIVER targetRole even on HTTP 200', () async {
      final storage = _InMemoryStorage();
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/auth/login')) {
          return http.Response(
            jsonEncode({
              'user': {
                'id': 'u-mech-1',
                'phoneNumber': '+919999999999',
                'firstName': 'Ramesh',
                'role': 'MECHANIC',
                'kycStatus': 'VERIFIED',
              },
              'tokens': {
                'accessToken': 'a.b.c',
                'refreshToken': 'r.t.k',
              },
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final repo = HttpAuthRepository(
        client: client,
        storage: storage,
      );

      await expectLater(
        () => repo.loginWithMobile(
          phoneNumber: '9999999999',
          targetRole: 'DRIVER',
        ),
        throwsA(
          isA<AuthException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.message, 'message', contains("I'M A MECHANIC")),
        ),
      );
      expect(await repo.getSavedUser(), isNull);
      expect(await repo.getSavedAccessToken(), isNull);
    });

    test('rejects existing Driver (even DRAFT) choosing MECHANIC when crew profile exists', () async {
      final storage = _InMemoryStorage();
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/auth/whatsapp/verify-otp')) {
          return http.Response(
            jsonEncode({
              'user': {
                'id': 'u-drv-1',
                'phoneNumber': '+918888888888',
                'firstName': 'User',
                'role': 'DRIVER',
                'kycStatus': 'DRAFT',
              },
              'tokens': {
                'accessToken': 'a.b.c',
                'refreshToken': 'r.t.k',
              },
            }),
            200,
          );
        }
        if (req.url.path.endsWith('/crew/profile/me')) {
          return http.Response(
            jsonEncode({'serviceType': 'DRIVER', 'kycStatus': 'DRAFT'}),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final repo = HttpAuthRepository(
        client: client,
        storage: storage,
      );

      await expectLater(
        () => repo.verifyWhatsAppOtp(
          phoneNumber: '8888888888',
          otp: '654321',
          targetRole: 'MECHANIC',
        ),
        throwsA(
          isA<AuthException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.message, 'message', contains("I'M A DRIVER")),
        ),
      );
      expect(await repo.getSavedAccessToken(), isNull);
    });

    test('allows brand-new DRAFT user without crew profile to initialize as MECHANIC', () async {
      final storage = _InMemoryStorage();
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/auth/whatsapp/verify-otp')) {
          return http.Response(
            jsonEncode({
              'user': {
                'id': 'u-new-1',
                'phoneNumber': '+917777777777',
                'firstName': 'User',
                'role': 'DRIVER',
                'kycStatus': 'DRAFT',
              },
              'tokens': {
                'accessToken': 'a.b.c',
                'refreshToken': 'r.t.k',
              },
            }),
            200,
          );
        }
        if (req.url.path.endsWith('/crew/profile/me')) {
          return http.Response('{}', 404);
        }
        return http.Response('{}', 404);
      });

      final repo = HttpAuthRepository(
        client: client,
        storage: storage,
      );

      final res = await repo.verifyWhatsAppOtp(
        phoneNumber: '7777777777',
        otp: '654321',
        targetRole: 'MECHANIC',
      );
      expect(res.user.id, 'u-new-1');
    });
  });

  group('Fresh-install permission & socket reconnect recovery', () {
    test('driverLocationStreamProvider skips denied GPS stream and starts once granted', () async {
      final repo = _PermissionReactiveLocationRepo();
      final container = ProviderContainer(
        overrides: [locationRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      // Initial check with denied permission must NOT call getDriverLocationStream
      final sub = container.listen(driverLocationStreamProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      expect(repo.streamCalls, 0);

      // Grant permission & trigger request -> stream auto-starts without container restart
      repo.currentPermission = LocationPermissionStatus.granted;
      await container.read(locationPermissionProvider.notifier).request();
      await Future<void>.delayed(Duration.zero);

      expect(repo.streamCalls, 1);
      expect(sub.read().value?.latitude, 23.0225);
      sub.close();
    });

    test('CrewLocationSocketService invokes onConnected on connect and reconnect', () {
      _FakeCrewSocket? socket;
      final service = CrewLocationSocketService(
        socketFactory: (url, opts) {
          socket = _FakeCrewSocket(opts);
          return socket!;
        },
      );

      var connectedHits = 0;
      service.connect(
        crewId: 'crew-99',
        accessToken: 'h.p.s',
        onConnected: () => connectedHits++,
      );

      socket!.connected = true;
      socket!.trigger('connect');
      expect(connectedHits, 1);

      socket!.trigger('reconnect');
      expect(connectedHits, 2);
    });

    test('ensureConnected reconnects disconnected sockets and dedupe handles distinct deliveries', () {
      _FakeCrewSocket? notifSocket;
      final notifService = CrewNotificationSocketService(
        socketFactory: (url, opts) {
          notifSocket = _FakeCrewSocket(opts);
          return notifSocket!;
        },
      );

      final receivedOffers = <String>[];
      notifService.connect(
        userId: 'user-1',
        accessToken: 'a.b.c',
        onNewJobOffer: (offer) => receivedOffers.add(offer.id),
      );

      expect(notifService.ensureConnected(), isFalse);
      expect(notifSocket!.connectCalls, 1);

      notifSocket!.connected = true;
      expect(notifService.ensureConnected(), isTrue);
      expect(notifSocket!.connectCalls, 1);

      // Burst duplicate on notification:new + notification:alert is collapsed,
      // while a distinct booking offer still delivers immediately.
      notifSocket!.trigger('notification:new', {
        'id': 'n-1',
        'type': 'NEW_JOB_OFFER',
        'data': {'bookingId': 'bk-1', 'serviceType': 'DRIVER'},
      });
      notifSocket!.trigger('notification:alert', {
        'id': 'n-2',
        'type': 'NEW_JOB_OFFER',
        'data': {'bookingId': 'bk-1', 'serviceType': 'DRIVER'},
      });
      notifSocket!.trigger('notification:new', {
        'id': 'n-3',
        'type': 'NEW_JOB_OFFER',
        'data': {'bookingId': 'bk-2', 'serviceType': 'MECHANIC'},
      });
      expect(receivedOffers, ['bk-1', 'bk-2']);
    });

    test('declineOffer blocks re-polling of declined booking while admitting other Driver/Mechanic offers', () async {
      SharedPreferences.setMockInitialValues({});
      final authRepo = _FakeAuthRepository(
        user: const AuthUser(
          id: 'crew-u-1',
          phoneNumber: '+919999999999',
          role: 'MECHANIC',
          kycStatus: 'APPROVED',
        ),
        token: 'hdr.eyJzdWIiOiJjcmV3LXUtMSJ9.sig',
      );
      final bookingRepo = _FakeBookingRepository();
      const offer1 = BookingItem(
        id: 'bk-decline-1',
        bookingCode: 'OB-DEC-1',
        status: BookingStatus.dispatched,
        serviceType: BookingServiceType.mechanic,
        fare: BookingFare(estimatedFare: 500),
      );
      const offer2 = BookingItem(
        id: 'bk-next-2',
        bookingCode: 'OB-NEXT-2',
        status: BookingStatus.dispatched,
        serviceType: BookingServiceType.driver,
        fare: BookingFare(estimatedFare: 350),
      );
      bookingRepo.myBookings = [offer1];

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          bookingRepositoryProvider.overrideWithValue(bookingRepo),
          dutyRepositoryProvider.overrideWithValue(_FakeDutyRepository()),
        ],
      );
      addTearDown(container.dispose);

      // Force auth build
      await container.read(authNotifierProvider.notifier).restoreSession();
      container.read(activeBookingProvider);
      await container.read(myBookingsProvider.notifier).refresh();

      expect(container.read(activeBookingProvider).booking?.id, 'bk-decline-1');

      // Decline offer1 -> state clears & stays declined even if GET /bookings/my
      // still returns offer1 on the next poll
      container.read(activeBookingProvider.notifier).declineOffer('bk-decline-1');
      expect(container.read(activeBookingProvider).booking, isNull);
      expect(
        container.read(activeBookingProvider).declinedOfferIds,
        contains('bk-decline-1'),
      );

      await container.read(myBookingsProvider.notifier).refresh();
      expect(container.read(activeBookingProvider).booking, isNull);

      // Even direct socket delivery of offer1 is ignored during cooldown,
      // while offer2 is immediately admitted.
      container.read(activeBookingProvider.notifier).receiveJobOffer(offer1);
      expect(container.read(activeBookingProvider).booking, isNull);

      container.read(activeBookingProvider.notifier).receiveJobOffer(offer2);
      expect(container.read(activeBookingProvider).booking?.id, 'bk-next-2');
    });

    test('CrewSocketCoordinator emits free ping on permission grant, after complete, and recovers on app resume', () async {
      SharedPreferences.setMockInitialValues({});
      final authRepo = _FakeAuthRepository(
        user: const AuthUser(
          id: 'crew-u-2',
          phoneNumber: '+918888888888',
          role: 'MECHANIC',
          kycStatus: 'APPROVED',
        ),
        token: 'hdr.eyJzdWIiOiJjcmV3LXUtMiJ9.sig',
      );
      final locationRepo = _PermissionReactiveLocationRepo();
      final bookingRepo = _FakeBookingRepository();
      _FakeCrewSocket? notifSocket;
      _FakeCrewSocket? locSocket;

      final notifService = CrewNotificationSocketService(
        socketFactory: (_, opts) {
          notifSocket = _FakeCrewSocket(opts);
          return notifSocket!;
        },
      );
      final locService = CrewLocationSocketService(
        socketFactory: (_, opts) {
          locSocket = _FakeCrewSocket(opts);
          return locSocket!;
        },
      );

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          locationRepositoryProvider.overrideWithValue(locationRepo),
          bookingRepositoryProvider.overrideWithValue(bookingRepo),
          dutyRepositoryProvider.overrideWithValue(_FakeDutyRepository(online: true)),
          notificationSocketServiceProvider.overrideWithValue(notifService),
          locationSocketServiceProvider.overrideWithValue(locService),
        ],
      );
      addTearDown(container.dispose);

      container.listen(crewSocketCoordinatorProvider, (_, _) {});
      await container.read(authNotifierProvider.notifier).restoreSession();
      await container.read(dutyStateProvider.notifier).fetchDutyStatus();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      // Socket created in Pass 1 while permission was denied -> 0 pings emitted
      expect(locSocket, isNotNull);
      locSocket!.connected = true;
      locSocket!.trigger('connect');
      notifSocket!.connected = true;
      notifSocket!.trigger('connect');
      expect(locSocket!.emitted, isEmpty);

      // Grant permission -> Pass 2 immediately emits free location ping (no jobId)
      locationRepo.currentPermission = LocationPermissionStatus.granted;
      await container.read(locationPermissionProvider.notifier).request();
      await Future<void>.delayed(const Duration(milliseconds: 30));

      final firstPings = locSocket!.emitted
          .where((e) => e.event == 'crew:location_ping')
          .toList();
      expect(firstPings, isNotEmpty);
      expect((firstPings.last.data as Map).containsKey('jobId'), isFalse);

      // Start an active mechanic job, then complete it -> immediately emits free ping (no jobId)
      container.read(activeBookingProvider.notifier).setDispatched(
        const BookingItem(
          id: 'bk-mech-run-1',
          bookingCode: 'OB-M-1',
          status: BookingStatus.inProgress,
          serviceType: BookingServiceType.mechanic,
          fare: BookingFare(estimatedFare: 450),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final beforeCompleteCount = locSocket!.emitted.length;

      final ok = await container
          .read(activeBookingProvider.notifier)
          .complete('bk-mech-run-1');
      expect(ok, isTrue);
      container
          .read(activeBookingProvider.notifier)
          .clearCompletedIfBooking('bk-mech-run-1');
      await Future<void>.delayed(const Duration(milliseconds: 30));

      final afterCompletePings = locSocket!.emitted
          .skip(beforeCompleteCount)
          .where((e) => e.event == 'crew:location_ping')
          .toList();
      expect(afterCompletePings, isNotEmpty);
      expect((afterCompletePings.last.data as Map).containsKey('jobId'), isFalse);

      // Simulate OS background disconnect -> onAppResumed() reconnects both sockets
      locSocket!.connected = false;
      notifSocket!.connected = false;
      final prevLocConnects = locSocket!.connectCalls;
      final prevNotifConnects = notifSocket!.connectCalls;

      await container.read(crewSocketCoordinatorProvider.notifier).onAppResumed();
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(locSocket!.connectCalls, greaterThan(prevLocConnects));
      expect(notifSocket!.connectCalls, greaterThan(prevNotifConnects));
    });
  });

  group('Completion receipt earnings resolution', () {
    test('HttpBookingRepository.completeBooking hydrates fare via sibling earning and GET /bookings/:id fallback', () async {
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/complete')) {
          return http.Response(
            jsonEncode({
              'booking': {
                'id': 'bk-complete-1',
                'bookingCode': 'OB-COMP-1',
                'status': 'COMPLETED',
                'serviceType': 'DRIVER',
              },
            }),
            200,
          );
        }
        if (req.url.path.endsWith('/bookings/bk-complete-1')) {
          return http.Response(
            jsonEncode({
              'id': 'bk-complete-1',
              'bookingCode': 'OB-COMP-1',
              'status': 'COMPLETED',
              'serviceType': 'DRIVER',
              'finalFare': 800,
              'crewEarning': 680,
              'platformFee': 120,
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final repo = HttpBookingRepository(
        client: client,
        authRepository: _FakeAuthRepository(
          user: const AuthUser(
            id: 'crew-1',
            phoneNumber: '+919999999999',
            role: 'DRIVER',
            kycStatus: 'APPROVED',
          ),
          token: 'a.b.c',
        ),
        baseUrl: 'https://api.obpark.in',
      );

      final item = await repo.completeBooking('bk-complete-1');
      expect(item.fare.finalFare, 800);
      expect(item.fare.crewEarning, 680);
      expect(item.fare.platformFee, 120);
    });

    test('TripCompletedDetails.resolveFromBooking falls back to pre-completion fare when complete omits fare', () {
      const incompleteResult = BookingItem(
        id: 'bk-drv-99',
        bookingCode: 'OB-DRV-99',
        status: BookingStatus.completed,
        serviceType: BookingServiceType.driver,
        fare: BookingFare(),
      );
      const preComplete = BookingItem(
        id: 'bk-drv-99',
        bookingCode: 'OB-DRV-99',
        status: BookingStatus.inProgress,
        serviceType: BookingServiceType.driver,
        fare: BookingFare(estimatedFare: 600),
      );

      final resolved = TripCompletedDetails.resolveFromBooking(
        completed: incompleteResult,
        fallback: preComplete,
        partnerName: 'Nikhil',
      );

      expect(resolved.tripFare, 600);
      expect(resolved.earnedAmount, 510);
      expect(resolved.platformFee, 90);
    });

    testWidgets('TripCompletedScreen upgrades zero amount live once myBookingsProvider finishes loading settled fare', (tester) async {
      final authRepo = _FakeAuthRepository(
        user: const AuthUser(
          id: 'crew-live-1',
          phoneNumber: '+919876543210',
          role: 'DRIVER',
          kycStatus: 'APPROVED',
        ),
        token: 'a.b.c',
      );
      final bookingRepo = _FakeBookingRepository()
        ..myBookings = const [
          BookingItem(
            id: 'bk-live-1',
            bookingCode: 'OB-LIVE-1',
            status: BookingStatus.completed,
            serviceType: BookingServiceType.driver,
            fare: BookingFare(
              estimatedFare: 1000,
              finalFare: 1000,
              crewEarning: 850,
              platformFee: 150,
            ),
          ),
        ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(authRepo),
            bookingRepositoryProvider.overrideWithValue(bookingRepo),
          ],
          child: const MaterialApp(
            home: TripCompletedScreen(
              partnerType: PartnerType.driver,
              partnerName: 'Nikhil',
              details: TripCompletedDetails(
                tripId: 'OB-LIVE-1',
                bookingId: 'bk-live-1',
                partnerName: 'Nikhil',
                earnedAmount: 0,
                pickupLocation: 'Pickup A',
                dropLocation: 'Drop B',
                timestampText: 'Just now',
                rideCategory: 'Driver Trip',
                distanceKm: 10,
                durationText: '20m',
                tripFare: 0,
                platformFee: 0,
                paymentMethod: 'Wallet Transfer',
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('₹ 850.00'), findsWidgets);
      expect(find.text('₹ 1,000.00'), findsWidgets);
    });
  });
}
