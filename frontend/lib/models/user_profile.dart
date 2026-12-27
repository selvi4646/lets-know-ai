class UserProfile {
  final String fullName;
  final String mobileNumber; // Used as login username / user ID
  final String dateOfBirth;
  final String email;
  final String password;
  final String preferredLanguage; // 'auto', 'ta', 'en'
  final String createdAt;

  UserProfile({
    required this.fullName,
    required this.mobileNumber,
    required this.dateOfBirth,
    required this.email,
    required this.password,
    this.preferredLanguage = 'auto',
    required this.createdAt,
  });

  UserProfile copyWith({
    String? fullName,
    String? mobileNumber,
    String? dateOfBirth,
    String? email,
    String? password,
    String? preferredLanguage,
    String? createdAt,
  }) {
    return UserProfile(
      fullName: fullName ?? this.fullName,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      email: email ?? this.email,
      password: password ?? this.password,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'mobileNumber': mobileNumber,
        'dateOfBirth': dateOfBirth,
        'email': email,
        'password': password,
        'preferredLanguage': preferredLanguage,
        'createdAt': createdAt,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      fullName: json['fullName']?.toString() ?? '',
      mobileNumber: json['mobileNumber']?.toString() ?? '',
      dateOfBirth: json['dateOfBirth']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      password: json['password']?.toString() ?? '',
      preferredLanguage: json['preferredLanguage']?.toString() ?? 'auto',
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}