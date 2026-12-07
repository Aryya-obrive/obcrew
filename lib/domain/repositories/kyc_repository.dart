import '../entities/bank_details.dart';

/// Contract defining KYC document upload and partner verification operations.
abstract class KycRepository {
  /// Uploads a single KYC document file (JPEG, PNG, or PDF) to POST /crew/documents/upload.
  Future<bool> uploadDocument({
    required String filePath,
    required String docType,
  });

  /// Batch-uploads up to 6 KYC documents to POST /crew/documents/upload-multiple.
  Future<bool> uploadMultipleDocuments(Map<String, String> docTypeToFilePath);

  /// Updates partner settlement bank account details via POST /crew/bank-details.
  Future<bool> updateBankDetails(BankDetails details);

  /// Retrieves the partner's live crew profile and uploaded KYC documents from GET /crew/profile/me.
  Future<Map<String, dynamic>?> getKycProfile();

  /// Deletes an uploaded media file via DELETE /media.
  Future<bool> deleteMedia(String path);
}
