/// Role of an authenticated user. Security officers and admins use the
/// dashboard; students/staff use the mobile app.
enum UserRole { student, staff, security, admin }

extension UserRoleX on UserRole {
  String get label {
    switch (this) {
      case UserRole.student:
        return 'Student';
      case UserRole.staff:
        return 'Staff';
      case UserRole.security:
        return 'Security Officer';
      case UserRole.admin:
        return 'Administrator';
    }
  }

  static UserRole fromString(String? value) {
    return UserRole.values.firstWhere(
      (UserRole r) => r.name == value,
      orElse: () => UserRole.student,
    );
  }
}

/// A profile stored in the `users` collection.
class AppUser {
  const AppUser({
    required this.uid,
    required this.fullName,
    required this.email,
    this.role = UserRole.student,
    this.matricOrStaffId,
    this.phone,
    this.photoUrl,
    this.fcmToken,
  });

  final String uid;
  final String fullName;
  final String email;
  final UserRole role;
  final String? matricOrStaffId;
  final String? phone;
  final String? photoUrl;
  final String? fcmToken;

  AppUser copyWith({
    String? fullName,
    UserRole? role,
    String? matricOrStaffId,
    String? phone,
    String? photoUrl,
    String? fcmToken,
  }) {
    return AppUser(
      uid: uid,
      fullName: fullName ?? this.fullName,
      email: email,
      role: role ?? this.role,
      matricOrStaffId: matricOrStaffId ?? this.matricOrStaffId,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      fcmToken: fcmToken ?? this.fcmToken,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'uid': uid,
        'fullName': fullName,
        'email': email,
        'role': role.name,
        'matricOrStaffId': matricOrStaffId,
        'phone': phone,
        'photoUrl': photoUrl,
        'fcmToken': fcmToken,
      };

  factory AppUser.fromMap(Map<String, dynamic> map) => AppUser(
        uid: map['uid'] as String? ?? '',
        fullName: map['fullName'] as String? ?? 'Unknown',
        email: map['email'] as String? ?? '',
        role: UserRoleX.fromString(map['role'] as String?),
        matricOrStaffId: map['matricOrStaffId'] as String?,
        phone: map['phone'] as String?,
        photoUrl: map['photoUrl'] as String?,
        fcmToken: map['fcmToken'] as String?,
      );
}
