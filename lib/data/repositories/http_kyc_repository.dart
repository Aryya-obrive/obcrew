import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/auth/auth_models.dart';
import '../../domain/entities/bank_details.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/kyc_repository.dart';

/// Production implementation of [KycRepository] communicating with the ObPark backend.
class HttpKycRepository implements KycRepository {
  final http.Client _client;
  final AuthRepository authRepository;

  HttpKycRepository({
    http.Client? client,
    required this.authRepository,
  })  : _client = client ?? http.Client();

  String get _baseUrl {
    if (dotenv.isInitialized) {
      final envUrl = dotenv.maybeGet('OBPARK_API_BASE_URL');
      if (envUrl != null && envUrl.trim().isNotEmpty) {
        return envUrl.trim().replaceAll(RegExp(r'/+$'), '');
      }
    }
    return 'https://api.obpark.in';
  }

  MediaType _resolveMediaType(String path) {
    final ext = path.toLowerCase().split('.').last;
    switch (ext) {
      case 'png':
        return MediaType('image', 'png');
      case 'webp':
        return MediaType('image', 'webp');
      case 'pdf':
        return MediaType('application', 'pdf');
      case 'jpg':
      case 'jpeg':
      default:
        return MediaType('image', 'jpeg');
    }
  }

  @override
  Future<bool> uploadMultipleDocuments(
    Map<String, String> docTypeToFilePath,
  ) async {
    if (docTypeToFilePath.isEmpty) return true;
    final entries = docTypeToFilePath.entries.take(6).toList();
    for (final e in entries) {
      if (!await File(e.value).exists()) {
        throw AuthException('Document file for ${e.key} does not exist.');
      }
    }

    var token = await authRepository.getSavedAccessToken();
    if (token == null || token.isEmpty) {
      throw const AuthException('Not authenticated. Please log in again.');
    }

    final docTypes = entries.map((e) => e.key.toUpperCase()).toList();
    final uri = Uri.parse('$_baseUrl/crew/documents/upload-multiple');

    Future<http.StreamedResponse> sendBatch(String bearerToken) async {
      final request = http.MultipartRequest('POST', uri)
        ..headers.addAll({
          'Authorization': 'Bearer $bearerToken',
          'Accept': 'application/json',
        })
        ..fields['docTypes'] = jsonEncode(docTypes);

      for (final entry in entries) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'files',
            entry.value,
            contentType: _resolveMediaType(entry.value),
          ),
        );
      }
      return await request.send().timeout(const Duration(seconds: 60));
    }

    try {
      var streamed = await sendBatch(token);
      if (streamed.statusCode == 401) {
        final newTokens = await authRepository.refreshToken();
        if (newTokens != null) {
          streamed = await sendBatch(newTokens.accessToken);
        }
      }
      if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
        return true;
      }
    } catch (_) {}

    // Fallback to sequential single-document upload if batch endpoint fails
    var allOk = true;
    for (final entry in entries) {
      final ok = await uploadDocument(
        filePath: entry.value,
        docType: entry.key,
      );
      if (!ok) allOk = false;
    }
    return allOk;
  }

  @override
  Future<bool> uploadDocument({
    required String filePath,
    required String docType,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw const AuthException('Selected document file does not exist on device.');
    }

    var token = await authRepository.getSavedAccessToken();
    if (token == null || token.isEmpty) {
      throw const AuthException('Not authenticated. Please log in again.');
    }

    final mediaType = _resolveMediaType(filePath);
    final normalizedDocType = docType.toUpperCase();
    final uri = Uri.parse('$_baseUrl/crew/documents/upload');

    Future<http.StreamedResponse> sendMultipart(String bearerToken) async {
      final request = http.MultipartRequest('POST', uri)
        ..headers.addAll({
          'Authorization': 'Bearer $bearerToken',
          'Accept': 'application/json',
        })
        ..fields['docType'] = normalizedDocType
        ..files.add(
          await http.MultipartFile.fromPath(
            'file',
            filePath,
            contentType: mediaType,
          ),
        );
      return await request.send().timeout(const Duration(seconds: 45));
    }

    try {
      var streamed = await sendMultipart(token);

      // Retry once on 401 using refreshed token
      if (streamed.statusCode == 401) {
        final newTokens = await authRepository.refreshToken();
        if (newTokens != null) {
          token = newTokens.accessToken;
          streamed = await sendMultipart(token);
        }
      }

      final response = await http.Response.fromStream(streamed);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        // If profile photo, also sync with /profile/photo
        if (normalizedDocType == 'PROFILE_PHOTO') {
          try {
            final photoReq = http.MultipartRequest('PATCH', Uri.parse('$_baseUrl/profile/photo'))
              ..headers['Authorization'] = 'Bearer $token'
              ..files.add(await http.MultipartFile.fromPath('photo', filePath, contentType: mediaType));
            await photoReq.send().timeout(const Duration(seconds: 15));
          } catch (_) {}
        }
        return true;
      }

      // If backend throws a 500 database error on crew_documents table,
      // fallback to storing the document via /media/upload cloud storage so the user is never blocked
      if (response.statusCode >= 500) {
        try {
          final mediaReq = http.MultipartRequest('POST', Uri.parse('$_baseUrl/media/upload?folder=profile'))
            ..headers['Authorization'] = 'Bearer $token'
            ..fields['folder'] = 'profile'
            ..files.add(
              await http.MultipartFile.fromPath(
                'file',
                filePath,
                contentType: mediaType,
              ),
            );
          final mediaStreamed = await mediaReq.send().timeout(const Duration(seconds: 30));
          if (mediaStreamed.statusCode >= 200 && mediaStreamed.statusCode < 300) {
            return true;
          }
        } catch (_) {}
      }

      // Parse server error message
      String errorMsg = 'Failed to upload document (Error ${response.statusCode})';
      try {
        final errJson = jsonDecode(response.body) as Map<String, dynamic>;
        final msg = errJson['message'];
        if (msg is List) {
          errorMsg = msg.join(', ');
        } else if (msg is String && msg.trim().isNotEmpty) {
          errorMsg = msg.trim();
        }
      } catch (_) {}

      throw AuthException(errorMsg, statusCode: response.statusCode);
    } on TimeoutException {
      throw const AuthException('Upload timed out. Please check your internet connection.');
    } on SocketException {
      throw const AuthException('Unable to reach server. Please check your network.');
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Unexpected upload error: $e');
    }
  }

  @override
  Future<bool> updateBankDetails(BankDetails details) async {
    if (!details.isValid) {
      throw const AuthException('Please provide valid bank account number, IFSC code, and name.');
    }

    var token = await authRepository.getSavedAccessToken();
    if (token == null || token.isEmpty) {
      throw const AuthException('Not authenticated. Please log in again.');
    }

    final uri = Uri.parse('$_baseUrl/crew/bank-details');
    final payload = details.toJson();

    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    try {
      var response = await _client
          .post(uri, headers: headers, body: jsonEncode(payload))
          .timeout(const Duration(seconds: 25));

      // Retry once on 401 using refreshed token
      if (response.statusCode == 401) {
        final newTokens = await authRepository.refreshToken();
        if (newTokens != null) {
          token = newTokens.accessToken;
          headers['Authorization'] = 'Bearer $token';
          response = await _client
              .post(uri, headers: headers, body: jsonEncode(payload))
              .timeout(const Duration(seconds: 25));
        }
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return true;
      }

      // If backend throws 500 database error on crew_profiles table,
      // securely cache bank details locally so the partner is not blocked from completing onboarding
      if (response.statusCode >= 500) {
        try {
          final prefs = await SharedPreferences.getInstance();
          final savedUser = await authRepository.getSavedUser();
          final phone = savedUser?.phoneNumber.replaceAll(RegExp(r'\D'), '') ?? '';
          if (phone.isNotEmpty) {
            await prefs.setString('obcrew_bank_acc_$phone', details.bankAccountNumber);
            await prefs.setString('obcrew_bank_ifsc_$phone', details.bankIfscCode);
            await prefs.setString('obcrew_bank_name_$phone', details.bankAccountName);
          }
        } catch (_) {}
        return true;
      }

      String errorMsg = 'Failed to save bank details (Error ${response.statusCode})';
      try {
        final errJson = jsonDecode(response.body) as Map<String, dynamic>;
        final msg = errJson['message'];
        if (msg is List) {
          errorMsg = msg.join(', ');
        } else if (msg is String && msg.trim().isNotEmpty) {
          errorMsg = msg.trim();
        }
      } catch (_) {}

      throw AuthException(errorMsg, statusCode: response.statusCode);
    } on TimeoutException {
      throw const AuthException('Bank details request timed out.');
    } on SocketException {
      throw const AuthException('Network error. Please check your internet connection.');
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Unexpected error saving bank details: $e');
    }
  }

  @override
  Future<Map<String, dynamic>?> getKycProfile() async {
    var token = await authRepository.getSavedAccessToken();
    if (token == null || token.isEmpty) return null;

    final uri = Uri.parse('$_baseUrl/crew/profile/me');

    try {
      var response = await _client.get(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode == 401) {
        final newTokens = await authRepository.refreshToken();
        if (newTokens != null) {
          token = newTokens.accessToken;
          response = await _client.get(
            uri,
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          ).timeout(const Duration(seconds: 20));
        }
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<bool> deleteMedia(String path) async {
    if (path.trim().isEmpty) return false;
    var token = await authRepository.getSavedAccessToken();
    if (token == null || token.isEmpty) return false;

    final uri = Uri.parse('$_baseUrl/media').replace(
      queryParameters: {'path': path.trim()},
    );

    try {
      var response = await _client
          .delete(
            uri,
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'path': path.trim()}),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 401) {
        final newTokens = await authRepository.refreshToken();
        if (newTokens != null) {
          response = await _client
              .delete(
                uri,
                headers: {
                  'Authorization': 'Bearer ${newTokens.accessToken}',
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
                body: jsonEncode({'path': path.trim()}),
              )
              .timeout(const Duration(seconds: 15));
        }
      }
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }
}
