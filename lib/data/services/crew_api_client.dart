import 'dart:async';
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../../domain/entities/auth/auth_models.dart';
import '../../domain/repositories/auth_repository.dart';
import '../repositories/http_auth_repository.dart';

/// Shared HTTP transport for ObCrew repositories with Bearer auth,
/// timeout enforcement, and single-retry 401 refresh handling.
class CrewApiClient {
  final http.Client client;
  final AuthRepository authRepository;
  final String baseUrl;
  final Duration defaultTimeout;

  static String resolveDefaultBaseUrl() {
    if (dotenv.isInitialized) {
      final envUrl = dotenv.maybeGet('OBPARK_API_BASE_URL')?.trim();
      if (envUrl != null && envUrl.isNotEmpty) {
        return envUrl.replaceAll(RegExp(r'/+$'), '');
      }
    }
    return 'https://api.obpark.in';
  }

  CrewApiClient({
    http.Client? client,
    AuthRepository? authRepository,
    String? baseUrl,
    this.defaultTimeout = const Duration(seconds: 15),
  })  : client = client ?? http.Client(),
        authRepository = authRepository ?? HttpAuthRepository(),
        baseUrl = (baseUrl ?? resolveDefaultBaseUrl())
            .replaceAll(RegExp(r'/+$'), '');

  Future<Map<String, String>> buildHeaders({
    String? tokenOverride,
    bool withJson = true,
  }) async {
    final token = tokenOverride ?? await authRepository.getSavedAccessToken();
    return {
      if (withJson) 'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.trim().isNotEmpty)
        'Authorization': 'Bearer ${token.trim()}',
    };
  }

  Future<http.Response> send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    Duration? timeout,
    bool requireToken = false,
    bool withJson = true,
  }) async {
    final initialToken = await authRepository.getSavedAccessToken();
    if (requireToken && (initialToken == null || initialToken.trim().isEmpty)) {
      throw const AuthException('Not authenticated. Please log in again.');
    }

    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$normalizedPath').replace(
      queryParameters: queryParameters,
    );
    final encodedBody = body == null
        ? null
        : (body is String ? body : jsonEncode(body));
    final effectiveTimeout = timeout ?? defaultTimeout;

    Future<http.Response> dispatch(String? token) async {
      final headers = await buildHeaders(
        tokenOverride: token,
        withJson: withJson,
      );
      switch (method.toUpperCase()) {
        case 'GET':
          return client.get(uri, headers: headers).timeout(effectiveTimeout);
        case 'POST':
          return client
              .post(uri, headers: headers, body: encodedBody)
              .timeout(effectiveTimeout);
        case 'PATCH':
          return client
              .patch(uri, headers: headers, body: encodedBody)
              .timeout(effectiveTimeout);
        case 'DELETE':
          return client
              .delete(uri, headers: headers, body: encodedBody)
              .timeout(effectiveTimeout);
        default:
          throw ArgumentError('Unsupported HTTP method: $method');
      }
    }

    var response = await dispatch(initialToken);
    if (response.statusCode == 401) {
      final newTokens = await authRepository.refreshToken();
      if (newTokens != null) {
        response = await dispatch(newTokens.accessToken);
      }
    }
    return response;
  }

  Future<http.Response> get(
    String path, {
    Map<String, String>? queryParameters,
    Duration? timeout,
    bool requireToken = false,
  }) =>
      send(
        'GET',
        path,
        queryParameters: queryParameters,
        timeout: timeout,
        requireToken: requireToken,
        withJson: false,
      );

  Future<http.Response> post(
    String path, {
    Object? body,
    Duration? timeout,
    bool requireToken = false,
  }) =>
      send(
        'POST',
        path,
        body: body,
        timeout: timeout,
        requireToken: requireToken,
      );

  Future<http.Response> patch(
    String path, {
    Object? body,
    Duration? timeout,
    bool requireToken = false,
  }) =>
      send(
        'PATCH',
        path,
        body: body,
        timeout: timeout,
        requireToken: requireToken,
      );

  /// Sends a multipart request through [client] with Bearer auth and single-retry 401 refresh.
  Future<http.Response> sendMultipart(
    Future<http.MultipartRequest> Function(String bearerToken) buildRequest, {
    Duration? timeout,
    bool requireToken = true,
  }) async {
    var token = await authRepository.getSavedAccessToken();
    if (requireToken && (token == null || token.trim().isEmpty)) {
      throw const AuthException('Not authenticated. Please log in again.');
    }

    final effectiveTimeout = timeout ?? const Duration(seconds: 45);

    Future<http.Response> dispatch(String bearer) async {
      final request = await buildRequest(bearer);
      request.headers.addAll({
        'Authorization': 'Bearer $bearer',
        'Accept': 'application/json',
      });
      final streamed = await client.send(request).timeout(effectiveTimeout);
      return http.Response.fromStream(streamed);
    }

    var response = await dispatch(token ?? '');
    if (response.statusCode == 401) {
      final newTokens = await authRepository.refreshToken();
      if (newTokens != null) {
        response = await dispatch(newTokens.accessToken);
      }
    }
    return response;
  }

  Future<http.Response> delete(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    Duration? timeout,
    bool requireToken = false,
  }) =>
      send(
        'DELETE',
        path,
        body: body,
        queryParameters: queryParameters,
        timeout: timeout,
        requireToken: requireToken,
      );

  static String extractErrorMessage(http.Response response, String fallback) {
    try {
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) {
        final msg = data['message'];
        if (msg is List) return msg.join(', ');
        if (msg is String && msg.trim().isNotEmpty) return msg.trim();
      }
    } catch (_) {}
    return fallback;
  }
}
