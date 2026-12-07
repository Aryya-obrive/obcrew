/// Entity representing settlement bank account details for OBCrew partners.
class BankDetails {
  final String bankAccountNumber;
  final String bankIfscCode;
  final String bankAccountName;
  final String? chequeOrPassbookPath;

  const BankDetails({
    required this.bankAccountNumber,
    required this.bankIfscCode,
    required this.bankAccountName,
    this.chequeOrPassbookPath,
  });

  bool get isValid {
    final cleanAcc = bankAccountNumber.trim();
    final cleanIfsc = bankIfscCode.trim().toUpperCase();
    final cleanName = bankAccountName.trim();

    final accRegex = RegExp(r'^\d{8,18}$');
    final ifscRegex = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');

    return accRegex.hasMatch(cleanAcc) &&
        ifscRegex.hasMatch(cleanIfsc) &&
        cleanName.isNotEmpty &&
        cleanName.length <= 120;
  }

  Map<String, dynamic> toJson() {
    return {
      'bankAccountNumber': bankAccountNumber.trim(),
      'bankIfscCode': bankIfscCode.trim().toUpperCase(),
      'bankAccountName': bankAccountName.trim(),
    };
  }

  factory BankDetails.fromJson(Map<String, dynamic> json) {
    return BankDetails(
      bankAccountNumber: json['bankAccountNumber'] as String? ?? '',
      bankIfscCode: json['bankIfscCode'] as String? ?? '',
      bankAccountName: json['bankAccountName'] as String? ?? '',
      chequeOrPassbookPath: json['chequeOrPassbookPath'] as String?,
    );
  }

  BankDetails copyWith({
    String? bankAccountNumber,
    String? bankIfscCode,
    String? bankAccountName,
    String? chequeOrPassbookPath,
  }) {
    return BankDetails(
      bankAccountNumber: bankAccountNumber ?? this.bankAccountNumber,
      bankIfscCode: bankIfscCode ?? this.bankIfscCode,
      bankAccountName: bankAccountName ?? this.bankAccountName,
      chequeOrPassbookPath: chequeOrPassbookPath ?? this.chequeOrPassbookPath,
    );
  }
}
