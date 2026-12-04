import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/models/models.dart';
import '../../../core/widgets/app_data_table.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/common_widgets.dart';
import 'academic_providers.dart';

String _formatDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

class SessionManagementPage extends ConsumerStatefulWidget {
  const SessionManagementPage({super.key});

  @override
  ConsumerState<SessionManagementPage> createState() =>
      _SessionManagementPageState();
}

class _SessionManagementPageState extends ConsumerState<SessionManagementPage> {
  int _page = 1;
  int _perPage = 10;

  Future<void> _openForm({AcademicSession? existing}) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final description =
        TextEditingController(text: existing?.description ?? '');
    String type = existing?.type ?? 'Semester';
    String status = existing?.status ?? 'Upcoming';
    DateTime start = DateTime.tryParse(existing?.startDate ?? '') ??
        DateTime(DateTime.now().year, 9, 1);
    DateTime end = DateTime.tryParse(existing?.endDate ?? '') ??
        DateTime(DateTime.now().year + 1, 1, 15);
    final startField = TextEditingController(text: _formatDate(start));
    final endField = TextEditingController(text: _formatDate(end));

    await showAppModal(
      context: context,
      title: existing == null ? 'Create Session' : 'Edit Session',
      primaryLabel: existing == null ? 'Create' : 'Save',
      body: AppModalForm(
        controllers: [name, description, startField, endField],
        builder: (context, setM) {
          return Column(
            children: [
              AppTextField(
                label: 'Session Name',
                controller: name,
                requiredField: true,
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Type',
                requiredField: true,
                value: type,
                items: const [
                  DropdownMenuItem(value: 'Semester', child: Text('Semester')),
                  DropdownMenuItem(value: 'Summer', child: Text('Summer')),
                  DropdownMenuItem(value: 'Annual', child: Text('Annual')),
                ],
                onChanged: (v) => setM(() => type = v ?? type),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Start Date',
                requiredField: true,
                readOnly: true,
                controller: startField,
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: start,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null) {
                    setM(() {
                      start = picked;
                      startField.text = _formatDate(picked);
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'End Date',
                requiredField: true,
                readOnly: true,
                controller: endField,
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: end,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null) {
                    setM(() {
                      end = picked;
                      endField.text = _formatDate(picked);
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Description',
                controller: description,
                maxLines: 4,
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Status',
                value: status,
                items: const [
                  DropdownMenuItem(value: 'Upcoming', child: Text('Upcoming')),
                  DropdownMenuItem(value: 'Active', child: Text('Active')),
                  DropdownMenuItem(
                      value: 'Completed', child: Text('Completed')),
                ],
                onChanged: (v) => setM(() => status = v ?? status),
              ),
            ],
          );
        },
      ),
      onPrimary: (dialogContext) async {
        if (name.text.trim().isEmpty || !end.isAfter(start)) {
          AppToast.show(context,
              title: 'Check session details',
              message: 'Enter a name and an end date after the start date.',
              error: true);
          return;
        }
        final session = AcademicSession(
          id: existing?.id ?? '',
          name: name.text.trim(),
          startDate: DateFormat('yyyy-MM-dd').format(start),
          endDate: DateFormat('yyyy-MM-dd').format(end),
          status: status,
          campus: existing?.campus ?? 'Main Campus',
          type: type,
          description: description.text.trim(),
        );
        try {
          if (existing == null) {
            await ref.read(sessionsListProvider.notifier).create(session);
          } else {
            await ref
                .read(sessionsListProvider.notifier)
                .updateSession(session);
          }
          closeAppModal(dialogContext);
          if (context.mounted) {
            AppToast.show(context,
                title: existing == null ? 'Session created' : 'Session updated',
                message: session.name);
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
    final async = ref.watch(sessionsListProvider);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Session Management',
          subtitle: 'Configure academic sessions and terms',
          action: ElevatedButton.icon(
            onPressed: () => _openForm(),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Create Session'),
          ),
        ),
        async.when(
          loading: () => const LoadingSkeleton(),
          error: (e, _) => ErrorBanner(message: '$e'),
          data: (items) {
            final pages = items.isEmpty ? 1 : (items.length / _perPage).ceil();
            final page = _page.clamp(1, pages);
            final start = (page - 1) * _perPage;
            final pageItems = items.isEmpty
                ? <AcademicSession>[]
                : items.sublist(
                    start,
                    (start + _perPage).clamp(0, items.length),
                  );
            return AppDataTable(
              columns: const [
                'Session Name',
                'Start Date',
                'End Date',
                'Type',
                'Status',
                'Actions',
              ],
              emptyMessage: 'No sessions found.',
              showPerPage: true,
              perPage: _perPage,
              onPerPageChanged: (n) => setState(() {
                _perPage = n;
                _page = 1;
              }),
              rows: [
                for (final s in pageItems)
                  [
                    TextButton(
                      onPressed: () => _viewSession(s),
                      child: Text(s.name,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    Text(s.startDate),
                    Text(s.endDate),
                    StatusPill(label: s.type),
                    StatusPill(label: s.status),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        if (s.status != 'Active')
                          TextButton(
                            onPressed: () => _setActive(s),
                            child: const Text('Set as Active'),
                          ),
                        IconButton(
                          tooltip: 'Edit',
                          onPressed: () => _openForm(existing: s),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          onPressed: () => _confirmDelete(s),
                          icon: const Icon(Icons.delete_outline, size: 18),
                        ),
                      ],
                    ),
                  ],
              ],
              page: page,
              totalPages: pages,
              totalEntries: items.length,
              onPrevious: () => setState(() => _page = page - 1),
              onNext: () => setState(() => _page = page + 1),
            );
          },
        ),
      ],
    );
  }

  void _viewSession(AcademicSession session) {
    showAppModal(
      context: context,
      title: session.name,
      primaryLabel: 'Close',
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Type: ${session.type}'),
        Text('Status: ${session.status}'),
        Text('Dates: ${session.startDate} to ${session.endDate}'),
        if (session.campus.isNotEmpty) Text('Campus: ${session.campus}'),
        const SizedBox(height: 8),
        Text(session.description.isEmpty
            ? 'No description provided.'
            : session.description),
      ]),
      onPrimary: (dialogContext) => closeAppModal(dialogContext),
    );
  }

  Future<void> _setActive(AcademicSession session) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Set active session?'),
              content:
                  Text('Make ${session.name} the active academic session?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Set Active'))
              ],
            ));
    if (confirmed != true) return;
    try {
      await ref.read(sessionsListProvider.notifier).setActive(session.id);
      if (mounted) {
        AppToast.show(context,
            title: 'Active session changed', message: session.name);
      }
    } catch (error) {
      if (mounted) {
        AppToast.show(context,
            title: 'Update failed', message: '$error', error: true);
      }
    }
  }

  Future<void> _confirmDelete(AcademicSession session) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Delete session?'),
              content: Text('Delete ${session.name}? This cannot be undone.'),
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
      await ref.read(sessionsListProvider.notifier).remove(session.id);
    } catch (e) {
      if (mounted) {
        AppToast.show(context,
            title: 'Delete failed', message: '$e', error: true);
      }
    }
  }
}
