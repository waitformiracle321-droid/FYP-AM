import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/models.dart';
import '../../../core/widgets/app_data_table.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/common_widgets.dart';
import 'academic_providers.dart';

class ParentsPage extends ConsumerStatefulWidget {
  const ParentsPage({super.key});

  @override
  ConsumerState<ParentsPage> createState() => _ParentsPageState();
}

class _ParentsPageState extends ConsumerState<ParentsPage> {
  String _query = '';
  int _page = 1;
  int _perPage = 10;

  Future<void> _openCreate({ParentRecord? existing}) async {
    final students = ref.read(studentEnrollmentsListProvider).valueOrNull ?? [];
    final name = TextEditingController(text: existing?.fullName ?? '');
    final email = TextEditingController(text: existing?.email ?? '');
    final phone = TextEditingController(text: existing?.phone ?? '');
    String relationship = existing?.relationship ?? 'Father';
    var linked = students
        .where((s) =>
            existing?.linkedStudents.contains(s.fullName) == true ||
            existing?.linkedStudents.contains(s.rollNo) == true)
        .map((s) => '${s.fullName} (${s.rollNo})')
        .toList();
    String search = '';

    await showAppModal(
      context: context,
      title: existing == null ? 'Add Parent' : 'Edit Parent',
      primaryLabel: existing == null ? 'Add' : 'Save Changes',
      body: AppModalForm(
        controllers: [name, email, phone],
        builder: (context, setM) {
          final options = students
              .where((s) {
                final q = search.toLowerCase();
                return q.isEmpty ||
                    s.fullName.toLowerCase().contains(q) ||
                    s.rollNo.toLowerCase().contains(q);
              })
              .map((s) => '${s.fullName} (${s.rollNo})')
              .toList();
          return Column(
            children: [
              AppTextField(
                label: 'Full Name',
                controller: name,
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
              AppTextField(
                label: 'Phone',
                controller: phone,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Search students',
                hint: 'Filter by name or roll no',
                onChanged: (v) => setM(() => search = v),
              ),
              const SizedBox(height: 12),
              MultiSelectField(
                label: 'Link Student(s)',
                options: options,
                selected: linked,
                onChanged: (v) => setM(() => linked = v),
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Relationship',
                value: relationship,
                items: const [
                  DropdownMenuItem(value: 'Father', child: Text('Father')),
                  DropdownMenuItem(value: 'Mother', child: Text('Mother')),
                  DropdownMenuItem(value: 'Guardian', child: Text('Guardian')),
                ],
                onChanged: (v) => setM(() => relationship = v ?? relationship),
              ),
            ],
          );
        },
      ),
      onPrimary: (dialogContext) async {
        if (name.text.trim().isEmpty || email.text.trim().isEmpty) {
          AppToast.show(context,
              title: 'Parent details required',
              message: 'Enter the parent name and email address.',
              error: true);
          return;
        }
        final normalizedEmail = email.text.trim().toLowerCase();
        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
            .hasMatch(normalizedEmail)) {
          AppToast.show(context,
              title: 'Invalid email',
              message: 'Enter a valid email address.',
              error: true);
          return;
        }
        final record = ParentRecord(
          id: '',
          fullName: name.text.trim(),
          email: normalizedEmail,
          phone: phone.text.trim(),
          status: existing?.status ?? 'Invited',
          linkedStudents: linked,
          relationship: relationship,
        );
        if (existing == null) {
          await ref.read(parentsListProvider.notifier).create(record);
        } else {
          await ref
              .read(parentsListProvider.notifier)
              .updateRecord(ParentRecord(
                id: existing.id,
                fullName: record.fullName,
                email: record.email,
                phone: record.phone,
                status: record.status,
                linkedStudents: record.linkedStudents,
                relationship: record.relationship,
              ));
        }
        closeAppModal(dialogContext);
        if (context.mounted) {
          AppToast.show(
            context,
            title: existing == null ? 'Parent added' : 'Parent updated',
            message: '${name.text.trim()} saved.',
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(parentsListProvider);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Parents',
          subtitle: 'Manage parent/guardian accounts and student links',
          action: ElevatedButton.icon(
            onPressed: _openCreate,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Parent'),
          ),
        ),
        FilterBar(
          filters: const [],
          search: TextField(
            onChanged: (v) => setState(() {
              _query = v;
              _page = 1;
            }),
            decoration: const InputDecoration(
              hintText: 'Search parents...',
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
            final filtered = items.where((p) {
              return q.isEmpty ||
                  p.fullName.toLowerCase().contains(q) ||
                  p.email.toLowerCase().contains(q) ||
                  p.linkedStudents.join(' ').toLowerCase().contains(q);
            }).toList();
            final pages =
                filtered.isEmpty ? 1 : (filtered.length / _perPage).ceil();
            final page = _page.clamp(1, pages);
            final start = (page - 1) * _perPage;
            final pageItems = filtered.isEmpty
                ? <ParentRecord>[]
                : filtered.sublist(
                    start,
                    (start + _perPage).clamp(0, filtered.length),
                  );
            return AppDataTable(
              columns: const [
                'Parent Name',
                'Email',
                'Phone',
                'Linked Student(s)',
                'Status',
                'Actions',
              ],
              emptyMessage: 'No parents found.',
              showPerPage: true,
              perPage: _perPage,
              onPerPageChanged: (n) => setState(() {
                _perPage = n;
                _page = 1;
              }),
              rows: [
                for (final p in pageItems)
                  [
                    TextButton(
                      onPressed: () =>
                          Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => ParentDetailPage(parent: p),
                      )),
                      child: Text(p.fullName, overflow: TextOverflow.ellipsis),
                    ),
                    Text(p.email, overflow: TextOverflow.ellipsis),
                    Text(p.phone.isEmpty ? '—' : p.phone),
                    Text(
                      p.linkedStudents.isEmpty
                          ? '—'
                          : p.linkedStudents.join(', '),
                      overflow: TextOverflow.ellipsis,
                    ),
                    StatusPill(label: p.status),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'View',
                          icon: const Icon(Icons.visibility_outlined, size: 18),
                          onPressed: () => Navigator.of(context)
                              .push(MaterialPageRoute<void>(
                            builder: (_) => ParentDetailPage(parent: p),
                          )),
                        ),
                        IconButton(
                          tooltip: 'Edit',
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => _openCreate(existing: p),
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () => _confirmDelete(p),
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

  Future<void> _confirmDelete(ParentRecord parent) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Delete parent?'),
              content: Text(
                  'Delete ${parent.fullName}? This will remove the parent account and student links.'),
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
      await ref.read(parentsListProvider.notifier).remove(parent.id);
      if (mounted) {
        AppToast.show(context,
            title: 'Parent deleted', message: parent.fullName);
      }
    } catch (e) {
      if (mounted) {
        AppToast.show(context,
            title: 'Delete failed', message: '$e', error: true);
      }
    }
  }
}

class ParentDetailPage extends ConsumerWidget {
  const ParentDetailPage({super.key, required this.parent});
  final ParentRecord parent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final students =
        ref.watch(studentEnrollmentsListProvider).valueOrNull ?? [];
    final linked = students
        .where((s) =>
            parent.linkedStudents.contains(s.fullName) ||
            parent.linkedStudents.contains(s.rollNo))
        .toList();
    return Scaffold(
        appBar: AppBar(title: Text(parent.fullName)),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          AppCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(parent.fullName,
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                StatusPill(label: parent.status),
                const SizedBox(height: 12),
                Text('Email: ${parent.email}'),
                Text('Phone: ${parent.phone.isEmpty ? '—' : parent.phone}'),
                Text('Relationship: ${parent.relationship}'),
              ])),
          const SizedBox(height: 16),
          Text('Linked Students',
              style: Theme.of(context).textTheme.titleLarge),
          if (linked.isEmpty && parent.linkedStudents.isEmpty)
            const AppCard(child: Text('No linked students.')),
          for (final student in linked)
            AppCard(
                child: ListTile(
                    title: Text(student.fullName),
                    subtitle: Text('${student.rollNo} · ${student.program}'))),
          if (linked.isEmpty && parent.linkedStudents.isNotEmpty)
            AppCard(child: Text(parent.linkedStudents.join(', '))),
        ]));
  }
}
