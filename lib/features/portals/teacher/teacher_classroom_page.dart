import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/app_data_table.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/network/uploaded_file_launcher.dart';
import '../../../core/network/upload_validation.dart';
import '../presentation/portal_providers.dart';

class TeacherClassroomPage extends StatelessWidget {
  const TeacherClassroomPage({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Column(children: [
          const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(text: 'Attendance'),
                Tab(text: 'Course Marks'),
                Tab(text: 'Learning Materials'),
              ]),
          const Expanded(
              child: TabBarView(children: [
            _AttendanceTab(),
            _CourseMarksTab(),
            _TeacherMaterialsTab(),
          ])),
        ]),
      );
}

class _AttendanceTab extends ConsumerStatefulWidget {
  const _AttendanceTab();
  @override
  ConsumerState<_AttendanceTab> createState() => _AttendanceTabState();
}

class _AttendanceTabState extends ConsumerState<_AttendanceTab> {
  String? _courseId;
  DateTime _date = DateTime.now();
  final Map<String, String> _statuses = {};
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final courses = ref.watch(teacherCoursesProvider);
    return courses.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (items) {
        if (items.isEmpty) {
          return const EmptyState(
              message: 'No assigned courses are available.');
        }
        final selectedId = items.any((course) => course.id == _courseId)
            ? _courseId!
            : items.first.id;
        final day = DateFormat('yyyy-MM-dd').format(_date);
        final attendance =
            ref.watch(teacherAttendanceProvider((selectedId, day)));
        return ListView(padding: const EdgeInsets.only(top: 12), children: [
          Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                    width: 300,
                    child: DropdownButtonFormField<String>(
                      value: selectedId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Course'),
                      items: [
                        for (final course in items)
                          DropdownMenuItem(
                              value: course.id,
                              child: Text('${course.code} · ${course.title}'))
                      ],
                      onChanged: (value) => setState(() {
                        _courseId = value;
                        _statuses.clear();
                      }),
                    )),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                        context: context,
                        initialDate: _date,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now());
                    if (picked != null) {
                      setState(() {
                        _date = picked;
                        _statuses.clear();
                      });
                    }
                  },
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(day),
                ),
              ]),
          const SizedBox(height: 12),
          attendance.when(
            loading: () => const LoadingSkeleton(),
            error: (error, _) => ErrorBanner(message: '$error'),
            data: (students) => Column(children: [
              if (students.isNotEmpty)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => setState(() {
                      for (final student in students) {
                        _statuses['${student['id']}'] = 'Present';
                      }
                    }),
                    icon: const Icon(Icons.done_all),
                    label: const Text('Mark all present'),
                  ),
                ),
              AppDataTable(
                columns: const ['Roll No', 'Student', 'Attendance'],
                rows: [
                  for (final student in students)
                    [
                      Text('${student['rollNo']}'),
                      Text('${student['fullName']}'),
                      DropdownButton<String>(
                        value: _statuses[student['id']] ??
                            '${student['attendanceStatus'] ?? 'Present'}',
                        items: const [
                          DropdownMenuItem(
                              value: 'Present', child: Text('Present')),
                          DropdownMenuItem(
                              value: 'Absent', child: Text('Absent')),
                          DropdownMenuItem(value: 'Late', child: Text('Late')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(
                                () => _statuses['${student['id']}'] = value);
                          }
                        },
                      ),
                    ]
                ],
                page: 1,
                totalPages: 1,
                totalEntries: students.length,
                emptyMessage: 'No enrolled students in this course.',
              ),
              if (students.isNotEmpty) ...[
                const SizedBox(height: 12),
                Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      onPressed: _saving
                          ? null
                          : () async {
                              setState(() => _saving = true);
                              try {
                                await ref
                                    .read(portalRepositoryProvider)
                                    .saveTeacherAttendance(
                                  courseId: selectedId,
                                  date: day,
                                  entries: [
                                    for (final student in students)
                                      {
                                        'studentId': '${student['id']}',
                                        'status': _statuses[
                                                '${student['id']}'] ??
                                            '${student['attendanceStatus'] ?? 'Present'}',
                                      }
                                  ],
                                );
                                ref.invalidate(teacherAttendanceProvider(
                                    (selectedId, day)));
                                if (mounted) {
                                  AppToast.show(context,
                                      title: 'Attendance saved',
                                      message:
                                          '$day · ${students.length} students');
                                }
                              } catch (error) {
                                if (mounted) {
                                  AppToast.show(context,
                                      title: 'Save failed',
                                      message: '$error',
                                      error: true);
                                }
                              } finally {
                                if (mounted) setState(() => _saving = false);
                              }
                            },
                      icon: _saving
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.save_outlined),
                      label: Text(_saving ? 'Saving' : 'Save Attendance'),
                    )),
              ],
            ]),
          ),
        ]);
      },
    );
  }
}

class _CourseMarksTab extends ConsumerStatefulWidget {
  const _CourseMarksTab();
  @override
  ConsumerState<_CourseMarksTab> createState() => _CourseMarksTabState();
}

class _CourseMarksTabState extends ConsumerState<_CourseMarksTab> {
  String? _courseId;
  String _term = 'Fall ${DateTime.now().year}';
  String _assessment = 'Midterm';

  Future<void> _editMarks(String courseId, Map student, Map? existing) async {
    final marks = TextEditingController(text: '${existing?['marks'] ?? ''}');
    final total =
        TextEditingController(text: '${existing?['totalMarks'] ?? 100}');
    final term = TextEditingController(text: _term);
    String assessment = _assessment;
    await showAppModal(
      context: context,
      title: 'Marks · ${student['fullName']}',
      primaryLabel: 'Save Marks',
      body: AppModalForm(
        controllers: [term, marks, total],
        builder: (context, setM) => Column(children: [
          AppTextField(
              label: 'Term',
              controller: term,
              requiredField: true),
          const SizedBox(height: 12),
          AppDropdown<String>(
            label: 'Assessment',
            requiredField: true,
            value: assessment,
            items: const [
              DropdownMenuItem(value: 'Midterm', child: Text('Midterm')),
              DropdownMenuItem(value: 'Sessional', child: Text('Sessional')),
              DropdownMenuItem(value: 'Final', child: Text('Final')),
            ],
            onChanged: (value) =>
                setM(() => assessment = value ?? assessment),
          ),
          const SizedBox(height: 12),
          AppTextField(
              label: 'Marks earned',
              controller: marks,
              keyboardType: TextInputType.number,
              requiredField: true),
          const SizedBox(height: 12),
          AppTextField(
              label: 'Total marks',
              controller: total,
              keyboardType: TextInputType.number,
              requiredField: true),
        ]),
      ),
      onPrimary: (dialogContext) async {
        final termValue = term.text.trim();
        final assessmentValue = assessment;
        final earned = int.tryParse(marks.text.trim());
        final possible = int.tryParse(total.text.trim());
        if (termValue.isEmpty ||
            assessmentValue.isEmpty ||
            earned == null ||
            possible == null ||
            possible <= 0 ||
            earned < 0 ||
            earned > possible) {
          AppToast.show(context,
              title: 'Invalid marks',
              message: 'Enter a term, assessment, and marks within the total.',
              error: true);
          return;
        }
        try {
          await ref.read(portalRepositoryProvider).saveTeacherCourseGrade(
                courseId: courseId,
                studentId: '${student['id']}',
                term: termValue,
                assessment: assessmentValue,
                marks: earned,
                totalMarks: possible,
              );
          if (!dialogContext.mounted) return;
          closeAppModal(dialogContext);
          if (context.mounted) {
            _term = termValue;
            _assessment = assessmentValue;
            ref.invalidate(teacherCourseGradesProvider(courseId));
          }
        } catch (error) {
          if (context.mounted) {
            AppToast.show(context,
                title: 'Save failed', message: '$error', error: true);
          }
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final courses = ref.watch(teacherCoursesProvider);
    return courses.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (items) {
        if (items.isEmpty) {
          return const EmptyState(
              message: 'No assigned courses are available.');
        }
        final selectedId = items.any((course) => course.id == _courseId)
            ? _courseId!
            : items.first.id;
        final roster = ref.watch(teacherCourseGradesProvider(selectedId));
        return ListView(padding: const EdgeInsets.only(top: 12), children: [
          ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: DropdownButtonFormField<String>(
                value: selectedId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Course'),
                items: [
                  for (final course in items)
                    DropdownMenuItem(
                        value: course.id,
                        child: Text('${course.code} · ${course.title}'))
                ],
                onChanged: (value) => setState(() => _courseId = value),
              )),
          const SizedBox(height: 12),
          roster.when(
            loading: () => const LoadingSkeleton(),
            error: (error, _) => ErrorBanner(message: '$error'),
            data: (students) => Column(children: [
              for (final student in students)
                Builder(builder: (context) {
                  final rows = student['grades'] is List
                      ? (student['grades'] as List).whereType<Map>().toList()
                      : const <Map>[];
                  final grade = rows
                      .where((row) =>
                          row['term'] == _term &&
                          row['assessment'] == _assessment)
                      .firstOrNull;
                  return AppCard(
                      child: Row(children: [
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text('${student['fullName']}',
                              style: Theme.of(context).textTheme.titleMedium),
                          Text(
                              '${student['rollNo']} · ${grade == null ? 'No marks entered' : '${grade['marks']}/${grade['totalMarks']} · ${grade['letterGrade']}'}'),
                        ])),
                    IconButton(
                        tooltip: 'Enter or edit marks',
                        onPressed: () => _editMarks(selectedId, student, grade),
                        icon: const Icon(Icons.edit_note_outlined)),
                  ]));
                }),
              if (students.isEmpty)
                const EmptyState(
                    message: 'No enrolled students in this course.'),
            ]),
          ),
        ]);
      },
    );
  }
}

class _TeacherMaterialsTab extends ConsumerStatefulWidget {
  const _TeacherMaterialsTab();
  @override
  ConsumerState<_TeacherMaterialsTab> createState() =>
      _TeacherMaterialsTabState();
}

class _TeacherMaterialsTabState extends ConsumerState<_TeacherMaterialsTab> {
  final _title = TextEditingController();
  String _type = 'Lecture Note';
  String? _courseId;
  String? _editingMaterialId;
  PlatformFile? _file;
  bool _uploading = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _editMaterial(Map<String, dynamic> item) {
    final course = item['course'];
    setState(() {
      _editingMaterialId = '${item['id']}';
      _title.text = '${item['title'] ?? ''}';
      _type = '${item['type'] ?? 'Lecture Note'}';
      _courseId = course is Map ? '${course['id']}' : '${item['courseId']}';
      _file = null;
    });
  }

  void _resetMaterialForm() {
    setState(() {
      _editingMaterialId = null;
      _title.clear();
      _file = null;
      _type = 'Lecture Note';
    });
  }

  Future<void> _deleteMaterial(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete learning material?'),
        content:
            const Text('The material and its uploaded file will be removed.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(portalRepositoryProvider).deleteTeacherMaterial(id);
      ref.invalidate(teacherMaterialsProvider);
      if (mounted) {
        AppToast.show(context,
            title: 'Material deleted', message: 'The file was removed.');
      }
    } catch (error) {
      if (mounted) {
        AppToast.show(context,
            title: 'Delete failed', message: '$error', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final courses = ref.watch(teacherCoursesProvider);
    final materials = ref.watch(teacherMaterialsProvider);
    if (courses.isLoading || materials.isLoading) {
      return const LoadingSkeleton();
    }
    if (courses.hasError) return ErrorBanner(message: '${courses.error}');
    if (materials.hasError) return ErrorBanner(message: '${materials.error}');
    final courseList = courses.valueOrNull ?? [];
    final selected = courseList.any((course) => course.id == _courseId)
        ? _courseId!
        : courseList.firstOrNull?.id;
    return ListView(padding: const EdgeInsets.only(top: 12), children: [
      AppCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(
            _editingMaterialId == null
                ? 'Upload learning material'
                : 'Edit learning material',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        AppTextField(label: 'Title', controller: _title, requiredField: true),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
            value: _type,
            decoration: const InputDecoration(labelText: 'Type'),
            items: const [
              DropdownMenuItem(
                  value: 'Lecture Note', child: Text('Lecture Note')),
              DropdownMenuItem(value: 'Syllabus', child: Text('Syllabus')),
              DropdownMenuItem(value: 'Reading', child: Text('Reading')),
            ],
            onChanged: (value) => setState(() => _type = value ?? _type)),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
            value: selected,
            decoration: const InputDecoration(labelText: 'Course'),
            items: [
              for (final course in courseList)
                DropdownMenuItem(
                    value: course.id,
                    child: Text('${course.code} · ${course.title}')),
            ],
            onChanged: (value) => setState(() => _courseId = value)),
        const SizedBox(height: 12),
        Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                  onPressed: () async {
                    final result =
                        await FilePicker.platform.pickFiles(withData: true);
                    if (result != null && result.files.isNotEmpty) {
                      final selectedFile = result.files.first;
                      final validationError =
                          academicUploadValidationError(selectedFile);
                      if (validationError != null) {
                        if (mounted) {
                          AppToast.show(context,
                              title: 'Invalid upload',
                              message: validationError,
                              error: true);
                        }
                        return;
                      }
                      if (mounted) setState(() => _file = selectedFile);
                    }
                  },
                  icon: const Icon(Icons.attach_file),
                  label: Text(_file?.name ?? 'Choose file')),
              ElevatedButton.icon(
                  onPressed: _uploading ||
                          selected == null ||
                          (_editingMaterialId == null && _file == null) ||
                          _title.text.trim().isEmpty
                      ? null
                      : () async {
                          setState(() => _uploading = true);
                          try {
                            final course = courseList
                                .firstWhere((item) => item.id == selected);
                            final repository =
                                ref.read(portalRepositoryProvider);
                            final isEditing = _editingMaterialId != null;
                            if (!isEditing) {
                              await repository.uploadTeacherMaterial(
                                  title: _title.text.trim(),
                                  type: _type,
                                  course: course.code,
                                  file: _file!);
                            } else {
                              await repository.updateTeacherMaterial(
                                id: _editingMaterialId!,
                                title: _title.text.trim(),
                                type: _type,
                                course: course.code,
                                file: _file,
                              );
                            }
                            ref.invalidate(teacherMaterialsProvider);
                            if (mounted) {
                              _resetMaterialForm();
                              AppToast.show(context,
                                  title: isEditing
                                      ? 'Material updated'
                                      : 'Material uploaded',
                                  message: course.code);
                            }
                          } catch (error) {
                            if (mounted) {
                              AppToast.show(context,
                                  title: 'Upload failed',
                                  message: '$error',
                                  error: true);
                            }
                          } finally {
                            if (mounted) setState(() => _uploading = false);
                          }
                        },
                  icon: _uploading
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.upload_file),
                  label: Text(_uploading
                      ? 'Saving'
                      : _editingMaterialId == null
                          ? 'Upload'
                          : 'Save changes')),
              if (_editingMaterialId != null)
                TextButton(
                    onPressed: _resetMaterialForm,
                    child: const Text('Cancel edit')),
            ]),
      ])),
      const SizedBox(height: 16),
      AppDataTable(
          columns: const [
            'Title',
            'Type',
            'Course',
            'Uploaded'
          ],
          rows: [
            for (final item in materials.valueOrNull ?? [])
              [
                Text('${item['title']}'),
                StatusPill(label: '${item['type']}'),
                Text('${item['course'] is Map ? item['course']['code'] : ''}'),
                Wrap(
                  children: [
                    IconButton(
                      tooltip: 'Open material',
                      onPressed: item['fileUrl'] == null
                          ? null
                          : () async {
                              final opened =
                                  await openUploadedFile('${item['fileUrl']}');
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
                    IconButton(
                      tooltip: 'Edit material',
                      onPressed: () => _editMaterial(item),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Delete material',
                      onPressed: () => _deleteMaterial('${item['id']}'),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ],
          ],
          page: 1,
          totalPages: 1,
          totalEntries: (materials.valueOrNull ?? []).length,
          emptyMessage: 'No course materials uploaded.'),
    ]);
  }
}
