import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

import '../../domain/entities/agency_invite.dart';
import '../../domain/entities/auth/auth_models.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/duty_repository.dart';
import '../services/crew_api_client.dart';

/// Concrete HTTP repository communicating with ObPark live backend
/// for Duty Status (online/offline toggle) and Agency Fleet Invitations.
class HttpDutyRepository implements DutyRepository {
  final CrewApiClient _api;

  HttpDutyRepository({
    http.Client? client,
    AuthRepository? authRepository,
    String? baseUrl,
  }) : _api = CrewApiClient(
          client: client,
          authRepository: authRepository,
          baseUrl: baseUrl,
        );

  @override
  Future<bool> setDutyStatus({required bool isOnline}) async {
    try {
      final response = await _api.patch(
        '/crew/duty-status',
        body: {'isOnline': isOnline},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['isOnline'] == true;
      }

      throw AuthException(
        CrewApiClient.extractErrorMessage(
          response,
          'Failed to update duty status.',
        ),
        statusCode: response.statusCode,
      );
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
    try {
      final response = await _api.get('/crew/profile/me');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['isOnline'] == true;
      }
    } catch (_) {}
    return false;
  }

  @override
  Future<List<AgencyInvite>> getAgencyInvites() async {
    try {
      final response = await _api.get('/crew/agency-invites');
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
    try {
      final response = await _api.post(
        '/crew/agency-invites/$inviteId/respond',
        body: {'action': accept ? 'ACCEPT' : 'DECLINE'},
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (_) {
      return false;
    }
  }
}
