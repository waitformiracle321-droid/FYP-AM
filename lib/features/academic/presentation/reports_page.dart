import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/models/models.dart';
import '../../../core/network/csv_exporter.dart';
import '../../../core/widgets/app_data_table.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/common_widgets.dart';
import 'academic_providers.dart';

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  String? _selectedReport;
  String _department = 'All Departments';
  String _program = 'All Programs';
  String _semester = 'All Semesters';
  DateTime _start = DateTime(2026, 9, 1);
  DateTime _end = DateTime(2027, 1, 15);
  bool _generating = false;
  ReportTable? _result;
  int _page = 1;
  int _perPage = 10;

  static const _reports = [
    (
      'Course Enrollment Summary',
      'Review enrollment counts across the course catalog.',
      Icons.groups_outlined
    ),
    (
      'Curriculum Completion',
      'Track student progress through program curricula.',
      Icons.fact_check_outlined
    ),
    (
      'Assignment Performance',
      'Compare assignment outcomes and pending grades.',
      Icons.assignment_outlined
    ),
    (
      'Grade Distribution',
      'Inspect academic grade patterns by course.',
      Icons.bar_chart_outlined
    ),
    (
      'Faculty Workload',
      'Review assigned teaching loads by department.',
      Icons.badge_outlined
    ),
    (
      'Prerequisite Compliance',
      'Check course dependency readiness across enrollments.',
      Icons.account_tree_outlined
    ),
  ];

  Future<void> _generate(String type) async {
    setState(() {
      _selectedReport = type;
      _generating = true;
      _page = 1;
    });
    try {
      final table = await ref.read(academicRepositoryProvider).generateReport(
            type: type,
            department: _department,
            program: _program,
            semester: _semester,
            startDate: DateFormat('yyyy-MM-dd').format(_start),
            endDate: DateFormat('yyyy-MM-dd').format(_end),
          );
      if (!mounted) return;
      setState(() {
        _result = table;
        _generating = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _generating = false);
      AppToast.show(context,
          title: 'Report failed', message: '$e', error: true);
    }
  }

  Future<void> _pickDate({required bool start}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: start ? _start : _end,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    final candidateStart = start ? picked : _start;
    final candidateEnd = start ? _end : picked;
    if (candidateStart.isAfter(candidateEnd)) {
      AppToast.show(
        context,
        title: 'Invalid date range',
        message: 'The start date must be on or before the end date.',
        error: true,
      );
      return;
    }
    setState(() {
      if (start) {
        _start = picked;
      } else {
        _end = picked;
      }
    });
    if (_selectedReport != null) _generate(_selectedReport!);
  }

  Future<void> _exportCsv() async {
    final table = _result;
    if (table == null || table.rows.isEmpty) return;
    final csv = [
      table.columns.join(','),
      for (final row in table.rows)
        row.map((c) => '"${c.replaceAll('"', '""')}"').join(','),
    ].join('\n');
    try {
      final filename =
          '${table.title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}.csv';
      final saved = await saveCsv(filename, csv);
      if (saved && mounted) {
        AppToast.show(context, title: 'Report exported', message: filename);
      }
    } catch (error) {
      if (mounted) {
        AppToast.show(context,
            title: 'Export failed', message: '$error', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final departments = ref.watch(departmentsProvider).valueOrNull ?? [];
    final courses = ref.watch(coursesProvider).valueOrNull ?? [];
    final sessions = ref.watch(sessionsListProvider).valueOrNull ?? [];
    final programs = {
      'All Programs',
      ...courses.map((c) => c.program).where((p) => p.isNotEmpty),
    }.toList();

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const PageHeader(
          title: 'Reports',
          subtitle: 'Generate and export academic reports',
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 1000
                ? 3
                : constraints.maxWidth >= 620
                    ? 2
                    : 1;
            final width = cols == 1
                ? constraints.maxWidth
                : (constraints.maxWidth - (12 * (cols - 1))) / cols;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final report in _reports)
                  SizedBox(
                    width: width,
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(report.$3,
                              color: Theme.of(context).colorScheme.primary),
                          const SizedBox(height: 10),
                          Text(report.$1,
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 4),
                          Text(
                            report.$2,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerRight,
                            child: ElevatedButton(
                              onPressed: () => _generate(report.$1),
                              child: const Text('Generate'),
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
        if (_selectedReport == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: EmptyState(
                message: 'Choose a report type to generate results.'),
          ),
        if (_selectedReport != null) ...[
          const SizedBox(height: 20),
          Text(_selectedReport!, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          FilterBar(
            filters: [
              AppTextField(
                label: 'From',
                readOnly: true,
                controller: TextEditingController(
                  text: DateFormat('yyyy-MM-dd').format(_start),
                ),
                onTap: () => _pickDate(start: true),
              ),
              AppTextField(
                label: 'To',
                readOnly: true,
                controller: TextEditingController(
                  text: DateFormat('yyyy-MM-dd').format(_end),
                ),
                onTap: () => _pickDate(start: false),
              ),
              FilterDropdown(
                label: 'Department',
                value: _department,
                items: [
                  'All Departments',
                  ...departments.map((d) => d.name),
                ],
                onChanged: (v) {
                  setState(() => _department = v);
                  _generate(_selectedReport!);
                },
              ),
              FilterDropdown(
                label: 'Program',
                value: programs.contains(_program) ? _program : programs.first,
                items: programs,
                onChanged: (v) {
                  setState(() => _program = v);
                  _generate(_selectedReport!);
                },
              ),
              FilterDropdown(
                label: 'Semester',
                value: _semester,
                items: [
                  'All Semesters',
                  ...sessions.map((s) => s.name),
                ],
                onChanged: (v) {
                  setState(() => _semester = v);
                  _generate(_selectedReport!);
                },
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: _result == null || _result!.rows.isEmpty
                    ? null
                    : _exportCsv,
                icon: const Icon(Icons.table_view_outlined, size: 18),
                label: const Text('Export as CSV'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_generating)
            const LoadingSkeleton()
          else if (_result == null)
            const EmptyState(message: 'No report results yet.')
          else
            Builder(
              builder: (context) {
                final rows = _result!.rows;
                final pages =
                    rows.isEmpty ? 1 : (rows.length / _perPage).ceil();
                final page = _page.clamp(1, pages);
                final start = (page - 1) * _perPage;
                final pageRows = rows.isEmpty
                    ? const <List<String>>[]
                    : rows.sublist(
                        start,
                        (start + _perPage).clamp(0, rows.length),
                      );
                return AppDataTable(
                  columns: _result!.columns,
                  emptyMessage: 'No rows match the current filters.',
                  showPerPage: true,
                  perPage: _perPage,
                  onPerPageChanged: (n) => setState(() {
                    _perPage = n;
                    _page = 1;
                  }),
                  rows: [
                    for (final row in pageRows)
                      [
                        for (final cell in row)
                          Text(cell, overflow: TextOverflow.ellipsis),
                      ],
                  ],
                  page: page,
                  totalPages: pages,
                  totalEntries: rows.length,
                  onPrevious: () => setState(() => _page = page - 1),
                  onNext: () => setState(() => _page = page + 1),
                );
              },
            ),
        ],
      ],
    );
  }
}
