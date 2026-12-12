import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../models/content_models.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../services/link_opener.dart';
import '../../services/teacher_api.dart';
import '../../services/upload_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/gradient_button.dart';
import 'teacher_widgets.dart';

/// Upload a Note PDF or Supplementary file (AILP-100), or edit an existing resource's details.
class ResourceUploadScreen extends StatefulWidget {
  const ResourceUploadScreen({super.key, required this.api, this.initialType = ResourceKind.note, this.existing});
  final ApiService api;
  final ResourceKind initialType;
  final ResourceItem? existing; // non-null = edit details only, the file stays the same
  @override
  State<ResourceUploadScreen> createState() => _ResourceUploadScreenState();
}

class _ResourceUploadScreenState extends State<ResourceUploadScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late final _description = TextEditingController(text: widget.existing?.description ?? '');
  late final _teacher = TeacherApi(widget.api);
  late ResourceKind _type = widget.existing?.type ?? widget.initialType;
  late bool _downloadable = widget.existing?.isDownloadable ?? true;
  late bool _published = widget.existing?.isPublished ?? true;
  late int? _subjectId = widget.existing?.subjectId;
  late int? _topicId = widget.existing?.topicId;

  List<Subject> _subjects = [];
  List<TopicOption> _topics = [];
  File? _file;
  String? _fileName;
  int _size = 0;
  bool _loading = true, _busy = false;
  double? _progress;
  String? _error;

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      _subjects = await widget.api.getSubjects();
      if (_subjectId != null) _topics = flattenTopics(await widget.api.getTopicTree(_subjectId!));
    } catch (e) {
      _error = friendlyError(e);
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _onSubject(int? id) async {
    if (id == null) return;
    setState(() { _subjectId = id; _topicId = null; _topics = []; });
    try {
      final tree = await widget.api.getTopicTree(id);
      if (mounted) setState(() => _topics = flattenTopics(tree));
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    }
  }

  Future<void> _pick() async {
    setState(() => _error = null);
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: _type == ResourceKind.note ? ['pdf'] : ['pdf', 'docx', 'pptx', 'png', 'jpg', 'jpeg'],
    );
    if (picked == null) return;
    if (picked.path == null) {
      setState(() => _error = 'Could not read this file. Pick it from the phone storage.');
      return;
    }
    final file = File(picked.path!);
    final size = await file.length();
    try {
      UploadService.checkFile(kind: 'resource', fileName: picked.name, size: size);
    } catch (e) {
      setState(() => _error = friendlyError(e)); // "File too large (max 25 MB)"
      return;
    }
    setState(() {
      _file = file;
      _fileName = picked.name;
      _size = size;
      if (_title.text.trim().isEmpty) _title.text = picked.name.replaceAll(RegExp(r'\.[^.]+$'), '');
    });
  }

  Future<void> _submit() async {
    if (!_editing && _file == null) {
      setState(() => _error = 'Choose a file first.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    setState(() { _busy = true; _error = null; });
    try {
      if (_editing) {
        await _teacher.updateResource(widget.existing!.id, {
          'title': _title.text.trim(),
          'description': _description.text.trim(),
          'type': _type.api,
          'subjectId': _subjectId,
          if (_topicId != null) 'topicId': _topicId,
          'isDownloadable': _downloadable,
          'isPublished': _published,
        });
      } else {
        setState(() => _progress = 0);
        final key = await UploadService(widget.api).upload(
          _file!,
          kind: 'resource',
          contentType: UploadService.contentTypeFor(_fileName!)!,
          onProgress: (p) { if (mounted) setState(() => _progress = p); },
        );
        await _teacher.createResource(
          title: _title.text.trim(), description: _description.text.trim(), type: _type,
          subjectId: _subjectId!, topicId: _topicId, storageKey: key, fileName: _fileName!,
          isDownloadable: _downloadable, isPublished: _published,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() { _error = friendlyError(e); _progress = null; });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit resource' : 'Upload ${_type.label}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(padding: const EdgeInsets.all(16), children: [
                if (!_editing) ...[
                  SegmentedButton<ResourceKind>(
                    segments: const [
                      ButtonSegment(value: ResourceKind.note, label: Text('Note PDF'), icon: Icon(Icons.picture_as_pdf)),
                      ButtonSegment(value: ResourceKind.supplementary, label: Text('Supplementary'), icon: Icon(Icons.attach_file)),
                    ],
                    selected: {_type},
                    onSelectionChanged: _busy ? null : (s) => setState(() { _type = s.first; _file = null; _fileName = null; }),
                  ),
                  const SizedBox(height: 16),
                  PickedFileCard(
                    icon: _type == ResourceKind.note ? Icons.picture_as_pdf : Icons.attach_file,
                    name: _fileName,
                    subtitle: _file == null
                        ? (_type == ResourceKind.note ? 'PDF · max 25 MB' : 'PDF, DOCX, PPTX, PNG, JPG · max 25 MB')
                        : formatBytes(_size),
                    onPick: _busy ? null : _pick,
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _title,
                  maxLength: 200,
                  decoration: const InputDecoration(labelText: 'Title *'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Title is required' : null,
                ),
                TextFormField(controller: _description, maxLines: 3, decoration: const InputDecoration(labelText: 'Description')),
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
                DropdownButtonFormField<int?>(
                  key: ValueKey('topic$_subjectId'),
                  initialValue: _topics.any((t) => t.id == _topicId) ? _topicId : null,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Topic (optional)'),
                  items: [
                    const DropdownMenuItem<int?>(value: null, child: Text('Whole subject')),
                    for (final t in _topics) DropdownMenuItem<int?>(value: t.id, child: Text(t.label, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: _busy ? null : (v) => setState(() => _topicId = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Students can download'),
                  subtitle: const Text('Off = preview only'),
                  value: _downloadable,
                  onChanged: _busy ? null : (v) => setState(() => _downloadable = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Public (visible to students)'),
                  value: _published,
                  onChanged: _busy ? null : (v) => setState(() => _published = v),
                ),
                const SizedBox(height: 8),
                if (_progress != null) ...[UploadProgressBar(progress: _progress!), const SizedBox(height: 16)],
                if (_error != null) ...[
                  Text(_error!, style: const TextStyle(color: AppColors.danger)),
                  const SizedBox(height: 12),
                ],
                _busy
                    ? const Center(child: CircularProgressIndicator())
                    : GradientButton(
                        label: _editing ? 'Save changes' : 'Upload',
                        icon: _editing ? Icons.save_outlined : Icons.cloud_upload_outlined,
                        onPressed: _submit,
                      ),
              ]),
            ),
    );
  }
}