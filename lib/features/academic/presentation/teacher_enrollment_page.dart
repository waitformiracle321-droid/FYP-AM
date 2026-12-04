import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/models/models.dart';
import '../../../core/widgets/app_data_table.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/common_widgets.dart';
import 'academic_providers.dart';

class TeacherEnrollmentPage extends ConsumerStatefulWidget {
  const TeacherEnrollmentPage({super.key});

  @override
  ConsumerState<TeacherEnrollmentPage> createState() =>
      _TeacherEnrollmentPageState();
}

class _TeacherEnrollmentPageState extends ConsumerState<TeacherEnrollmentPage> {
  String _department = 'All Departments';
  String _designation = 'All Designations';
  String _status = 'All Statuses';
  String _query = '';
  int _page = 1;
  int _perPage = 10;

  static const _designations = [
    'Lecturer',
    'Assistant Professor',
    'Associate Professor',
    'Professor',
  ];

  Future<void> _openCreate({FacultyRecord? existing}) async {
    final departments = ref.read(departmentsProvider).valueOrNull ?? [];
    final courses = ref.read(coursesProvider).valueOrNull ?? [];
    final courseCodes = courses.map((course) => course.code).toSet().toList();
    final name = TextEditingController(text: existing?.fullName ?? '');
    final emp = TextEditingController(text: existing?.employeeId ?? '');
    final email = TextEditingController(text: existing?.email ?? '');
    if (departments.isEmpty) {
      AppToast.show(context,
          title: 'Departments unavailable',
          message: 'Load departments before enrolling a teacher.',
          error: true);
      return;
    }
    String department = departments.any((item) => item.name == existing?.department)
        ? existing!.department
        : departments.first.name;
    String designation = existing?.designation ?? 'Lecturer';
    String status = existing?.status ?? 'Active';
    DateTime? joining = DateTime.tryParse(existing?.joiningDate ?? '');
    var assigned = [...?existing?.assignedCourses];
    final joiningField = TextEditingController(
      text: joining == null ? '' : DateFormat('yyyy-MM-dd').format(joining),
    );

    await showAppModal(
      context: context,
      title: existing == null ? 'Enroll Teacher' : 'Edit Teacher',
      primaryLabel: existing == null ? 'Enroll' : 'Save Changes',
      body: AppModalForm(
        controllers: [name, emp, email, joiningField],
        builder: (context, setM) {
          return Column(
            children: [
              AppTextField(
                label: 'Full Name',
                controller: name,
                requiredField: true,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Employee ID',
                controller: emp,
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
                label: 'Department',
                requiredField: true,
                value: department,
                items: [
                  for (final d in departments)
                    DropdownMenuItem(value: d.name, child: Text(d.name)),
                ],
                onChanged: (v) => setM(() => department = v ?? department),
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Designation',
                requiredField: true,
                value: designation,
                items: [
                  for (final d in _designations)
                    DropdownMenuItem(value: d, child: Text(d)),
                ],
                onChanged: (v) => setM(() => designation = v ?? designation),
              ),
              const SizedBox(height: 12),
              MultiSelectField(
                label: 'Assign Courses',
                options: courseCodes,
                selected: assigned.toSet().toList(),
                onChanged: (v) => setM(() => assigned = v),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Joining Date',
                readOnly: true,
                hint: 'yyyy-MM-dd',
                controller: joiningField,
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: joining ?? DateTime.now(),
                    firstDate: DateTime(1990),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null) {
                    setM(() {
                      joining = picked;
                      joiningField.text = DateFormat('yyyy-MM-dd').format(picked);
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
                  DropdownMenuItem(value: 'On Leave', child: Text('On Leave')),
                ],
                onChanged: (v) => setM(() => status = v ?? status),
              ),
            ],
          );
        },
      ),
      onPrimary: (dialogContext) async {
        if (name.text.trim().isEmpty ||
            emp.text.trim().isEmpty ||
            !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                .hasMatch(email.text.trim())) {
          AppToast.show(context,
              title: 'Faculty details required',
              message: 'Enter a name, employee ID and valid email address.',
              error: true);
          return;
        }
        final record = FacultyRecord(
          id: '',
          fullName: name.text.trim(),
          employeeId: emp.text.trim(),
          email: email.text.trim(),
          department: department,
          designation: designation,
          assignedCourses: assigned,
          joiningDate:
              joining == null ? '' : DateFormat('yyyy-MM-dd').format(joining!),
          status: status,
        );
        try {
          if (existing == null) {
            await ref
                .read(teacherEnrollmentsListProvider.notifier)
                .create(record);
          } else {
            await ref
                .read(teacherEnrollmentsListProvider.notifier)
                .updateRecord(FacultyRecord(
                  id: existing.id,
                  fullName: record.fullName,
                  employeeId: record.employeeId,
                  email: record.email,
                  department: record.department,
                  designation: record.designation,
                  assignedCourses: record.assignedCourses,
                  joiningDate: record.joiningDate,
                  status: record.status,
                ));
          }
        } catch (error) {
          if (context.mounted) {
            AppToast.show(context,
                title: 'Save failed', message: '$error', error: true);
          }
          return;
        }
        closeAppModal(dialogContext);
        if (context.mounted) {
          AppToast.show(
            context,
            title: existing == null ? 'Faculty enrolled' : 'Faculty updated',
            message: '${name.text.trim()} saved.',
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(teacherEnrollmentsListProvider);
    final departments = ref.watch(departmentsProvider).valueOrNull ?? [];

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Teacher Enrollment',
          subtitle: 'Enroll and manage faculty records',
          action: ElevatedButton.icon(
            onPressed: _openCreate,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Enroll Teacher'),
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
              value: _designation,
              items: const ['All Designations', ..._designations],
              onChanged: (v) => setState(() {
                _designation = v;
                _page = 1;
              }),
            ),
            FilterDropdown(
              value: _status,
              items: const ['All Statuses', 'Active', 'On Leave'],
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
              hintText: 'Search faculty...',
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
            final filtered = items.where((f) {
              final matchQ = q.isEmpty ||
                  f.fullName.toLowerCase().contains(q) ||
                  f.employeeId.toLowerCase().contains(q);
              return matchQ &&
                  (_department == 'All Departments' ||
                      f.department == _department) &&
                  (_designation == 'All Designations' ||
                      f.designation == _designation) &&
                  (_status == 'All Statuses' || f.status == _status);
            }).toList();
            final pages =
                filtered.isEmpty ? 1 : (filtered.length / _perPage).ceil();
            final page = _page.clamp(1, pages);
            final start = (page - 1) * _perPage;
            final pageItems = filtered.isEmpty
                ? <FacultyRecord>[]
                : filtered.sublist(
                    start,
                    (start + _perPage).clamp(0, filtered.length),
                  );
            return AppDataTable(
              columns: const [
                'Employee ID',
                'Faculty Name',
                'Department',
                'Designation',
                'Assigned Courses',
                'Status',
                'Actions',
              ],
              emptyMessage: 'No faculty found.',
              showPerPage: true,
              perPage: _perPage,
              onPerPageChanged: (n) => setState(() {
                _perPage = n;
                _page = 1;
              }),
              rows: [
                for (final f in pageItems)
                  [
                    Text(f.employeeId),
                    TextButton(
                      onPressed: () =>
                          Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => TeacherDetailPage(teacher: f),
                      )),
                      child: Text(f.fullName, overflow: TextOverflow.ellipsis),
                    ),
                    Text(f.department, overflow: TextOverflow.ellipsis),
                    Text(f.designation, overflow: TextOverflow.ellipsis),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        StatusPill(label: '${f.assignedCourses.length}'),
                        for (final code in f.assignedCourses.take(3))
                          StatusPill(label: code),
                      ],
                    ),
                    StatusPill(label: f.status),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'View',
                          icon: const Icon(Icons.visibility_outlined, size: 18),
                          onPressed: () => Navigator.of(context)
                              .push(MaterialPageRoute<void>(
                            builder: (_) => TeacherDetailPage(teacher: f),
                          )),
                        ),
                        IconButton(
                          tooltip: 'Edit',
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => _openCreate(existing: f),
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () => _confirmDelete(f),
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

  Future<void> _confirmDelete(FacultyRecord teacher) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Delete teacher?'),
              content: Text(
                  'Delete ${teacher.fullName} (${teacher.employeeId})? This cannot be undone.'),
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
          .read(teacherEnrollmentsListProvider.notifier)
          .remove(teacher.id);
      if (mounted) {
        AppToast.show(context,
            title: 'Teacher deleted', message: teacher.fullName);
      }
    } catch (e) {
      if (mounted) {
        AppToast.show(context,
            title: 'Delete failed', message: '$e', error: true);
      }
    }
  }
}

class TeacherDetailPage extends StatelessWidget {
  const TeacherDetailPage({super.key, required this.teacher});
  final FacultyRecord teacher;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(teacher.fullName)),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          AppCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(teacher.fullName,
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                StatusPill(label: teacher.status),
                const SizedBox(height: 12),
                Text('Employee ID: ${teacher.employeeId}'),
                Text('Email: ${teacher.email}'),
                Text('Department: ${teacher.department}'),
                Text('Designation: ${teacher.designation}'),
                Text(
                    'Joining Date: ${teacher.joiningDate.isEmpty ? '—' : teacher.joiningDate}'),
              ])),
          const SizedBox(height: 16),
          Text('Assigned Courses',
              style: Theme.of(context).textTheme.titleLarge),
          if (teacher.assignedCourses.isEmpty)
            const AppCard(child: Text('No assigned courses.')),
          for (final course in teacher.assignedCourses)
            AppCard(
                child: ListTile(
                    leading: const Icon(Icons.menu_book_outlined),
                    title: Text(course))),
        ]),
      );
}
