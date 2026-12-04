import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/models/models.dart';
import '../../../core/network/uploaded_file_launcher.dart';
import '../../../core/network/upload_validation.dart';
import '../../../core/widgets/app_data_table.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/presentation/auth_controller.dart';
import 'academic_providers.dart';

String _formatDateTime(DateTime value) =>
    DateFormat('yyyy-MM-dd HH:mm').format(value);

class LmsPage extends ConsumerStatefulWidget {
  const LmsPage({super.key});

  @override
  ConsumerState<LmsPage> createState() => _LmsPageState();
}

class _LmsPageState extends ConsumerState<LmsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  String _matQuery = '';
  String _asgQuery = '';
  String _subQuery = '';
  int _matPage = 1;
  int _asgPage = 1;
  int _subPage = 1;
  int _matPerPage = 10;
  int _asgPerPage = 10;
  int _subPerPage = 10;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _uploadMaterial({LmsMaterial? existing}) {
    final title = TextEditingController(text: existing?.title ?? '');
    String type = existing?.type ?? 'Lecture Note';
    final courseCodes = (ref.read(coursesProvider).valueOrNull ?? [])
        .map((c) => c.code)
        .toList();
    if (courseCodes.isEmpty) {
      AppToast.show(context,
          title: 'No courses available',
          message: 'Create or load a course before adding learning content.',
          error: true);
      return;
    }
    String course = existing?.course ??
        (courseCodes.contains(existing?.course)
            ? existing!.course
            : courseCodes.first);
    String size = existing?.fileSize ?? '';
    PlatformFile? file;
    showAppModal(
      context: context,
      title: existing == null ? 'Upload Material' : 'Edit Material',
      primaryLabel: existing == null ? 'Upload' : 'Save Changes',
      body: AppModalForm(
        controllers: [title],
        builder: (context, setM) {
          return Column(
            children: [
              AppTextField(
                  label: 'Title', controller: title, requiredField: true),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Type',
                value: type,
                items: const [
                  DropdownMenuItem(
                      value: 'Lecture Note', child: Text('Lecture Note')),
                  DropdownMenuItem(value: 'Syllabus', child: Text('Syllabus')),
                  DropdownMenuItem(
                      value: 'Assignment Brief',
                      child: Text('Assignment Brief')),
                ],
                onChanged: (v) => setM(() => type = v ?? type),
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Course',
                value: course,
                items: [
                  for (final code
                      in (courseCodes.isEmpty ? [course] : courseCodes))
                    DropdownMenuItem(value: code, child: Text(code)),
                ],
                onChanged: (v) => setM(() => course = v ?? course),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: existing != null
                    ? null
                    : () async {
                        final result =
                            await FilePicker.platform.pickFiles(withData: true);
                        if (result == null || result.files.isEmpty) return;
                        final selected = result.files.first;
                        final validationError =
                            academicUploadValidationError(selected);
                        if (validationError != null) {
                          AppToast.show(context,
                              title: 'Unsupported file type',
                              message: validationError,
                              error: true);
                          return;
                        }
                        setM(() {
                          file = selected;
                          size =
                              '${(selected.size / 1024).toStringAsFixed(0)} KB';
                        });
                      },
                icon: const Icon(Icons.attach_file),
                label: Text(
                    file?.name ?? (existing == null ? 'Choose file' : size)),
              ),
            ],
          );
        },
      ),
      onPrimary: (dialogContext) async {
        if (title.text.trim().isEmpty || (existing == null && file == null)) {
          AppToast.show(context,
              title: 'Material details required',
              message: 'Enter a title and choose a file.',
              error: true);
          return;
        }
        try {
          final user = ref.read(authControllerProvider).valueOrNull;
          if (existing == null &&
              (user == null || user.fullName.trim().isEmpty)) {
            AppToast.show(context,
                title: 'User profile unavailable',
                message: 'Reload your profile before uploading a material.',
                error: true);
            return;
          }
          final material = LmsMaterial(
            id: existing?.id ?? '',
            title: title.text.trim(),
            type: type,
            course: course,
            fileSize: size,
            uploadedBy: existing?.uploadedBy ?? user!.fullName,
          );
          if (existing == null) {
            await ref
                .read(materialsProvider.notifier)
                .add(material, file: file);
          } else {
            await ref.read(materialsProvider.notifier).updateMaterial(material);
          }
          closeAppModal(dialogContext);
          if (context.mounted) {
            AppToast.show(context,
                title:
                    existing == null ? 'Material uploaded' : 'Material updated',
                message: '${title.text.trim()} saved.');
          }
        } catch (error) {
          if (context.mounted) {
            AppToast.show(context,
                title: 'Upload failed', message: '$error', error: true);
          }
        }
      },
    );
  }

  void _createAssignment({Assignment? existing}) {
    final title = TextEditingController(text: existing?.title ?? '');
    final desc = TextEditingController(text: existing?.description ?? '');
    final marks = TextEditingController(text: '${existing?.maxPoints ?? 100}');
    final courseCodes = (ref.read(coursesProvider).valueOrNull ?? [])
        .map((c) => c.code)
        .toList();
    if (courseCodes.isEmpty) {
      AppToast.show(context,
          title: 'No courses available',
          message: 'Create or load a course before adding an assignment.',
          error: true);
      return;
    }
    String course = existing?.course ??
        (courseCodes.contains(existing?.course)
            ? existing!.course
            : courseCodes.first);
    String visibility = existing?.visibility ?? 'Published';
    DateTime due =
        existing?.deadline ?? DateTime.now().add(const Duration(days: 7));
    final dueField = TextEditingController(text: _formatDateTime(due));

    showAppModal(
      context: context,
      title: existing == null ? 'Create Assignment' : 'Edit Assignment',
      primaryLabel: existing == null ? 'Create' : 'Save Changes',
      body: AppModalForm(
        controllers: [title, desc, marks, dueField],
        builder: (context, setM) {
          return Column(
            children: [
              AppTextField(
                  label: 'Assignment Title',
                  controller: title,
                  requiredField: true),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Description/Instructions',
                controller: desc,
                maxLines: 4,
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Course',
                requiredField: true,
                value: course,
                items: [
                  for (final code
                      in (courseCodes.isEmpty ? [course] : courseCodes))
                    DropdownMenuItem(value: code, child: Text(code)),
                ],
                onChanged: (v) => setM(() => course = v ?? course),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Due Date',
                requiredField: true,
                readOnly: true,
                controller: dueField,
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                    initialDate: due,
                  );
                  if (d == null) return;
                  final t = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.fromDateTime(due),
                  );
                  setM(() {
                    due = DateTime(
                      d.year,
                      d.month,
                      d.day,
                      t?.hour ?? 23,
                      t?.minute ?? 59,
                    );
                    dueField.text = _formatDateTime(due);
                  });
                },
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Total Marks',
                requiredField: true,
                controller: marks,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  await FilePicker.platform.pickFiles();
                },
                icon: const Icon(Icons.attach_file),
                label: const Text('Attachment (Optional)'),
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Visibility Status',
                requiredField: true,
                value: visibility,
                items: const [
                  DropdownMenuItem(
                      value: 'Published', child: Text('Published')),
                  DropdownMenuItem(value: 'Draft', child: Text('Draft')),
                  DropdownMenuItem(value: 'Hidden', child: Text('Hidden')),
                ],
                onChanged: (v) => setM(() => visibility = v ?? visibility),
              ),
            ],
          );
        },
      ),
      onPrimary: (dialogContext) async {
        final totalMarks = int.tryParse(marks.text.trim());
        if (title.text.trim().isEmpty ||
            totalMarks == null ||
            totalMarks <= 0 ||
            course.isEmpty) {
          AppToast.show(context,
              title: 'Assignment details required',
              message:
                  'Enter a title, choose a course and set positive total marks.',
              error: true);
          return;
        }
        final assignment = Assignment(
          id: existing?.id ?? '',
          title: title.text,
          description: desc.text,
          course: course,
          deadline: due,
          maxPoints: totalMarks,
          submissions: 0,
          status: 'Active',
          visibility: visibility,
        );
        try {
          if (existing == null) {
            await ref.read(assignmentsProvider.notifier).create(assignment);
          } else {
            await ref
                .read(assignmentsProvider.notifier)
                .updateAssignment(assignment);
          }
          closeAppModal(dialogContext);
        } catch (error) {
          if (context.mounted) {
            AppToast.show(context,
                title: 'Save failed', message: '$error', error: true);
          }
        }
      },
    );
  }

  void _grade(Submission s) {
    final score = TextEditingController(text: '${s.grade ?? ''}');
    final feedback = TextEditingController(text: s.feedback ?? '');
    showAppModal(
      context: context,
      title: 'Grade Submission — Student #${s.studentId}',
      primaryLabel: 'Save Grade',
      body: AppModalForm(
        controllers: [score, feedback],
        builder: (context, setM) => Column(
          children: [
            AppTextField(
              label: 'Score (Out of 100)',
              requiredField: true,
              controller: score,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Feedback',
              controller: feedback,
              maxLines: 5,
              hint: 'Provide constructive feedback for student...',
            ),
          ],
        ),
      ),
      onPrimary: (dialogContext) async {
        await ref.read(submissionsProvider.notifier).grade(
              id: s.id,
              score: int.tryParse(score.text) ?? 0,
              feedback: feedback.text,
            );
        closeAppModal(dialogContext);
      },
    );
  }

  void _viewMaterial(LmsMaterial material) {
    showAppModal(
      context: context,
      title: material.title,
      primaryLabel: 'Close',
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Type: ${material.type}'),
        Text('Course: ${material.course}'),
        Text('File size: ${material.fileSize}'),
        Text('Uploaded by: ${material.uploadedBy}'),
        const SizedBox(height: 12),
        const Text(
            'Uploaded file is available to enrolled students and assigned instructors.'),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            final opened = await openUploadedFile(material.fileUrl);
            if (!opened && context.mounted) {
              AppToast.show(context,
                  title: 'File not available',
                  message: 'This file could not be found on the server.',
                  error: true);
            }
          },
          icon: const Icon(Icons.download_outlined),
          label: const Text('Open file'),
        ),
      ]),
      onPrimary: (dialogContext) => closeAppModal(dialogContext),
    );
  }

  void _viewAssignment(Assignment assignment) {
    showAppModal(
      context: context,
      title: assignment.title,
      primaryLabel: 'Close',
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Course: ${assignment.course}'),
        Text('Due: ${_formatDateTime(assignment.deadline)}'),
        Text('Total marks: ${assignment.maxPoints}'),
        Text('Visibility: ${assignment.visibility}'),
        Text('Submissions: ${assignment.submissions}'),
        const SizedBox(height: 12),
        Text(assignment.description.isEmpty
            ? 'No instructions provided.'
            : assignment.description),
        if (assignment.attachmentUrl?.isNotEmpty == true) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              final opened = await openUploadedFile(assignment.attachmentUrl);
              if (!opened && context.mounted) {
                AppToast.show(context,
                    title: 'File not available',
                    message: 'This file could not be found on the server.',
                    error: true);
              }
            },
            icon: const Icon(Icons.download_outlined),
            label: const Text('Open attachment'),
          ),
        ],
      ]),
      onPrimary: (dialogContext) => closeAppModal(dialogContext),
    );
  }

  Future<void> _confirmRemove(
      {required String title,
      required String name,
      required Future<void> Function() remove}) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: Text(title),
              content: Text('Delete "$name"? This cannot be undone.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Delete'))
              ],
            ));
    if (confirmed != true) return;
    try {
      await remove();
      if (mounted) {
        AppToast.show(context, title: 'Deleted', message: '$name removed.');
      }
    } catch (e) {
      if (mounted) {
        AppToast.show(context,
            title: 'Delete failed', message: '$e', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 20, 24, 0),
          child: PageHeader(
            title: 'LMS Content & Assignments',
            subtitle:
                'Learning materials, assignments, and student submissions.',
          ),
        ),
        TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: const [
            Tab(text: 'Learning Materials'),
            Tab(text: 'Assignments'),
            Tab(text: 'Student Submissions'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _materials(),
              _assignments(),
              _submissions(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _materials() {
    final async = ref.watch(materialsProvider);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        FilterBar(
          filters: const [],
          search: TextField(
            onChanged: (v) => setState(() {
              _matQuery = v;
              _matPage = 1;
            }),
            decoration: const InputDecoration(
              hintText: 'Search materials...',
              prefixIcon: Icon(Icons.search, size: 18),
              isDense: true,
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton.icon(
            onPressed: _uploadMaterial,
            icon: const Icon(Icons.upload_file, size: 18),
            label: const Text('Upload Material'),
          ),
        ),
        const SizedBox(height: 12),
        async.when(
          loading: () => const LoadingSkeleton(),
          error: (e, _) => ErrorBanner(message: '$e'),
          data: (items) {
            final list = items
                .where((m) =>
                    _matQuery.isEmpty ||
                    m.title.toLowerCase().contains(_matQuery.toLowerCase()))
                .toList();
            return AppDataTable(
              columns: const [
                'Title',
                'Type',
                'Course',
                'File Size',
                'Uploaded By',
                'Action'
              ],
              emptyMessage: 'No materials found.',
              rows: [
                for (final m in _pageOf(
                    list,
                    _matPage.clamp(1, _pages(list.length, _matPerPage)),
                    _matPerPage))
                  [
                    Text(m.title),
                    StatusPill(label: m.type),
                    Text(m.course),
                    Text(m.fileSize),
                    Text(m.uploadedBy),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                            tooltip: 'View',
                            icon:
                                const Icon(Icons.visibility_outlined, size: 18),
                            onPressed: () => _viewMaterial(m)),
                        IconButton(
                            tooltip: 'Edit',
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            onPressed: () => _uploadMaterial(existing: m)),
                        IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () => _confirmRemove(
                              title: 'Delete material?',
                              name: m.title,
                              remove: () => ref
                                  .read(materialsProvider.notifier)
                                  .remove(m.id)),
                        ),
                      ],
                    ),
                  ],
              ],
              showPerPage: true,
              page: _matPage.clamp(1, _pages(list.length, _matPerPage)),
              totalPages: _pages(list.length, _matPerPage),
              totalEntries: list.length,
              perPage: _matPerPage,
              onPerPageChanged: (n) => setState(() {
                _matPerPage = n;
                _matPage = 1;
              }),
              onPrevious: () => setState(() => _matPage--),
              onNext: () => setState(() => _matPage++),
            );
          },
        ),
      ],
    );
  }

  Widget _assignments() {
    final async = ref.watch(assignmentsProvider);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        FilterBar(
          filters: const [],
          search: TextField(
            onChanged: (v) => setState(() {
              _asgQuery = v;
              _asgPage = 1;
            }),
            decoration: const InputDecoration(
              hintText: 'Search assignments...',
              prefixIcon: Icon(Icons.search, size: 18),
              isDense: true,
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton.icon(
            onPressed: _createAssignment,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Create Assignment'),
          ),
        ),
        const SizedBox(height: 12),
        async.when(
          loading: () => const LoadingSkeleton(),
          error: (e, _) => ErrorBanner(message: '$e'),
          data: (items) {
            final list = items
                .where((a) =>
                    _asgQuery.isEmpty ||
                    a.title.toLowerCase().contains(_asgQuery.toLowerCase()))
                .toList();
            return AppDataTable(
              columns: const [
                'Assignment Title',
                'Course',
                'Deadline',
                'Max Points',
                'Submissions',
                'Status',
                'Actions',
              ],
              emptyMessage: 'No assignments found.',
              rows: [
                for (final a in _pageOf(
                    list,
                    _asgPage.clamp(1, _pages(list.length, _asgPerPage)),
                    _asgPerPage))
                  [
                    Text(a.title),
                    Text(a.course),
                    Text(_formatDateTime(a.deadline)),
                    Text('${a.maxPoints}'),
                    Text('${a.submissions}'),
                    StatusPill(label: a.status),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                            tooltip: 'View',
                            icon:
                                const Icon(Icons.visibility_outlined, size: 18),
                            onPressed: () => _viewAssignment(a)),
                        IconButton(
                            tooltip: 'Edit',
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            onPressed: () => _createAssignment(existing: a)),
                        IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () => _confirmRemove(
                              title: 'Delete assignment?',
                              name: a.title,
                              remove: () => ref
                                  .read(assignmentsProvider.notifier)
                                  .remove(a.id)),
                        ),
                      ],
                    ),
                  ],
              ],
              showPerPage: true,
              page: _asgPage.clamp(1, _pages(list.length, _asgPerPage)),
              totalPages: _pages(list.length, _asgPerPage),
              totalEntries: list.length,
              perPage: _asgPerPage,
              onPerPageChanged: (n) => setState(() {
                _asgPerPage = n;
                _asgPage = 1;
              }),
              onPrevious: () => setState(() => _asgPage--),
              onNext: () => setState(() => _asgPage++),
            );
          },
        ),
      ],
    );
  }

  Widget _submissions() {
    final asgs = ref.watch(assignmentsProvider).valueOrNull ?? [];
    final selected = ref.watch(selectedAssignmentIdProvider);
    final async = ref.watch(submissionsProvider);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: DropdownButtonFormField<String>(
            value: selected,
            isExpanded: true,
            decoration: const InputDecoration(
              hintText: 'Select an assignment to view and evaluate submissions',
            ),
            items: [
              for (final a in asgs)
                DropdownMenuItem(value: a.id, child: Text(a.title)),
            ],
            onChanged: (v) =>
                ref.read(selectedAssignmentIdProvider.notifier).state = v,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          onChanged: (v) => setState(() {
            _subQuery = v;
            _subPage = 1;
          }),
          decoration: const InputDecoration(
            hintText: 'Search students...',
            prefixIcon: Icon(Icons.search, size: 18),
            isDense: true,
          ),
        ),
        const SizedBox(height: 12),
        async.when(
          loading: () => const LoadingSkeleton(),
          error: (e, _) => ErrorBanner(message: '$e'),
          data: (items) {
            final list = items.where((s) {
              final matchA = selected == null || s.assignmentId == selected;
              final q = _subQuery.toLowerCase();
              return matchA &&
                  (q.isEmpty || s.studentName.toLowerCase().contains(q));
            }).toList();
            return AppDataTable(
              columns: const [
                'Student Name',
                'Submitted At',
                'Status',
                'Grade',
                'Submission',
                'Action'
              ],
              emptyMessage: 'No submissions found.',
              rows: [
                for (final s in _pageOf(
                    list,
                    _subPage.clamp(1, _pages(list.length, _subPerPage)),
                    _subPerPage))
                  [
                    Text(s.studentName),
                    Text(_formatDateTime(s.submittedAt)),
                    StatusPill(label: s.status),
                    Text(s.grade == null ? '—' : '${s.grade}/100'),
                    IconButton(
                      tooltip: 'Open submission',
                      onPressed: s.submissionUrl == null
                          ? null
                          : () async {
                              final opened =
                                  await openUploadedFile(s.submissionUrl);
                              if (!opened && context.mounted) {
                                AppToast.show(context,
                                    title: 'File not available',
                                    message:
                                        'This file could not be found on the server.',
                                    error: true);
                              }
                            },
                      icon: const Icon(Icons.download_outlined),
                    ),
                    ElevatedButton(
                      onPressed: () => _grade(s),
                      child: Text(s.status == 'Graded' ? 'Re-grade' : 'Grade'),
                    ),
                  ],
              ],
              showPerPage: true,
              page: _subPage.clamp(1, _pages(list.length, _subPerPage)),
              totalPages: _pages(list.length, _subPerPage),
              totalEntries: list.length,
              perPage: _subPerPage,
              onPerPageChanged: (n) => setState(() {
                _subPerPage = n;
                _subPage = 1;
              }),
              onPrevious: () => setState(() => _subPage--),
              onNext: () => setState(() => _subPage++),
            );
          },
        ),
      ],
    );
  }

  int _pages(int n, int perPage) => n == 0 ? 1 : (n / perPage).ceil();

  List<T> _pageOf<T>(List<T> list, int page, int perPage) {
    final start = (page - 1) * perPage;
    if (list.isEmpty || start >= list.length) return <T>[];
    return list.sublist(start, (start + perPage).clamp(0, list.length));
  }
}
