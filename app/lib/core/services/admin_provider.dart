import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/role_guard.dart';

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
}

class AdminState {
  final List<AdminMember> team;
  final List<AppAnnouncement> announcements;
  final List<UserIssueReport> reports;

  const AdminState({
    required this.team,
    required this.announcements,
    required this.reports,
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
  AdminNotifier()
      : super(
          const AdminState(
            team: [
              AdminMember(
                id: 'u_owner',
                name: 'Pemilik Sonara',
                email: 'owner@sonara.app',
                role: UserRole.owner,
                note: 'Akses penuh aplikasi, kelola Admin, rilis 4 OS',
              ),
              AdminMember(
                id: 'u_adm1',
                name: 'Raka Pratama',
                email: 'raka.admin@sonara.app',
                role: UserRole.admin,
                note: 'Moderasi laporan pengguna & pengumuman',
              ),
            ],
            announcements: [
              AppAnnouncement(
                id: 'ann_1',
                title: 'Pembaruan Sonara v1.1: Mode Video MV & Campur Lagu',
                body:
                    'Sekarang kamu bisa beralih antara Lagu dan Video (MV) langsung di pemutar, memakai AutoEQ perangkat, dan menyusun transisi BPM di Campur Lagu.',
                severity: 'update',
                isPinned: true,
                dateLabel: 'Hari ini',
              ),
            ],
            reports: [
              UserIssueReport(
                id: 'rep_1',
                reporterName: 'Nadia Putri',
                category: 'audio',
                title: 'Preamp EQ terasa terlalu kencang di TWS',
                description:
                    'Saat profil TWS aktif, preamp +4 dB membuat vokal sedikit pecah di volume maksimal.',
                status: 'open',
                createdAtLabel: '2 jam lalu',
              ),
            ],
          ),
        );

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
  }

  void removeAdmin(String id) {
    state = state.copyWith(
      team: state.team.where((m) => m.role == UserRole.owner || m.id != id).toList(),
    );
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
  }

  void deleteAnnouncement(String id) {
    state = state.copyWith(
      announcements: state.announcements.where((a) => a.id != id).toList(),
    );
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
  }

  void updateReportStatus(String id, String nextStatus) {
    state = state.copyWith(
      reports: state.reports
          .map((r) => r.id == id ? r.copyWith(status: nextStatus) : r)
          .toList(),
    );
  }
}

final adminProvider = StateNotifierProvider<AdminNotifier, AdminState>(
  (ref) => AdminNotifier(),
);
