import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/models/models.dart';
import '../../../core/widgets/app_data_table.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/common_widgets.dart';
import 'academic_providers.dart';

class StudentEnrollmentPage extends ConsumerStatefulWidget {
  const StudentEnrollmentPage({super.key});

  @override
  ConsumerState<StudentEnrollmentPage> createState() =>
      _StudentEnrollmentPageState();
}

class _StudentEnrollmentPageState extends ConsumerState<StudentEnrollmentPage> {
  String _department = 'All Departments';
  String _program = 'All Programs';
  String _semester = 'All Semesters';
  String _status = 'All Statuses';
  String _query = '';
  int _page = 1;
  int _perPage = 10;

  Future<void> _openCreate({StudentRecord? existing}) async {
    final departments = ref.read(departmentsProvider).valueOrNull ?? [];
    final programs = ref.read(programsProvider).valueOrNull ?? [];
    final curricula = ref.read(curriculaProvider).valueOrNull ?? [];
    final sessions = ref.read(sessionsListProvider).valueOrNull ?? [];
    final departmentsWithPrograms = departments.where((department) =>
        programs.any((program) => program.department == department.name));
    if (departmentsWithPrograms.isEmpty || sessions.isEmpty) {
      AppToast.show(context,
          title: 'Academic structure unavailable',
          message: 'Load departments, programs and sessions before enrollment.',
          error: true);
      return;
    }
    final name = TextEditingController(text: existing?.fullName ?? '');
    final roll = TextEditingController(text: existing?.rollNo ?? '');
    final email = TextEditingController(text: existing?.email ?? '');
    String department =
        departmentsWithPrograms.any((item) => item.name == existing?.department)
            ? existing!.department
            : departmentsWithPrograms.first.name;
    final departmentPrograms =
        programs.where((item) => item.department == department).toList();
    if (departmentPrograms.isEmpty) {
      AppToast.show(context,
          title: 'No programs available',
          message:
              'Create a program for ${department} before enrolling students.',
          error: true);
      return;
    }
    String program =
        departmentPrograms.any((item) => item.name == existing?.program)
            ? existing!.program
            : departmentPrograms.first.name;
    String curriculum = existing?.curriculum ?? 'None';
    String status = existing?.status ?? 'Active';
    String semester = existing?.semester ??
        sessions.where((s) => s.status == 'Active').firstOrNull?.name ??
        sessions.first.name;
    DateTime date =
        DateTime.tryParse(existing?.enrollmentDate ?? '') ?? DateTime.now();
    final dateField =
        TextEditingController(text: DateFormat('yyyy-MM-dd').format(date));

    await showAppModal(
      context: context,
      title: existing == null ? 'Enroll Student' : 'Edit Student',
      primaryLabel: existing == null ? 'Enroll' : 'Save Changes',
      body: AppModalForm(
        controllers: [name, roll, email, dateField],
        builder: (context, setM) {
          final programCurricula = curricula
              .where((c) => c.program == program)
              .map((c) => c.title)
              .toList();
          final curriculumValue = programCurricula.contains(curriculum)
              ? curriculum
              : (programCurricula.isNotEmpty ? programCurricula.first : 'None');
          return Column(
            children: [
              AppTextField(
                label: 'Full Name',
                controller: name,
                requiredField: true,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Roll No',
                controller: roll,
                requiredField: true,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Email',
                controller: email,
                requiredField: true,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Program',
                requiredField: true,
                value: program,
                items: [
                  for (final p in programs
                      .where((item) => item.department == department))
                    DropdownMenuItem(value: p.name, child: Text(p.name)),
                ],
                onChanged: (v) => setM(() {
                  program = v ?? program;
                  department = programs
                      .firstWhere((item) => item.name == program)
                      .department;
                  curriculum = 'None';
                }),
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Department',
                value: department,
                items: [
                  for (final d in departmentsWithPrograms)
                    DropdownMenuItem(value: d.name, child: Text(d.name)),
                ],
                onChanged: (v) => setM(() {
                  department = v ?? department;
                  final available = programs
                      .where((item) => item.department == department)
                      .toList();
                  program = available.first.name;
                  curriculum = 'None';
                }),
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Semester',
                value: semester,
                items: [
                  for (final term in {
                    ...sessions.map((item) => item.name),
                    if (existing != null) existing.semester,
                  })
                    DropdownMenuItem(value: term, child: Text(term)),
                ],
                onChanged: (v) => setM(() => semester = v ?? semester),
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Curriculum',
                value: curriculumValue,
                items: [
                  const DropdownMenuItem(value: 'None', child: Text('None')),
                  for (final c in programCurricula)
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: (v) => setM(() => curriculum = v ?? curriculum),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Enrollment Date',
                requiredField: true,
                readOnly: true,
                controller: dateField,
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null) {
                    setM(() {
                      date = picked;
                      dateField.text = DateFormat('yyyy-MM-dd').format(picked);
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Status',
                value: status,
                items: const [
                  DropdownMenuItem(value: 'Active', child: Text('Active')),
                  DropdownMenuItem(
                      value: 'Suspended', child: Text('Suspended')),
                  DropdownMenuItem(
                      value: 'Graduated', child: Text('Graduated')),
                ],
                onChanged: (v) => setM(() => status = v ?? status),
              ),
            ],
          );
        },
      ),
      onPrimary: (dialogContext) async {
        if (name.text.trim().isEmpty ||
            roll.text.trim().isEmpty ||
            !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                .hasMatch(email.text.trim())) {
          AppToast.show(context,
              title: 'Student details required',
              message: 'Enter the student name, roll number and email.',
              error: true);
          return;
        }
        final record = StudentRecord(
          id: '',
          fullName: name.text.trim(),
          rollNo: roll.text.trim(),
          email: email.text.trim(),
          program: program,
          department: department,
          semester: semester,
          enrollmentDate: DateFormat('yyyy-MM-dd').format(date),
          status: status,
          curriculum: curriculum,
        );
        if (existing == null) {
          await ref
              .read(studentEnrollmentsListProvider.notifier)
              .create(record);
        } else {
          await ref
              .read(studentEnrollmentsListProvider.notifier)
              .updateRecord(StudentRecord(
                id: existing.id,
                fullName: record.fullName,
                rollNo: record.rollNo,
                email: record.email,
                program: record.program,
                department: record.department,
                semester: record.semester,
                enrollmentDate: record.enrollmentDate,
                status: record.status,
                curriculum: record.curriculum,
              ));
        }
        closeAppModal(dialogContext);
        if (context.mounted) {
          AppToast.show(
            context,
            title: existing == null ? 'Student enrolled' : 'Student updated',
            message: '${name.text.trim()} saved.',
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(studentEnrollmentsListProvider);
    final departments = ref.watch(departmentsProvider).valueOrNull ?? [];
    final sessions = ref.watch(sessionsListProvider).valueOrNull ?? [];
    final programs = {
      'All Programs',
      ...(ref.watch(curriculaProvider).valueOrNull ?? []).map((c) => c.program),
    }.toList();

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Student Enrollment',
          subtitle: 'Enroll and manage student academic records',
          action: ElevatedButton.icon(
            onPressed: _openCreate,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Enroll Student'),
          ),
        ),
        FilterBar(
          filters: [
            FilterDropdown(
              value: _department,
              items: [
                'All Departments',
                ...departments.map((d) => d.name),
              ],
              onChanged: (v) => setState(() {
                _department = v;
                _page = 1;
              }),
            ),
            FilterDropdown(
              value: programs.contains(_program) ? _program : programs.first,
              items: programs,
              onChanged: (v) => setState(() {
                _program = v;
                _page = 1;
              }),
            ),
            FilterDropdown(
              value: _semester,
              items: [
                'All Semesters',
                ...sessions.map((s) => s.name),
              ],
              onChanged: (v) => setState(() {
                _semester = v;
                _page = 1;
              }),
            ),
            FilterDropdown(
              value: _status,
              items: const [
                'All Statuses',
                'Active',
                'Suspended',
                'Graduated',
              ],
              onChanged: (v) => setState(() {
                _status = v;
                _page = 1;
              }),
            ),
          ],
          search: TextField(
            onChanged: (v) => setState(() {
              _query = v;
              _page = 1;
            }),
            decoration: const InputDecoration(
              hintText: 'Search by name or roll no...',
              prefixIcon: Icon(Icons.search, size: 18),
              isDense: true,
            ),
          ),
        ),
        async.when(
          loading: () => const LoadingSkeleton(),
          error: (e, _) => ErrorBanner(message: '$e'),
          data: (items) {
            final q = _query.toLowerCase();
            final filtered = items.where((s) {
              final matchQ = q.isEmpty ||
                  s.fullName.toLowerCase().contains(q) ||
                  s.rollNo.toLowerCase().contains(q);
              return matchQ &&
                  (_department == 'All Departments' ||
                      s.department == _department) &&
                  (_program == 'All Programs' || s.program == _program) &&
                  (_semester == 'All Semesters' || s.semester == _semester) &&
                  (_status == 'All Statuses' || s.status == _status);
            }).toList();
            final pages =
                filtered.isEmpty ? 1 : (filtered.length / _perPage).ceil();
            final page = _page.clamp(1, pages);
            final start = (page - 1) * _perPage;
            final pageItems = filtered.isEmpty
                ? <StudentRecord>[]
                : filtered.sublist(
                    start,
                    (start + _perPage).clamp(0, filtered.length),
                  );
            return AppDataTable(
              columns: const [
                'Roll No',
                'Student Name',
                'Program',
                'Department',
                'Semester',
                'Enrollment Date',
                'Status',
                'Actions',
              ],
              emptyMessage: 'No students found.',
              showPerPage: true,
              perPage: _perPage,
              onPerPageChanged: (n) => setState(() {
                _perPage = n;
                _page = 1;
              }),
              rows: [
                for (final s in pageItems)
                  [
                    Text(s.rollNo),
                    TextButton(
                      onPressed: () =>
                          Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => StudentDetailPage(student: s),
                      )),
                      child: Text(s.fullName, overflow: TextOverflow.ellipsis),
                    ),
                    Text(s.program, overflow: TextOverflow.ellipsis),
                    Text(s.department, overflow: TextOverflow.ellipsis),
                    Text(s.semester),
                    Text(s.enrollmentDate),
                    StatusPill(label: s.status),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'View',
                          icon: const Icon(Icons.visibility_outlined, size: 18),
                          onPressed: () => Navigator.of(context)
                              .push(MaterialPageRoute<void>(
                            builder: (_) => StudentDetailPage(student: s),
                          )),
                        ),
                        IconButton(
                          tooltip: 'Edit',
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => _openCreate(existing: s),
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () => _confirmDelete(s),
                        ),
                      ],
                    ),
                  ],
              ],
              page: page,
              totalPages: pages,
              totalEntries: filtered.length,
              onPrevious: () => setState(() => _page = page - 1),
              onNext: () => setState(() => _page = page + 1),
            );
          },
        ),
      ],
    );
  }

  Future<void> _confirmDelete(StudentRecord student) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Delete student?'),
              content: Text(
                  'Delete ${student.fullName} (${student.rollNo})? This cannot be undone.'),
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
      await ref
          .read(studentEnrollmentsListProvider.notifier)
          .remove(student.id);
      if (mounted) {
        AppToast.show(context,
            title: 'Student deleted', message: student.fullName);
      }
    } catch (e) {
      if (mounted) {
        AppToast.show(context,
            title: 'Delete failed', message: '$e', error: true);
      }
    }
  }
}

class StudentDetailPage extends ConsumerWidget {
  const StudentDetailPage({super.key, required this.student});
  final StudentRecord student;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enrollments = ref.watch(enrollmentsListProvider).valueOrNull ?? [];
    final submissions = ref.watch(submissionsProvider).valueOrNull ?? [];
    final courses =
        enrollments.where((e) => e.studentId == student.id).toList();
    final results = submissions
        .where((s) => s.studentId == student.id && s.grade != null)
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text(student.fullName)),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        AppCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(student.fullName,
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          StatusPill(label: student.status),
          const SizedBox(height: 12),
          Text('Roll No: ${student.rollNo}'),
          Text('Email: ${student.email}'),
          Text('Program: ${student.program}'),
          Text('Department: ${student.department}'),
          Text('Semester: ${student.semester}'),
          Text('Curriculum: ${student.curriculum}'),
          Text('Enrolled: ${student.enrollmentDate}'),
        ])),
        const SizedBox(height: 16),
        Text('Enrolled Courses', style: Theme.of(context).textTheme.titleLarge),
        if (courses.isEmpty)
          const AppCard(child: Text('No course enrollments recorded.')),
        for (final enrollment in courses)
          AppCard(
              child: ListTile(
                  title: Text(enrollment.courseTitle.isEmpty
                      ? enrollment.course
                      : enrollment.courseTitle),
                  subtitle:
                      Text('${enrollment.semester} · ${enrollment.status}'))),
        const SizedBox(height: 16),
        Text('Attendance', style: Theme.of(context).textTheme.titleLarge),
        const AppCard(
            child: Text(
                'Attendance records are not available in the current academic API.')),
        const SizedBox(height: 16),
        Text('Results', style: Theme.of(context).textTheme.titleLarge),
        if (results.isEmpty)
          const AppCard(child: Text('No graded results recorded.')),
        for (final result in results)
          AppCard(
              child: ListTile(
                  title: Text(result.assignmentId),
                  subtitle: Text('Score: ${result.grade}'))),
      ]),
    );
  }
}
