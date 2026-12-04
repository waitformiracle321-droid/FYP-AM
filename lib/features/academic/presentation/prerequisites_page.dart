import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/widgets/app_data_table.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/common_widgets.dart';
import 'academic_providers.dart';

class PrerequisitesPage extends ConsumerStatefulWidget {
  const PrerequisitesPage({super.key});

  @override
  ConsumerState<PrerequisitesPage> createState() => _PrerequisitesPageState();
}

class _PrerequisitesPageState extends ConsumerState<PrerequisitesPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  String _search = '';
  int _page = 1;
  int _perPage = 10;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _tabs.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _assign(List<Course> courses,
      {required bool coreq, CourseDependency? existing}) {
    if (courses.isEmpty) {
      AppToast.show(
        context,
        title: 'No courses available',
        message: 'Create a course before assigning a dependency.',
        error: true,
      );
      return;
    }
    String? target =
        courses.any((course) => course.id == existing?.targetCourseId)
            ? existing!.targetCourseId
            : (ref.read(selectedTargetCourseIdProvider) ?? courses.first.id);
    String? related =
        courses.any((course) => course.id == existing?.relatedCourseId)
            ? existing!.relatedCourseId
            : courses.where((course) => course.id != target).firstOrNull?.id;
    String grade = existing?.minimumGrade ?? 'C';
    ref.read(selectedTargetCourseIdProvider.notifier).state = target;

    showAppModal(
      context: context,
      title: existing == null ? 'Assign Dependency' : 'Edit Dependency',
      primaryLabel: existing == null ? 'Assign' : 'Save Changes',
      body: AppModalForm(
        builder: (context, setM) {
          return Column(
            children: [
              AppDropdown<String>(
                label: 'Target Course',
                value: target,
                items: [
                  for (final c in courses)
                    DropdownMenuItem(
                        value: c.id, child: Text('${c.code} — ${c.title}')),
                ],
                onChanged: (v) => setM(() {
                  target = v;
                  ref.read(selectedTargetCourseIdProvider.notifier).state = v;
                }),
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: coreq ? 'Corequisite Course' : 'Prerequisite Course',
                value: related,
                items: [
                  for (final c in courses)
                    DropdownMenuItem(
                        value: c.id, child: Text('${c.code} — ${c.title}')),
                ],
                onChanged: (v) => setM(() => related = v),
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Minimum Grade',
                value: grade,
                items: const [
                  DropdownMenuItem(value: 'D', child: Text('D')),
                  DropdownMenuItem(value: 'C', child: Text('C')),
                  DropdownMenuItem(value: 'C+', child: Text('C+')),
                  DropdownMenuItem(value: 'B', child: Text('B')),
                ],
                onChanged: (v) => setM(() => grade = v ?? grade),
              ),
            ],
          );
        },
      ),
      onPrimary: (dialogContext) async {
        if (target == null || related == null || target == related) {
          AppToast.show(context,
              title: 'Choose different courses',
              message: 'Target and dependency courses must be different.',
              error: true);
          return;
        }
        final dependency = CourseDependency(
          id: existing?.id ?? '',
          targetCourseId: target!,
          relatedCourseId: related!,
          minimumGrade: grade,
          isCorequisite: coreq,
        );
        try {
          if (existing == null) {
            await ref.read(dependenciesProvider.notifier).add(dependency);
          } else {
            await ref
                .read(dependenciesProvider.notifier)
                .updateDependency(dependency);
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

  @override
  Widget build(BuildContext context) {
    final courses = ref.watch(coursesProvider).valueOrNull ?? [];
    final depsAsync = ref.watch(dependenciesProvider);
    final targetId = ref.watch(selectedTargetCourseIdProvider);
    final isCoreq = _tabs.index == 1;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
          child: PageHeader(
            title: 'Course Dependencies Management',
            subtitle: 'Prerequisites and corequisites.',
            action: ElevatedButton.icon(
              onPressed: () => _assign(courses, coreq: isCoreq),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Assign Dependency'),
            ),
          ),
        ),
        TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: const [
            Tab(text: 'Prerequisites'),
            Tab(text: 'Corequisites'),
          ],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: AppDropdown<String>(
                  label: 'SELECT TARGET COURSE',
                  hint: 'Choose a course...',
                  value: targetId,
                  items: [
                    for (final c in courses)
                      DropdownMenuItem(
                          value: c.id, child: Text('${c.code} — ${c.title}')),
                  ],
                  onChanged: (v) => ref
                      .read(selectedTargetCourseIdProvider.notifier)
                      .state = v,
                ),
              ),
              const SizedBox(height: 16),
              depsAsync.when(
                loading: () => const LoadingSkeleton(),
                error: (e, _) => ErrorBanner(message: '$e'),
                data: (deps) {
                  final filtered = deps.where((d) {
                    if (d.isCorequisite != isCoreq) return false;
                    if (targetId != null && d.targetCourseId != targetId) {
                      return false;
                    }
                    return true;
                  }).toList();
                  final q = _search.toLowerCase();
                  final searched = filtered.where((d) {
                    final c = courses
                        .where((x) => x.id == d.relatedCourseId)
                        .firstOrNull;
                    if (c == null) return true;
                    return q.isEmpty ||
                        c.code.toLowerCase().contains(q) ||
                        c.title.toLowerCase().contains(q);
                  }).toList();
                  final pages = searched.isEmpty
                      ? 1
                      : (searched.length / _perPage).ceil();
                  final page = _page.clamp(1, pages);
                  final start = (page - 1) * _perPage;
                  final pageItems = searched.isEmpty
                      ? <CourseDependency>[]
                      : searched.sublist(
                          start, (start + _perPage).clamp(0, searched.length));

                  return Column(
                    children: [
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isCoreq
                                  ? 'Direct Corequisites for Selected Course'
                                  : 'Direct Prerequisites for Selected Course',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              onChanged: (v) => setState(() {
                                _search = v;
                                _page = 1;
                              }),
                              decoration: const InputDecoration(
                                hintText: 'Search courses...',
                                prefixIcon: Icon(Icons.search, size: 18),
                                isDense: true,
                              ),
                            ),
                            const SizedBox(height: 12),
                            AppDataTable(
                              showPerPage: true,
                              perPage: _perPage,
                              onPerPageChanged: (n) => setState(() {
                                _perPage = n;
                                _page = 1;
                              }),
                              columns: const [
                                'Course Code',
                                'Course Title',
                                'Minimum Grade',
                                'Actions',
                              ],
                              emptyMessage: isCoreq
                                  ? 'No corequisites configured for this course.'
                                  : 'No prerequisites configured for this course.',
                              rows: [
                                for (final d in pageItems)
                                  [
                                    TextButton(
                                        onPressed: () =>
                                            _viewDependency(d, courses),
                                        child: Text(
                                            _course(courses, d.relatedCourseId)
                                                    ?.code ??
                                                '—')),
                                    Text(_course(courses, d.relatedCourseId)
                                            ?.title ??
                                        '—'),
                                    Text(d.minimumGrade),
                                    Wrap(spacing: 2, children: [
                                      IconButton(
                                          tooltip: 'Edit dependency',
                                          icon: const Icon(Icons.edit_outlined,
                                              size: 18),
                                          onPressed: () => _assign(courses,
                                              coreq: isCoreq, existing: d)),
                                      IconButton(
                                          tooltip: 'Delete dependency',
                                          icon: const Icon(Icons.delete_outline,
                                              size: 18),
                                          onPressed: () => _confirmDelete(d)),
                                    ]),
                                  ],
                              ],
                              page: page,
                              totalPages: pages,
                              totalEntries: searched.length,
                              onPrevious: () => setState(() => _page--),
                              onNext: () => setState(() => _page++),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _DependencyTreeCard(
                        targetId: targetId,
                        courses: courses,
                        deps: deps.where((d) => !d.isCorequisite).toList(),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Course? _course(List<Course> courses, String id) =>
      courses.where((c) => c.id == id).firstOrNull;

  void _viewDependency(CourseDependency dependency, List<Course> courses) {
    final target = _course(courses, dependency.targetCourseId);
    final related = _course(courses, dependency.relatedCourseId);
    showAppModal(
        context: context,
        title: 'Course dependency',
        primaryLabel: 'Close',
        body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Target: ${target?.code ?? '—'} · ${target?.title ?? ''}'),
          Text(
              'Required course: ${related?.code ?? '—'} · ${related?.title ?? ''}'),
          Text('Minimum grade: ${dependency.minimumGrade}'),
          Text(
              'Type: ${dependency.isCorequisite ? 'Corequisite' : 'Prerequisite'}'),
        ]),
        onPrimary: (dialogContext) => closeAppModal(dialogContext));
  }

  Future<void> _confirmDelete(CourseDependency dependency) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Delete dependency?'),
              content: const Text('Remove this prerequisite/corequisite rule?'),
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
      await ref.read(dependenciesProvider.notifier).remove(dependency.id);
    } catch (error) {
      if (mounted) {
        AppToast.show(context,
            title: 'Delete failed', message: '$error', error: true);
      }
    }
  }
}

class _DependencyTreeCard extends StatelessWidget {
  const _DependencyTreeCard({
    required this.targetId,
    required this.courses,
    required this.deps,
  });

  final String? targetId;
  final List<Course> courses;
  final List<CourseDependency> deps;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Dependency Tree',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Hierarchical visual flow of required prior courses',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          if (targetId == null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 48),
              decoration: BoxDecoration(
                color: tokens.placeholderPanel,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Icon(Icons.work_outline,
                      size: 42, color: Colors.white.withValues(alpha: 0.7)),
                  const SizedBox(height: 10),
                  const Text('No Course Selected',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    'Select a course above to view its dependency tree.',
                    style:
                        TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                  ),
                ],
              ),
            )
          else
            _TreeView(
              rootId: targetId!,
              courses: courses,
              deps: deps,
            ),
        ],
      ),
    );
  }
}

class _TreeView extends StatelessWidget {
  const _TreeView({
    required this.rootId,
    required this.courses,
    required this.deps,
  });

  final String rootId;
  final List<Course> courses;
  final List<CourseDependency> deps;

  List<String> prereqsOf(String id) => deps
      .where((d) => d.targetCourseId == id)
      .map((d) => d.relatedCourseId)
      .toList();

  Course? course(String id) => courses.where((c) => c.id == id).firstOrNull;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: _node(context, rootId, 0),
    );
  }

  Widget _node(BuildContext context, String id, int depth) {
    final c = course(id);
    final children = prereqsOf(id);
    final scheme = Theme.of(context).colorScheme;
    return IntrinsicWidth(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color:
                  depth == 0 ? scheme.primary : scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: scheme.primary.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c?.code ?? id,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: depth == 0 ? scheme.onPrimary : scheme.onSurface,
                  ),
                ),
                Text(
                  c?.title ?? '',
                  style: TextStyle(
                    color: depth == 0
                        ? scheme.onPrimary.withValues(alpha: 0.85)
                        : scheme.onSurface.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
          if (children.isNotEmpty) ...[
            Container(
              margin: const EdgeInsets.only(left: 24),
              width: 2,
              height: 16,
              color: scheme.primary.withValues(alpha: 0.45),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  for (final child in children)
                    Column(
                      children: [
                        Container(
                          width: 2,
                          height: 12,
                          color: scheme.primary.withValues(alpha: 0.45),
                        ),
                        _node(context, child, depth + 1),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
