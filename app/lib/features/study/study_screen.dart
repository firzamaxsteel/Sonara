import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/services/audio_engine_service.dart';
import '../../core/theme/sonara_tokens.dart';
import 'study_provider.dart';

class StudyScreen extends ConsumerStatefulWidget {
  const StudyScreen({super.key});

  @override
  ConsumerState<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends ConsumerState<StudyScreen> {
  String _activeCategory = 'materi'; // 'materi' | 'qna' | 'drive'
  bool _mobileInDetail = false;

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
        await ref.read(studyProvider.notifier).setPinnedKrs(file.path!);
      }
    }
  }

  Future<void> _showAddCourseDialog() async {
    final nameCtrl = TextEditingController();
    final teacherCtrl = TextEditingController();
    final scheduleCtrl = TextEditingController();
    final roomCtrl = TextEditingController();
    final sksCtrl = TextEditingController(text: '3');
    final isKuliah = ref.read(studyProvider).educationMode == 'kuliah';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Theme.of(ctx).colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Theme.of(ctx).dividerColor),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      isKuliah ? 'Tambah Mata Kuliah' : 'Tambah Mata Pelajaran',
                      style: Theme.of(ctx)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: isKuliah ? 'Nama mata kuliah' : 'Nama mata pelajaran',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: teacherCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: isKuliah ? 'Nama dosen (opsional)' : 'Nama guru (opsional)',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: TextField(
                        controller: scheduleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Jadwal (mis. Senin, 08:00)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 4,
                      child: TextField(
                        controller: roomCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Ruang',
                        ),
                      ),
                    ),
                  ],
                ),
                if (isKuliah) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: sksCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Jumlah SKS'),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      if (nameCtrl.text.trim().isEmpty) return;
                      ref.read(studyProvider.notifier).addCourse(
                            name: nameCtrl.text,
                            teacher: teacherCtrl.text,
                            schedule: scheduleCtrl.text,
                            room: roomCtrl.text,
                            credits: int.tryParse(sksCtrl.text.trim()) ?? 2,
                          );
                      Navigator.pop(ctx);
                    },
                    child: const Text('Simpan (16 Pertemuan)'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showAddItemDialog(String courseId, int meetingNumber) async {
    final titleCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final linkCtrl = TextEditingController();
    String pickedPath = '';
    String category = _activeCategory;
    bool pinned = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Theme.of(ctx).colorScheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Theme.of(ctx).dividerColor),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Tambah ke Pertemuan $meetingNumber',
                        style: Theme.of(ctx)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'materi', label: Text('Materi')),
                      ButtonSegment(value: 'qna', label: Text('Q&A')),
                      ButtonSegment(value: 'drive', label: Text('Drive')),
                    ],
                    selected: {category},
                    onSelectionChanged: (v) => setLocal(() => category = v.first),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    decoration: InputDecoration(
                      labelText: category == 'qna'
                          ? 'Pertanyaan'
                          : category == 'drive'
                              ? 'Nama folder atau dokumen'
                              : 'Judul materi atau catatan',
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (category == 'drive')
                    TextField(
                      controller: linkCtrl,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'Tautan Google Drive / URL',
                        hintText: 'https://drive.google.com/...',
                      ),
                    )
                  else
                    TextField(
                      controller: notesCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText:
                            category == 'qna' ? 'Jawaban / ringkasan' : 'Catatan singkat',
                      ),
                    ),
                  if (category == 'materi') ...[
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
                      icon: const Icon(Icons.attach_file_rounded, size: 18),
                      label: Text(
                        pickedPath.isEmpty
                            ? 'Lampirkan PDF atau gambar'
                            : pickedPath.split(Platform.pathSeparator).last,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text('Sematkan sebagai penting'),
                    value: pinned,
                    onChanged: (v) => setLocal(() => pinned = v),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        if (titleCtrl.text.trim().isEmpty) return;
                        ref.read(studyProvider.notifier).addMeetingItem(
                              courseId: courseId,
                              meetingNumber: meetingNumber,
                              category: category,
                              title: titleCtrl.text,
                              notes: notesCtrl.text,
                              filePath: pickedPath,
                              linkUrl: linkCtrl.text,
                              isPinned: pinned,
                            );
                        setState(() => _activeCategory = category);
                        Navigator.pop(ctx);
                      },
                      child: const Text('Tambahkan'),
                    ),
                  ),
                ],
              ),
            ),
          ),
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
              subtitle: const Text('Lampiran Dokumen'),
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
                            const Icon(Icons.picture_as_pdf_rounded, size: 52),
                            const SizedBox(height: 12),
                            Text(
                              title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              onPressed: () async {
                                final uri = Uri.file(filePath);
                                await launchUrl(uri,
                                    mode: LaunchMode.externalApplication);
                              },
                              icon: const Icon(Icons.open_in_new_rounded,
                                  size: 18),
                              label: const Text('Buka PDF'),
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
                            const Text('Gagal memuat gambar lokal.'),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _openPomodoroFocus(StudyCourse? course, int meetingNum) {
    final label = course != null
        ? '${course.name} · Pertemuan $meetingNum'
        : 'Sesi Fokus Belajar';
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => _AmoledPomodoroScreen(contextLabel: label),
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

    if (!isDesktop && _mobileInDetail && study.selectedCourse != null) {
      return _buildMobileDetailPage(
        study.selectedCourse!,
        study.selectedMeetingNumber,
        scheme,
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(study, scheme),
            Expanded(
              child: isDesktop
                  ? _buildDesktopSplitView(study, scheme)
                  : _buildCompactOverview(study, scheme),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(StudyState study, ColorScheme scheme) {
    final isKuliah = study.educationMode == 'kuliah';
    final sub = study.courses.isEmpty
        ? (isKuliah ? 'Mode Kuliah · 16 pertemuan' : 'Mode Sekolah · Folder mapel')
        : (isKuliah
            ? '${study.courses.length} mata kuliah · ${study.totalCredits} SKS'
            : '${study.courses.length} mata pelajaran');

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ruang Belajar',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Tambah Folder',
                onPressed: _showAddCourseDialog,
                icon: const Icon(Icons.add_rounded, size: 22),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Sleek segmented toggle: Kuliah | Sekolah
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _modeTab(
                    label: 'Kuliah',
                    active: isKuliah,
                    accent: scheme.primary,
                    onTap: () => ref
                        .read(studyProvider.notifier)
                        .setEducationMode('kuliah'),
                  ),
                ),
                Expanded(
                  child: _modeTab(
                    label: 'Sekolah',
                    active: !isKuliah,
                    accent: scheme.primary,
                    onTap: () => ref
                        .read(studyProvider.notifier)
                        .setEducationMode('sekolah'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeTab({
    required String label,
    required bool active,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active ? accent : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: active
                ? Colors.white
                : alphaColor(Theme.of(context).colorScheme.onSurface, 0.65),
          ),
        ),
      ),
    );
  }

  Widget _buildKrsPinCard(StudyState study, ColorScheme scheme) {
    final hasFile =
        study.pinnedKrsPath.isNotEmpty && File(study.pinnedKrsPath).existsSync();
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: alphaColor(scheme.primary, 0.32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_today_rounded,
                  size: 16, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  study.educationMode == 'kuliah'
                      ? 'Jadwal KRS Disematkan'
                      : 'Jadwal Pelajaran Disematkan',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              if (hasFile)
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () =>
                      _openPdfModal(study.pinnedKrsPath, 'Jadwal Disematkan'),
                  child: const Text('Lihat KRS'),
                ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                onPressed: _pickKrsImage,
                child: Text(hasFile ? 'Ubah' : 'Sematkan'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            hasFile
                ? 'Foto jadwal tersimpan lokal di perangkat'
                : 'Sematkan foto KRS atau jadwal kelas agar cepat dibuka',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildPomodoroEntryCard(StudyState study, ColorScheme scheme) {
    return GestureDetector(
      onTap: () =>
          _openPomodoroFocus(study.selectedCourse, study.selectedMeetingNumber),
      child: Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: alphaColor(scheme.primary, 0.14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(Icons.timer_outlined, color: scheme.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Fokus Pomodoro',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  Text(
                    'Layar fokus AMOLED bebas gangguan',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: alphaColor(scheme.onSurface, 0.45),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCourseFolderCard(
    StudyCourse course,
    bool selected,
    ColorScheme scheme, {
    required VoidCallback onTap,
  }) {
    final tint = Color(course.colorHex);
    final pct = (course.progress * 100).round();
    final meta = course.room.isNotEmpty
        ? '${course.scheduleLabel} · ${course.room}'
        : course.scheduleLabel;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? alphaColor(tint, 0.7)
                : Theme.of(context).dividerColor,
            width: selected ? 1.4 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: alphaColor(tint, 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.folder_rounded, color: tint, size: 19),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: alphaColor(tint, 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'P${course.completedCount}/16',
                    style: TextStyle(
                      color: tint,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  iconSize: 18,
                  onSelected: (v) {
                    if (v == 'delete') {
                      ref.read(studyProvider.notifier).deleteCourse(course.id);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Hapus folder'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: course.progress,
                      minHeight: 5,
                      backgroundColor: alphaColor(scheme.onSurface, 0.08),
                      valueColor: AlwaysStoppedAnimation(tint),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '$pct%',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactOverview(StudyState study, ColorScheme scheme) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 120),
      children: [
        _buildKrsPinCard(study, scheme),
        if (study.courses.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.school_outlined,
                  size: 38,
                  color: alphaColor(scheme.onSurface, 0.35),
                ),
                const SizedBox(height: 10),
                Text(
                  study.educationMode == 'kuliah'
                      ? 'Belum ada folder mata kuliah'
                      : 'Belum ada folder mata pelajaran',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tambahkan matkul sendiri agar materi, catatan Q&A, dan tautan Drive tersusun rapi per pertemuan.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _showAddCourseDialog,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Tambah Folder Pertama'),
                ),
              ],
            ),
          )
        else
          ...study.courses.map(
            (c) => _buildCourseFolderCard(
              c,
              c.id == study.selectedCourse?.id,
              scheme,
              onTap: () {
                ref.read(studyProvider.notifier).selectCourse(c.id);
                setState(() => _mobileInDetail = true);
              },
            ),
          ),
        _buildPomodoroEntryCard(study, scheme),
      ],
    );
  }

  Widget _buildMobileDetailPage(
    StudyCourse course,
    int meetingNumber,
    ColorScheme scheme,
  ) {
    final meeting = course.meetings.firstWhere(
      (m) => m.number == meetingNumber,
      orElse: () => course.meetings.first,
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Clean top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 6),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => setState(() => _mobileInDetail = false),
                    icon: const Icon(Icons.chevron_left_rounded, size: 26),
                  ),
                  Expanded(
                    child: Text(
                      course.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                  ),
                  FilterChip(
                    label: Text(
                      meeting.completed ? 'Selesai' : 'Tandai Selesai',
                      style: const TextStyle(fontSize: 12),
                    ),
                    selected: meeting.completed,
                    onSelected: (_) => ref
                        .read(studyProvider.notifier)
                        .toggleMeetingCompleted(course.id, meeting.number),
                  ),
                ],
              ),
            ),
            // Horizontal meeting chips P1..P16
            SizedBox(
              height: 40,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: course.meetings.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final m = course.meetings[idx];
                  final selected = m.number == meetingNumber;
                  return ChoiceChip(
                    label: Text(
                      selected
                          ? 'Pertemuan ${m.number}'
                          : (m.completed ? 'P${m.number} ✓' : 'P${m.number}'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    selected: selected,
                    onSelected: (_) => ref
                        .read(studyProvider.notifier)
                        .selectMeeting(m.number),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
                children: [
                  _buildMeetingDetail(course, meetingNumber, scheme),
                ],
              ),
            ),
          ],
        ),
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
            width: 300,
            child: ListView(
              children: [
                _buildKrsPinCard(study, scheme),
                ...study.courses.map(
                  (c) => _buildCourseFolderCard(
                    c,
                    c.id == course?.id,
                    scheme,
                    onTap: () =>
                        ref.read(studyProvider.notifier).selectCourse(c.id),
                  ),
                ),
                _buildPomodoroEntryCard(study, scheme),
              ],
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 240,
            child: course == null
                ? const Center(child: Text('Belum ada mata kuliah.'))
                : _buildMeetingsList(course, study, scheme),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: course == null
                ? const SizedBox.shrink()
                : SingleChildScrollView(
                    child: _buildMeetingDetail(
                        course, study.selectedMeetingNumber, scheme),
                  ),
          ),
        ],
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
              title:
                  Text(m.topic, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('${m.items.length} item'),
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
    final filtered = meeting.items.where((i) {
      if (_activeCategory == 'qna') {
        return i.category == 'qna' ||
            i.category == 'soal' ||
            i.category == 'jawaban';
      }
      return i.category == _activeCategory;
    }).toList()
      ..sort((a, b) => (b.isPinned ? 1 : 0).compareTo(a.isPinned ? 1 : 0));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Tab bar: Materi | Q&A | Drive + Tambah
        Row(
          children: [
            for (final tab in const [
              ('materi', 'Materi'),
              ('qna', 'Q&A'),
              ('drive', 'Drive'),
            ])
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: GestureDetector(
                  onTap: () => setState(() => _activeCategory = tab.$1),
                  child: Column(
                    children: [
                      Text(
                        tab.$2,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: _activeCategory == tab.$1
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: _activeCategory == tab.$1
                              ? scheme.onSurface
                              : alphaColor(scheme.onSurface, 0.52),
                        ),
                      ),
                      const SizedBox(height: 5),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        height: 2.5,
                        width: _activeCategory == tab.$1 ? 30 : 0,
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const Spacer(),
            TextButton.icon(
              onPressed: () => _showAddItemDialog(course.id, meeting.number),
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('Tambah'),
            ),
          ],
        ),
        const Divider(height: 12),
        if (filtered.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Column(
              children: [
                Text(
                  'Belum ada isi di tab ${_activeCategory == 'qna' ? 'Q&A' : _activeCategory == 'drive' ? 'Drive' : 'Materi'}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ketuk + Tambah untuk menyimpan berkas, catatan, atau tautan.',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          ...filtered.map(
            (item) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: item.isPinned
                      ? alphaColor(scheme.primary, 0.45)
                      : Theme.of(context).dividerColor,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: alphaColor(scheme.primary, 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      item.category == 'drive'
                          ? Icons.add_to_drive_rounded
                          : item.category == 'qna'
                              ? Icons.help_outline_rounded
                              : item.filePath.isNotEmpty
                                  ? Icons.picture_as_pdf_rounded
                                  : Icons.description_outlined,
                      color: scheme.primary,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            if (item.isPinned)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: alphaColor(scheme.primary, 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Penting',
                                  style: TextStyle(
                                    color: scheme.primary,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (item.notes.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            item.notes,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        if (item.linkUrl.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: () async {
                              final uri = Uri.tryParse(item.linkUrl);
                              if (uri != null) {
                                await launchUrl(uri,
                                    mode: LaunchMode.externalApplication);
                              }
                            },
                            icon: const Icon(Icons.open_in_new_rounded,
                                size: 15),
                            label: const Text('Buka Drive'),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (item.filePath.isNotEmpty)
                    TextButton(
                      onPressed: () => _openPdfModal(item.filePath, item.title),
                      child: const Text('Buka'),
                    ),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    iconSize: 18,
                    onSelected: (v) {
                      if (v == 'pin') {
                        ref.read(studyProvider.notifier).togglePinItem(
                            course.id, meeting.number, item.id);
                      } else if (v == 'del') {
                        ref.read(studyProvider.notifier).removeMeetingItem(
                            course.id, meeting.number, item.id);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'pin',
                        child: Text(item.isPinned ? 'Lepas pin' : 'Tandai penting'),
                      ),
                      const PopupMenuItem(
                        value: 'del',
                        child: Text('Hapus'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Full-screen pure-black AMOLED Pomodoro Focus Mode (no bottom nav bar).
class _AmoledPomodoroScreen extends ConsumerStatefulWidget {
  final String contextLabel;

  const _AmoledPomodoroScreen({required this.contextLabel});

  @override
  ConsumerState<_AmoledPomodoroScreen> createState() =>
      _AmoledPomodoroScreenState();
}

class _AmoledPomodoroScreenState extends ConsumerState<_AmoledPomodoroScreen> {
  int _totalSeconds = 25 * 60;
  int _remainingSeconds = 25 * 60;
  bool _running = false;
  Timer? _timer;

  void _selectPreset(int minutes) {
    _timer?.cancel();
    setState(() {
      _running = false;
      _totalSeconds = minutes * 60;
      _remainingSeconds = minutes * 60;
    });
  }

  void _toggleRun() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remainingSeconds <= 0) {
        _timer?.cancel();
        setState(() => _running = false);
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioEngineProvider);
    final audioNotifier = ref.read(audioEngineProvider.notifier);
    const accent = Color(0xFFFF8C38);
    final progress = _totalSeconds > 0
        ? (_remainingSeconds / _totalSeconds).clamp(0.0, 1.0)
        : 0.0;
    final mins = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_remainingSeconds % 60).toString().padLeft(2, '0');

    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF14161D),
                    ),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded,
                        color: Colors.white70, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFF12141B),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Text(
                        widget.contextLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              // Circular Pomodoro ring
              SizedBox(
                width: 236,
                height: 236,
                child: CustomPaint(
                  painter: _PomodoroRingPainter(
                    progress: progress,
                    accent: accent,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$mins:$secs',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 52,
                            fontWeight: FontWeight.w700,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _totalSeconds == 5 * 60
                              ? 'Istirahat'
                              : 'Fokus Belajar',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              // Presets: 25 mnt | 50 mnt | Istirahat 5 mnt
              Wrap(
                spacing: 8,
                children: [
                  for (final p in const [
                    (25, '25 mnt'),
                    (50, '50 mnt'),
                    (5, 'Istirahat 5 mnt'),
                  ])
                    ChoiceChip(
                      label: Text(p.$2),
                      selected: _totalSeconds == p.$1 * 60,
                      selectedColor: accent,
                      backgroundColor: const Color(0xFF14161D),
                      labelStyle: TextStyle(
                        color: _totalSeconds == p.$1 * 60
                            ? Colors.white
                            : Colors.white70,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => _selectPreset(p.$1),
                    ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 22, vertical: 13),
                    ),
                    onPressed: _toggleRun,
                    icon: Icon(
                        _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        size: 20),
                    label: Text(_running ? 'Jeda' : 'Mulai Fokus'),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: const BorderSide(color: Colors.white24),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 13),
                    ),
                    onPressed: () => _selectPreset(_totalSeconds ~/ 60),
                    child: const Text('Reset'),
                  ),
                ],
              ),
              const Spacer(),
              // Minimal audio pill at bottom
              if (audio.currentTrack != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF12141B),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.music_note_rounded,
                          color: accent, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${audio.currentTrack!.title} · ${audio.currentTrack!.artist}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: audioNotifier.togglePlayPause,
                        icon: Icon(
                          audio.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PomodoroRingPainter extends CustomPainter {
  final double progress;
  final Color accent;

  _PomodoroRingPainter({required this.progress, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 8;
    final bgPaint = Paint()
      ..color = const Color(0xFF1C202B)
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, bgPaint);

    final fgPaint = Paint()
      ..color = accent
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _PomodoroRingPainter old) =>
      old.progress != progress || old.accent != accent;
}
