import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:obcrew_app/data/repositories/http_booking_repository.dart';
import 'package:obcrew_app/data/repositories/http_earnings_repository.dart';
import 'package:obcrew_app/data/repositories/http_kyc_repository.dart';
import 'package:obcrew_app/domain/entities/auth/auth_models.dart';
import 'package:obcrew_app/domain/entities/bank_details.dart';
import 'package:obcrew_app/domain/entities/booking_models.dart';
import 'package:obcrew_app/domain/repositories/auth_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthRepo implements AuthRepository {
  String _token;
  int refreshCalls = 0;

  _FakeAuthRepo(this._token);

  @override
  Future<String?> getSavedAccessToken() async => _token;

  @override
  Future<AuthTokens?> refreshToken() async {
    refreshCalls++;
    _token = 'refreshed-jwt';
    return const AuthTokens(
      accessToken: 'refreshed-jwt',
      refreshToken: 'refreshed-rt',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('HttpKycRepository tests', () {
    test('uploadDocument retries once on 401 and does not fall back to fake success on 500', () async {
      final tmpDir = Directory.systemTemp.createTempSync('obcrew_kyc_test_');
      addTearDown(() => tmpDir.deleteSync(recursive: true));
      final docFile = File('${tmpDir.path}/pan.jpg')..writeAsBytesSync([1, 2, 3]);

      final auth = _FakeAuthRepo('stale-jwt');
      var attempts = 0;
      final client = MockClient.streaming((request, bodyStream) async {
        attempts++;
        expect(request.url.path, '/crew/documents/upload');
        if (attempts == 1) {
          expect(request.headers['Authorization'], 'Bearer stale-jwt');
          return http.StreamedResponse(Stream.value(utf8.encode('Unauthorized')), 401);
        }
        expect(request.headers['Authorization'], 'Bearer refreshed-jwt');
        return http.StreamedResponse(Stream.value(utf8.encode('{"ok":true}')), 201);
      });

      final repo = HttpKycRepository(
        client: client,
        authRepository: auth,
        baseUrl: 'https://api.obpark.in',
      );
      expect(await repo.uploadDocument(filePath: docFile.path, docType: 'PAN'), isTrue);
      expect(auth.refreshCalls, 1);

      // 500 throws AuthException instead of falling back to /media/upload fake success
      final failingClient = MockClient.streaming((request, _) async {
        expect(request.url.path, '/crew/documents/upload');
        return http.StreamedResponse(
          Stream.value(utf8.encode('{"message":"Storage error"}')),
          500,
        );
      });
      final failingRepo = HttpKycRepository(
        client: failingClient,
        authRepository: _FakeAuthRepo('valid-jwt'),
        baseUrl: 'https://api.obpark.in',
      );
      await expectLater(
        () => failingRepo.uploadDocument(filePath: docFile.path, docType: 'PAN'),
        throwsA(isA<AuthException>()),
      );
    });

    test('updateBankDetails throws AuthException on 500 and never stores secrets in SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final auth = _FakeAuthRepo('valid-jwt');
      final client = MockClient((req) async {
        expect(req.url.path, '/crew/bank-details');
        return http.Response(jsonEncode({'message': 'Database unavailable'}), 500);
      });
      final repo = HttpKycRepository(
        client: client,
        authRepository: auth,
        baseUrl: 'https://api.obpark.in',
      );

      await expectLater(
        () => repo.updateBankDetails(
          const BankDetails(
            bankAccountNumber: '123456789012',
            bankIfscCode: 'SBIN0001234',
            bankAccountName: 'Test Crew',
          ),
        ),
        throwsA(isA<AuthException>()),
      );

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);
    });
  });

  group('HttpBookingRepository lifecycle tests', () {
    test('getMyBookings, acceptBooking 409, startBooking 400, completeBooking, and submitMechanicQuote', () async {
      final auth = _FakeAuthRepo('crew-jwt');
      final client = MockClient((req) async {
        switch (req.url.path) {
          case '/bookings/my':
            return http.Response(
              jsonEncode([
                {
                  'id': 'bk-1',
                  'bookingCode': 'OB-101',
                  'status': 'DISPATCHED',
                  'serviceType': 'DRIVER',
                  'pickupAddress': 'Sector 18',
                  'estimatedFare': 350,
                }
              ]),
              200,
            );
          case '/bookings/bk-1/accept':
            return http.Response(jsonEncode({'message': 'Conflict'}), 409);
          case '/bookings/bk-1/start':
            return http.Response(jsonEncode({'message': 'Invalid OTP'}), 400);
          case '/bookings/bk-1/complete':
            return http.Response(
              jsonEncode({
                'data': {
                  'id': 'bk-1',
                  'bookingCode': 'OB-101',
                  'status': 'COMPLETED',
                  'serviceType': 'DRIVER',
                  'pickupAddress': 'Sector 18',
                  'finalFare': 420,
                }
              }),
              200,
            );
          case '/mechanic/quote/bk-m1/submit':
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            expect(body['items'], hasLength(2));
            return http.Response(
              jsonEncode({
                'success': true,
                'quoteId': 'qt-1',
                'status': 'PENDING_APPROVAL',
                'totalPartsCost': 500,
                'totalLaborCost': 300,
                'totalQuoteAmount': 800,
                'itemCount': 2,
              }),
              201,
            );
          default:
            return http.Response('Not Found', 404);
        }
      });

      final repo = HttpBookingRepository(
        client: client,
        authRepository: auth,
        baseUrl: 'https://api.obpark.in',
      );

      final bookings = await repo.getMyBookings();
      expect(bookings, hasLength(1));
      expect(bookings.first.id, 'bk-1');

      await expectLater(
        () => repo.acceptBooking('bk-1'),
        throwsA(isA<BookingException>().having((e) => e.statusCode, 'statusCode', 409)),
      );
      await expectLater(
        () => repo.startBooking('bk-1', '0000'),
        throwsA(isA<BookingException>().having((e) => e.statusCode, 'statusCode', 400)),
      );

      final completed = await repo.completeBooking('bk-1');
      expect(completed.status, BookingStatus.completed);

      final quote = await repo.submitMechanicQuote(
        'bk-m1',
        const RepairQuoteSubmission(
          items: [
            QuoteItem(title: 'Relay', isSparePart: true, quantity: 1, unitPrice: 500),
            QuoteItem(title: 'Labor', isSparePart: false, quantity: 1, unitPrice: 300),
          ],
        ),
      );
      expect(quote.quoteId, 'qt-1');
      expect(quote.totalQuoteAmount, 800);
    });
  });

  group('HttpEarningsRepository tests', () {
    test('getEarnings retries once on 401 and aggregates wallet and history', () async {
      final auth = _FakeAuthRepo('expired-jwt');
      var walletHits = 0;

      final client = MockClient((req) async {
        if (req.url.path == '/crew/wallet') {
          walletHits++;
          if (walletHits == 1 && req.headers['Authorization'] == 'Bearer expired-jwt') {
            return http.Response('Unauthorized', 401);
          }
          expect(req.headers['Authorization'], 'Bearer refreshed-jwt');
          return http.Response(
            jsonEncode({
              'pendingBalance': 1500,
              'lifetimeEarnings': 8500,
              'totalPaidOut': 7000,
              'pendingJobCount': 3,
            }),
            200,
          );
        }
        if (req.url.path == '/crew/wallet/history') {
          return http.Response(
            jsonEncode({
              'items': [
                {
                  'id': 'earn-1',
                  'bookingCode': 'OB-101',
                  'serviceType': 'DRIVER',
                  'netEarnings': 500,
                  'platformFee': 75,
                  'completedAt': DateTime.now().toIso8601String(),
                }
              ],
            }),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      final repo = HttpEarningsRepository(
        client: client,
        authRepository: auth,
        baseUrl: 'https://api.obpark.in',
      );
      final data = await repo.getEarnings(partnerId: 'crew-1');

      expect(auth.refreshCalls, 1);
      expect(data.estimatedFare, 1500);
      expect(data.totalEarnings, 8500);
      expect(data.transactions, hasLength(1));
    });
  });
}
