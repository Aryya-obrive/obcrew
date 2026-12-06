class CustomerDetails {
  final String id;
  final String name;
  final String phoneNumber;
  final String? email;
  final bool isVerified;
  final String rewardTier;

  const CustomerDetails({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.email,
    this.isVerified = true,
    this.rewardTier = 'Gold',
  });

  CustomerDetails copyWith({
    String? id,
    String? name,
    String? phoneNumber,
    String? email,
    bool? isVerified,
    String? rewardTier,
  }) {
    return CustomerDetails(
      id: id ?? this.id,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      isVerified: isVerified ?? this.isVerified,
      rewardTier: rewardTier ?? this.rewardTier,
    );
  }

  factory CustomerDetails.mock() {
    return const CustomerDetails(
      id: 'cust_001',
      name: 'Nikhil Pathak',
      phoneNumber: '+91 76006 20506',
      email: 'nikhil.pathak@gmail.com',
      isVerified: true,
      rewardTier: 'Gold Partner',
    );
  }
}

