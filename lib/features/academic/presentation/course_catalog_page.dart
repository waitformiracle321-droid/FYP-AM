import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/models.dart';
import '../../../core/widgets/app_data_table.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/common_widgets.dart';
import 'academic_providers.dart';

class CourseCatalogPage extends ConsumerStatefulWidget {
  const CourseCatalogPage({super.key});

  @override
  ConsumerState<CourseCatalogPage> createState() => _CourseCatalogPageState();
}

class _CourseCatalogPageState extends ConsumerState<CourseCatalogPage> {
  String _dept = 'All Departments';
  String _program = 'All Programs';
  String _semester = 'All Semesters';
  String _category = 'All Categories';
  String _status = 'All Statuses';
  String _query = '';
  bool _grid = false;
  int _page = 1;
  int _perPage = 10;

  List<Course> _apply(List<Course> all) {
    return all.where((c) {
      final q = _query.toLowerCase();
      final matchQ = q.isEmpty ||
          c.code.toLowerCase().contains(q) ||
          c.title.toLowerCase().contains(q);
      return matchQ &&
          (_dept == 'All Departments' || c.department == _dept) &&
          (_program == 'All Programs' || c.program == _program) &&
          (_semester == 'All Semesters' || c.semester == _semester) &&
          (_category == 'All Categories' || c.category == _category) &&
          (_status == 'All Statuses' || c.status == _status);
    }).toList();
  }

  void _create({Course? existing}) {
    final departments = ref.read(departmentsProvider).valueOrNull ?? [];
    final programs = ref.read(programsProvider).valueOrNull ?? [];
    if (departments.isEmpty || programs.isEmpty) {
      AppToast.show(context,
          title: 'Academic structure unavailable',
          message: 'Load departments and programs before managing courses.',
          error: true);
      return;
    }
    final code = TextEditingController(text: existing?.code ?? '');
    final title = TextEditingController(text: existing?.title ?? '');
    final credits = TextEditingController(text: '${existing?.credits ?? 3}');
    final departmentsWithPrograms = departments.where((department) =>
        programs.any((program) => program.department == department.name));
    if (departmentsWithPrograms.isEmpty) {
      AppToast.show(context,
          title: 'No programs available',
          message: 'Create a program before managing courses.',
          error: true);
      return;
    }
    String dept =
        departmentsWithPrograms.any((item) => item.name == existing?.department)
            ? existing!.department
            : departmentsWithPrograms.first.name;
    final departmentPrograms =
        programs.where((item) => item.department == dept).toList();
    String program = departmentPrograms
            .any((item) => item.name == existing?.program)
        ? existing!.program
        : (departmentPrograms.isNotEmpty ? departmentPrograms.first.name : '');
    String semester = existing?.semester ?? '1';
    String category = existing?.category ?? 'Core';
    String status = existing?.status ?? 'Active';

    showAppModal(
      context: context,
      title: existing == null ? 'Add Course' : 'Edit Course',
      primaryLabel: existing == null ? 'Create' : 'Save Changes',
      body: AppModalForm(
        controllers: [code, title, credits],
        builder: (context, setM) {
          return Column(
            children: [
              AppTextField(
                  label: 'Code', controller: code, requiredField: true),
              const SizedBox(height: 12),
              AppTextField(
                  label: 'Title', controller: title, requiredField: true),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Department',
                value: dept,
                items: [
                  for (final item in departmentsWithPrograms)
                    DropdownMenuItem(value: item.name, child: Text(item.name)),
                ],
                onChanged: (v) => setM(() {
                  dept = v ?? dept;
                  program = programs
                          .where((item) => item.department == dept)
                          .firstOrNull
                          ?.name ??
                      '';
                }),
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Program',
                requiredField: true,
                value: program.isEmpty ? null : program,
                items: [
                  for (final item
                      in programs.where((item) => item.department == dept))
                    DropdownMenuItem(value: item.name, child: Text(item.name)),
                ],
                onChanged: (v) => setM(() => program = v ?? ''),
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Semester',
                value: semester,
                items: [
                  for (final term in {
                    for (var term = 1; term <= 8; term++) '$term',
                    if (existing != null) existing.semester,
                  })
                    DropdownMenuItem(
                        value: term,
                        child: Text(RegExp(r'^[1-8]$').hasMatch(term)
                            ? 'Semester $term'
                            : term)),
                ],
                onChanged: (v) => setM(() => semester = v ?? semester),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Credits',
                controller: credits,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Category',
                value: category,
                items: const [
                  DropdownMenuItem(value: 'Core', child: Text('Core')),
                  DropdownMenuItem(value: 'Elective', child: Text('Elective')),
                  DropdownMenuItem(value: 'Optional', child: Text('Optional')),
                  DropdownMenuItem(value: 'Lab', child: Text('Lab')),
                  DropdownMenuItem(value: 'General', child: Text('General')),
                ],
                onChanged: (v) => setM(() => category = v ?? category),
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Status',
                value: status,
                items: const [
                  DropdownMenuItem(value: 'Active', child: Text('Active')),
                  DropdownMenuItem(value: 'Inactive', child: Text('Inactive')),
                ],
                onChanged: (v) => setM(() => status = v ?? status),
              ),
            ],
          );
        },
      ),
      onPrimary: (dialogContext) async {
        final parsedCredits = int.tryParse(credits.text.trim());
        if (code.text.trim().isEmpty ||
            title.text.trim().isEmpty ||
            program.isEmpty ||
            parsedCredits == null ||
            parsedCredits <= 0) {
          AppToast.show(context,
              title: 'Missing details',
              message:
                  'Enter a course code, title, department, program and positive credit value.',
              error: true);
          return;
        }
        final course = Course(
          id: existing?.id ?? '',
          code: code.text.trim(),
          title: title.text.trim(),
          department: dept,
          semester: semester,
          credits: parsedCredits,
          category: category,
          status: status,
          program: program,
        );
        if (existing == null) {
          await ref.read(coursesProvider.notifier).create(course);
        } else {
          await ref.read(coursesProvider.notifier).updateCourse(course);
        }
        closeAppModal(dialogContext);
        if (context.mounted) {
          AppToast.show(
            context,
            title: existing == null ? 'Course Created' : 'Course Updated',
            message: '${course.title} saved.',
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(coursesProvider);
    final departments = ref.watch(departmentsProvider).valueOrNull ?? [];
    final allCourses = async.valueOrNull ?? [];
    final programs = {
      'All Programs',
      ...allCourses.map((c) => c.program).where((p) => p.isNotEmpty),
    }.toList();
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Course Catalog',
          subtitle: 'Manage semester-wise courses',
          action: ElevatedButton.icon(
            onPressed: _create,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Course'),
          ),
        ),
        FilterBar(
          filters: [
            FilterDropdown(
              value: _dept,
              items: ['All Departments', ...departments.map((d) => d.name)],
              onChanged: (v) => setState(() {
                _dept = v;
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
                ...allCourses.map((course) => course.semester).toSet().toList()
              ],
              onChanged: (v) => setState(() {
                _semester = v;
                _page = 1;
              }),
            ),
            FilterDropdown(
              value: _category,
              items: const [
                'All Categories',
                'Core',
                'Elective',
                'Optional',
                'Lab',
                'General',
              ],
              onChanged: (v) => setState(() {
                _category = v;
                _page = 1;
              }),
            ),
            FilterDropdown(
              value: _status,
              items: const ['All Statuses', 'Active', 'Inactive'],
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
              hintText: 'Search by code, title...',
              prefixIcon: Icon(Icons.search, size: 18),
              isDense: true,
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: ToggleButtons(
            isSelected: [!_grid, _grid],
            onPressed: (i) => setState(() => _grid = i == 1),
            borderRadius: BorderRadius.circular(8),
            children: const [
              Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(Icons.table_rows, size: 18)),
              Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(Icons.grid_view, size: 18)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        async.when(
          loading: () => const LoadingSkeleton(),
          error: (e, _) => ErrorBanner(message: '$e'),
          data: (all) {
            final filtered = _apply(all);
            final pages =
                filtered.isEmpty ? 1 : (filtered.length / _perPage).ceil();
            final page = _page.clamp(1, pages);
            final start = (page - 1) * _perPage;
            final pageItems = filtered.isEmpty
                ? <Course>[]
                : filtered.sublist(
                    start, (start + _perPage).clamp(0, filtered.length));

            if (_grid) {
              if (pageItems.isEmpty) {
                return const AppCard(
                    child: EmptyState(message: 'No courses found.'));
              }
              return Column(
                children: [
                  LayoutBuilder(
                    builder: (context, c) {
                      final cols = c.maxWidth > 1100
                          ? 3
                          : c.maxWidth > 700
                              ? 2
                              : 1;
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: pageItems.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 1.85,
                        ),
                        itemBuilder: (_, i) {
                          final c = pageItems[i];
                          return InkWell(
                            onTap: () => _viewCourse(c),
                            child: AppCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(c.code,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w800)),
                                      ),
                                      StatusPill(label: c.status),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(c.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 8),
                                  Text(
                                      '${c.department} · ${c.semester} · ${c.credits} Cr'),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              );
            }

            return AppDataTable(
              showPerPage: true,
              perPage: _perPage,
              onPerPageChanged: (n) => setState(() {
                _perPage = n;
                _page = 1;
              }),
              columns: const [
                'Code',
                'Title',
                'Department',
                'Semester',
                'Credits',
                'Category',
                'Status',
                'Actions',
              ],
              emptyMessage: 'No courses found.',
              rows: [
                for (final c in pageItems)
                  [
                    TextButton(
                        onPressed: () => _viewCourse(c),
                        child: Text(c.code,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700))),
                    Text(c.title),
                    Text(c.department),
                    Text(c.semester),
                    Text('${c.credits}'),
                    Text(c.category),
                    StatusPill(label: c.status),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'View',
                          icon: const Icon(Icons.visibility_outlined, size: 18),
                          onPressed: () => _viewCourse(c),
                        ),
                        IconButton(
                          tooltip: 'Edit',
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => _create(existing: c),
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () => _confirmDelete(c),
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

  void _viewCourse(Course course) {
    showAppModal(
      context: context,
      title: '${course.code} — ${course.title}',
      primaryLabel: 'Close',
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Department: ${course.department}'),
        Text('Semester: ${course.semester}'),
        Text('Credits: ${course.credits}'),
        Text('Category: ${course.category}'),
        Text('Status: ${course.status}'),
        if (course.program.isNotEmpty) Text('Program: ${course.program}'),
      ]),
      onPrimary: (dialogContext) => closeAppModal(dialogContext),
    );
  }

  Future<void> _confirmDelete(Course course) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Delete course?'),
              content: Text('Delete ${course.code} — ${course.title}?'),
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
      await ref.read(coursesProvider.notifier).remove(course.id);
    } catch (e) {
      if (mounted) {
        AppToast.show(context,
            title: 'Delete failed', message: '$e', error: true);
      }
    }
  }
}
