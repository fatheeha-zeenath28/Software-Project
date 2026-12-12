import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../models/content_models.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../services/link_opener.dart';
import '../../services/teacher_api.dart';
import '../../services/upload_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/gradient_button.dart';
import 'teacher_widgets.dart';

/// AILP-94: pick a video, read its duration, fill in the details, upload with progress, then POST /videos.
class VideoUploadScreen extends StatefulWidget {
  const VideoUploadScreen({super.key, required this.api});
  final ApiService api;
  @override
  State<VideoUploadScreen> createState() => _VideoUploadScreenState();
}

class _VideoUploadScreenState extends State<VideoUploadScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  late final _teacher = TeacherApi(widget.api);
  late final _uploader = UploadService(widget.api);

  List<Subject> _subjects = [];
  List<TopicWithLessons> _topics = [];
  int? _subjectId, _topicId, _lessonId;

  File? _file;
  String? _fileName;
  int _size = 0, _durationSeconds = 0;

  bool _loading = true, _busy = false;
  double? _progress;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      _subjects = await widget.api.getSubjects();
    } catch (e) {
      _error = friendlyError(e);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _onSubject(int? id) async {
    if (id == null) return;
    setState(() { _subjectId = id; _topicId = null; _lessonId = null; _topics = []; });
    try {
      // getSyllabus returns the topic tree WITH lessons, so one call fills both dropdowns.
      final tree = await widget.api.getSyllabus(id);
      if (mounted) setState(() => _topics = flattenWithLessons(tree));
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    }
  }

  Future<void> _pick() async {
    setState(() => _error = null);
    // file_picker 13 uses static methods: FilePicker.pickFile(...) – not FilePicker.platform.pickFiles(...)
    final picked = await FilePicker.pickFile(type: FileType.video);
    if (picked == null) return; // user cancelled
    final path = picked.path;
    if (path == null) {
      setState(() => _error = 'Could not read this file. Pick it from the phone storage, not a cloud folder.');
      return;
    }
    final file = File(path);
    final size = await file.length();
    try {
      UploadService.checkFile(kind: 'video', fileName: picked.name, size: size);
    } catch (e) {
      setState(() => _error = friendlyError(e)); // e.g. "File too large (max 500 MB)"
      return;
    }

    // Read the real duration so the server can work out completion percentages.
    var duration = 0;
    final controller = VideoPlayerController.file(file);
    try {
      await controller.initialize();
      duration = controller.value.duration.inSeconds;
    } catch (_) {
      // Unsupported codec on this phone: still allow upload, duration stays 0.
    } finally {
      await controller.dispose();
    }

    setState(() {
      _file = file;
      _fileName = picked.name;
      _size = size;
      _durationSeconds = duration;
      if (_title.text.trim().isEmpty) _title.text = picked.name.replaceAll(RegExp(r'\.[^.]+$'), '');
    });
  }

  Future<void> _submit() async {
    if (_file == null) {
      setState(() => _error = 'Choose a video first.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    setState(() { _busy = true; _error = null; _progress = 0; });
    try {
      final key = await _uploader.upload(
        _file!,
        kind: 'video',
        contentType: UploadService.contentTypeFor(_fileName!)!,
        onProgress: (p) { if (mounted) setState(() => _progress = p); },
      );
      await _teacher.createVideo(
        title: _title.text.trim(),
        description: _description.text.trim(),
        topicId: _topicId!,
        lessonId: _lessonId,
        storageKey: key,
        durationSeconds: _durationSeconds,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Video uploaded ✓')));
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() { _error = friendlyError(e); _progress = null; });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lessons = _topics.where((t) => t.option.id == _topicId).expand((t) => t.lessons).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Video')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(padding: const EdgeInsets.all(16), children: [
                PickedFileCard(
                  icon: Icons.movie_outlined,
                  name: _fileName,
                  subtitle: _file == null
                      ? 'MP4, WebM or MOV · max 500 MB'
                      : '${formatBytes(_size)} · ${formatDuration(_durationSeconds)}',
                  onPick: _busy ? null : _pick,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('videoTitle'),
                  controller: _title,
                  maxLength: 200,
                  decoration: const InputDecoration(labelText: 'Title *'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Title is required' : null,
                ),
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: _subjectId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Subject *'),
                  items: [for (final s in _subjects) DropdownMenuItem(value: s.id, child: Text('${s.code} – ${s.name}'))],
                  onChanged: _busy ? null : _onSubject,
                  validator: (v) => v == null ? 'Select a subject' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  key: ValueKey('topic$_subjectId'),
                  initialValue: _topicId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Topic *'),
                  hint: Text(_subjectId == null ? 'Choose a subject first' : 'Choose a topic'),
                  items: [
                    for (final t in _topics)
                      DropdownMenuItem(value: t.option.id, child: Text(t.option.label, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: _busy ? null : (v) => setState(() { _topicId = v; _lessonId = null; }),
                  validator: (v) => v == null ? 'Select a topic' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int?>(
                  key: ValueKey('lesson$_topicId'),
                  initialValue: _lessonId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Lesson (optional)'),
                  items: [
                    const DropdownMenuItem<int?>(value: null, child: Text('No lesson – topic only')),
                    for (final l in lessons) DropdownMenuItem<int?>(value: l.id, child: Text(l.title, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: _busy ? null : (v) => setState(() => _lessonId = v),
                ),
                const SizedBox(height: 20),
                if (_progress != null) ...[UploadProgressBar(progress: _progress!), const SizedBox(height: 16)],
                if (_error != null) ...[
                  Text(_error!, key: const Key('uploadError'), style: const TextStyle(color: AppColors.danger)),
                  const SizedBox(height: 12),
                ],
                _busy
                    ? const Center(child: Text('Please keep this screen open…', style: TextStyle(color: AppColors.textMuted)))
                    : GradientButton(label: 'Upload video', icon: Icons.cloud_upload_outlined, onPressed: _submit),
              ]),
            ),
    );
  }
}