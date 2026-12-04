import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/models.dart';
import '../../../core/widgets/common_widgets.dart';
import 'academic_providers.dart';

class ActiveSessionInfoPage extends ConsumerWidget {
  const ActiveSessionInfoPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(sessionsListProvider);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const PageHeader(
          title: 'Active Session Info',
          subtitle: 'Currently running academic term.',
        ),
        async.when(
          loading: () => const LoadingSkeleton(),
          error: (e, _) => ErrorBanner(message: '$e'),
          data: (items) {
            if (items.isEmpty) {
              return const AppCard(
                child: EmptyState(message: 'No academic sessions configured.'),
              );
            }
            final active = items.where((s) => s.status == 'Active').firstOrNull;
            final previewId = ref.watch(previewSessionIdProvider);
            final preview = items.where((s) => s.id == previewId).firstOrNull ??
                active ??
                items.first;
            final readOnlyPreview = active == null || preview.id != active.id;
            return _SessionBody(
              items: items,
              preview: preview,
              readOnlyPreview: readOnlyPreview,
            );
          },
        ),
      ],
    );
  }
}

class _SessionBody extends ConsumerWidget {
  const _SessionBody({
    required this.items,
    required this.preview,
    required this.readOnlyPreview,
  });

  final List<AcademicSession> items;
  final AcademicSession preview;
  final bool readOnlyPreview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enrolled = ref
            .watch(studentEnrollmentsListProvider)
            .valueOrNull
            ?.where((student) => student.status == 'Active')
            .length ??
        0;
    final courses = ref.watch(coursesProvider).valueOrNull ?? [];
    final faculty =
        ref.watch(teacherEnrollmentsListProvider).valueOrNull?.length ?? 0;
    final pending = ref
            .watch(submissionsProvider)
            .valueOrNull
            ?.where((s) => s.status != 'Graded')
            .length ??
        0;

    final start = DateTime.tryParse(preview.startDate);
    final end = DateTime.tryParse(preview.endDate);
    final now = DateTime.now();
    var week = 1;
    var totalWeeks = 1;
    var progress = 0.0;
    if (start != null && end != null && end.isAfter(start)) {
      totalWeeks = (end.difference(start).inDays / 7).ceil().clamp(1, 52);
      week =
          ((now.difference(start).inDays / 7).floor() + 1).clamp(1, totalWeeks);
      progress = (week / totalWeeks).clamp(0.0, 1.0);
    }

    final stats = [
      _Stat('Total Enrolled Students', '$enrolled', Icons.groups_outlined),
      _Stat(
        'Total Active Courses',
        '${courses.where((c) => c.status == 'Active').length}',
        Icons.menu_book_outlined,
      ),
      _Stat('Total Faculty Assigned', '$faculty', Icons.badge_outlined),
      _Stat(
        'Pending Grade Submissions',
        '$pending',
        Icons.assignment_late_outlined,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      preview.name,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  StatusPill(
                    label: readOnlyPreview ? 'Preview' : preview.status,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${preview.startDate} to ${preview.endDate}'
                '${preview.campus.isEmpty ? '' : ' · ${preview.campus}'}',
              ),
              if (preview.description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(preview.description),
              ],
              const SizedBox(height: 16),
              LinearProgressIndicator(value: progress),
              const SizedBox(height: 6),
              Text('Week $week of $totalWeeks'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 900
                ? 4
                : constraints.maxWidth >= 600
                    ? 2
                    : 1;
            final width = cols == 1
                ? constraints.maxWidth
                : (constraints.maxWidth - (12 * (cols - 1))) / cols;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final stat in stats)
                  SizedBox(
                    width: width,
                    child: AppCard(
                      child: Row(
                        children: [
                          Icon(
                            stat.icon,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  stat.label,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                Text(
                                  stat.value,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        AppDropdown<String>(
          label: 'Switch Session',
          value: preview.id,
          items: [
            for (final session in items)
              DropdownMenuItem(
                value: session.id,
                child: Text(
                  '${session.name} (${session.status})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (id) =>
              ref.read(previewSessionIdProvider.notifier).state = id,
        ),
        if (readOnlyPreview)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Read-only preview of a session that is not currently active.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}

class _Stat {
  const _Stat(this.label, this.value, this.icon);
  final String label;
  final String value;
  final IconData icon;
}
