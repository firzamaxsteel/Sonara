import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/auth/role_guard.dart';
import '../../core/services/local_storage_service.dart';
import '../../core/services/sonara_vault.dart';

/// Read-only session resolved from server JWT / local account auth.
/// Role cannot be toggled from UI.
final authSessionProvider = Provider<AuthSession>((ref) {
  return ref.watch(authProvider).session;
});

class MeetingItem {
  final String id;
  final String category; // 'materi' | 'qna' | 'drive' (legacy: 'soal' | 'jawaban')
  final String title;
  final String notes;
  final String filePath;
  final String linkUrl;
  final bool isPinned;

  const MeetingItem({
    required this.id,
    required this.category,
    required this.title,
    this.notes = '',
    this.filePath = '',
    this.linkUrl = '',
    this.isPinned = false,
  });

  MeetingItem copyWith({
    String? category,
    String? title,
    String? notes,
    String? filePath,
    String? linkUrl,
    bool? isPinned,
  }) =>
      MeetingItem(
        id: id,
        category: category ?? this.category,
        title: title ?? this.title,
        notes: notes ?? this.notes,
        filePath: filePath ?? this.filePath,
        linkUrl: linkUrl ?? this.linkUrl,
        isPinned: isPinned ?? this.isPinned,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'title': title,
        'notes': notes,
        'filePath': filePath,
        'linkUrl': linkUrl,
        'isPinned': isPinned,
      };

  factory MeetingItem.fromJson(Map<String, dynamic> m) => MeetingItem(
        id: m['id'] as String? ?? '',
        category: m['category'] as String? ?? 'materi',
        title: m['title'] as String? ?? '',
        notes: m['notes'] as String? ?? '',
        filePath: m['filePath'] as String? ?? '',
        linkUrl: m['linkUrl'] as String? ?? '',
        isPinned: m['isPinned'] as bool? ?? false,
      );
}

class StudyMeeting {
  final int number;
  final String topic;
  final bool completed;
  final List<MeetingItem> items;

  const StudyMeeting({
    required this.number,
    required this.topic,
    this.completed = false,
    this.items = const [],
  });

  StudyMeeting copyWith({
    String? topic,
    bool? completed,
    List<MeetingItem>? items,
  }) {
    return StudyMeeting(
      number: number,
      topic: topic ?? this.topic,
      completed: completed ?? this.completed,
      items: items ?? this.items,
    );
  }

  Map<String, dynamic> toJson() => {
        'number': number,
        'topic': topic,
        'completed': completed,
        'items': items.map((e) => e.toJson()).toList(),
      };

  factory StudyMeeting.fromJson(Map<String, dynamic> m) => StudyMeeting(
        number: m['number'] as int? ?? 1,
        topic: m['topic'] as String? ?? 'Pertemuan',
        completed: m['completed'] as bool? ?? false,
        items: (m['items'] as List<dynamic>? ?? [])
            .map((e) => MeetingItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class StudyCourse {
  final String id;
  final String name;
  final String lecturerOrTeacher;
  final String scheduleLabel;
  final String room;
  final int credits;
  final int colorHex;
  final List<StudyMeeting> meetings;

  const StudyCourse({
    required this.id,
    required this.name,
    required this.lecturerOrTeacher,
    required this.scheduleLabel,
    this.room = '',
    this.credits = 2,
    this.colorHex = 0xFFFF8C38,
    required this.meetings,
  });

  int get completedCount => meetings.where((m) => m.completed).length;

  double get progress =>
      meetings.isEmpty ? 0.0 : completedCount / meetings.length;

  StudyCourse copyWith({
    String? name,
    String? lecturerOrTeacher,
    String? scheduleLabel,
    String? room,
    int? credits,
    int? colorHex,
    List<StudyMeeting>? meetings,
  }) {
    return StudyCourse(
      id: id,
      name: name ?? this.name,
      lecturerOrTeacher: lecturerOrTeacher ?? this.lecturerOrTeacher,
      scheduleLabel: scheduleLabel ?? this.scheduleLabel,
      room: room ?? this.room,
      credits: credits ?? this.credits,
      colorHex: colorHex ?? this.colorHex,
      meetings: meetings ?? this.meetings,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'lecturerOrTeacher': lecturerOrTeacher,
        'scheduleLabel': scheduleLabel,
        'room': room,
        'credits': credits,
        'colorHex': colorHex,
        'meetings': meetings.map((e) => e.toJson()).toList(),
      };

  factory StudyCourse.fromJson(Map<String, dynamic> m) => StudyCourse(
        id: m['id'] as String? ?? '',
        name: m['name'] as String? ?? '',
        lecturerOrTeacher: m['lecturerOrTeacher'] as String? ?? '',
        scheduleLabel: m['scheduleLabel'] as String? ?? '',
        room: m['room'] as String? ?? '',
        credits: m['credits'] as int? ?? 2,
        colorHex: m['colorHex'] as int? ?? 0xFFFF8C38,
        meetings: (m['meetings'] as List<dynamic>? ?? [])
            .map((e) => StudyMeeting.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class StudyState {
  final String educationMode; // 'kuliah' | 'sekolah'
  final String pinnedKrsPath;
  final List<StudyCourse> courses;
  final String? selectedCourseId;
  final int selectedMeetingNumber;
  final bool loading;

  const StudyState({
    this.educationMode = 'kuliah',
    this.pinnedKrsPath = '',
    this.courses = const [],
    this.selectedCourseId,
    this.selectedMeetingNumber = 1,
    this.loading = true,
  });

  StudyCourse? get selectedCourse {
    if (courses.isEmpty) return null;
    for (final c in courses) {
      if (c.id == selectedCourseId) return c;
    }
    return courses.first;
  }

  int get totalCredits =>
      courses.fold<int>(0, (sum, c) => sum + c.credits);

  StudyState copyWith({
    String? educationMode,
    String? pinnedKrsPath,
    List<StudyCourse>? courses,
    String? selectedCourseId,
    int? selectedMeetingNumber,
    bool? loading,
  }) {
    return StudyState(
      educationMode: educationMode ?? this.educationMode,
      pinnedKrsPath: pinnedKrsPath ?? this.pinnedKrsPath,
      courses: courses ?? this.courses,
      selectedCourseId: selectedCourseId ?? this.selectedCourseId,
      selectedMeetingNumber:
          selectedMeetingNumber ?? this.selectedMeetingNumber,
      loading: loading ?? this.loading,
    );
  }

  Map<String, dynamic> toJson() => {
        'educationMode': educationMode,
        'pinnedKrsPath': pinnedKrsPath,
        'courses': courses.map((e) => e.toJson()).toList(),
      };
}

List<StudyMeeting> _generate16Meetings() {
  return List.generate(16, (i) {
    final num = i + 1;
    return StudyMeeting(
      number: num,
      topic: num == 8
          ? 'Evaluasi Tengah Semester (UTS)'
          : num == 16
              ? 'Evaluasi Akhir Semester (UAS)'
              : 'Pertemuan $num',
      completed: false,
      items: const <MeetingItem>[],
    );
  });
}

const List<int> _courseAccentPalette = [
  0xFFFF8C38,
  0xFF6366F1,
  0xFF10B981,
  0xFF3B82F6,
  0xFFF59E0B,
  0xFFEC4899,
];

class StudyNotifier extends StateNotifier<StudyState> {
  static const _storageKey = 'sonara_study_state_v2';
  final String _userId;

  StudyNotifier(this._userId) : super(const StudyState()) {
    _load();
  }

  Future<void> _load() async {
    dynamic raw = await SonaraVault.readUserJson(_userId, 'study.json');
    raw ??= await LocalStorageService.readJson(_storageKey);
    if (raw is Map<String, dynamic>) {
      final courses = (raw['courses'] as List<dynamic>? ?? [])
          .map((e) => StudyCourse.fromJson(e as Map<String, dynamic>))
          .toList();
      state = StudyState(
        educationMode: raw['educationMode'] as String? ?? 'kuliah',
        pinnedKrsPath: raw['pinnedKrsPath'] as String? ?? '',
        courses: courses,
        selectedCourseId: courses.isNotEmpty ? courses.first.id : null,
        selectedMeetingNumber: 1,
        loading: false,
      );
      return;
    }

    state = const StudyState(
      educationMode: 'kuliah',
      pinnedKrsPath: '',
      courses: [],
      selectedCourseId: null,
      selectedMeetingNumber: 1,
      loading: false,
    );
    await _persist();
  }

  Future<void> _persist() async {
    await SonaraVault.writeUserJson(_userId, 'study.json', state.toJson());
  }

  Future<void> setEducationMode(String mode) async {
    state = state.copyWith(educationMode: mode);
    await _persist();
  }

  Future<void> setPinnedKrs(String path) async {
    state = state.copyWith(pinnedKrsPath: path);
    await _persist();
  }

  void selectCourse(String courseId) {
    state = state.copyWith(selectedCourseId: courseId, selectedMeetingNumber: 1);
  }

  void selectMeeting(int number) {
    state = state.copyWith(selectedMeetingNumber: number);
  }

  Future<void> addCourse({
    required String name,
    required String teacher,
    required String schedule,
    String room = '',
    int credits = 2,
  }) async {
    final color =
        _courseAccentPalette[state.courses.length % _courseAccentPalette.length];
    final created = StudyCourse(
      id: 'course_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      lecturerOrTeacher: teacher.trim().isEmpty ? 'Pengajar' : teacher.trim(),
      scheduleLabel:
          schedule.trim().isEmpty ? 'Belum dijadwalkan' : schedule.trim(),
      room: room.trim(),
      credits: credits.clamp(1, 8),
      colorHex: color,
      meetings: _generate16Meetings(),
    );
    state = state.copyWith(
      courses: [...state.courses, created],
      selectedCourseId: created.id,
      selectedMeetingNumber: 1,
    );
    await _persist();
  }

  Future<void> deleteCourse(String courseId) async {
    final next = state.courses.where((c) => c.id != courseId).toList();
    state = state.copyWith(
      courses: next,
      selectedCourseId: next.isNotEmpty ? next.first.id : null,
      selectedMeetingNumber: 1,
    );
    await _persist();
  }

  Future<void> toggleMeetingCompleted(String courseId, int meetingNumber) async {
    final updated = state.courses.map((course) {
      if (course.id != courseId) return course;
      final meetings = course.meetings.map((m) {
        if (m.number != meetingNumber) return m;
        return m.copyWith(completed: !m.completed);
      }).toList();
      return course.copyWith(meetings: meetings);
    }).toList();
    state = state.copyWith(courses: updated);
    await _persist();
  }

  Future<void> addMeetingItem({
    required String courseId,
    required int meetingNumber,
    required String category,
    required String title,
    String notes = '',
    String filePath = '',
    String linkUrl = '',
    bool isPinned = false,
  }) async {
    final item = MeetingItem(
      id: 'item_${DateTime.now().millisecondsSinceEpoch}',
      category: category,
      title: title.trim(),
      notes: notes.trim(),
      filePath: filePath,
      linkUrl: linkUrl.trim(),
      isPinned: isPinned,
    );
    final updated = state.courses.map((course) {
      if (course.id != courseId) return course;
      final meetings = course.meetings.map((m) {
        if (m.number != meetingNumber) return m;
        return m.copyWith(items: [...m.items, item]);
      }).toList();
      return course.copyWith(meetings: meetings);
    }).toList();
    state = state.copyWith(courses: updated);
    await _persist();
  }

  Future<void> togglePinItem(
    String courseId,
    int meetingNumber,
    String itemId,
  ) async {
    final updated = state.courses.map((course) {
      if (course.id != courseId) return course;
      final meetings = course.meetings.map((m) {
        if (m.number != meetingNumber) return m;
        return m.copyWith(
          items: m.items
              .map((i) => i.id == itemId ? i.copyWith(isPinned: !i.isPinned) : i)
              .toList(),
        );
      }).toList();
      return course.copyWith(meetings: meetings);
    }).toList();
    state = state.copyWith(courses: updated);
    await _persist();
  }

  Future<void> removeMeetingItem(
    String courseId,
    int meetingNumber,
    String itemId,
  ) async {
    final updated = state.courses.map((course) {
      if (course.id != courseId) return course;
      final meetings = course.meetings.map((m) {
        if (m.number != meetingNumber) return m;
        return m.copyWith(
          items: m.items.where((i) => i.id != itemId).toList(),
        );
      }).toList();
      return course.copyWith(meetings: meetings);
    }).toList();
    state = state.copyWith(courses: updated);
    await _persist();
  }
}

final studyProvider = StateNotifierProvider<StudyNotifier, StudyState>((ref) {
  final userId = ref.watch(authProvider.select((a) => a.session.userId));
  return StudyNotifier(userId);
});
