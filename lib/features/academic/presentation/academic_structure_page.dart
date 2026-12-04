import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/models.dart';
import '../../../core/widgets/app_data_table.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/common_widgets.dart';
import 'academic_providers.dart';

class AcademicStructurePage extends ConsumerStatefulWidget {
  const AcademicStructurePage({super.key});

  @override
  ConsumerState<AcademicStructurePage> createState() =>
      _AcademicStructurePageState();
}

class _AcademicStructurePageState extends ConsumerState<AcademicStructurePage> {
  int _page = 1;
  int _perPage = 10;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openForm({Department? existing}) {
    final name = TextEditingController(text: existing?.name ?? '');
    final desc = TextEditingController(text: existing?.description ?? '');
    String type = existing?.institutionType ?? 'University';

    showAppModal(
      context: context,
      title: existing == null ? 'Create Department' : 'Edit Department',
      primaryLabel: existing == null ? 'Create' : 'Save Changes',
      body: AppModalForm(
        controllers: [name, desc],
        builder: (context, setM) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                  label: 'Department Name',
                  controller: name,
                  requiredField: true),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Institution Type',
                requiredField: true,
                value: type,
                items: const [
                  DropdownMenuItem(
                      value: 'University', child: Text('University')),
                  DropdownMenuItem(value: 'College', child: Text('College')),
                  DropdownMenuItem(
                      value: 'Institute', child: Text('Institute')),
                ],
                onChanged: (v) => setM(() => type = v ?? type),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Description',
                controller: desc,
                maxLines: 4,
                hint: 'Describe the department...',
              ),
            ],
          );
        },
      ),
      onPrimary: (dialogContext) async {
        if (name.text.trim().isEmpty) {
          AppToast.show(context,
              title: 'Department name required',
              message: 'Enter a department name.',
              error: true);
          return;
        }
        final department = Department(
          id: existing?.id ?? '',
          name: name.text.trim(),
          institutionType: type,
          description: desc.text.trim(),
          university: existing?.university ?? '',
          campus: existing?.campus ?? '',
        );
        try {
          if (existing == null) {
            await ref.read(departmentsProvider.notifier).create(department);
          } else {
            await ref
                .read(departmentsProvider.notifier)
                .updateDepartment(department);
          }
          closeAppModal(dialogContext);
          if (context.mounted) {
            AppToast.show(
              context,
              title: existing == null
                  ? 'Department Created'
                  : 'Department Updated',
              message: '${name.text} saved.',
            );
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
    final async = ref.watch(departmentsProvider);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Academic Structure',
          subtitle: 'Departments, institutions, and campuses.',
          action: ElevatedButton.icon(
            onPressed: () => _openForm(),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Create Department'),
          ),
        ),
        FilterBar(
          filters: const [],
          search: TextField(
            controller: _search,
            onChanged: (_) => setState(() => _page = 1),
            decoration: const InputDecoration(
              hintText: 'Search departments...',
              prefixIcon: Icon(Icons.search, size: 18),
              isDense: true,
            ),
          ),
        ),
        async.when(
          loading: () => const LoadingSkeleton(),
          error: (e, _) => ErrorBanner(message: '$e'),
          data: (items) {
            final q = _search.text.toLowerCase();
            final filtered = items
                .where((d) =>
                    q.isEmpty ||
                    d.name.toLowerCase().contains(q) ||
                    d.campus.toLowerCase().contains(q))
                .toList();
            final pages =
                filtered.isEmpty ? 1 : (filtered.length / _perPage).ceil();
            final page = _page.clamp(1, pages);
            final start = (page - 1) * _perPage;
            final pageItems = filtered.isEmpty
                ? <Department>[]
                : filtered.sublist(
                    start,
                    (start + _perPage).clamp(0, filtered.length),
                  );
            return AppDataTable(
              showPerPage: true,
              perPage: _perPage,
              onPerPageChanged: (n) => setState(() {
                _perPage = n;
                _page = 1;
              }),
              columns: const [
                'Name',
                'Institution Type',
                'Description',
                'Actions',
              ],
              rows: [
                for (final d in pageItems)
                  [
                    TextButton(
                      onPressed: () => _viewDepartment(d),
                      child: Text(d.name,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    Text(d.institutionType),
                    Text(d.description,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    Wrap(spacing: 2, children: [
                      IconButton(
                        tooltip: 'View department',
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                        onPressed: () => _viewDepartment(d),
                      ),
                      IconButton(
                        tooltip: 'Edit department',
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: () => _openForm(existing: d),
                      ),
                      IconButton(
                        tooltip: 'Delete department',
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: () => _confirmDelete(d),
                      ),
                    ]),
                  ],
              ],
              page: page,
              totalPages: pages,
              totalEntries: filtered.length,
              emptyMessage: 'No departments found.',
              onPrevious: () => setState(() => _page = page - 1),
              onNext: () => setState(() => _page = page + 1),
            );
          },
        ),
      ],
    );
  }

  void _viewDepartment(Department department) {
    showAppModal(
      context: context,
      title: department.name,
      primaryLabel: 'Close',
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Institution type: ${department.institutionType}'),
        const SizedBox(height: 8),
        Text(department.description.isEmpty
            ? 'No description provided.'
            : department.description),
      ]),
      onPrimary: (dialogContext) => closeAppModal(dialogContext),
    );
  }

  Future<void> _confirmDelete(Department department) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Delete department?'),
              content: Text(
                  'Delete ${department.name}? Departments with linked programs, students, curricula, or courses are protected.'),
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
      await ref.read(departmentsProvider.notifier).remove(department.id);
    } catch (error) {
      if (mounted) {
        AppToast.show(context,
            title: 'Delete failed', message: '$error', error: true);
      }
    }
  }
}
