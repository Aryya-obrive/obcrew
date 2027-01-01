import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

import '../../domain/entities/booking_models.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/booking_repository.dart';
import '../services/crew_api_client.dart';

/// Concrete HTTP repository for booking lifecycle operations.
/// All endpoints require a valid Bearer access token.
/// Single-retry on 401 using stored refresh token.
class HttpBookingRepository implements BookingRepository {
  final CrewApiClient _api;

  HttpBookingRepository({
    http.Client? client,
    AuthRepository? authRepository,
    String? baseUrl,
  }) : _api = CrewApiClient(
          client: client,
          authRepository: authRepository,
          baseUrl: baseUrl,
        );

  String get _baseUrl => _api.baseUrl;

  Future<http.Response> _get(Uri uri) =>
      _api.get(uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path);

  Future<http.Response> _post(Uri uri, {Map<String, dynamic>? body}) =>
      _api.post(uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path, body: body);

  /// Parses a backend error message from response body.
  String _parseError(http.Response response, String fallback) =>
      CrewApiClient.extractErrorMessage(response, fallback);

  /// Wraps a [BookingItem] from a successful JSON response.
  BookingItem _parseBooking(http.Response response, String context) {
    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        final bookingMap = decoded['data'] is Map
            ? decoded['data'] as Map
            : (decoded['booking'] is Map ? decoded['booking'] as Map : decoded);
        return BookingItem.fromJson(Map<String, dynamic>.from(bookingMap));
      }
    }
    throw BookingException(
      _parseError(response, 'Failed to $context (${response.statusCode}).'),
      statusCode: response.statusCode,
    );
  }

  @override
  Future<List<BookingItem>> getMyBookings() async {
    try {
      final response = await _get(
        Uri.parse('$_baseUrl/bookings/my'),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final list = data is List ? data : (data is Map ? data['items'] ?? data['data'] ?? [] : []);
        final rawList = list is List ? list : [];
        final items = <BookingItem>[];
        for (final item in rawList) {
          if (item is Map) {
            try {
              items.add(BookingItem.fromJson(Map<String, dynamic>.from(item)));
            } catch (_) {}
          }
        }
        return items;
      }
      throw BookingException(
        _parseError(response, 'Failed to fetch bookings (${response.statusCode}).'),
        statusCode: response.statusCode,
      );
    } on TimeoutException {
      throw const BookingException('Bookings request timed out. Check your connection.');
    } on SocketException {
      throw const BookingException('No internet connection. Please check your network.');
    } catch (e) {
      if (e is BookingException) rethrow;
      throw BookingException('Unexpected error fetching bookings: $e');
    }
  }

  @override
  Future<BookingItem> getBookingById(String id) async {
    try {
      final response = await _get(
        Uri.parse('$_baseUrl/bookings/$id'),
      );
      return _parseBooking(response, 'fetch booking details');
    } on TimeoutException {
      throw const BookingException('Request timed out.');
    } on SocketException {
      throw const BookingException('No internet connection.');
    } catch (e) {
      if (e is BookingException) rethrow;
      throw BookingException('Unexpected error: $e');
    }
  }

  @override
  Future<BookingItem> acceptBooking(String id) async {
    try {
      final response = await _post(Uri.parse('$_baseUrl/bookings/$id/accept'));
      if (response.statusCode == 409) {
        throw const BookingException(
          'This booking was already accepted by another partner.',
          statusCode: 409,
        );
      }
      return _parseBooking(response, 'accept booking');
    } on TimeoutException {
      throw const BookingException('Accept request timed out.');
    } on SocketException {
      throw const BookingException('No internet connection.');
    } catch (e) {
      if (e is BookingException) rethrow;
      throw BookingException('Unexpected error accepting booking: $e');
    }
  }

  @override
  Future<BookingItem> acceptMechanicJob(
    String id, {
    int? estimatedArrivalMinutes,
  }) async {
    try {
      final response = await _post(
        Uri.parse('$_baseUrl/mechanic/dispatch/$id/accept'),
        body: estimatedArrivalMinutes != null
            ? {'estimatedArrivalMinutes': estimatedArrivalMinutes.clamp(5, 90)}
            : null,
      );
      if (response.statusCode == 409) {
        throw const BookingException(
          'This booking was already accepted by another partner.',
          statusCode: 409,
        );
      }
      return _parseBooking(response, 'accept mechanic job');
    } on TimeoutException {
      throw const BookingException('Accept request timed out.');
    } on SocketException {
      throw const BookingException('No internet connection.');
    } catch (e) {
      if (e is BookingException) rethrow;
      throw BookingException('Unexpected error accepting mechanic job: $e');
    }
  }

  @override
  Future<BookingItem> arriveAtPickup(String id) async {
    try {
      final response = await _post(Uri.parse('$_baseUrl/bookings/$id/arrive'));
      return _parseBooking(response, 'mark arrival');
    } on TimeoutException {
      throw const BookingException('Arrive request timed out.');
    } on SocketException {
      throw const BookingException('No internet connection.');
    } catch (e) {
      if (e is BookingException) rethrow;
      throw BookingException('Unexpected error marking arrival: $e');
    }
  }

  @override
  Future<BookingItem> arriveMechanicAtSite(String id) async {
    try {
      final response =
          await _post(Uri.parse('$_baseUrl/mechanic/dispatch/$id/arrive'));
      return _parseBooking(response, 'mark mechanic arrival');
    } on TimeoutException {
      throw const BookingException('Arrive request timed out.');
    } on SocketException {
      throw const BookingException('No internet connection.');
    } catch (e) {
      if (e is BookingException) rethrow;
      throw BookingException('Unexpected error marking mechanic arrival: $e');
    }
  }

  @override
  Future<BookingItem> startBooking(String id, String otp) async {
    try {
      final response = await _post(
        Uri.parse('$_baseUrl/bookings/$id/start'),
        body: {'otp': otp},
      );
      if (response.statusCode == 400) {
        throw const BookingException(
          'Invalid OTP. Please verify the 4-digit code with the customer.',
          statusCode: 400,
        );
      }
      return _parseBooking(response, 'start booking');
    } on TimeoutException {
      throw const BookingException('Start request timed out.');
    } on SocketException {
      throw const BookingException('No internet connection.');
    } catch (e) {
      if (e is BookingException) rethrow;
      throw BookingException('Unexpected error starting booking: $e');
    }
  }

  @override
  Future<BookingItem> completeBooking(String id) async {
    try {
      final response = await _post(Uri.parse('$_baseUrl/bookings/$id/complete'));
      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          final inner = decoded['data'] is Map
              ? decoded['data'] as Map
              : (decoded['booking'] is Map ? decoded['booking'] as Map : decoded);
          final merged = Map<String, dynamic>.from(inner);

          // Merge any sibling earning / settlement fields returned at the top
          // level or nested under 'earning' / 'walletEarning' / 'payment'.
          void mergeFareKeys(dynamic source) {
            if (source is! Map) return;
            const keys = [
              'finalFare',
              'finalAmount',
              'totalAmount',
              'totalFare',
              'estimatedFare',
              'crewEarning',
              'netCrewEarning',
              'netEarnings',
              'netEarning',
              'earning',
              'platformFee',
              'platformCommission',
              'paymentMethod',
              'distanceKm',
              'durationMinutes',
            ];
            for (final k in keys) {
              if (source[k] != null && source[k] is! Map) {
                merged[k] ??= source[k];
              }
            }
          }

          mergeFareKeys(decoded['earning']);
          mergeFareKeys(decoded['walletEarning']);
          mergeFareKeys(decoded['payment']);
          mergeFareKeys(decoded);

          // Ensure finalFare recognizes totalFare if present
          merged['finalFare'] ??= merged['totalFare'];

          var item = BookingItem.fromJson(merged);
          final hasAmount = item.fare.effectiveFare > 0 ||
              (item.fare.crewEarning != null && item.fare.crewEarning! > 0);
          if (!hasAmount) {
            try {
              final fresh = await getBookingById(id);
              item = item.copyWith(
                fare: BookingFare(
                  estimatedFare:
                      item.fare.estimatedFare ?? fresh.fare.estimatedFare,
                  finalFare: item.fare.finalFare ?? fresh.fare.finalFare,
                  crewEarning: item.fare.crewEarning ?? fresh.fare.crewEarning,
                  platformFee: item.fare.platformFee ?? fresh.fare.platformFee,
                  paymentMethod:
                      item.fare.paymentMethod ?? fresh.fare.paymentMethod,
                ),
                distanceKm: item.distanceKm ?? fresh.distanceKm,
                durationMinutes: item.durationMinutes ?? fresh.durationMinutes,
                customer: item.customer ?? fresh.customer,
                vehicle: item.vehicle ?? fresh.vehicle,
                pickupAddress: item.pickupAddress ?? fresh.pickupAddress,
                dropoffAddress: item.dropoffAddress ?? fresh.dropoffAddress,
                activeQuote: item.activeQuote ?? fresh.activeQuote,
              );
            } catch (_) {}
          }
          return item;
        }
      }
      return _parseBooking(response, 'complete booking');
    } on TimeoutException {
      throw const BookingException('Complete request timed out.');
    } on SocketException {
      throw const BookingException('No internet connection.');
    } catch (e) {
      if (e is BookingException) rethrow;
      throw BookingException('Unexpected error completing booking: $e');
    }
  }

  @override
  Future<BookingItem> cancelBooking(String id, String reason) async {
    try {
      final response = await _post(
        Uri.parse('$_baseUrl/bookings/$id/cancel'),
        body: {'reason': reason},
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return _parseBooking(response, 'cancel booking');
      }
      throw BookingException(
        _parseError(
            response, 'Failed to cancel booking (${response.statusCode}).'),
        statusCode: response.statusCode,
      );
    } on TimeoutException {
      throw const BookingException('Cancel request timed out.');
    } on SocketException {
      throw const BookingException('No internet connection.');
    } catch (e) {
      if (e is BookingException) rethrow;
      throw BookingException('Unexpected error cancelling booking: $e');
    }
  }

  @override
  Future<CrewRatingResult> rateCustomer(
    String id, {
    required int score,
    String? comment,
  }) async {
    try {
      final response = await _post(
        Uri.parse('$_baseUrl/bookings/$id/crew-rate'),
        body: {
          'score': score.clamp(1, 5),
          if (comment != null && comment.trim().isNotEmpty)
            'notes': comment.trim(),
        },
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return CrewRatingResult.fromJson(decoded);
      }
      throw BookingException(
        _parseError(
            response, 'Failed to submit rating (${response.statusCode}).'),
        statusCode: response.statusCode,
      );
    } on TimeoutException {
      throw const BookingException('Rating submission timed out.');
    } on SocketException {
      throw const BookingException('No internet connection.');
    } catch (e) {
      if (e is BookingException) rethrow;
      throw BookingException('Unexpected error submitting rating: $e');
    }
  }

  @override
  Future<IncidentReportResult> reportIncident(
    String id, {
    required String type,
    required String description,
  }) async {
    try {
      final response = await _post(
        Uri.parse('$_baseUrl/bookings/$id/incident'),
        body: {
          'type': type,
          'description': description.trim(),
        },
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return IncidentReportResult.fromJson(decoded);
      }
      throw BookingException(
        _parseError(
            response, 'Failed to report incident (${response.statusCode}).'),
        statusCode: response.statusCode,
      );
    } on TimeoutException {
      throw const BookingException('Incident report timed out.');
    } on SocketException {
      throw const BookingException('No internet connection.');
    } catch (e) {
      if (e is BookingException) rethrow;
      throw BookingException('Unexpected error reporting incident: $e');
    }
  }

  @override
  Future<IncidentReportResult> getIncidentById(String incidentId) async {
    try {
      final response = await _get(
        Uri.parse('$_baseUrl/incidents/$incidentId'),
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return IncidentReportResult.fromJson(decoded);
      }
      throw BookingException(
        _parseError(
            response, 'Failed to fetch incident (${response.statusCode}).'),
        statusCode: response.statusCode,
      );
    } on TimeoutException {
      throw const BookingException('Incident lookup timed out.');
    } on SocketException {
      throw const BookingException('No internet connection.');
    } catch (e) {
      if (e is BookingException) rethrow;
      throw BookingException('Unexpected error fetching incident: $e');
    }
  }

  @override
  Future<MechanicCustomerContact> getMechanicCustomerContact(String bookingId) async {
    try {
      final response = await _get(Uri.parse('$_baseUrl/mechanic/intake/contact/$bookingId'));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return MechanicCustomerContact.fromJson(decoded);
      }
      if (response.statusCode == 403) {
        throw BookingException(
          _parseError(
            response,
            'Customer contact is only available for your active assigned mechanic bookings.',
          ),
          statusCode: 403,
        );
      }
      throw BookingException(
        _parseError(response, 'Failed to fetch customer contact (${response.statusCode}).'),
        statusCode: response.statusCode,
      );
    } on TimeoutException {
      throw const BookingException('Contact request timed out.');
    } on SocketException {
      throw const BookingException('No internet connection.');
    } catch (e) {
      if (e is BookingException) rethrow;
      throw BookingException('Unexpected error fetching customer contact: $e');
    }
  }

  @override
  Future<RepairQuoteResult> submitMechanicQuote(
    String bookingId,
    RepairQuoteSubmission submission,
  ) async {
    try {
      final response = await _post(
        Uri.parse('$_baseUrl/mechanic/quote/$bookingId/submit'),
        body: submission.toJson(),
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return RepairQuoteResult.fromJson(decoded);
      }
      throw BookingException(
        _parseError(response, 'Failed to submit quote (${response.statusCode}).'),
        statusCode: response.statusCode,
      );
    } on TimeoutException {
      throw const BookingException('Quote submission timed out.');
    } on SocketException {
      throw const BookingException('No internet connection.');
    } catch (e) {
      if (e is BookingException) rethrow;
      throw BookingException('Unexpected error submitting quote: $e');
    }
  }

  @override
  Future<RepairQuoteResult?> getMechanicQuote(String bookingId) async {
    try {
      final response = await _get(
        Uri.parse('$_baseUrl/mechanic/quote/$bookingId'),
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return RepairQuoteResult.fromJson(decoded);
        }
      }
    } catch (_) {}
    return null;
  }
}
