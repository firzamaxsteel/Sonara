enum UserRole { owner, admin, user }

class AuthSession {
  final String userId;
  final String displayName;
  final String handle;
  final String email;
  final UserRole role;
  final bool isCloudConnected;

  const AuthSession({
    required this.userId,
    required this.displayName,
    required this.handle,
    this.email = 'owner@sonara.app',
    required this.role,
    this.isCloudConnected = false,
  });

  String get roleLabel {
    switch (role) {
      case UserRole.owner:
        return 'Owner';
      case UserRole.admin:
        return 'Admin';
      case UserRole.user:
        return 'User';
    }
  }

  /// Panel Owner & Admin hanya tampil untuk Owner dan Admin aplikasi.
  /// Role ini berlaku di level aplikasi, bukan di dalam Ruang Belajar pribadi.
  bool get canAccessAdminPanel =>
      role == UserRole.owner || role == UserRole.admin;

  bool get canManageAdmins => role == UserRole.owner;
  bool get canManageAnnouncements => canAccessAdminPanel;
  bool get canManageReports => canAccessAdminPanel;
  bool get canPublishReleases => role == UserRole.owner;
}

class RoleGuard {
  const RoleGuard._();

  static UserRole parseRoleFromJwtClaim(String? claim) {
    switch (claim?.toLowerCase().trim()) {
      case 'owner':
        return UserRole.owner;
      case 'admin':
        return UserRole.admin;
      default:
        return UserRole.user;
    }
  }
}
