/// Represents an authenticated NatureVerse user profile.
class UserModel {
  final String uid;
  final String fullName;
  final String username;
  final String email;
  final String? profileImageBase64;

  const UserModel({
    required this.uid,
    required this.fullName,
    required this.username,
    required this.email,
    this.profileImageBase64,
  });

  factory UserModel.fromMap(String uid, Map<String, dynamic> data) {
    final rawPhoto = (data['profileImageBase64'] ?? '').toString().trim();
    return UserModel(
      uid: uid,
      fullName: (data['fullName'] ?? data['name'] ?? 'NatureVerse User')
          .toString(),
      username: (data['username'] ?? '').toString(),
      email: (data['email'] ?? 'user@example.com').toString(),
      profileImageBase64: rawPhoto.isNotEmpty ? rawPhoto : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'fullName': fullName,
      'username': username,
      'email': email,
      if (profileImageBase64 != null)
        'profileImageBase64': profileImageBase64,
    };
  }
}
