class UserProfile {
  final String businessName;
  final String businessProfile;
  final String ownerName;
  final String upiId;
  final String phoneNumber;
  final String currencySymbol;

  const UserProfile({
    this.businessName = '',
    this.businessProfile = '',
    this.ownerName = '',
    this.upiId = '',
    this.phoneNumber = '',
    this.currencySymbol = '₹',
  });

  bool get isConfigured => businessName.trim().isNotEmpty;

  Map<String, dynamic> toMap() {
    return {
      'businessName': businessName,
      'businessProfile': businessProfile,
      'ownerName': ownerName,
      'upiId': upiId,
      'phoneNumber': phoneNumber,
      'currencySymbol': currencySymbol,
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      businessName: map['businessName'] as String? ?? '',
      businessProfile: map['businessProfile'] as String? ?? '',
      ownerName: map['ownerName'] as String? ?? '',
      upiId: map['upiId'] as String? ?? '',
      phoneNumber: map['phoneNumber'] as String? ?? '',
      currencySymbol: map['currencySymbol'] as String? ?? '₹',
    );
  }

  UserProfile copyWith({
    String? businessName,
    String? businessProfile,
    String? ownerName,
    String? upiId,
    String? phoneNumber,
    String? currencySymbol,
  }) {
    return UserProfile(
      businessName: businessName ?? this.businessName,
      businessProfile: businessProfile ?? this.businessProfile,
      ownerName: ownerName ?? this.ownerName,
      upiId: upiId ?? this.upiId,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      currencySymbol: currencySymbol ?? this.currencySymbol,
    );
  }
}
