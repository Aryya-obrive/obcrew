import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

import '../../domain/entities/booking_models.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/booking_repository.dart';
import 'http_auth_repository.dart';

/// Concrete HTTP repository for booking lifecycle operations.
/// All endpoints require a valid Bearer access token.
/// Single-retry on 401 using stored refresh token.
class HttpBookingRepository implements BookingRepository {
  final http.Client _client;
  final AuthRepository _authRepository;
  final String _baseUrl;

  HttpBookingRepository({
    http.Client? client,
    AuthRepository? authRepository,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        _authRepository = authRepository ?? HttpAuthRepository(),
        _baseUrl = baseUrl ?? 'https://api.obpark.in';

  /// Returns authorization headers, refreshing token on the fly if needed.
  Future<Map<String, String>> _getHeaders({bool withJson = true}) async {
    final token = await _authRepository.getSavedAccessToken();
    return {
      if (withJson) 'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  /// Performs a 401-retry GET request.
  Future<http.Response> _get(Uri uri) async {
    var headers = await _getHeaders(withJson: false);
    var response = await _client
        .get(uri, headers: headers)
        .timeout(const Duration(seconds: 15));
    if (response.statusCode == 401) {
      final newTokens = await _authRepository.refreshToken();
      if (newTokens != null) {
        headers['Authorization'] = 'Bearer ${newTokens.accessToken}';
        response = await _client
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 15));
      }
    }
    return response;
  }

  /// Performs a 401-retry POST request with optional JSON body.
  Future<http.Response> _post(Uri uri, {Map<String, dynamic>? body}) async {
    var headers = await _getHeaders();
    final encoded = body != null ? jsonEncode(body) : null;
    var response = await _client
        .post(uri, headers: headers, body: encoded)
        .timeout(const Duration(seconds: 15));
    if (response.statusCode == 401) {
      final newTokens = await _authRepository.refreshToken();
      if (newTokens != null) {
        headers['Authorization'] = 'Bearer ${newTokens.accessToken}';
        response = await _client
            .post(uri, headers: headers, body: encoded)
            .timeout(const Duration(seconds: 15));
      }
    }
    return response;
  }

  /// Parses a backend error message from response body.
  String _parseError(http.Response response, String fallback) {
    try {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final msg = data['message'];
      if (msg is List) return msg.join(', ');
      if (msg is String && msg.isNotEmpty) return msg;
    } catch (_) {}
    return fallback;
  }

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
