import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:obcrew_app/data/repositories/http_booking_repository.dart';
import 'package:obcrew_app/data/repositories/http_earnings_repository.dart';
import 'package:obcrew_app/domain/entities/auth/auth_models.dart';
import 'package:obcrew_app/domain/entities/earnings_models.dart';
import 'package:obcrew_app/domain/entities/partner_type.dart';
import 'package:obcrew_app/domain/repositories/auth_repository.dart';
import 'package:obcrew_app/providers/auth_provider.dart';
import 'package:obcrew_app/providers/booking_provider.dart';
import 'package:obcrew_app/providers/earnings_provider.dart';

class _FakeAuthRepo implements AuthRepository {
  AuthUser? currentUser;

  _FakeAuthRepo(this.currentUser);

  @override
  Future<AuthUser?> getCrewProfile() async => currentUser;

  @override
  Future<String?> getSavedAccessToken() async => 'fake-token';

  @override
  Future<AuthUser?> getSavedUser() async => currentUser;

  @override
  Future<bool> isAuthenticated() async => currentUser != null;

  @override
  Future<void> logout() async {
    currentUser = null;
  }

  @override
  Future<AuthTokens?> refreshToken() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthNotifier extends AuthNotifier {
  final AuthState _initial;
  _FakeAuthNotifier(this._initial);

  @override
  AuthState build() => _initial;

  void setTestState(AuthState next) {
    state = next;
  }
}

void main() {
  group('Live Data Sync & Cross-Account Cache Isolation Tests', () {
    test('EarningsData.initial() starts at zero with empty transactions (no fake numbers)', () {
      final initial = EarningsData.initial();
      expect(initial.estimatedFare, 0.0);
      expect(initial.totalEarnings, 0.0);
      expect(initial.thisWeekEarnings, 0.0);
      expect(initial.transactions, isEmpty);
      expect(initial.chartPoints.every((p) => p.amount == 0.0), isTrue);
    });

    test('WalletData and WalletEarningItem parse both live backend and Phase 3B PDF field names', () {
      final wallet = WalletData.fromJson({
        'crewProfileId': 'c1',
        'currentBalance': 85.0,
        'totalEarned': 185.0,
        'totalPaid': 100.0,
        'pendingPayout': 85.0,
      });
      expect(wallet.pendingBalance, 85.0);
      expect(wallet.lifetimeEarnings, 185.0);
      expect(wallet.totalPaidOut, 100.0);

      final item = WalletEarningItem.fromJson({
        'id': 'e1',
        'bookingId': 'OB-626214',
        'grossFare': 100.0,
        'platformCommission': 15.0,
        'netCrewEarning': 85.0,
        'settlementStatus': 'PENDING',
        'createdAt': '2026-11-27T14:53:39.776Z',
      });
      expect(item.bookingCode, 'OB-626214');
      expect(item.totalFare, 100.0);
      expect(item.platformFee, 15.0);
      expect(item.netEarnings, 85.0);
      expect(item.isPaidOut, isFalse);
    });

    test('HttpEarningsRepository.clearCache() wipes cached wallet & history cleanly', () async {
      final mockClient = MockClient((req) async {
        if (req.url.path == '/crew/wallet') {
          return http.Response(
            jsonEncode({
              'wallet': {
                'pendingBalance': 85,
                'pendingJobCount': 1,
                'totalPaidOut': 0,
                'lifetimeEarnings': 85,
              }
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'earnings': [
              {
                'earningId': 'a1',
                'bookingCode': 'OB-626214',
                'serviceType': 'DRIVER',
                'totalFare': 100,
                'platformFee': 15,
                'netEarnings': 85,
                'isPaidOut': false,
                'completedAt': '2026-11-27T14:53:39.034Z',
              }
            ]
          }),
          200,
        );
      });

      final repo = HttpEarningsRepository(
        client: mockClient,
        authRepository: _FakeAuthRepo(null),
      );
      await repo.refreshEarnings(partnerId: 'driver-1', partnerType: PartnerType.driver);

      expect(
        repo.getCachedEarnings(
          partnerId: 'driver-1',
          period: EarningsPeriod.weekly,
          offset: 0,
          partnerType: PartnerType.driver,
        ),
        isNotNull,
      );

      repo.clearCache();

      expect(
        repo.getCachedEarnings(
          partnerId: 'driver-1',
          period: EarningsPeriod.weekly,
          offset: 0,
          partnerType: PartnerType.driver,
        ),
        isNull,
      );
    });

    test('Switching/logging out user in authNotifierProvider resets earningsRepositoryProvider and myBookingsProvider', () {
      final mechUser = const AuthUser(
        id: 'mech-1',
        phoneNumber: '6666622222',
        role: 'MECHANIC',
        kycStatus: 'APPROVED',
      );
      final authNotifier = _FakeAuthNotifier(
        AuthState.authenticated(mechUser),
      );

      final container = ProviderContainer(
        overrides: [
          authNotifierProvider.overrideWith(() => authNotifier),
          authRepositoryProvider.overrideWithValue(_FakeAuthRepo(mechUser)),
        ],
      );
      addTearDown(container.dispose);

      // Initialize authNotifierProvider before inspecting dependent providers
      container.read(authNotifierProvider);
      final repo1 = container.read(earningsRepositoryProvider);

      // Logout -> user becomes null
      authNotifier.setTestState(AuthState.unauthenticated());
      final bookingsAfterLogout = container.read(myBookingsProvider);
      expect(bookingsAfterLogout.bookings, isEmpty);
      expect(bookingsAfterLogout.isLoading, isFalse);

      // Login as Driver -> new repository instance is created
      authNotifier.setTestState(
        AuthState.authenticated(
          const AuthUser(
            id: 'drv-2',
            phoneNumber: '8753000825',
            role: 'DRIVER',
            kycStatus: 'APPROVED',
          ),
        ),
      );
      final repo2 = container.read(earningsRepositoryProvider);
      expect(identical(repo1, repo2), isFalse);
    });

    test('HttpBookingRepository.rateCustomer sends "notes" field matching Swagger CrewRateCustomerDto', () async {
      late Map<String, dynamic> capturedBody;
      final mockClient = MockClient((req) async {
        capturedBody = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Rated',
            'score': 5,
          }),
          201,
        );
      });

      final repo = HttpBookingRepository(
        client: mockClient,
        authRepository: _FakeAuthRepo(null),
      );
      await repo.rateCustomer('booking-1', score: 5, comment: 'Great passenger');

      expect(capturedBody['score'], 5);
      expect(capturedBody['notes'], 'Great passenger');
      expect(capturedBody.containsKey('comment'), isFalse);
    });

    test('WalletEarningItem matches both UUID bookingId and bookingCode across nested payloads', () {
      final item = WalletEarningItem.fromJson({
        'id': 'earn-99',
        'booking': {
          'id': 'uuid-booking-42',
          'bookingCode': 'OB-MECH-4242',
          'serviceType': 'MECHANIC',
        },
        'grossFare': '1200.00',
        'platformCommission': '180.00',
        'netCrewEarning': '1020.00',
        'settlementStatus': 'PENDING',
      });

      expect(item.bookingId, 'uuid-booking-42');
      expect(item.bookingCode, 'OB-MECH-4242');
      expect(item.totalFare, 1200.0);
      expect(item.platformFee, 180.0);
      expect(item.netEarnings, 1020.0);
      expect(
        item.matchesBooking(
          id: 'uuid-booking-42',
          code: null,
          shortId: 'OB-UUID-BOO',
        ),
        isTrue,
      );
      expect(
        item.matchesBooking(
          id: 'other-id',
          code: 'OB-MECH-4242',
          shortId: 'OB-MECH-4242',
        ),
        isTrue,
      );
    });
  });
}
