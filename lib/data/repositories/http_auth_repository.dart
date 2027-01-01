import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/auth/auth_models.dart';
import '../../domain/repositories/auth_repository.dart';

/// Production implementation of [AuthRepository] communicating with the
/// Obrive / OBPARK REST backend.
class HttpAuthRepository implements AuthRepository {
  final http.Client _client;
  final FlutterSecureStorage _storage;
  Future<AuthTokens?>? _refreshInFlight;
  bool _lastRefreshRejected = false;

  static const String _keyAccessToken = 'obcrew_access_token';
  static const String _keyRefreshToken = 'obcrew_refresh_token';
  static const String _keyUserData = 'obcrew_user_data';
  static const String _keyUserRole = 'obcrew_user_role';

  HttpAuthRepository({http.Client? client, FlutterSecureStorage? storage})
    : _client = client ?? http.Client(),
      _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(
              resetOnError: true,
            ),
          );

  String get _baseUrl {
    if (dotenv.isInitialized) {
      final envUrl = dotenv.maybeGet('OBPARK_API_BASE_URL');
      if (envUrl != null && envUrl.trim().isNotEmpty) {
        return envUrl.trim().replaceAll(RegExp(r'/+$'), '');
      }
    }
    return 'https://api.obpark.in';
  }

  @override
  Future<LoginResponse> loginWithMobile({
    required String phoneNumber,
    required String targetRole,
  }) async {
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'\D'), '');
    if (cleanPhone.length < 10) {
      throw const AuthException('Please enter a valid 10-digit mobile number.');
    }

    final normalizedRole = targetRole.toUpperCase();
    if (normalizedRole != 'DRIVER' &&
        normalizedRole != 'MECHANIC' &&
        normalizedRole != 'CUSTOMER') {
      throw AuthException('Invalid role specified: $targetRole');
    }

    final uri = Uri.parse('$_baseUrl/auth/login');
    final payload = {
      'firebaseIdToken': 'mock-token-$cleanPhone',
      'targetRole': normalizedRole,
    };

    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    try {
      final response = await _client
          .post(uri, headers: headers, body: jsonEncode(payload))
          .timeout(const Duration(seconds: 35));

      final bodyString = response.body;
      Map<String, dynamic> responseJson = {};

      if (bodyString.isNotEmpty) {
        try {
          responseJson = jsonDecode(bodyString) as Map<String, dynamic>;
        } catch (_) {
          // If not json, fall through
        }
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final loginResponse = LoginResponse.fromJson(responseJson);
        await _assertTargetRoleAllowed(
          loginResponse: loginResponse,
          normalizedRole: normalizedRole,
          isMobile: true,
        );

        // Securely persist credentials
        await _saveSession(
          accessToken: loginResponse.tokens.accessToken,
          refreshToken: loginResponse.tokens.refreshToken,
          user: loginResponse.user,
        );

        return loginResponse;
      }

      // Handle 403 Forbidden: Account role does not match targetRole.
      // Provide clear feedback on which role the account actually belongs to.
      if (response.statusCode == 403 &&
          (normalizedRole == 'DRIVER' || normalizedRole == 'MECHANIC')) {
        throw AuthException(
          _buildRoleConflictMessageForTarget(
            targetRole: normalizedRole,
            isMobile: true,
          ),
          statusCode: 403,
        );
      }

      // Handle backend error messages
      final serverMessage = responseJson['message'];
      String errorMessage = 'Login failed. Please try again.';

      if (serverMessage is List) {
        errorMessage = serverMessage.join(', ');
      } else if (serverMessage is String && serverMessage.trim().isNotEmpty) {
        errorMessage = serverMessage;
      }

      throw AuthException(errorMessage, statusCode: response.statusCode);
    } on TimeoutException {
      throw const AuthException(
        'Server took too long to respond. The server may be waking up, please tap Continue again.',
      );
    } on SocketException {
      throw const AuthException(
        'Unable to reach server. Please check your internet connection.',
      );
    } on http.ClientException catch (e) {
      throw AuthException('Network error: ${e.message}');
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Unexpected authentication error: $e');
    }
  }

  @override
  Future<bool> sendWhatsAppOtp({
    required String phoneNumber,
    String? targetRole,
  }) async {
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'\D'), '');
    if (cleanPhone.length < 10) {
      throw const AuthException('Please enter a valid 10-digit mobile number.');
    }
    final e164Phone = cleanPhone.startsWith('91') && cleanPhone.length == 12
        ? '+$cleanPhone'
        : '+91${cleanPhone.substring(cleanPhone.length - 10)}';

    final rawRole = targetRole?.trim() ?? '';
    final normalizedRole = rawRole.isNotEmpty ? rawRole.toUpperCase() : null;
    if (normalizedRole != null &&
        normalizedRole != 'DRIVER' &&
        normalizedRole != 'MECHANIC' &&
        normalizedRole != 'CUSTOMER') {
      throw AuthException('Invalid role specified: $targetRole');
    }

    final uri = Uri.parse('$_baseUrl/auth/whatsapp/send-otp');
    final payload = <String, dynamic>{
      'phoneNumber': e164Phone,
      'targetRole': ?normalizedRole,
    };

    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    try {
      final response = await _client
          .post(uri, headers: headers, body: jsonEncode(payload))
          .timeout(const Duration(seconds: 30));

      final bodyString = response.body;
      Map<String, dynamic> responseJson = {};
      if (bodyString.isNotEmpty) {
        try {
          responseJson = jsonDecode(bodyString) as Map<String, dynamic>;
        } catch (_) {}
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return true;
      }

      if (response.statusCode == 403 &&
          normalizedRole != null &&
          (normalizedRole == 'DRIVER' || normalizedRole == 'MECHANIC')) {
        throw AuthException(
          _buildRoleConflictMessageForTarget(
            targetRole: normalizedRole,
            isMobile: true,
          ),
          statusCode: 403,
        );
      }

      final serverMessage = responseJson['message'];
      String errorMessage = 'Failed to dispatch WhatsApp OTP.';
      if (serverMessage is List) {
        errorMessage = serverMessage.join(', ');
      } else if (serverMessage is String && serverMessage.trim().isNotEmpty) {
        errorMessage = serverMessage;
      }

      throw AuthException(errorMessage, statusCode: response.statusCode);
    } on TimeoutException {
      throw const AuthException(
        'Server took too long to send OTP. Please try again.',
      );
    } on SocketException {
      throw const AuthException(
        'Network error. Please check your internet connection.',
      );
    } on http.ClientException catch (e) {
      throw AuthException('Network error: ${e.message}');
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Unexpected error sending OTP: $e');
    }
  }

  @override
  Future<LoginResponse> verifyWhatsAppOtp({
    required String phoneNumber,
    required String otp,
    String? targetRole,
  }) async {
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'\D'), '');
    if (cleanPhone.length < 10) {
      throw const AuthException('Please enter a valid 10-digit mobile number.');
    }
    final e164Phone = cleanPhone.startsWith('91') && cleanPhone.length == 12
        ? '+$cleanPhone'
        : '+91${cleanPhone.substring(cleanPhone.length - 10)}';

    final cleanOtp = otp.trim().replaceAll(RegExp(r'\D'), '');
    if (cleanOtp.length != 6) {
      throw const AuthException(
        'Please enter the 6-digit OTP received on WhatsApp.',
      );
    }

    final rawRole = targetRole?.trim() ?? '';
    final normalizedRole = rawRole.isNotEmpty ? rawRole.toUpperCase() : null;
    if (normalizedRole != null &&
        normalizedRole != 'DRIVER' &&
        normalizedRole != 'MECHANIC' &&
        normalizedRole != 'CUSTOMER') {
      throw AuthException('Invalid role specified: $targetRole');
    }

    final uri = Uri.parse('$_baseUrl/auth/whatsapp/verify-otp');
    final payload = <String, dynamic>{
      'phoneNumber': e164Phone,
      'otp': cleanOtp,
      'targetRole': ?normalizedRole,
    };

    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    try {
      final response = await _client
          .post(uri, headers: headers, body: jsonEncode(payload))
          .timeout(const Duration(seconds: 35));

      final bodyString = response.body;
      Map<String, dynamic> responseJson = {};
      if (bodyString.isNotEmpty) {
        try {
          responseJson = jsonDecode(bodyString) as Map<String, dynamic>;
        } catch (_) {}
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final loginResponse = LoginResponse.fromJson(responseJson);
        if (normalizedRole != null) {
          await _assertTargetRoleAllowed(
            loginResponse: loginResponse,
            normalizedRole: normalizedRole,
            isMobile: true,
          );
        }

        await _saveSession(
          accessToken: loginResponse.tokens.accessToken,
          refreshToken: loginResponse.tokens.refreshToken,
          user: loginResponse.user,
        );

        return loginResponse;
      }

      // Handle 403 Forbidden: Account role does not match targetRole
      if (response.statusCode == 403 &&
          normalizedRole != null &&
          (normalizedRole == 'DRIVER' || normalizedRole == 'MECHANIC')) {
        throw AuthException(
          _buildRoleConflictMessageForTarget(
            targetRole: normalizedRole,
            isMobile: true,
          ),
          statusCode: 403,
        );
      }

      final serverMessage = responseJson['message'];
      String errorMessage = 'OTP verification failed.';
      if (serverMessage is List) {
        errorMessage = serverMessage.join(', ');
      } else if (serverMessage is String && serverMessage.trim().isNotEmpty) {
        errorMessage = serverMessage;
      }

      throw AuthException(errorMessage, statusCode: response.statusCode);
    } on TimeoutException {
      throw const AuthException(
        'Server took too long to verify OTP. Please try again.',
      );
    } on SocketException {
      throw const AuthException(
        'Network error. Please check your internet connection.',
      );
    } on http.ClientException catch (e) {
      throw AuthException('Network error: ${e.message}');
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Unexpected error verifying OTP: $e');
    }
  }

  Future<void> _saveSession({
    required String accessToken,
    required String refreshToken,
    required AuthUser user,
  }) async {
    try {
      await Future.wait([
        _storage.write(key: _keyAccessToken, value: accessToken),
        _storage.write(key: _keyRefreshToken, value: refreshToken),
        _storage.write(key: _keyUserData, value: jsonEncode(user.toJson())),
        _storage.write(key: _keyUserRole, value: user.role),
      ]);
    } catch (e) {
      debugPrint('SecureStorage write error in _saveSession: $e');
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyAccessToken, accessToken);
      await prefs.setString(_keyRefreshToken, refreshToken);
      await prefs.setString(_keyUserData, jsonEncode(user.toJson()));
      await prefs.setString(_keyUserRole, user.role);
    } catch (_) {}
  }

  Future<void> _saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    try {
      await Future.wait([
        _storage.write(key: _keyAccessToken, value: accessToken),
        _storage.write(key: _keyRefreshToken, value: refreshToken),
      ]);
    } catch (e) {
      debugPrint('SecureStorage write error in _saveTokens: $e');
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyAccessToken, accessToken);
      await prefs.setString(_keyRefreshToken, refreshToken);
    } catch (_) {}
  }

  Future<void> _persistTokensFromBody(String body) async {
    if (body.isEmpty) return;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final accessToken = decoded['accessToken']?.toString() ?? '';
        final refreshToken = decoded['refreshToken']?.toString() ?? '';
        if (accessToken.isNotEmpty && refreshToken.isNotEmpty) {
          await _saveTokens(
            accessToken: accessToken,
            refreshToken: refreshToken,
          );
        }
      }
    } catch (_) {}
  }
  Future<void> _saveUser(AuthUser user) async {
    try {
      await Future.wait([
        _storage.write(key: _keyUserData, value: jsonEncode(user.toJson())),
        _storage.write(key: _keyUserRole, value: user.role),
      ]);
    } catch (e) {
      debugPrint('SecureStorage write error in _saveUser: $e');
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyUserData, jsonEncode(user.toJson()));
      await prefs.setString(_keyUserRole, user.role);
    } catch (_) {}
  }

  Future<void> _clearSession() async {
    try {
      await Future.wait([
        _storage.delete(key: _keyAccessToken),
        _storage.delete(key: _keyRefreshToken),
        _storage.delete(key: _keyUserData),
        _storage.delete(key: _keyUserRole),
      ]);
    } catch (e) {
      debugPrint('SecureStorage delete error in _clearSession: $e');
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyAccessToken);
      await prefs.remove(_keyRefreshToken);
      await prefs.remove(_keyUserData);
      await prefs.remove(_keyUserRole);
      await prefs.remove('obcrew_current_login_phone');
      await prefs.remove('obcrew_saved_phone');
    } catch (_) {}
  }

  int _getTokenIat(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return 0;
      final normalized = base64Url.normalize(parts[1]);
      final payload = utf8.decode(base64Url.decode(normalized));
      final map = jsonDecode(payload) as Map<String, dynamic>;
      final iat = map['iat'];
      if (iat is int) return iat;
    } catch (_) {}
    return 0;
  }

  bool _isTokenExpired(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return true;
      final normalized = base64Url.normalize(parts[1]);
      final payload = utf8.decode(base64Url.decode(normalized));
      final map = jsonDecode(payload) as Map<String, dynamic>;
      final exp = map['exp'];
      if (exp is int) {
        final expiry = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
        return DateTime.now()
            .isAfter(expiry.subtract(const Duration(seconds: 10)));
      }
    } catch (_) {}
    return false;
  }

  @override
  Future<String?> getSavedAccessToken() async {
    String? storageToken;
    try {
      storageToken = await _storage.read(key: _keyAccessToken);
    } catch (_) {}

    String? prefsToken;
    try {
      final prefs = await SharedPreferences.getInstance();
      prefsToken = prefs.getString(_keyAccessToken);
    } catch (_) {}

    if (prefsToken != null && prefsToken.isNotEmpty) {
      if (storageToken == null || storageToken.isEmpty) {
        return prefsToken;
      }
      final prefsIat = _getTokenIat(prefsToken);
      final storageIat = _getTokenIat(storageToken);
      if (prefsIat > storageIat ||
          (_isTokenExpired(storageToken) && !_isTokenExpired(prefsToken))) {
        return prefsToken;
      }
    }

    return storageToken;
  }

  @override
  Future<String?> getSavedRefreshToken() async {
    String? storageToken;
    try {
      storageToken = await _storage.read(key: _keyRefreshToken);
    } catch (_) {}

    String? prefsToken;
    try {
      final prefs = await SharedPreferences.getInstance();
      prefsToken = prefs.getString(_keyRefreshToken);
    } catch (_) {}

    if (prefsToken != null && prefsToken.isNotEmpty) {
      if (storageToken == null || storageToken.isEmpty) {
        return prefsToken;
      }
      final prefsIat = _getTokenIat(prefsToken);
      final storageIat = _getTokenIat(storageToken);
      if (prefsIat > storageIat ||
          (_isTokenExpired(storageToken) && !_isTokenExpired(prefsToken))) {
        return prefsToken;
      }
    }

    return storageToken;
  }

  @override
  Future<AuthUser?> getSavedUser() async {
    String? jsonStr;
    try {
      jsonStr = await _storage.read(key: _keyUserData);
    } catch (_) {}
    if (jsonStr == null || jsonStr.isEmpty) {
      try {
        final prefs = await SharedPreferences.getInstance();
        jsonStr = prefs.getString(_keyUserData);
      } catch (_) {}
    }
    if (jsonStr == null || jsonStr.isEmpty) return null;
    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      return AuthUser.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> isAuthenticated() async {
    final token = await getSavedAccessToken();
    if (token == null || token.isEmpty) {
      final refresh = await getSavedRefreshToken();
      if (refresh == null || refresh.isEmpty) return false;
      final refreshed = await refreshToken();
      return refreshed != null || !_lastRefreshRejected;
    }

    // Proactively refresh expired token before declaring session valid.
    // Only invalidate the session if the refresh token was explicitly rejected (401/403),
    // not on transient network timeouts or Render cold starts.
    if (_isTokenExpired(token)) {
      final refreshed = await refreshToken();
      return refreshed != null || !_lastRefreshRejected;
    }

    return true;
  }

  @override
  Future<AuthTokens?> refreshToken() {
    if (_refreshInFlight != null) {
      return _refreshInFlight!;
    }
    final future = _doRefreshToken();
    _refreshInFlight = future;
    return future.whenComplete(() {
      if (identical(_refreshInFlight, future)) {
        _refreshInFlight = null;
      }
    });
  }

  Future<AuthTokens?> _doRefreshToken() async {
    final token = await getSavedRefreshToken();
    if (token == null || token.isEmpty) {
      _lastRefreshRejected = true;
      return null;
    }

    final uri = Uri.parse('$_baseUrl/auth/refresh');
    try {
      final response = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'refreshToken': token}),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final newAccess = data['accessToken'] as String?;
        final newRefresh = (data['refreshToken'] as String?) ?? token;
        if (newAccess != null && newAccess.isNotEmpty) {
          _lastRefreshRejected = false;
          await _saveTokens(accessToken: newAccess, refreshToken: newRefresh);
          return AuthTokens(accessToken: newAccess, refreshToken: newRefresh);
        }
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        _lastRefreshRejected = true;
        return null;
      }
      _lastRefreshRejected = false;
    } catch (_) {
      // Transient network / timeout error — do not mark refresh token as rejected.
      _lastRefreshRejected = false;
    }
    return null;
  }

  Map<String, String> _authHeaders(String bearerToken, {bool withJson = true}) => {
        'Authorization': 'Bearer $bearerToken',
        if (withJson) 'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  Future<http.Response> _runWithAuthRefresh(
    String initialToken,
    Future<http.Response> Function(String bearerToken) requestFn,
  ) async {
    var response = await requestFn(initialToken);
    if (response.statusCode == 401) {
      final newTokens = await refreshToken();
      if (newTokens != null) {
        response = await requestFn(newTokens.accessToken);
      }
    }
    return response;
  }

  @override
  Future<AuthUser?> getCrewProfile() async {
    final token = await getSavedAccessToken();
    if (token == null || token.isEmpty) return null;

    final uri = Uri.parse('$_baseUrl/crew/profile/me');
    try {
      final response = await _runWithAuthRefresh(
        token,
        (bearer) => _client
            .get(uri, headers: _authHeaders(bearer, withJson: false))
            .timeout(const Duration(seconds: 25)),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final savedUser = await getSavedUser();
        String? phoneFallback = savedUser?.phoneNumber;
        if (phoneFallback == null || phoneFallback.trim().isEmpty) {
          try {
            final prefs = await SharedPreferences.getInstance();
            phoneFallback = prefs.getString('obcrew_current_login_phone') ??
                prefs.getString('obcrew_saved_phone');
          } catch (_) {}
        }
        final crewUser = AuthUser.fromCrewProfileJson(
          data,
          defaultPhone: phoneFallback,
        );
        await _saveUser(crewUser);
        return crewUser;
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<AuthUser?> getBaseProfile() async {
    final token = await getSavedAccessToken();
    if (token == null || token.isEmpty) return null;

    final uri = Uri.parse('$_baseUrl/profile');
    try {
      final response = await _runWithAuthRefresh(
        token,
        (bearer) => _client
            .get(uri, headers: _authHeaders(bearer, withJson: false))
            .timeout(const Duration(seconds: 20)),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final map = decoded is Map<String, dynamic>
            ? (decoded['data'] is Map
                ? Map<String, dynamic>.from(decoded['data'] as Map)
                : (decoded['user'] is Map
                    ? Map<String, dynamic>.from(decoded['user'] as Map)
                    : decoded))
            : null;
        if (map != null) {
          return AuthUser.fromJson(map);
        }
      }
    } catch (_) {}
    return null;
  }

  String _normalizePhotoUrl(String raw) {
    var trimmed = raw.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed.replaceFirstMapped(
        RegExp(r'^(https?://[^/]+)//+'),
        (m) => '${m.group(1)}/',
      );
    }
    if (trimmed.startsWith('/')) {
      return '$_baseUrl$trimmed';
    }
    // Relative storage key like "profile/uuid.webp" -> "$_baseUrl/uploads/profile/uuid.webp"
    if (!trimmed.startsWith('assets/')) {
      return '$_baseUrl/uploads/$trimmed';
    }
    return trimmed;
  }

  @override
  Future<String?> getProfilePhotoUrl() async {
    final token = await getSavedAccessToken();
    if (token == null || token.isEmpty) return null;

    final uri = Uri.parse('$_baseUrl/profile/photo');
    try {
      final response = await _runWithAuthRefresh(
        token,
        (bearer) => _client
            .get(uri, headers: _authHeaders(bearer, withJson: false))
            .timeout(const Duration(seconds: 15)),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          final data = decoded['data'] is Map ? decoded['data'] as Map : decoded;
          final url = (data['profileImageUrl'] ??
                  data['photoUrl'] ??
                  data['avatarUrl'] ??
                  data['url'] ??
                  decoded['profileImageUrl'] ??
                  decoded['photoUrl'] ??
                  decoded['avatarUrl'] ??
                  decoded['url'] ??
                  data['profileImage'] ??
                  data['profilePhoto'] ??
                  decoded['profileImage'] ??
                  decoded['profilePhoto'])
              ?.toString();
          if (url != null && url.trim().isNotEmpty) {
            return _normalizePhotoUrl(url.trim());
          }
        }
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<String?> uploadProfilePhoto(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw const AuthException('Selected photo file does not exist.');
    }
    var token = await getSavedAccessToken();
    if (token == null || token.isEmpty) {
      throw const AuthException('Not authenticated. Please log in again.');
    }

    final ext = filePath.toLowerCase().split('.').last;
    final mediaType = ext == 'png'
        ? MediaType('image', 'png')
        : (ext == 'webp'
            ? MediaType('image', 'webp')
            : MediaType('image', 'jpeg'));
    final uri = Uri.parse('$_baseUrl/profile/photo');

    Future<http.Response> send(String bearer) async {
      final req = http.MultipartRequest('PATCH', uri)
        ..headers['Authorization'] = 'Bearer $bearer'
        ..headers['Accept'] = 'application/json'
        ..files.add(
          await http.MultipartFile.fromPath(
            'photo',
            filePath,
            contentType: mediaType,
          ),
        );
      final streamed = await req.send().timeout(const Duration(seconds: 30));
      return http.Response.fromStream(streamed);
    }

    final response = await _runWithAuthRefresh(token, send);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          final data = decoded['data'] is Map ? decoded['data'] as Map : decoded;
          final url = (data['profileImageUrl'] ??
                  data['photoUrl'] ??
                  data['avatarUrl'] ??
                  data['url'] ??
                  decoded['profileImageUrl'] ??
                  decoded['photoUrl'] ??
                  decoded['avatarUrl'] ??
                  decoded['url'] ??
                  data['profileImage'] ??
                  data['profilePhoto'] ??
                  decoded['profileImage'] ??
                  decoded['profilePhoto'])
              ?.toString();
          if (url != null && url.trim().isNotEmpty) {
            return _normalizePhotoUrl(url.trim());
          }
        }
      } catch (_) {}
      return filePath;
    }

    throw AuthException(
      'Failed to upload profile photo (${response.statusCode}).',
      statusCode: response.statusCode,
    );
  }

  @override
  Future<bool> deleteProfilePhoto() async {
    var token = await getSavedAccessToken();
    if (token == null || token.isEmpty) return false;

    final uri = Uri.parse('$_baseUrl/profile/photo');
    try {
      final response = await _runWithAuthRefresh(
        token,
        (bearer) => _client
            .delete(uri, headers: _authHeaders(bearer, withJson: false))
            .timeout(const Duration(seconds: 15)),
      );

      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> initCrewProfile({required String serviceType}) async {
    final token = await getSavedAccessToken();
    if (token == null || token.isEmpty) return false;

    final uri = Uri.parse('$_baseUrl/crew/profile');
    final normalized = serviceType.toUpperCase();
    try {
      final response = await _runWithAuthRefresh(
        token,
        (bearer) => _client
            .post(
              uri,
              headers: _authHeaders(bearer),
              body: jsonEncode({'serviceType': normalized}),
            )
            .timeout(const Duration(seconds: 20)),
      );

      if (response.statusCode == 403 || response.statusCode == 409) {
        throw AuthException(
          _buildRoleConflictMessageForTarget(targetRole: normalized),
          statusCode: 403,
        );
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        String? confirmedServerRole;
        if (response.body.isNotEmpty) {
          try {
            final decoded = jsonDecode(response.body);
            if (decoded is Map<String, dynamic>) {
              final rawRole = decoded['serviceType'] ??
                  decoded['role'] ??
                  (decoded['user'] is Map
                      ? (decoded['user'] as Map)['role']
                      : null);
              if (rawRole != null && rawRole.toString().trim().isNotEmpty) {
                confirmedServerRole = rawRole.toString().trim().toUpperCase();
              }
            }
          } catch (_) {}
        }

        if (confirmedServerRole != null &&
            (confirmedServerRole == 'DRIVER' ||
                confirmedServerRole == 'MECHANIC') &&
            confirmedServerRole != normalized) {
          throw AuthException(
            _buildRoleConflictMessageForTarget(targetRole: normalized),
            statusCode: 403,
          );
        }

        await _persistTokensFromBody(response.body);
        final savedUser = await getSavedUser();
        if (savedUser != null) {
          await _saveUser(
            savedUser.copyWith(role: confirmedServerRole ?? normalized),
          );
        }
        return true;
      }
    } catch (e) {
      if (e is AuthException) rethrow;
    }
    return false;
  }

  String _normalizeE164Phone(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    if (trimmed.startsWith('+')) return '+$digits';
    if (digits.length == 10) return '+91$digits';
    if (digits.length == 12 && digits.startsWith('91')) return '+$digits';
    return '+$digits';
  }

  @override
  Future<bool> updateBasicInfo({
    required String fullName,
    required String city,
    required String email,
    required String serviceType,
    String? phoneNumber,
  }) async {
    var token = await getSavedAccessToken();
    if (token == null || token.isEmpty) {
      throw const AuthException('Not authenticated. Please log in again.');
    }

    final nameParts = fullName.trim().split(RegExp(r'\s+'));
    final firstName = nameParts.isNotEmpty ? nameParts.first : fullName.trim();
    final lastName =
        nameParts.length > 1 ? nameParts.sublist(1).join(' ') : null;

    final currentUser = await getSavedUser();
    final existingEmail = currentUser?.email?.trim() ?? '';
    String finalEmail = email.trim();
    if (finalEmail.isEmpty && existingEmail.isEmpty) {
      final cleanName = fullName.trim().toLowerCase().replaceAll(
            RegExp(r'[^a-z0-9]'),
            '',
          );
      final namePrefix = cleanName.isNotEmpty ? cleanName : 'partner';
      final phoneDigits =
          currentUser?.phoneNumber.replaceAll(RegExp(r'\D'), '') ?? '';
      final uniqueSuffix = phoneDigits.isNotEmpty
          ? phoneDigits
          : DateTime.now().millisecondsSinceEpoch.toString();
      finalEmail = '$namePrefix.$uniqueSuffix@obcrew.com';
    } else if (finalEmail.isEmpty) {
      finalEmail = existingEmail;
    }

    // Primary update: PATCH /profile (Live backend user profile endpoint).
    // Phase 6 rule: once a user already has an email set, sending a different
    // email directly to PATCH /profile returns 400 Bad Request; email changes
    // must go through Brevo OTP (POST /profile/email/send-otp -> PATCH /profile/email).
    final shouldSendEmailInBasicPatch = existingEmail.isEmpty ||
        finalEmail.toLowerCase() == existingEmail.toLowerCase();
    final profileUri = Uri.parse('$_baseUrl/profile');

    final existingPhone = currentUser?.phoneNumber.trim() ?? '';
    final e164Phone = _normalizeE164Phone(phoneNumber ?? '');
    final shouldSendPhoneInBasicPatch =
        existingPhone.isEmpty && e164Phone.isNotEmpty;

    final profilePayload = <String, dynamic>{
      'firstName': firstName,
      if (lastName != null && lastName.isNotEmpty) 'lastName': lastName,
      'city': city.trim(),
      if (shouldSendEmailInBasicPatch && finalEmail.isNotEmpty)
        'email': finalEmail,
      if (shouldSendPhoneInBasicPatch) 'phoneNumber': e164Phone,
    };

    var activeToken = token;
    try {
      final response = await _runWithAuthRefresh(
        token,
        (bearer) {
          activeToken = bearer;
          return _client
              .patch(
                profileUri,
                headers: _authHeaders(bearer),
                body: jsonEncode(profilePayload),
              )
              .timeout(const Duration(seconds: 25));
        },
      );

      // Handle duplicate email collision
      if (response.statusCode == 409) {
        throw const AuthException(
          'This email address is already in use by another account. Please enter a unique email address.',
          statusCode: 409,
        );
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        // Also inform crew service of serviceType update if reachable
        try {
          final crewUri = Uri.parse('$_baseUrl/crew/profile/basic-info');
          final crewRes = await _client.patch(
            crewUri,
            headers: _authHeaders(activeToken),
            body: jsonEncode({
              'fullName': fullName.trim(),
              'city': city.trim(),
              'email': finalEmail,
              'serviceType': serviceType.toUpperCase(),
              if (shouldSendPhoneInBasicPatch) 'phoneNumber': e164Phone,
            }),
          ).timeout(const Duration(seconds: 10));
          if (crewRes.statusCode >= 200 && crewRes.statusCode < 300) {
            await _persistTokensFromBody(crewRes.body);
          }
        } catch (_) {}

        if (currentUser != null) {
          final updatedUser = currentUser.copyWith(
            firstName: firstName,
            lastName: lastName,
            city: city.trim(),
            email: finalEmail,
            phoneNumber:
                shouldSendPhoneInBasicPatch ? e164Phone : currentUser.phoneNumber,
            role: serviceType.toUpperCase(),
            kycStatus: (currentUser.kycStatus.isNotEmpty &&
                    currentUser.kycStatus.toUpperCase() != 'DRAFT')
                ? currentUser.kycStatus
                : 'DOCUMENTS_PENDING',
          );
          await _saveUser(updatedUser);
        }
        return true;
      }

      // Parse server error message for friendly display
      String errorMsg =
          'Could not save profile details (Error ${response.statusCode})';
      try {
        final errJson = jsonDecode(response.body) as Map<String, dynamic>;
        final rawMsg = errJson['message'];
        if (rawMsg is List) {
          errorMsg = rawMsg.join(', ');
        } else if (rawMsg is String && rawMsg.trim().isNotEmpty) {
          errorMsg = rawMsg.trim();
        }
      } catch (_) {}

      throw AuthException(errorMsg, statusCode: response.statusCode);
    } on SocketException {
      throw const AuthException(
        'Network error. Please check your internet connection.',
      );
    } on TimeoutException {
      throw const AuthException(
        'Server took too long to respond. Please try again.',
      );
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Failed to update profile: $e');
    }
  }

  /// Exchanges a verified Firebase ID token with the backend POST /auth/login.
  Future<LoginResponse> _exchangeFirebaseTokenWithBackend({
    required String firebaseIdToken,
    String? targetRole,
    User? fallbackUser,
  }) async {
    final uri = Uri.parse('$_baseUrl/auth/login');
    final normalizedRole =
        (targetRole != null && targetRole.trim().isNotEmpty)
            ? targetRole.trim().toUpperCase()
            : null;
    final payload = <String, dynamic>{
      'firebaseIdToken': firebaseIdToken,
      'targetRole': ?normalizedRole,
    };

    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    try {
      final response = await _client
          .post(uri, headers: headers, body: jsonEncode(payload))
          .timeout(const Duration(seconds: 35));

      final bodyString = response.body;
      Map<String, dynamic> responseJson = {};
      if (bodyString.isNotEmpty) {
        try {
          responseJson = jsonDecode(bodyString) as Map<String, dynamic>;
        } catch (_) {}
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final loginResponse = LoginResponse.fromJson(responseJson);
        if (normalizedRole != null) {
          await _assertTargetRoleAllowed(
            loginResponse: loginResponse,
            normalizedRole: normalizedRole,
            isMobile: false,
          );
        }

        await _saveSession(
          accessToken: loginResponse.tokens.accessToken,
          refreshToken: loginResponse.tokens.refreshToken,
          user: loginResponse.user,
        );

        return loginResponse;
      }

      if (response.statusCode == 403) {
        final backendMsg = responseJson['message'] is List
            ? (responseJson['message'] as List).join(', ')
            : responseJson['message']?.toString();
        if (normalizedRole != null &&
            (backendMsg == null ||
                backendMsg.toLowerCase().contains('role') ||
                backendMsg.toLowerCase().contains('driver') ||
                backendMsg.toLowerCase().contains('mechanic'))) {
          throw AuthException(
            _buildRoleConflictMessageForTarget(
              targetRole: normalizedRole,
              isMobile: false,
            ),
            statusCode: 403,
          );
        }
        throw AuthException(
          (backendMsg != null && backendMsg.isNotEmpty)
              ? backendMsg
              : 'Access denied (403).',
          statusCode: 403,
        );
      }

      String errorMsg = 'Backend login failed (Status ${response.statusCode})';
      final msg = responseJson['message'];
      if (msg is List) {
        errorMsg = msg.join(', ');
      } else if (msg is String && msg.isNotEmpty) {
        errorMsg = msg;
      }
      throw AuthException(errorMsg, statusCode: response.statusCode);
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Authentication network error: $e');
    }
  }

  @override
  Future<String> authenticateGoogleWithFirebase() async {
    try {
      final googleSignIn = GoogleSignIn(
        serverClientId:
            '264429038315-e9n28dm8ci4o2tm519r7c2l7hplg8ih0.apps.googleusercontent.com',
      );
      // Clear any cached Google account so the Android account picker always appears.
      try {
        await googleSignIn.signOut();
      } catch (_) {}
      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        throw const AuthException('Google sign-in was cancelled by the user.');
      }

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);
      final idToken = await userCredential.user?.getIdToken();

      if (idToken == null || idToken.isEmpty) {
        throw const AuthException(
          'Unable to obtain Firebase authentication token.',
        );
      }

      return idToken;
    } on FirebaseAuthException catch (e) {
      throw AuthException(e.message ?? 'Firebase Google sign-in failed.');
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Google Sign-in error: $e');
    }
  }

  @override
  Future<String> authenticateEmailWithFirebase({
    required String email,
    required String password,
    bool allowRegistration = false,
  }) async {
    try {
      UserCredential userCredential;
      try {
        userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'user-not-found' ||
            e.code == 'invalid-credential' ||
            e.code == 'wrong-password') {
          if (!allowRegistration) {
            if (e.code == 'wrong-password') {
              throw const AuthException(
                'Incorrect password. Please try again.',
              );
            }
            throw const AuthException(
              'No account found with these credentials. New partners must register and complete verification first.',
            );
          }
          try {
            userCredential =
                await FirebaseAuth.instance.createUserWithEmailAndPassword(
              email: email.trim(),
              password: password,
            );
          } on FirebaseAuthException catch (createErr) {
            if (createErr.code == 'email-already-in-use') {
              throw const AuthException(
                'This email is already registered. Please switch to Sign In and enter your password.',
              );
            }
            throw AuthException(
              createErr.message ?? 'Unable to register email account.',
            );
          }
        } else {
          throw AuthException(e.message ?? 'Authentication failed.');
        }
      }

      final idToken = await userCredential.user?.getIdToken();
      if (idToken == null || idToken.isEmpty) {
        throw const AuthException(
          'Unable to obtain Firebase authentication token.',
        );
      }
      return idToken;
    } on FirebaseAuthException catch (e) {
      throw AuthException(e.message ?? 'Email authentication error.');
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Email authentication error: $e');
    }
  }

  @override
  Future<AuthUser?> probeExistingCrewWithFirebaseToken({
    required String firebaseIdToken,
  }) async {
    final uri = Uri.parse('$_baseUrl/auth/login');
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    try {
      final response = await _client
          .post(
            uri,
            headers: headers,
            body: jsonEncode({'firebaseIdToken': firebaseIdToken}),
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        await _clearSession();
        return null;
      }

      final decoded = response.body.isNotEmpty
          ? jsonDecode(response.body) as Map<String, dynamic>
          : <String, dynamic>{};
      final loginResponse = LoginResponse.fromJson(decoded);
      final token = loginResponse.tokens.accessToken;
      if (token.isEmpty) {
        await _clearSession();
        return null;
      }

      // Check GET /crew/profile/me strictly — only users with an existing
      // registered OBCREW CrewProfile (DRIVER/MECHANIC) count as existing crew.
      final profileRes = await _client
          .get(
            Uri.parse('$_baseUrl/crew/profile/me'),
            headers: _authHeaders(token, withJson: false),
          )
          .timeout(const Duration(seconds: 20));

      if (profileRes.statusCode >= 200 && profileRes.statusCode < 300) {
        final profileMap =
            jsonDecode(profileRes.body) as Map<String, dynamic>;
        final crewUser = AuthUser.fromCrewProfileJson(
          profileMap,
          defaultPhone: loginResponse.user.phoneNumber,
        );
        final crewRole = crewUser.role.trim().toUpperCase();
        if (crewRole == 'DRIVER' || crewRole == 'MECHANIC') {
          await _saveSession(
            accessToken: loginResponse.tokens.accessToken,
            refreshToken: loginResponse.tokens.refreshToken,
            user: crewUser,
          );
          return crewUser;
        }
      }

      // No existing crew profile (404 / non-crew customer): do NOT persist an
      // authenticated crew session; require registration + KYC verification.
      await _clearSession();
      return null;
    } catch (_) {
      await _clearSession();
      return null;
    }
  }

  @override
  Future<LoginResponse> loginWithFirebaseToken({
    required String firebaseIdToken,
    required String targetRole,
  }) async {
    return _exchangeFirebaseTokenWithBackend(
      firebaseIdToken: firebaseIdToken,
      targetRole: targetRole,
      fallbackUser: FirebaseAuth.instance.currentUser,
    );
  }

  @override
  Future<LoginResponse> loginWithGoogle({String? targetRole}) async {
    final idToken = await authenticateGoogleWithFirebase();
    return _exchangeFirebaseTokenWithBackend(
      firebaseIdToken: idToken,
      targetRole: targetRole,
      fallbackUser: FirebaseAuth.instance.currentUser,
    );
  }

  @override
  Future<LoginResponse> loginWithEmailPassword({
    required String email,
    required String password,
    String? targetRole,
  }) async {
    final idToken = await authenticateEmailWithFirebase(
      email: email,
      password: password,
    );
    return _exchangeFirebaseTokenWithBackend(
      firebaseIdToken: idToken,
      targetRole: targetRole,
      fallbackUser: FirebaseAuth.instance.currentUser,
    );
  }

  @override
  Future<void> sendFirebasePhoneOtp({
    required String phoneNumber,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(String errorMessage) onError,
    void Function(LoginResponse response)? onAutoVerified,
    String? targetRole,
  }) async {
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'\D'), '');
    final e164Phone = cleanPhone.startsWith('91') && cleanPhone.length == 12
        ? '+$cleanPhone'
        : '+91${cleanPhone.substring(cleanPhone.length >= 10 ? cleanPhone.length - 10 : 0)}';

    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: e164Phone,
      verificationCompleted: (PhoneAuthCredential credential) async {
        try {
          final userCredential =
              await FirebaseAuth.instance.signInWithCredential(credential);
          final idToken = await userCredential.user?.getIdToken();
          if (idToken != null && onAutoVerified != null) {
            final loginResponse = await _exchangeFirebaseTokenWithBackend(
              firebaseIdToken: idToken,
              targetRole: targetRole,
              fallbackUser: userCredential.user,
            );
            onAutoVerified(loginResponse);
          }
        } catch (_) {}
      },
      verificationFailed: (FirebaseAuthException e) {
        onError(e.message ?? 'Failed to send SMS code. Please try again.');
      },
      codeSent: (String verificationId, int? resendToken) {
        onCodeSent(verificationId, resendToken);
      },
      codeAutoRetrievalTimeout: (String verificationId) {},
      timeout: const Duration(seconds: 60),
    );
  }

  @override
  Future<LoginResponse> verifyFirebasePhoneOtp({
    required String verificationId,
    required String smsCode,
    String? targetRole,
    required String phoneNumber,
  }) async {
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );

      final userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);
      final idToken = await userCredential.user?.getIdToken();

      if (idToken == null || idToken.isEmpty) {
        throw const AuthException(
          'Failed to retrieve Firebase authorization token.',
        );
      }

      return await _exchangeFirebaseTokenWithBackend(
        firebaseIdToken: idToken,
        targetRole: targetRole,
        fallbackUser: userCredential.user,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-verification-code') {
        throw const AuthException(
          'Invalid OTP. Please check the code and try again.',
        );
      } else if (e.code == 'session-expired') {
        throw const AuthException(
          'OTP has expired. Please request a new code.',
        );
      }
      throw AuthException(e.message ?? 'OTP verification failed.');
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('OTP verification error: $e');
    }
  }

  @override
  Future<bool> sendProfilePhoneOtp({
    required String newPhoneNumber,
    String channel = 'WHATSAPP',
  }) async {
    var token = await getSavedAccessToken();
    if (token == null || token.isEmpty) {
      throw const AuthException('Not authenticated. Please log in again.');
    }
    final digits = newPhoneNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) {
      throw const AuthException('Please enter a valid 10-digit phone number.');
    }
    final e164 = digits.startsWith('91') && digits.length == 12
        ? '+$digits'
        : '+91${digits.substring(digits.length - 10)}';

    final uri = Uri.parse('$_baseUrl/profile/phone/send-otp');
    final payload = jsonEncode({
      'newPhoneNumber': e164,
      'channel': channel.toUpperCase(),
    });

    Future<http.Response> send(String bearer) => _client
        .post(
          uri,
          headers: {
            'Authorization': 'Bearer $bearer',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: payload,
        )
        .timeout(const Duration(seconds: 20));

    final response = await _runWithAuthRefresh(token, send);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return true;
    }
    throw AuthException(
      _extractMessage(response, 'Failed to send phone OTP.'),
      statusCode: response.statusCode,
    );
  }

  @override
  Future<bool> updateProfilePhone({
    required String newPhoneNumber,
    required String channel,
    String? otp,
    String? firebaseIdToken,
  }) async {
    var token = await getSavedAccessToken();
    if (token == null || token.isEmpty) {
      throw const AuthException('Not authenticated. Please log in again.');
    }
    final digits = newPhoneNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) {
      throw const AuthException('Please enter a valid 10-digit phone number.');
    }
    final e164 = digits.startsWith('91') && digits.length == 12
        ? '+$digits'
        : '+91${digits.substring(digits.length - 10)}';

    final uri = Uri.parse('$_baseUrl/profile/phone');
    final body = <String, dynamic>{
      'newPhoneNumber': e164,
      'channel': channel.toUpperCase(),
      if (otp != null && otp.trim().isNotEmpty) 'otp': otp.trim(),
      if (firebaseIdToken != null && firebaseIdToken.trim().isNotEmpty)
        'firebaseIdToken': firebaseIdToken.trim(),
    };

    Future<http.Response> send(String bearer) => _client
        .patch(
          uri,
          headers: {
            'Authorization': 'Bearer $bearer',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 20));

    final response = await _runWithAuthRefresh(token, send);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final saved = await getSavedUser();
      if (saved != null) {
        await _saveUser(saved.copyWith(phoneNumber: e164));
      }
      return true;
    }
    throw AuthException(
      _extractMessage(response, 'Failed to update phone number.'),
      statusCode: response.statusCode,
    );
  }

  @override
  Future<bool> sendProfileEmailOtp({required String newEmail}) async {
    var token = await getSavedAccessToken();
    if (token == null || token.isEmpty) {
      throw const AuthException('Not authenticated. Please log in again.');
    }
    final trimmed = newEmail.trim();
    if (trimmed.isEmpty || !trimmed.contains('@')) {
      throw const AuthException('Please enter a valid email address.');
    }

    final uri = Uri.parse('$_baseUrl/profile/email/send-otp');
    final payload = jsonEncode({'newEmail': trimmed});

    Future<http.Response> send(String bearer) => _client
        .post(
          uri,
          headers: {
            'Authorization': 'Bearer $bearer',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: payload,
        )
        .timeout(const Duration(seconds: 20));

    final response = await _runWithAuthRefresh(token, send);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return true;
    }
    throw AuthException(
      _extractMessage(response, 'Failed to send email OTP.'),
      statusCode: response.statusCode,
    );
  }

  @override
  Future<bool> updateProfileEmail({
    required String newEmail,
    required String otp,
  }) async {
    var token = await getSavedAccessToken();
    if (token == null || token.isEmpty) {
      throw const AuthException('Not authenticated. Please log in again.');
    }
    final uri = Uri.parse('$_baseUrl/profile/email');
    final payload = jsonEncode({
      'newEmail': newEmail.trim(),
      'otp': otp.trim(),
    });

    Future<http.Response> send(String bearer) => _client
        .patch(
          uri,
          headers: {
            'Authorization': 'Bearer $bearer',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: payload,
        )
        .timeout(const Duration(seconds: 20));

    final response = await _runWithAuthRefresh(token, send);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final saved = await getSavedUser();
      if (saved != null) {
        await _saveUser(saved.copyWith(email: newEmail.trim()));
      }
      return true;
    }
    throw AuthException(
      _extractMessage(response, 'Failed to verify and update email.'),
      statusCode: response.statusCode,
    );
  }

  @override
  Future<Map<String, dynamic>?> getCurrentJwtUser() async {
    var token = await getSavedAccessToken();
    if (token == null || token.isEmpty) return null;
    final uri = Uri.parse('$_baseUrl/users/me');
    try {
      final response = await _runWithAuthRefresh(
        token,
        (bearer) => _client
            .get(uri, headers: _authHeaders(bearer, withJson: false))
            .timeout(const Duration(seconds: 15)),
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) return decoded;
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<Map<String, bool>> checkBackendHealth() async {
    bool liveOk = false;
    bool mapsOk = false;
    try {
      final r1 = await _client
          .get(Uri.parse('$_baseUrl/health/live'))
          .timeout(const Duration(seconds: 10));
      liveOk = r1.statusCode >= 200 && r1.statusCode < 300;
    } catch (_) {}
    try {
      final r2 = await _client
          .get(Uri.parse('$_baseUrl/health/maps-service'))
          .timeout(const Duration(seconds: 10));
      mapsOk = r2.statusCode >= 200 && r2.statusCode < 300;
    } catch (_) {}
    return {'live': liveOk, 'mapsService': mapsOk};
  }

  Map<String, dynamic> _decodeJwtClaims(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return {};
      final normalized = base64Url.normalize(parts[1]);
      final payload = utf8.decode(base64Url.decode(normalized));
      final decoded = jsonDecode(payload);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return {};
  }

  String _buildRoleConflictMessageForTarget({
    required String targetRole,
    bool isMobile = false,
  }) {
    final normalized = targetRole.trim().toUpperCase();
    final existingRoleLabel =
        normalized == 'DRIVER' ? 'Mechanic Partner' : 'Driver Partner';
    final correctCardLabel =
        normalized == 'DRIVER' ? "I'M A MECHANIC" : "I'M A DRIVER";
    final subject =
        isMobile ? 'This mobile number' : 'This account';
    return '$subject is already registered as a $existingRoleLabel. Please select "$correctCardLabel" to continue.';
  }

  Future<void> _assertTargetRoleAllowed({
    required LoginResponse loginResponse,
    required String normalizedRole,
    required bool isMobile,
  }) async {
    if (normalizedRole != 'DRIVER' && normalizedRole != 'MECHANIC') return;

    final user = loginResponse.user;
    final userRole = user.role.trim().toUpperCase();
    final claims = _decodeJwtClaims(loginResponse.tokens.accessToken);
    final jwtRole = (claims['role'] ?? '').toString().trim().toUpperCase();

    final hasEstablishedProfile =
        (user.firstName.trim().isNotEmpty &&
            user.firstName.trim().toLowerCase() != 'user') ||
        (user.kycStatus.trim().isNotEmpty &&
            user.kycStatus.trim().toUpperCase() != 'DRAFT');

    // 1. Backend explicitly returned the other partner role on User or JWT.
    if (userRole == 'MECHANIC' && normalizedRole == 'DRIVER') {
      throw AuthException(
        _buildRoleConflictMessageForTarget(
          targetRole: normalizedRole,
          isMobile: isMobile,
        ),
        statusCode: 403,
      );
    }

    if ((userRole == 'DRIVER' || userRole == 'MECHANIC') &&
        userRole != normalizedRole &&
        (hasEstablishedProfile || jwtRole == userRole)) {
      throw AuthException(
        _buildRoleConflictMessageForTarget(
          targetRole: normalizedRole,
          isMobile: isMobile,
        ),
        statusCode: 403,
      );
    }

    // 2. Even if User.kycStatus is DRAFT (or User.role defaulted to DRIVER),
    // verify whether a CrewProfile already exists under the opposite role.
    if (userRole != normalizedRole || hasEstablishedProfile) {
      try {
        final profileRes = await _client
            .get(
              Uri.parse('$_baseUrl/crew/profile/me'),
              headers: _authHeaders(
                loginResponse.tokens.accessToken,
                withJson: false,
              ),
            )
            .timeout(const Duration(seconds: 10));
        if (profileRes.statusCode >= 200 && profileRes.statusCode < 300) {
          final decoded = jsonDecode(profileRes.body);
          if (decoded is Map<String, dynamic>) {
            final crewRole =
                ((decoded['serviceType'] ?? decoded['role']) ?? '')
                    .toString()
                    .trim()
                    .toUpperCase();
            if ((crewRole == 'DRIVER' || crewRole == 'MECHANIC') &&
                crewRole != normalizedRole) {
              throw AuthException(
                _buildRoleConflictMessageForTarget(
                  targetRole: normalizedRole,
                  isMobile: isMobile,
                ),
                statusCode: 403,
              );
            }
          }
        }
      } catch (e) {
        if (e is AuthException) rethrow;
      }
    }
  }

  String _extractMessage(http.Response response, String fallback) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        final msg = decoded['message'];
        if (msg is List && msg.isNotEmpty) return msg.join(', ');
        if (msg is String && msg.trim().isNotEmpty) return msg.trim();
      }
    } catch (_) {}
    return '$fallback (${response.statusCode})';
  }

  @override
  Future<void> logout() async {
    final token = await getSavedAccessToken();
    final refresh = await getSavedRefreshToken();

    if (token != null && refresh != null && refresh.isNotEmpty) {
      final uri = Uri.parse('$_baseUrl/auth/logout');
      try {
        await _client
            .post(
              uri,
              headers: {
                'Authorization': 'Bearer $token',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({'refreshToken': refresh}),
            )
            .timeout(const Duration(seconds: 10));
      } catch (_) {}
    }

    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}

    await _clearSession();
  }
}
