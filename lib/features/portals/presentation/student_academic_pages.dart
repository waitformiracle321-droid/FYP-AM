import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/models/models.dart';
import '../../../core/network/uploaded_file_launcher.dart';
import '../../../core/network/upload_validation.dart';
import '../../../core/widgets/app_data_table.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/common_widgets.dart';
import 'portal_providers.dart';

class StudentRegistrationPage extends ConsumerWidget {
  const StudentRegistrationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(studentRegistrationCatalogProvider);
    return catalog.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (courses) => ListView(children: [
        if (courses.isEmpty)
          const EmptyState(message: 'No courses are open for registration.'),
        for (final course in courses)
          AppCard(
            child: LayoutBuilder(builder: (context, constraints) {
              final courseInfo = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${course['code']}  ${course['title']}',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                      '${course['department'] is Map ? course['department']['name'] : course['department'] ?? ''} · ${course['credits']} credits · ${course['semester']}'),
                  if (course['reason'] != null) ...[
                    const SizedBox(height: 6),
                    Text('${course['reason']}',
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error)),
                  ],
                ],
              );
              final action = course['enrolled'] == true
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const StatusPill(label: 'Enrolled'),
                        TextButton(
                          onPressed: () async {
                            try {
                              await ref
                                  .read(portalRepositoryProvider)
                                  .dropStudentCourse('${course['id']}');
                              ref.invalidate(
                                  studentRegistrationCatalogProvider);
                              ref.invalidate(studentPortalEnrollmentsProvider);
                              ref.invalidate(studentDashboardProvider);
                              if (context.mounted) {
                                AppToast.show(context,
                                    title: 'Course dropped',
                                    message: '${course['code']} removed.');
                              }
                            } catch (error) {
                              if (context.mounted) {
                                AppToast.show(context,
                                    title: 'Drop failed',
                                    message: '$error',
                                    error: true);
                              }
                            }
                          },
                          child: const Text('Drop'),
                        ),
                      ],
                    )
                  : ElevatedButton(
                      onPressed: course['canRegister'] == true
                          ? () async {
                              try {
                                await ref
                                    .read(portalRepositoryProvider)
                                    .registerStudentCourse('${course['id']}');
                                ref.invalidate(
                                    studentRegistrationCatalogProvider);
                                ref.invalidate(
                                    studentPortalEnrollmentsProvider);
                                ref.invalidate(studentDashboardProvider);
                                if (context.mounted) {
                                  AppToast.show(context,
                                      title: 'Registered',
                                      message:
                                          '${course['code']} added to your courses.');
                                }
                              } catch (error) {
                                if (context.mounted) {
                                  AppToast.show(context,
                                      title: 'Registration failed',
                                      message: '$error',
                                      error: true);
                                }
                              }
                            }
                          : null,
                      child: const Text('Register'),
                    );
              if (constraints.maxWidth < 560) {
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      courseInfo,
                      const SizedBox(height: 12),
                      Align(alignment: Alignment.centerRight, child: action)
                    ]);
              }
              return Row(children: [
                Expanded(child: courseInfo),
                const SizedBox(width: 16),
                action
              ]);
            }),
          ),
      ]),
    );
  }
}

class StudentTimetablePage extends ConsumerWidget {
  const StudentTimetablePage({super.key});

  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday'
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timetable = ref.watch(studentTimetableProvider);
    return timetable.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (items) => AppDataTable(
        columns: const ['Day', 'Time', 'Course', 'Room'],
        rows: [
          for (final item in items)
            [
              Text(item['dayOfWeek'] is int &&
                      item['dayOfWeek'] >= 1 &&
                      item['dayOfWeek'] <= 7
                  ? _days[item['dayOfWeek'] - 1]
                  : '—'),
              Text('${item['startTime']}–${item['endTime']}'),
              Text(
                  '${item['course'] is Map ? item['course']['code'] : ''} · ${item['course'] is Map ? item['course']['title'] : ''}'),
              Text('${item['room']}'),
            ],
        ],
        page: 1,
        totalPages: 1,
        totalEntries: items.length,
        emptyMessage: 'No timetable entries for your enrolled courses.',
      ),
    );
  }
}

class StudentAttendancePage extends ConsumerWidget {
  const StudentAttendancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendance = ref.watch(studentAttendanceProvider);
    return attendance.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (items) {
        final present =
            items.where((item) => item['status'] != 'Absent').length;
        final rate = items.isEmpty ? 0 : (present * 100 / items.length).round();
        final byCourse = <String, List<Map<String, dynamic>>>{};
        for (final item in items) {
          final course = item['course'] is Map
              ? Map<String, dynamic>.from(item['course'] as Map)
              : <String, dynamic>{};
          final key = '${course['id'] ?? item['courseId'] ?? ''}';
          if (key.isNotEmpty) (byCourse[key] ??= []).add(item);
        }
        return ListView(children: [
          AppCard(
              child: Row(children: [
            const Icon(Icons.fact_check_outlined),
            const SizedBox(width: 12),
            Expanded(child: Text('Attendance rate')),
            Text(
              '$rate%',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
            )
          ])),
          const SizedBox(height: 12),
          AppDataTable(
            columns: const ['Course', 'Attendance', 'Status'],
            rows: [
              for (final records in byCourse.values)
                () {
                  final course = records.first['course'];
                  final percentage = records.isEmpty
                      ? 0
                      : (records
                                  .where((item) => item['status'] != 'Absent')
                                  .length *
                              100 /
                              records.length)
                          .round();
                  return [
                    Text(course is Map
                        ? '${course['code']} · ${course['title']}'
                        : '—'),
                    Text('$percentage%'),
                    percentage < 75
                        ? const StatusPill(label: 'Below 75%')
                        : const StatusPill(label: 'On track'),
                  ];
                }(),
            ],
            page: 1,
            totalPages: 1,
            totalEntries: byCourse.length,
            emptyMessage: 'No per-course attendance summaries yet.',
          ),
          const SizedBox(height: 12),
          AppDataTable(
            columns: const ['Date', 'Course', 'Status'],
            rows: [
              for (final item in items)
                [
                  Text(item['date'] == null
                      ? '—'
                      : DateFormat('yyyy-MM-dd')
                          .format(DateTime.parse('${item['date']}').toLocal())),
                  Text(
                      '${item['course'] is Map ? item['course']['code'] : ''} · ${item['course'] is Map ? item['course']['title'] : ''}'),
                  StatusPill(label: '${item['status']}'),
                ]
            ],
            page: 1,
            totalPages: 1,
            totalEntries: items.length,
            emptyMessage: 'No attendance has been recorded yet.',
          ),
        ]);
      },
    );
  }
}

class StudentLmsPage extends ConsumerStatefulWidget {
  const StudentLmsPage({super.key});

  @override
  ConsumerState<StudentLmsPage> createState() => _StudentLmsPageState();
}

class _StudentLmsPageState extends ConsumerState<StudentLmsPage> {
  Future<void> _submit(Assignment assignment) async {
    final note = TextEditingController();
    final link = TextEditingController();
    PlatformFile? file;
    await showAppModal(
      context: context,
      title: 'Submit ${assignment.title}',
      primaryLabel: 'Submit Assignment',
      body: AppModalForm(
          controllers: [note, link],
          builder: (context, setModal) => Column(children: [
                AppTextField(
                    label: 'Submission note', controller: note, maxLines: 4),
                const SizedBox(height: 12),
                AppTextField(
                    label: 'External link (optional)',
                    controller: link,
                    hint: 'https://...'),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final result =
                        await FilePicker.platform.pickFiles(withData: true);
                    if (result != null && result.files.isNotEmpty) {
                      final selectedFile = result.files.first;
                      final validationError =
                          academicUploadValidationError(selectedFile);
                      if (validationError != null) {
                        AppToast.show(context,
                            title: 'Invalid upload',
                            message: validationError,
                            error: true);
                        return;
                      }
                      setModal(() => file = selectedFile);
                    }
                  },
                  icon: const Icon(Icons.attach_file),
                  label: Text(file?.name ?? 'Attach a file (optional)'),
                ),
              ])),
      onPrimary: (dialogContext) async {
        if (note.text.trim().isEmpty &&
            link.text.trim().isEmpty &&
            file == null) {
          AppToast.show(context,
              title: 'Submission required',
              message: 'Add a note, link, or file.',
              error: true);
          return;
        }
        try {
          await ref.read(portalRepositoryProvider).submitStudentAssignment(
                assignmentId: assignment.id,
                note: note.text.trim(),
                url: link.text.trim(),
                file: file,
              );
          ref.invalidate(studentPortalAssignmentsProvider);
          ref.invalidate(studentPortalSubmissionsProvider);
          ref.invalidate(studentDashboardProvider);
          closeAppModal(dialogContext);
          if (context.mounted) {
            AppToast.show(context,
                title: 'Assignment submitted', message: assignment.title);
          }
        } catch (error) {
          if (context.mounted) {
            AppToast.show(context,
                title: 'Submission failed', message: '$error', error: true);
          }
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final materials = ref.watch(studentMaterialsProvider);
    final assignments = ref.watch(studentPortalAssignmentsProvider);
    if (materials.isLoading || assignments.isLoading) {
      return const LoadingSkeleton();
    }
    if (materials.hasError) return ErrorBanner(message: '${materials.error}');
    if (assignments.hasError) {
      return ErrorBanner(message: '${assignments.error}');
    }
    final files = materials.valueOrNull ?? [];
    final tasks = assignments.valueOrNull ?? [];
    return ListView(children: [
      Text('Learning Materials', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      AppDataTable(
        columns: const ['Title', 'Type', 'Course', 'File'],
        rows: [
          for (final item in files)
            [
              Text('${item['title']}'),
              StatusPill(label: '${item['type']}'),
              Text('${item['course'] is Map ? item['course']['code'] : ''}'),
              IconButton(
                tooltip: 'Open material',
                onPressed: item['fileUrl'] == null
                    ? null
                    : () async {
                        final opened =
                            await openUploadedFile('${item['fileUrl']}');
                        if (!opened && context.mounted) {
                          AppToast.show(context,
                              title: 'File not available',
                              message:
                                  'This file could not be found on the server.',
                              error: true);
                        }
                      },
                icon: const Icon(Icons.download_outlined),
              ),
            ]
        ],
        page: 1,
        totalPages: 1,
        totalEntries: files.length,
        emptyMessage: 'No learning materials are available.',
      ),
      const SizedBox(height: 20),
      Text('Assignments', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      AppDataTable(
        columns: const [
          'Assignment',
          'Course',
          'Due',
          'Status',
          'Score',
          'Feedback',
          'Submission',
          'Attachment',
          'Action'
        ],
        rows: [
          for (final item in tasks)
            [
              Text(item.title),
              Text(item.course),
              Text(DateFormat('yyyy-MM-dd').format(item.deadline)),
              StatusPill(label: item.status),
              Text(
                  item.score == null ? '—' : '${item.score}/${item.maxPoints}'),
              Text(item.feedback?.isNotEmpty == true ? item.feedback! : '—'),
              IconButton(
                tooltip: 'Open submission',
                onPressed: item.submissionUrl == null
                    ? null
                    : () async {
                        final opened =
                            await openUploadedFile(item.submissionUrl);
                        if (!opened && context.mounted) {
                          AppToast.show(context,
                              title: 'File not available',
                              message:
                                  'This file could not be found on the server.',
                              error: true);
                        }
                      },
                icon: const Icon(Icons.download_outlined),
              ),
              IconButton(
                tooltip: 'Open assignment attachment',
                onPressed: item.attachmentUrl == null
                    ? null
                    : () async {
                        final opened =
                            await openUploadedFile(item.attachmentUrl);
                        if (!opened && context.mounted) {
                          AppToast.show(context,
                              title: 'File not available',
                              message:
                                  'This file could not be found on the server.',
                              error: true);
                        }
                      },
                icon: const Icon(Icons.attach_file),
              ),
              item.deadline.isAfter(DateTime.now())
                  ? OutlinedButton(
                      onPressed: () => _submit(item),
                      child: Text(item.status == 'Not Submitted'
                          ? 'Submit'
                          : 'Resubmit'))
                  : Text(
                      item.status == 'Not Submitted' ? 'Closed' : 'Submitted'),
            ]
        ],
        page: 1,
        totalPages: 1,
        totalEntries: tasks.length,
        emptyMessage: 'No assignments are available for your courses.',
      ),
    ]);
  }
}
