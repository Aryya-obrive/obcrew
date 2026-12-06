import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

import '../../domain/entities/agency_invite.dart';
import '../../domain/entities/auth/auth_models.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/duty_repository.dart';
import 'http_auth_repository.dart';

/// Concrete HTTP repository communicating with ObPark live backend
/// for Duty Status (online/offline toggle) and Agency Fleet Invitations.
class HttpDutyRepository implements DutyRepository {
  final http.Client _client;
  final AuthRepository _authRepository;
  final String _baseUrl;

  HttpDutyRepository({
    http.Client? client,
    AuthRepository? authRepository,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        _authRepository = authRepository ?? HttpAuthRepository(),
        _baseUrl = baseUrl ?? 'https://api.obpark.in';

  /// Helper to get valid authorization headers with single-retry on 401
  Future<Map<String, String>> _getHeaders({bool isJson = true}) async {
    final token = await _authRepository.getSavedAccessToken();
    return {
      if (isJson) 'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  @override
  Future<bool> setDutyStatus({required bool isOnline}) async {
    final uri = Uri.parse('$_baseUrl/crew/duty-status');
    var headers = await _getHeaders();
    final body = jsonEncode({'isOnline': isOnline});

    try {
      var response = await _client
          .patch(uri, headers: headers, body: body)
          .timeout(const Duration(seconds: 15));

      // Attempt single token refresh on 401
      if (response.statusCode == 401) {
        final newTokens = await _authRepository.refreshToken();
        if (newTokens != null) {
          headers = {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer ${newTokens.accessToken}',
          };
          response = await _client
              .patch(uri, headers: headers, body: body)
              .timeout(const Duration(seconds: 15));
        }
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['isOnline'] == true;
      }

      // Handle specific error codes
      String errorMessage = 'Failed to update duty status.';
      try {
        final errJson = jsonDecode(response.body) as Map<String, dynamic>;
        if (errJson['message'] != null) {
          if (errJson['message'] is List) {
            errorMessage = (errJson['message'] as List).join(', ');
          } else {
            errorMessage = errJson['message'].toString();
          }
        }
      } catch (_) {}

      throw AuthException(errorMessage, statusCode: response.statusCode);
    } on TimeoutException {
      throw const AuthException('Duty status request timed out.');
    } on SocketException {
      throw const AuthException(
        'Unable to reach server. Please check your internet connection.',
      );
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Unexpected error updating duty status: $e');
    }
  }

  @override
  Future<bool> getDutyStatus() async {
    final uri = Uri.parse('$_baseUrl/crew/profile/me');
    var headers = await _getHeaders();

    try {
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

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['isOnline'] == true;
      }
    } catch (_) {}
    return false;
  }

  @override
  Future<List<AgencyInvite>> getAgencyInvites() async {
    final uri = Uri.parse('$_baseUrl/crew/agency-invites');
    var headers = await _getHeaders();

    try {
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

      if (response.statusCode == 200) {
        final dynamic raw = jsonDecode(response.body);
        if (raw is List) {
          return raw
              .map((e) => AgencyInvite.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<bool> respondToAgencyInvite({
    required String inviteId,
    required bool accept,
  }) async {
    final uri = Uri.parse('$_baseUrl/crew/agency-invites/$inviteId/respond');
    var headers = await _getHeaders();

    final payload = {
      'action': accept ? 'ACCEPT' : 'DECLINE',
    };

    try {
      var response = await _client
          .post(uri, headers: headers, body: jsonEncode(payload))
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 401) {
        final newTokens = await _authRepository.refreshToken();
        if (newTokens != null) {
          headers['Authorization'] = 'Bearer ${newTokens.accessToken}';
          response = await _client
              .post(uri, headers: headers, body: jsonEncode(payload))
              .timeout(const Duration(seconds: 15));
        }
      }

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (_) {
      return false;
    }
  }
}
