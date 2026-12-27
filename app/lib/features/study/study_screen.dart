import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/sonara_tokens.dart';
import 'study_provider.dart';

class StudyScreen extends ConsumerStatefulWidget {
  const StudyScreen({super.key});

  @override
  ConsumerState<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends ConsumerState<StudyScreen> {
  String _activeCategory = 'materi'; // 'materi' | 'soal' | 'jawaban'

  Future<void> _pickKrsImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked != null) {
        await ref.read(studyProvider.notifier).setPinnedKrs(picked.path);
      }
    } catch (_) {
      final file = await FilePicker.pickFile(type: FileType.image);
      if (file != null && file.path != null) {
        await ref
            .read(studyProvider.notifier)
            .setPinnedKrs(file.path!);
      }
    }
  }

  Future<void> _showAddCourseDialog() async {
    final nameCtrl = TextEditingController();
    final teacherCtrl = TextEditingController();
    final scheduleCtrl = TextEditingController();
    final isKuliah = ref.read(studyProvider).educationMode == 'kuliah';

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isKuliah ? 'Tambah Mata Kuliah' : 'Tambah Mata Pelajaran'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: isKuliah ? 'Nama Mata Kuliah' : 'Nama Mata Pelajaran',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: teacherCtrl,
              decoration: InputDecoration(
                labelText: isKuliah ? 'Nama Dosen' : 'Nama Guru',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: scheduleCtrl,
              decoration: const InputDecoration(
                labelText: 'Jadwal (contoh: Selasa, 10:00)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isNotEmpty) {
                ref.read(studyProvider.notifier).addCourse(
                      name: nameCtrl.text,
                      teacher: teacherCtrl.text,
                      schedule: scheduleCtrl.text,
                    );
                Navigator.pop(ctx);
              }
            },
            child: const Text('Simpan (Auto 16 Pertemuan)'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddItemDialog(String courseId, int meetingNumber) async {
    final titleCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String pickedPath = '';
    String category = _activeCategory;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('Tambah Item ,  Pertemuan $meetingNumber'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'materi', label: Text('Materi')),
                    ButtonSegment(value: 'soal', label: Text('Soal')),
                    ButtonSegment(value: 'jawaban', label: Text('Jawaban')),
                  ],
                  selected: {category},
                  onSelectionChanged: (v) => setLocal(() => category = v.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Judul'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Catatan ringkas'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final file = await FilePicker.pickFile(
                      type: FileType.custom,
                      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'txt'],
                    );
                    if (file != null && file.path != null) {
                      setLocal(() => pickedPath = file.path!);
                    }
                  },
                  icon: const Icon(Icons.attach_file_rounded),
                  label: Text(
                    pickedPath.isEmpty
                        ? 'Lampirkan PDF / Gambar (Opsional)'
                        : pickedPath.split(Platform.pathSeparator).last,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (titleCtrl.text.trim().isNotEmpty) {
                  ref.read(studyProvider.notifier).addMeetingItem(
                        courseId: courseId,
                        meetingNumber: meetingNumber,
                        category: category,
                        title: titleCtrl.text,
                        notes: notesCtrl.text,
                        filePath: pickedPath,
                      );
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Tambahkan'),
            ),
          ],
        ),
      ),
    );
  }

  void _openPdfModal(String filePath, String title) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.88,
        child: Column(
          children: [
            ListTile(
              title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: const Text('Lampiran Dokumen & Media'),
              trailing: IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: filePath.toLowerCase().endsWith('.pdf')
                  ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.picture_as_pdf_rounded, size: 56),
                          const SizedBox(height: 12),
                          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: () async {
                              final uri = Uri.file(filePath);
                              await launchUrl(uri, mode: LaunchMode.externalApplication);
                            },
                            icon: const Icon(Icons.open_in_new_rounded),
                            label: const Text('Buka Dokumen PDF'),
                          ),
                        ],
                      ),
                    ),
                  )
                  : Center(
                      child: Image.file(
                        File(filePath),
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) =>
                            const Text('Gagal memuat pratinjau file lokal.'),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final study = ref.watch(studyProvider);
    final scheme = Theme.of(context).colorScheme;
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 1024;

    if (study.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(study, scheme),
            Expanded(
              child: isDesktop
                  ? _buildDesktopSplitView(study, scheme)
                  : _buildCompactView(study, scheme),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(StudyState study, ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ruang Belajar',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(
                  study.educationMode == 'kuliah'
                      ? 'Mode Kuliah • 16 Pertemuan per Mata Kuliah'
                      : 'Mode Sekolah • Folder Mata Pelajaran',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'kuliah', label: Text('Kuliah')),
              ButtonSegment(value: 'sekolah', label: Text('Sekolah')),
            ],
            selected: {study.educationMode},
            onSelectionChanged: (s) =>
                ref.read(studyProvider.notifier).setEducationMode(s.first),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            tooltip: 'Tambah Folder',
            onPressed: _showAddCourseDialog,
            icon: const Icon(Icons.create_new_folder_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildKrsPinCard(StudyState study, ColorScheme scheme) {
    final hasFile =
        study.pinnedKrsPath.isNotEmpty && File(study.pinnedKrsPath).existsSync();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: alphaColor(scheme.primary, 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.calendar_view_week_rounded, color: scheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  study.educationMode == 'kuliah'
                      ? 'Jadwal KRS Disematkan'
                      : 'Jadwal Pelajaran Disematkan',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  hasFile
                      ? 'Ketuk untuk lihat foto jadwal'
                      : 'Sematkan foto KRS atau jadwal kelas di sini',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (hasFile)
            TextButton(
              onPressed: () =>
                  _openPdfModal(study.pinnedKrsPath, 'Jadwal Disematkan'),
              child: const Text('Lihat'),
            ),
          FilledButton.tonal(
            onPressed: _pickKrsImage,
            child: Text(hasFile ? 'Ganti' : 'Pin Foto'),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopSplitView(StudyState study, ColorScheme scheme) {
    final course = study.selectedCourse;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 280,
            child: ListView(
              children: [
                _buildKrsPinCard(study, scheme),
                ...study.courses.map((c) => _buildCourseTile(c, study, scheme)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 260,
            child: course == null
                ? const Center(child: Text('Belum ada mata kuliah.'))
                : _buildMeetingsList(course, study, scheme),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: course == null
                ? const SizedBox.shrink()
                : _buildMeetingDetail(course, study.selectedMeetingNumber, scheme),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactView(StudyState study, ColorScheme scheme) {
    final course = study.selectedCourse;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
      children: [
        _buildKrsPinCard(study, scheme),
        if (study.courses.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: FilledButton.icon(
                onPressed: _showAddCourseDialog,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Buat Folder Belajar Pertama'),
              ),
            ),
          )
        else ...[
          SizedBox(
            height: 106,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: study.courses.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, idx) {
                final c = study.courses[idx];
                final selected = c.id == course?.id;
                return GestureDetector(
                  onTap: () =>
                      ref.read(studyProvider.notifier).selectCourse(c.id),
                  child: Container(
                    width: 215,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: selected
                          ? alphaColor(scheme.primary, 0.14)
                          : scheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? scheme.primary
                            : Theme.of(context).dividerColor,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          c.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          '${c.completedCount}/16 pertemuan • ${c.scheduleLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          if (course != null) ...[
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: course.meetings.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final m = course.meetings[idx];
                  final selected = m.number == study.selectedMeetingNumber;
                  return ChoiceChip(
                    label: Text(m.completed ? 'P${m.number} ✓' : 'P${m.number}'),
                    selected: selected,
                    onSelected: (_) => ref
                        .read(studyProvider.notifier)
                        .selectMeeting(m.number),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            _buildMeetingDetail(course, study.selectedMeetingNumber, scheme),
          ],
        ],
      ],
    );
  }

  Widget _buildCourseTile(
    StudyCourse course,
    StudyState study,
    ColorScheme scheme,
  ) {
    final selected = course.id == study.selectedCourse?.id;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: selected ? alphaColor(scheme.primary, 0.12) : scheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? scheme.primary : Theme.of(context).dividerColor,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onTap: () => ref.read(studyProvider.notifier).selectCourse(course.id),
        title: Text(course.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${course.completedCount}/16 • ${course.scheduleLabel}'),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline_rounded, size: 18),
          onPressed: () =>
              ref.read(studyProvider.notifier).deleteCourse(course.id),
        ),
      ),
      ),
    );
  }

  Widget _buildMeetingsList(
    StudyCourse course,
    StudyState study,
    ColorScheme scheme,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ListView.separated(
          itemCount: course.meetings.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (_, idx) {
          final m = course.meetings[idx];
          final selected = m.number == study.selectedMeetingNumber;
          return ListTile(
            dense: true,
            selected: selected,
            selectedTileColor: alphaColor(scheme.primary, 0.12),
            leading: Checkbox(
              value: m.completed,
              onChanged: (_) => ref
                  .read(studyProvider.notifier)
                  .toggleMeetingCompleted(course.id, m.number),
            ),
            title: Text(m.topic, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text('${m.items.length} berkas/catatan'),
            onTap: () =>
                ref.read(studyProvider.notifier).selectMeeting(m.number),
          );
        },
      ),
      ),
    );
  }

  Widget _buildMeetingDetail(
    StudyCourse course,
    int meetingNumber,
    ColorScheme scheme,
  ) {
    final meeting = course.meetings.firstWhere(
      (m) => m.number == meetingNumber,
      orElse: () => course.meetings.first,
    );
    final filtered =
        meeting.items.where((i) => i.category == _activeCategory).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${course.name} • ${meeting.topic}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '${course.lecturerOrTeacher} • ${course.scheduleLabel}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              FilterChip(
                label: Text(meeting.completed ? 'Selesai' : 'Tandai Selesai'),
                selected: meeting.completed,
                onSelected: (_) => ref
                    .read(studyProvider.notifier)
                    .toggleMeetingCompleted(course.id, meeting.number),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: WidgetStatePropertyAll(
                      EdgeInsets.symmetric(horizontal: 6),
                    ),
                  ),
                  segments: const [
                    ButtonSegment(
                      value: 'materi',
                      label: Text('Materi', maxLines: 1, softWrap: false),
                    ),
                    ButtonSegment(
                      value: 'soal',
                      label: Text('Soal', maxLines: 1, softWrap: false),
                    ),
                    ButtonSegment(
                      value: 'jawaban',
                      label: Text('Jawaban', maxLines: 1, softWrap: false),
                    ),
                  ],
                  selected: {_activeCategory},
                  onSelectionChanged: (v) =>
                      setState(() => _activeCategory = v.first),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => _showAddItemDialog(course.id, meeting.number),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Tambah'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'Belum ada item di tab ${_activeCategory.toUpperCase()} untuk pertemuan ini.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            )
          else
            ...filtered.map(
              (item) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Row(
                  children: [
                    Icon(
                      item.filePath.isNotEmpty
                          ? Icons.picture_as_pdf_rounded
                          : Icons.description_outlined,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          if (item.notes.isNotEmpty)
                            Text(
                              item.notes,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                    if (item.filePath.isNotEmpty)
                      TextButton(
                        onPressed: () =>
                            _openPdfModal(item.filePath, item.title),
                        child: const Text('Buka'),
                      ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      onPressed: () => ref
                          .read(studyProvider.notifier)
                          .removeMeetingItem(course.id, meeting.number, item.id),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
