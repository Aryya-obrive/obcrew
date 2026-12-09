import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:obcrew_app/data/services/crew_api_client.dart';
import 'package:obcrew_app/data/services/routing_service.dart';
import 'package:obcrew_app/domain/entities/auth/auth_models.dart';
import 'package:obcrew_app/domain/repositories/auth_repository.dart';

class _StubAuthRepo implements AuthRepository {
  String _accessToken;
  int refreshCalls = 0;

  _StubAuthRepo(this._accessToken);

  @override
  Future<String?> getSavedAccessToken() async => _accessToken;

  @override
  Future<AuthTokens?> refreshToken() async {
    refreshCalls++;
    _accessToken = 'fresh-jwt';
    return const AuthTokens(
      accessToken: 'fresh-jwt',
      refreshToken: 'fresh-refresh',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('RoutingService & CrewApiClient security/transport tests', () {
    test('RoutingService sends Authorization Bearer token to /routing/directions', () async {
      final client = MockClient((req) async {
        expect(req.url.path, '/routing/directions');
        expect(req.headers['Authorization'], 'Bearer crew-jwt-123');
        return http.Response(
          jsonEncode({
            'distanceKm': 4.5,
            'durationMinutes': 14,
            'geometry': {
              'type': 'LineString',
              'coordinates': [
                [77.2167, 28.6315],
                [77.1000, 28.5562],
              ],
            },
          }),
          200,
        );
      });

      final service = RoutingService(
        client: client,
        accessTokenProvider: () async => 'crew-jwt-123',
      );
      final result = await service.fetchDirections(
        origin: const LatLng(28.6315, 77.2167),
        destination: const LatLng(28.5562, 77.1000),
      );

      expect(result, isNotNull);
      expect(result!.points, const [
        LatLng(28.6315, 77.2167),
        LatLng(28.5562, 77.1000),
      ]);
      expect(result.distanceKm, 4.5);
      expect(result.durationMinutes, 14);
    });

    test('RoutingService refreshes token on 401 and retries /routing/directions once', () async {
      final seenHeaders = <String?>[];
      var refreshCalls = 0;

      final client = MockClient((req) async {
        seenHeaders.add(req.headers['Authorization']);
        if (seenHeaders.length == 1) {
          return http.Response('Unauthorized', 401);
        }
        return http.Response(
          jsonEncode({
            'distanceKm': 2.0,
            'durationMinutes': 8,
            'geometry': {
              'type': 'LineString',
              'coordinates': [
                [77.2167, 28.6315],
                [77.1000, 28.5562],
              ],
            },
          }),
          200,
        );
      });

      final service = RoutingService(
        client: client,
        accessTokenProvider: () async => 'expired-crew-jwt',
        onUnauthorizedRefresh: () async {
          refreshCalls++;
          return 'fresh-crew-jwt';
        },
      );
      final result = await service.fetchDirections(
        origin: const LatLng(28.6315, 77.2167),
        destination: const LatLng(28.5562, 77.1000),
      );

      expect(result, isNotNull);
      expect(refreshCalls, 1);
      expect(seenHeaders, ['Bearer expired-crew-jwt', 'Bearer fresh-crew-jwt']);
    });

    test('CrewApiClient retries once on 401 with refreshed access token', () async {
      final authRepo = _StubAuthRepo('stale-jwt');
      final sentAuthHeaders = <String?>[];

      final client = MockClient((req) async {
        sentAuthHeaders.add(req.headers['Authorization']);
        if (sentAuthHeaders.length == 1) {
          return http.Response('Unauthorized', 401);
        }
        return http.Response(jsonEncode({'ok': true}), 200);
      });

      final api = CrewApiClient(
        client: client,
        authRepository: authRepo,
        baseUrl: 'https://api.obpark.in',
      );
      final res = await api.get('/crew/profile/me');

      expect(res.statusCode, 200);
      expect(authRepo.refreshCalls, 1);
      expect(sentAuthHeaders, ['Bearer stale-jwt', 'Bearer fresh-jwt']);
    });
  });
}
