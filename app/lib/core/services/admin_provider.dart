import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/auth_provider.dart';
import '../auth/role_guard.dart';
import 'sonara_vault.dart';

class AdminMember {
  final String id;
  final String name;
  final String email;
  final UserRole role;
  final String note;

  const AdminMember({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role.name,
        'note': note,
      };

  factory AdminMember.fromJson(Map<String, dynamic> m) => AdminMember(
        id: m['id'] as String? ?? '',
        name: m['name'] as String? ?? '',
        email: m['email'] as String? ?? '',
        role: RoleGuard.parseRoleFromJwtClaim(m['role'] as String?),
        note: m['note'] as String? ?? '',
      );
}

class AppAnnouncement {
  final String id;
  final String title;
  final String body;
  final String severity; // info | update | warning
  final bool isPinned;
  final String dateLabel;

  const AppAnnouncement({
    required this.id,
    required this.title,
    required this.body,
    this.severity = 'info',
    this.isPinned = false,
    required this.dateLabel,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'severity': severity,
        'isPinned': isPinned,
        'dateLabel': dateLabel,
      };

  factory AppAnnouncement.fromJson(Map<String, dynamic> m) => AppAnnouncement(
        id: m['id'] as String? ?? '',
        title: m['title'] as String? ?? '',
        body: m['body'] as String? ?? '',
        severity: m['severity'] as String? ?? 'info',
        isPinned: m['isPinned'] as bool? ?? false,
        dateLabel: m['dateLabel'] as String? ?? '',
      );
}

class UserIssueReport {
  final String id;
  final String reporterName;
  final String category; // bug | audio | belajar | saran | lainnya
  final String title;
  final String description;
  final String status; // open | in_progress | resolved
  final String createdAtLabel;

  const UserIssueReport({
    required this.id,
    required this.reporterName,
    required this.category,
    required this.title,
    required this.description,
    this.status = 'open',
    required this.createdAtLabel,
  });

  UserIssueReport copyWith({String? status}) => UserIssueReport(
        id: id,
        reporterName: reporterName,
        category: category,
        title: title,
        description: description,
        status: status ?? this.status,
        createdAtLabel: createdAtLabel,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'reporterName': reporterName,
        'category': category,
        'title': title,
        'description': description,
        'status': status,
        'createdAtLabel': createdAtLabel,
      };

  factory UserIssueReport.fromJson(Map<String, dynamic> m) => UserIssueReport(
        id: m['id'] as String? ?? '',
        reporterName: m['reporterName'] as String? ?? '',
        category: m['category'] as String? ?? 'lainnya',
        title: m['title'] as String? ?? '',
        description: m['description'] as String? ?? '',
        status: m['status'] as String? ?? 'open',
        createdAtLabel: m['createdAtLabel'] as String? ?? '',
      );
}

class AdminState {
  final List<AdminMember> team;
  final List<AppAnnouncement> announcements;
  final List<UserIssueReport> reports;

  const AdminState({
    this.team = const [],
    this.announcements = const [],
    this.reports = const [],
  });

  AdminState copyWith({
    List<AdminMember>? team,
    List<AppAnnouncement>? announcements,
    List<UserIssueReport>? reports,
  }) =>
      AdminState(
        team: team ?? this.team,
        announcements: announcements ?? this.announcements,
        reports: reports ?? this.reports,
      );
}

class AdminNotifier extends StateNotifier<AdminState> {
  final String _userId;

  AdminNotifier(this._userId) : super(const AdminState()) {
    unawaited(_load());
  }

  Future<void> _load() async {
    final raw = await SonaraVault.readUserJson(_userId, 'admin.json');
    if (raw is! Map<String, dynamic> || !mounted) return;
    state = AdminState(
      team: ((raw['team'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(AdminMember.fromJson)
          .toList(),
      announcements: ((raw['announcements'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(AppAnnouncement.fromJson)
          .toList(),
      reports: ((raw['reports'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(UserIssueReport.fromJson)
          .toList(),
    );
  }

  Future<void> _save() async {
    await SonaraVault.writeUserJson(_userId, 'admin.json', {
      'team': state.team.map((e) => e.toJson()).toList(),
      'announcements': state.announcements.map((e) => e.toJson()).toList(),
      'reports': state.reports.map((e) => e.toJson()).toList(),
    });
  }

  void addAdmin(String name, String email) {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty) return;
    final member = AdminMember(
      id: 'u_adm_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim().isEmpty ? cleanEmail.split('@').first : name.trim(),
      email: cleanEmail,
      role: UserRole.admin,
      note: 'Admin pembantu aplikasi',
    );
    state = state.copyWith(team: [...state.team, member]);
    unawaited(_save());
  }

  void removeAdmin(String id) {
    state = state.copyWith(
      team: state.team.where((m) => m.role == UserRole.owner || m.id != id).toList(),
    );
    unawaited(_save());
  }

  void publishAnnouncement({
    required String title,
    required String body,
    String severity = 'info',
    bool isPinned = false,
  }) {
    if (title.trim().isEmpty || body.trim().isEmpty) return;
    final item = AppAnnouncement(
      id: 'ann_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      body: body.trim(),
      severity: severity,
      isPinned: isPinned,
      dateLabel: 'Baru saja',
    );
    state = state.copyWith(announcements: [item, ...state.announcements]);
    unawaited(_save());
  }

  void deleteAnnouncement(String id) {
    state = state.copyWith(
      announcements: state.announcements.where((a) => a.id != id).toList(),
    );
    unawaited(_save());
  }

  void submitReport({
    required String reporterName,
    required String category,
    required String title,
    required String description,
  }) {
    if (title.trim().isEmpty || description.trim().isEmpty) return;
    final rep = UserIssueReport(
      id: 'rep_${DateTime.now().millisecondsSinceEpoch}',
      reporterName: reporterName,
      category: category,
      title: title.trim(),
      description: description.trim(),
      status: 'open',
      createdAtLabel: 'Baru saja',
    );
    state = state.copyWith(reports: [rep, ...state.reports]);
    unawaited(_save());
  }

  void updateReportStatus(String id, String nextStatus) {
    state = state.copyWith(
      reports: state.reports
          .map((r) => r.id == id ? r.copyWith(status: nextStatus) : r)
          .toList(),
    );
    unawaited(_save());
  }
}

final adminProvider = StateNotifierProvider<AdminNotifier, AdminState>((ref) {
  final userId = ref.watch(authProvider.select((a) => a.session.userId));
  return AdminNotifier(userId);
});
