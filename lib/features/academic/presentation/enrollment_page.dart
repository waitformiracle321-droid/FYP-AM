import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/models/models.dart';
import '../../../core/widgets/app_data_table.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/common_widgets.dart';
import 'academic_providers.dart';

class EnrollmentPage extends ConsumerStatefulWidget {
  const EnrollmentPage({super.key});

  @override
  ConsumerState<EnrollmentPage> createState() => _EnrollmentPageState();
}

class _EnrollmentPageState extends ConsumerState<EnrollmentPage> {
  String _course = 'All Courses';
  String _semester = 'All Semesters';
  String _program = 'All Programs';
  String _status = 'All Statuses';
  String _query = '';
  int _page = 1;
  int _perPage = 10;

  Future<void> _openCreate({CourseEnrollment? existing}) async {
    final students = ref.read(studentEnrollmentsListProvider).valueOrNull ?? [];
    final courses = ref.read(coursesProvider).valueOrNull ?? [];
    final sessions = ref.read(sessionsListProvider).valueOrNull ?? [];
    if (students.isEmpty ||
        courses.isEmpty ||
        (sessions.isEmpty && existing == null)) {
      AppToast.show(
        context,
        title: 'Missing records',
        message:
            'Load students, courses and an academic session before enrolling.',
        error: true,
      );
      return;
    }

    StudentRecord? student =
        students.where((s) => s.id == existing?.studentId).firstOrNull ??
            students.first;
    Course? course =
        courses.where((c) => c.id == existing?.courseId).firstOrNull ??
            courses.first;
    String semester = existing?.semester ??
        sessions.where((s) => s.status == 'Active').firstOrNull?.name ??
        sessions.firstOrNull?.name ??
        '';
    String status = existing?.status ?? 'Enrolled';
    DateTime date =
        DateTime.tryParse(existing?.enrollmentDate ?? '') ?? DateTime.now();
    String studentQuery = '';
    final dateField = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(date),
    );

    await showAppModal(
      context: context,
      title: existing == null ? 'New Enrollment' : 'Edit Enrollment',
      primaryLabel: existing == null ? 'Enroll' : 'Save Changes',
      body: AppModalForm(
        controllers: [dateField],
        builder: (context, setM) {
          final filtered = students.where((s) {
            final q = studentQuery.toLowerCase();
            return q.isEmpty ||
                s.fullName.toLowerCase().contains(q) ||
                s.rollNo.toLowerCase().contains(q);
          }).toList();
          final selected = filtered.contains(student)
              ? student
              : (filtered.isNotEmpty ? filtered.first : null);
          return Column(
            children: [
              AppTextField(
                label: 'Search Student',
                hint: 'Search by name or roll no',
                onChanged: (v) => setM(() => studentQuery = v),
              ),
              const SizedBox(height: 12),
              AppDropdown<StudentRecord>(
                label: 'Student',
                requiredField: true,
                value: selected,
                items: [
                  for (final s in filtered)
                    DropdownMenuItem(
                      value: s,
                      child: Text(
                        '${s.fullName} (${s.rollNo})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setM(() => student = v),
              ),
              const SizedBox(height: 12),
              AppDropdown<Course>(
                label: 'Course',
                requiredField: true,
                value: courses.contains(course) ? course : courses.first,
                items: [
                  for (final c in courses)
                    DropdownMenuItem(
                      value: c,
                      child: Text(
                        '${c.code} — ${c.title}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setM(() => course = v),
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Semester',
                requiredField: true,
                value: semester,
                items: [
                  for (final s in {
                    ...sessions.map((item) => item.name),
                    if (existing != null) existing.semester,
                  })
                    DropdownMenuItem(value: s, child: Text(s)),
                ],
                onChanged: (v) => setM(() => semester = v ?? semester),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Enrollment Date',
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
                  DropdownMenuItem(value: 'Enrolled', child: Text('Enrolled')),
                  DropdownMenuItem(value: 'Pending', child: Text('Pending')),
                  DropdownMenuItem(value: 'Dropped', child: Text('Dropped')),
                ],
                onChanged: (v) => setM(() => status = v ?? status),
              ),
            ],
          );
        },
      ),
      onPrimary: (dialogContext) async {
        if (student == null || course == null || semester.isEmpty) {
          AppToast.show(context,
              title: 'Enrollment details required',
              message: 'Select a student, course and semester.',
              error: true);
          return;
        }
        final enrollment = CourseEnrollment(
          id: existing?.id ?? '',
          studentName: student!.fullName,
          rollNo: student!.rollNo,
          course: course!.code,
          semester: semester,
          enrollmentDate: DateFormat('yyyy-MM-dd').format(date),
          status: status,
          studentId: student!.id,
          courseId: course!.id,
          program: student!.program,
        );
        if (existing == null) {
          await ref.read(enrollmentsListProvider.notifier).create(enrollment);
        } else {
          await ref
              .read(enrollmentsListProvider.notifier)
              .updateEnrollment(enrollment);
        }
        closeAppModal(dialogContext);
        if (context.mounted) {
          AppToast.show(
            context,
            title: existing == null ? 'Enrolled' : 'Enrollment updated',
            message: '${student!.fullName} · ${course!.code}',
          );
        }
      },
    );
  }

  void _viewEnrollment(CourseEnrollment enrollment) {
    showAppModal(
      context: context,
      title: '${enrollment.studentName} · ${enrollment.course}',
      primaryLabel: 'Close',
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Roll No: ${enrollment.rollNo}'),
        Text(
            'Course: ${enrollment.courseTitle.isEmpty ? enrollment.course : enrollment.courseTitle}'),
        Text('Program: ${enrollment.program}'),
        Text('Semester: ${enrollment.semester}'),
        Text('Enrollment date: ${enrollment.enrollmentDate}'),
        Text('Status: ${enrollment.status}'),
      ]),
      onPrimary: (dialogContext) => closeAppModal(dialogContext),
    );
  }

  Future<void> _confirmDelete(CourseEnrollment enrollment) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Delete enrollment?'),
              content: Text(
                  'Remove ${enrollment.studentName} from ${enrollment.course}?'),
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
      await ref.read(enrollmentsListProvider.notifier).remove(enrollment.id);
    } catch (e) {
      if (mounted) {
        AppToast.show(context,
            title: 'Delete failed', message: '$e', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(enrollmentsListProvider);
    final courses = ref.watch(coursesProvider).valueOrNull ?? [];
    final sessions = ref.watch(sessionsListProvider).valueOrNull ?? [];
    final programs = {
      'All Programs',
      ...courses.map((c) => c.program).where((p) => p.isNotEmpty),
      ...(ref.watch(studentEnrollmentsListProvider).valueOrNull ?? [])
          .map((s) => s.program),
    }.toList();

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Enrollment',
          subtitle: 'Manage student course enrollments',
          action: ElevatedButton.icon(
            onPressed: _openCreate,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('New Enrollment'),
          ),
        ),
        FilterBar(
          filters: [
            FilterDropdown(
              value: _course,
              items: [
                'All Courses',
                ...courses.map((c) => c.code),
              ],
              onChanged: (v) => setState(() {
                _course = v;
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
              value: programs.contains(_program) ? _program : programs.first,
              items: programs,
              onChanged: (v) => setState(() {
                _program = v;
                _page = 1;
              }),
            ),
            FilterDropdown(
              value: _status,
              items: const [
                'All Statuses',
                'Enrolled',
                'Pending',
                'Dropped',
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
              hintText: 'Search by student name, roll no...',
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
            final filtered = items.where((e) {
              final matchQ = q.isEmpty ||
                  e.studentName.toLowerCase().contains(q) ||
                  e.rollNo.toLowerCase().contains(q);
              return matchQ &&
                  (_course == 'All Courses' || e.course == _course) &&
                  (_semester == 'All Semesters' || e.semester == _semester) &&
                  (_program == 'All Programs' || e.program == _program) &&
                  (_status == 'All Statuses' || e.status == _status);
            }).toList();
            final pages =
                filtered.isEmpty ? 1 : (filtered.length / _perPage).ceil();
            final page = _page.clamp(1, pages);
            final start = (page - 1) * _perPage;
            final pageItems = filtered.isEmpty
                ? <CourseEnrollment>[]
                : filtered.sublist(
                    start,
                    (start + _perPage).clamp(0, filtered.length),
                  );
            return AppDataTable(
              columns: const [
                'Student Name',
                'Roll No',
                'Course',
                'Semester',
                'Enrollment Date',
                'Status',
                'Actions',
              ],
              emptyMessage: 'No enrollments found.',
              showPerPage: true,
              perPage: _perPage,
              onPerPageChanged: (n) => setState(() {
                _perPage = n;
                _page = 1;
              }),
              rows: [
                for (final e in pageItems)
                  [
                    TextButton(
                        onPressed: () => _viewEnrollment(e),
                        child: Text(e.studentName,
                            overflow: TextOverflow.ellipsis)),
                    Text(e.rollNo),
                    Text(e.course),
                    Text(e.semester),
                    Text(e.enrollmentDate),
                    StatusPill(label: e.status),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'View',
                          icon: const Icon(Icons.visibility_outlined, size: 18),
                          onPressed: () => _viewEnrollment(e),
                        ),
                        IconButton(
                          tooltip: 'Edit',
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => _openCreate(existing: e),
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () => _confirmDelete(e),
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
}
