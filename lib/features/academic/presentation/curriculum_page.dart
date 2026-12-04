import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/widgets/app_data_table.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/presentation/auth_controller.dart';
import 'academic_providers.dart';

class CurriculumPage extends ConsumerStatefulWidget {
  const CurriculumPage({super.key});

  @override
  ConsumerState<CurriculumPage> createState() => _CurriculumPageState();
}

class _CurriculumPageState extends ConsumerState<CurriculumPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  String _sort = 'Name A-Z';
  String _status = 'Active';
  String _query = '';
  int _page = 1;
  int _perPage = 10;
  String _verQuery = '';
  int _verPage = 1;
  int _verPer = 10;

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

  void _createCurriculum({Curriculum? existing}) {
    final code = TextEditingController(text: existing?.code ?? '');
    final title = TextEditingController(text: existing?.title ?? '');
    final year = TextEditingController(
        text: existing?.academicYear ??
            '${DateTime.now().year}-${DateTime.now().year + 1}');
    final assigned = TextEditingController(
        text: existing?.assignedSemester ?? 'Fall ${DateTime.now().year}');
    final totalSem =
        TextEditingController(text: '${existing?.totalSemesters ?? 8}');
    final totalCr =
        TextEditingController(text: '${existing?.totalCredits ?? 0}');
    final departments = ref.read(departmentsProvider).valueOrNull ?? [];
    final programs = <String>{
      ...(ref.read(curriculaProvider).valueOrNull ?? [])
          .map((item) => item.program),
      if (existing != null) existing.program,
      if (existing == null) 'BS Computer Science',
    };
    String dept = existing?.department ??
        departments.firstOrNull?.name ??
        'Computer Science';
    String program = existing?.program ?? programs.first;
    String major = existing?.major ?? 'None';
    String minor = existing?.minor ?? 'None';

    showAppModal(
      context: context,
      title: existing == null ? 'Create Curriculum' : 'Edit Curriculum',
      primaryLabel: existing == null ? 'Create' : 'Save Changes',
      body: AppModalForm(
        controllers: [code, title, year, assigned, totalSem, totalCr],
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
                  for (final item in {dept, ...departments.map((d) => d.name)})
                    DropdownMenuItem(value: item, child: Text(item))
                ],
                onChanged: (v) => setM(() => dept = v ?? dept),
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Program',
                requiredField: true,
                value: program,
                items: [
                  for (final item in programs)
                    DropdownMenuItem(value: item, child: Text(item))
                ],
                onChanged: (v) => setM(() => program = v ?? program),
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Major',
                value: major,
                items: const [
                  DropdownMenuItem(value: 'None', child: Text('None')),
                  DropdownMenuItem(
                      value: 'Software Engineering',
                      child: Text('Software Engineering')),
                  DropdownMenuItem(
                      value: 'Artificial Intelligence',
                      child: Text('Artificial Intelligence')),
                ],
                onChanged: (v) => setM(() => major = v ?? major),
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Minor',
                value: minor,
                items: const [
                  DropdownMenuItem(value: 'None', child: Text('None')),
                  DropdownMenuItem(
                      value: 'Mathematics', child: Text('Mathematics')),
                  DropdownMenuItem(value: 'Business', child: Text('Business')),
                ],
                onChanged: (v) => setM(() => minor = v ?? minor),
              ),
              const SizedBox(height: 12),
              AppTextField(
                  label: 'Academic Year', controller: year, hint: '2026-2027'),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Assigned Semester',
                controller: assigned,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Total Semesters',
                controller: totalSem,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Total Credits',
                controller: totalCr,
                keyboardType: TextInputType.number,
              ),
            ],
          );
        },
      ),
      onPrimary: (dialogContext) async {
        final semesters = int.tryParse(totalSem.text.trim());
        final credits = int.tryParse(totalCr.text.trim());
        if (code.text.trim().isEmpty ||
            title.text.trim().isEmpty ||
            year.text.trim().isEmpty ||
            assigned.text.trim().isEmpty ||
            semesters == null ||
            semesters < 1 ||
            credits == null ||
            credits < 0) {
          AppToast.show(context,
              title: 'Check curriculum details',
              message:
                  'Complete required fields and enter valid semester/credit totals.',
              error: true);
          return;
        }
        final curriculum = Curriculum(
          id: existing?.id ?? '',
          code: code.text.trim(),
          title: title.text.trim(),
          department: dept,
          program: program,
          academicYear: year.text,
          assignedSemester: assigned.text,
          totalSemesters: semesters,
          totalCredits: credits,
          version: existing?.version ?? '',
          status: existing?.status ?? 'Active',
          major: major,
          minor: minor,
        );
        try {
          if (existing == null) {
            await ref.read(curriculaProvider.notifier).create(curriculum);
          } else {
            await ref
                .read(curriculaProvider.notifier)
                .updateCurriculum(curriculum);
          }
          closeAppModal(dialogContext);
          if (context.mounted) {
            AppToast.show(context,
                title: existing == null
                    ? 'Curriculum created'
                    : 'Curriculum updated',
                message: title.text);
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
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 20, 24, 0),
          child: PageHeader(
            title: 'Curriculum Management',
            subtitle: 'Programs, visual builders, and version control.',
          ),
        ),
        TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: const [
            Tab(text: 'Curriculum List'),
            Tab(text: 'Visual Builder'),
            Tab(text: 'Version History'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _listTab(),
              const _VisualBuilderTab(),
              _versionTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _listTab() {
    final async = ref.watch(curriculaProvider);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        FilterBar(
          filters: [
            DropdownButtonFormField<String>(
              value: _sort,
              isExpanded: true,
              decoration:
                  const InputDecoration(isDense: true, labelText: 'Sort By'),
              items: const [
                DropdownMenuItem(value: 'Name A-Z', child: Text('Name A-Z')),
                DropdownMenuItem(value: 'Name Z-A', child: Text('Name Z-A')),
              ],
              onChanged: (v) => setState(() => _sort = v ?? _sort),
            ),
            DropdownButtonFormField<String>(
              value: _status,
              isExpanded: true,
              decoration: const InputDecoration(
                  isDense: true, labelText: 'Filter Status'),
              items: const [
                DropdownMenuItem(value: 'Active', child: Text('Active')),
                DropdownMenuItem(value: 'Archived', child: Text('Archived')),
                DropdownMenuItem(value: 'All', child: Text('All')),
              ],
              onChanged: (v) => setState(() => _status = v ?? _status),
            ),
          ],
          search: TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              hintText: 'Search curricula...',
              prefixIcon: Icon(Icons.search, size: 18),
              isDense: true,
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton.icon(
            onPressed: () => _createCurriculum(),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Create Curriculum'),
          ),
        ),
        const SizedBox(height: 12),
        async.when(
          loading: () => const LoadingSkeleton(),
          error: (e, _) => ErrorBanner(message: '$e'),
          data: (items) {
            var list = items.where((c) {
              final q = _query.toLowerCase();
              final matchQ = q.isEmpty ||
                  c.title.toLowerCase().contains(q) ||
                  c.code.toLowerCase().contains(q);
              final matchS = _status == 'All' || c.status == _status;
              return matchQ && matchS;
            }).toList();
            list.sort((a, b) => _sort == 'Name Z-A'
                ? b.title.compareTo(a.title)
                : a.title.compareTo(b.title));
            final pages = list.isEmpty ? 1 : (list.length / _perPage).ceil();
            final page = _page.clamp(1, pages);
            final start = (page - 1) * _perPage;
            final pageItems = list.isEmpty
                ? <Curriculum>[]
                : list.sublist(start, (start + _perPage).clamp(0, list.length));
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
                'Program',
                'Academic Year',
                'Semester',
                'Total Semesters',
                'Total Credits',
                'Version',
                'Status',
                'Actions',
              ],
              emptyMessage: 'No curricula found.',
              rows: [
                for (final c in pageItems)
                  [
                    TextButton(
                        onPressed: () => _viewCurriculum(c),
                        child: Text(c.code)),
                    Text(c.title),
                    Text(c.department),
                    Text(c.program),
                    Text(c.academicYear),
                    Text(c.assignedSemester),
                    Text('${c.totalSemesters}'),
                    Text('${c.totalCredits}'),
                    Text(c.version),
                    StatusPill(label: c.status),
                    Wrap(spacing: 2, children: [
                      IconButton(
                        tooltip: 'Open visual builder',
                        icon: const Icon(Icons.account_tree_outlined, size: 18),
                        onPressed: () {
                          ref
                              .read(selectedCurriculumIdProvider.notifier)
                              .state = c.id;
                          _tabs.animateTo(1);
                        },
                      ),
                      IconButton(
                          tooltip: 'Edit curriculum',
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => _createCurriculum(existing: c)),
                      IconButton(
                          tooltip: 'Delete curriculum',
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () => _confirmDelete(c)),
                    ]),
                  ],
              ],
              page: page,
              totalPages: pages,
              totalEntries: list.length,
              onPrevious: () => setState(() => _page = page - 1),
              onNext: () => setState(() => _page = page + 1),
            );
          },
        ),
      ],
    );
  }

  void _viewCurriculum(Curriculum curriculum) {
    showAppModal(
      context: context,
      title: '${curriculum.code} · ${curriculum.title}',
      primaryLabel: 'Close',
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Department: ${curriculum.department}'),
        Text('Program: ${curriculum.program}'),
        Text('Academic year: ${curriculum.academicYear}'),
        Text('Assigned semester: ${curriculum.assignedSemester}'),
        Text('Semesters: ${curriculum.totalSemesters}'),
        Text('Credits: ${curriculum.totalCredits}'),
        Text('Major: ${curriculum.major}'),
        Text('Minor: ${curriculum.minor}'),
        Text('Status: ${curriculum.status}'),
      ]),
      onPrimary: (dialogContext) => closeAppModal(dialogContext),
    );
  }

  Future<void> _confirmDelete(Curriculum curriculum) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Delete curriculum?'),
              content: Text(
                  'Delete ${curriculum.code}? Assigned students are protected; curriculum versions and semester assignments will be removed.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Delete')),
              ],
            ));
    if (confirmed != true) return;
    try {
      await ref.read(curriculaProvider.notifier).remove(curriculum.id);
    } catch (error) {
      if (mounted) {
        AppToast.show(context,
            title: 'Delete failed', message: '$error', error: true);
      }
    }
  }

  Widget _versionTab() {
    final async = ref.watch(versionsProvider);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        FilterBar(
          filters: const [],
          search: TextField(
            onChanged: (v) => setState(() => _verQuery = v),
            decoration: const InputDecoration(
              hintText: 'Search versions...',
              prefixIcon: Icon(Icons.search, size: 18),
              isDense: true,
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton.icon(
            onPressed: () {
              final log = TextEditingController();
              final ver =
                  TextEditingController(text: 'v${DateTime.now().year}.1');
              final available = ref.read(curriculaProvider).valueOrNull ?? [];
              String? curriculumId = ref.read(selectedCurriculumIdProvider) ??
                  available.firstOrNull?.id;
              showAppModal(
                context: context,
                title: 'Create New Version',
                primaryLabel: 'Create',
                body: AppModalForm(
                    controllers: [ver, log],
                    builder: (context, setM) => Column(
                          children: [
                            AppDropdown<String>(
                              label: 'Curriculum',
                              requiredField: true,
                              value: curriculumId,
                              items: [
                                for (final item in available)
                                  DropdownMenuItem(
                                      value: item.id,
                                      child:
                                          Text('${item.code} · ${item.title}'))
                              ],
                              onChanged: (value) =>
                                  setM(() => curriculumId = value),
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                                label: 'Version',
                                controller: ver,
                                requiredField: true),
                            const SizedBox(height: 12),
                            AppTextField(
                                label: 'Change Log',
                                controller: log,
                                maxLines: 4,
                                requiredField: true),
                          ],
                        )),
                onPrimary: (dialogContext) async {
                  if (curriculumId == null ||
                      ver.text.trim().isEmpty ||
                      log.text.trim().isEmpty) {
                    AppToast.show(context,
                        title: 'Version details required',
                        message:
                            'Choose a curriculum and complete the version and change log.',
                        error: true);
                    return;
                  }
                  final user = ref.read(authControllerProvider).valueOrNull;
                  if (user == null) {
                    AppToast.show(context,
                        title: 'Profile unavailable',
                        message:
                            'Reload your profile before creating a version.',
                        error: true);
                    return;
                  }
                  await ref.read(versionsProvider.notifier).create(
                        CurriculumVersion(
                          id: '',
                          version: ver.text.trim(),
                          changeLog: log.text.trim(),
                          effectiveDate:
                              DateTime.now().toIso8601String().split('T').first,
                          createdBy: user.fullName,
                          status: 'Active',
                          curriculumId: curriculumId!,
                        ),
                      );
                  closeAppModal(dialogContext);
                },
              );
            },
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Create New Version'),
          ),
        ),
        const SizedBox(height: 12),
        async.when(
          loading: () => const LoadingSkeleton(),
          error: (e, _) => ErrorBanner(message: '$e'),
          data: (items) {
            final list = items
                .where((v) =>
                    _verQuery.isEmpty ||
                    v.version.toLowerCase().contains(_verQuery.toLowerCase()) ||
                    v.changeLog.toLowerCase().contains(_verQuery.toLowerCase()))
                .toList();
            final pages = list.isEmpty ? 1 : (list.length / _verPer).ceil();
            final page = _verPage.clamp(1, pages);
            final start = (page - 1) * _verPer;
            final pageItems = list.isEmpty
                ? <CurriculumVersion>[]
                : list.sublist(start, (start + _verPer).clamp(0, list.length));
            return AppDataTable(
              showPerPage: true,
              perPage: _verPer,
              onPerPageChanged: (n) => setState(() {
                _verPer = n;
                _verPage = 1;
              }),
              columns: const [
                'Version',
                'Change Log',
                'Effective Date',
                'Created By',
                'Status',
                'Actions',
              ],
              emptyMessage: 'No versions found.',
              rows: [
                for (final v in pageItems)
                  [
                    Text(v.version,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(v.changeLog,
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text(v.effectiveDate),
                    Text(v.createdBy),
                    StatusPill(label: v.status),
                    OutlinedButton(
                      onPressed: () {
                        final next =
                            v.status == 'Active' ? 'Archived' : 'Active';
                        ref
                            .read(versionsProvider.notifier)
                            .setStatus(v.id, next);
                      },
                      child: const Text('Edit Status'),
                    ),
                  ],
              ],
              page: page,
              totalPages: pages,
              totalEntries: list.length,
              onPrevious: () => setState(() => _verPage = page - 1),
              onNext: () => setState(() => _verPage = page + 1),
            );
          },
        ),
      ],
    );
  }
}

class _VisualBuilderTab extends ConsumerWidget {
  const _VisualBuilderTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final curricula = ref.watch(curriculaProvider).valueOrNull ?? [];
    final courses = ref.watch(coursesProvider).valueOrNull ?? [];
    final selectedId = ref.watch(selectedCurriculumIdProvider) ??
        (curricula.isNotEmpty ? curricula.first.id : null);
    final selected = curricula.where((c) => c.id == selectedId).firstOrNull;
    final tokens = context.tokens;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 240, maxWidth: 420),
              child: DropdownButtonFormField<String>(
                value: selected?.id,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Select Curriculum',
                  isDense: true,
                ),
                items: [
                  for (final c in curricula)
                    DropdownMenuItem(
                        value: c.id, child: Text('${c.code} — ${c.title}')),
                ],
                onChanged: (v) =>
                    ref.read(selectedCurriculumIdProvider.notifier).state = v,
              ),
            ),
            ElevatedButton.icon(
              onPressed: selected == null
                  ? null
                  : () => _assign(context, ref, selected, 1, courses),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Assign Course'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (selected == null)
          const EmptyState(message: 'Select a curriculum to start building.')
        else
          LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth >= 1100
                  ? 3
                  : c.maxWidth >= 700
                      ? 2
                      : 1;
              final n = selected.totalSemesters;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (var i = 1; i <= n; i++)
                    SizedBox(
                      width: cols == 1
                          ? c.maxWidth
                          : (c.maxWidth - (12 * (cols - 1))) / cols,
                      child: _SemesterCard(
                        index: i,
                        curriculum: selected,
                        courses: courses,
                        tokens: tokens,
                        onAdd: () =>
                            _assign(context, ref, selected, i, courses),
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }

  void _assign(
    BuildContext context,
    WidgetRef ref,
    Curriculum selected,
    int semester,
    List<Course> courses,
  ) {
    String? courseId = courses.isNotEmpty ? courses.first.id : null;
    showAppModal(
      context: context,
      title: 'Assign Course — Semester $semester',
      primaryLabel: 'Assign',
      body: AppModalForm(
        builder: (context, setM) {
          return AppDropdown<String>(
            label: 'Course',
            requiredField: true,
            value: courseId,
            items: [
              for (final c in courses)
                DropdownMenuItem(
                    value: c.id, child: Text('${c.code} — ${c.title}')),
            ],
            onChanged: (v) => setM(() => courseId = v),
          );
        },
      ),
      onPrimary: (dialogContext) async {
        if (courseId == null) return;
        await ref.read(curriculaProvider.notifier).assignCourse(
              curriculumId: selected.id,
              semester: semester,
              courseId: courseId!,
            );
        closeAppModal(dialogContext);
      },
    );
  }
}

class _SemesterCard extends StatelessWidget {
  const _SemesterCard({
    required this.index,
    required this.curriculum,
    required this.courses,
    required this.tokens,
    required this.onAdd,
  });

  final int index;
  final Curriculum curriculum;
  final List<Course> courses;
  final AppTokens tokens;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final ids = curriculum.assignedCourseIds[index] ?? const <String>[];
    final assigned = courses.where((c) => ids.contains(c.id)).toList();
    final credits = assigned.fold<int>(0, (p, c) => p + c.credits);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Semester $index',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusPill(label: '$credits Cr'),
            ],
          ),
          const SizedBox(height: 12),
          if (assigned.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: tokens.dashedBorder, style: BorderStyle.solid),
              ),
              child: CustomPaint(
                painter: _DashedPainter(tokens.dashedBorder),
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: EmptyState(message: 'No courses assigned'),
                ),
              ),
            )
          else
            Column(
              children: [
                for (final c in assigned)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(c.code,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(c.title,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: Text('${c.credits} Cr'),
                  ),
              ],
            ),
          TextButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Add Course'),
          ),
        ],
      ),
    );
  }
}

class _DashedPainter extends CustomPainter {
  _DashedPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    const dash = 6.0;
    const gap = 4.0;
    for (var x = 0.0; x < size.width; x += dash + gap) {
      canvas.drawLine(
          Offset(x, 0), Offset((x + dash).clamp(0, size.width), 0), paint);
      canvas.drawLine(Offset(x, size.height),
          Offset((x + dash).clamp(0, size.width), size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += dash + gap) {
      canvas.drawLine(
          Offset(0, y), Offset(0, (y + dash).clamp(0, size.height)), paint);
      canvas.drawLine(Offset(size.width, y),
          Offset(size.width, (y + dash).clamp(0, size.height)), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
