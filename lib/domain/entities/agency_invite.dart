/// Immutable entity representing an agency or workshop fleet invitation.
class AgencyInvite {
  final String id;
  final String vendorName;
  final String? vendorCity;
  final String? vendorPhone;
  final String status; // PENDING, ACCEPTED, DECLINED
  final String role; // DRIVER, MECHANIC
  final DateTime? createdAt;

  const AgencyInvite({
    required this.id,
    required this.vendorName,
    this.vendorCity,
    this.vendorPhone,
    required this.status,
    required this.role,
    this.createdAt,
  });

  bool get isPending => status.toUpperCase() == 'PENDING';
  bool get isAccepted => status.toUpperCase() == 'ACCEPTED';
  bool get isDeclined =>
      status.toUpperCase() == 'DECLINED' || status.toUpperCase() == 'REJECTED';

  factory AgencyInvite.fromJson(Map<String, dynamic> json) {
    // Backend may return vendor profile nested or flat
    final vendor = json['vendor'] as Map<String, dynamic>? ??
        json['vendorProfile'] as Map<String, dynamic>? ??
        {};

    final vName = (vendor['businessName'] ??
            vendor['agencyName'] ??
            vendor['name'] ??
            json['agencyName'] ??
            json['vendorName'] ??
            'Fleet Agency')
        .toString();

    final vCity = (vendor['city'] ?? json['city']) as String?;
    final vPhone = (vendor['phoneNumber'] ?? json['phone']) as String?;

    return AgencyInvite(
      id: (json['id'] ?? json['inviteId'] ?? '').toString(),
      vendorName: vName,
      vendorCity: vCity,
      vendorPhone: vPhone,
      status: (json['status'] ?? 'PENDING').toString().toUpperCase(),
      role: (json['role'] ?? json['serviceType'] ?? 'CREW')
          .toString()
          .toUpperCase(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'vendorName': vendorName,
      'vendorCity': vendorCity,
      'vendorPhone': vendorPhone,
      'status': status,
      'role': role,
      'createdAt': createdAt?.toIso8601String(),
    };
  }
}
