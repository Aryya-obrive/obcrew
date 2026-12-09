import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../domain/entities/auth/auth_models.dart';
import '../../domain/entities/bank_details.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/kyc_repository.dart';
import '../services/crew_api_client.dart';

/// Production implementation of [KycRepository] communicating with the ObPark backend.
class HttpKycRepository implements KycRepository {
  final AuthRepository authRepository;
  final CrewApiClient _api;

  HttpKycRepository({
    http.Client? client,
    required this.authRepository,
    String? baseUrl,
  }) : _api = CrewApiClient(
          client: client,
          authRepository: authRepository,
          baseUrl: baseUrl,
        );

  String get _baseUrl => _api.baseUrl;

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

    final docTypes = entries.map((e) => e.key.toUpperCase()).toList();
    final uri = Uri.parse('$_baseUrl/crew/documents/upload-multiple');

    try {
      final response = await _api.sendMultipart(
        (bearerToken) async {
          final request = http.MultipartRequest('POST', uri)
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
          return request;
        },
        timeout: const Duration(seconds: 60),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return true;
      }
      if (response.statusCode != 404 && response.statusCode != 405) {
        throw AuthException(
          CrewApiClient.extractErrorMessage(
            response,
            'Failed to upload documents (Error ${response.statusCode})',
          ),
          statusCode: response.statusCode,
        );
      }
    } on AuthException {
      rethrow;
    } on TimeoutException {
      throw const AuthException('Upload timed out. Please check your internet connection.');
    } on SocketException {
      throw const AuthException('Unable to reach server. Please check your network.');
    } catch (_) {
      // Fall back to sequential upload if batch endpoint is unavailable
    }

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

    final mediaType = _resolveMediaType(filePath);
    final normalizedDocType = docType.toUpperCase();
    final uri = Uri.parse('$_baseUrl/crew/documents/upload');

    try {
      final response = await _api.sendMultipart(
        (_) async {
          final request = http.MultipartRequest('POST', uri)
            ..fields['docType'] = normalizedDocType
            ..files.add(
              await http.MultipartFile.fromPath(
                'file',
                filePath,
                contentType: mediaType,
              ),
            );
          return request;
        },
        timeout: const Duration(seconds: 45),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (normalizedDocType == 'PROFILE_PHOTO') {
          try {
            await _api.sendMultipart(
              (_) async {
                final photoReq = http.MultipartRequest(
                  'PATCH',
                  Uri.parse('$_baseUrl/profile/photo'),
                );
                photoReq.files.add(
                  await http.MultipartFile.fromPath(
                    'photo',
                    filePath,
                    contentType: mediaType,
                  ),
                );
                return photoReq;
              },
              timeout: const Duration(seconds: 15),
            );
          } catch (_) {}
        }
        return true;
      }

      throw AuthException(
        CrewApiClient.extractErrorMessage(
          response,
          'Failed to upload document (Error ${response.statusCode})',
        ),
        statusCode: response.statusCode,
      );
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

    try {
      final response = await _api.post(
        '/crew/bank-details',
        body: details.toJson(),
        timeout: const Duration(seconds: 25),
        requireToken: true,
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return true;
      }

      throw AuthException(
        CrewApiClient.extractErrorMessage(
          response,
          'Failed to save bank details (Error ${response.statusCode})',
        ),
        statusCode: response.statusCode,
      );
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
    try {
      final response = await _api.get(
        '/crew/profile/me',
        timeout: const Duration(seconds: 20),
        requireToken: true,
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<bool> deleteMedia(String path) async {
    if (path.trim().isEmpty) return false;
    try {
      final response = await _api.delete(
        '/media',
        queryParameters: {'path': path.trim()},
        body: {'path': path.trim()},
        timeout: const Duration(seconds: 15),
        requireToken: true,
      );
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }
}
