import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/presentation/auth_controller.dart';
import 'academic_providers.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  static const _stats = <(String, String, IconData)>[
    ('Departments', 'departments', Icons.account_tree_outlined),
    ('Programs', 'programs', Icons.school_outlined),
    ('Courses', 'courses', Icons.menu_book_outlined),
    ('Curriculums', 'curriculums', Icons.schema_outlined),
    ('Versions', 'versions', Icons.layers_outlined),
    ('Materials', 'materials', Icons.folder_open_outlined),
    ('Assignments', 'assignments', Icons.assignment_outlined),
  ];

  static const _charts = <String>[
    'Courses by Department',
    'Programs by Department',
    'Courses by Category',
    'Courses by Program',
    'Courses by Semester',
    'Enrollment Trends',
    'Assignments by Status',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final firstName = user?.fullName.trim().split(RegExp(r'\s+')).first;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good Morning'
        : hour < 17
            ? 'Good Afternoon'
            : 'Good Evening';
    final dashboard = ref.watch(academicDashboardProvider);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        AppCard(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$greeting, ${firstName == null || firstName.isEmpty ? 'Administrator' : firstName} 👋',
                      style:
                          Theme.of(context).textTheme.headlineMedium?.copyWith(
                                color: context.tokens.heading,
                              ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Academic management overview',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
              Icon(Icons.school_outlined,
                  size: 52, color: Theme.of(context).colorScheme.primary),
            ],
          ),
        ),
        const SizedBox(height: 16),
        dashboard.when(
          loading: () => _dashboardStatus(context, loading: true),
          error: (error, _) => _dashboardStatus(context, error: '$error'),
          data: (data) => _DashboardDataView(data: data),
        ),
      ],
    );
  }

  Widget _dashboardStatus(BuildContext context,
      {bool loading = false, String? error}) {
    return Column(
      children: [
        _statWrap(
          context,
          [
            for (final (label, _, icon) in _stats)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(height: 12),
                    Text(label, style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 10),
                    if (loading)
                      const LinearProgressIndicator()
                    else
                      ErrorBanner(message: error!),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _responsiveWrap(
          context,
          [
            for (final title in _charts)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    if (loading)
                      const LinearProgressIndicator()
                    else
                      ErrorBanner(message: error!),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('System Activity',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              if (loading)
                const LinearProgressIndicator()
              else
                ErrorBanner(message: error!),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const _QuickActionsCard(),
      ],
    );
  }

  Widget _responsiveWrap(BuildContext context, List<Widget> children) =>
      LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 1200
              ? 4
              : constraints.maxWidth >= 760
                  ? 2
                  : 1;
          final width = columns == 1
              ? constraints.maxWidth
              : (constraints.maxWidth - 12 * (columns - 1)) / columns;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final child in children)
                SizedBox(width: width, child: child),
            ],
          );
        },
      );
}

Widget _statWrap(BuildContext context, List<Widget> children) => LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1200
            ? 7
            : constraints.maxWidth >= 800
                ? 4
                : constraints.maxWidth >= 600
                    ? 3
                    : 2;
        final width = (constraints.maxWidth - 12 * (columns - 1)) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );

class _DashboardDataView extends StatelessWidget {
  const _DashboardDataView({required this.data});
  final Map<String, dynamic> data;

  Map<String, dynamic> get _counts =>
      data['counts'] is Map ? Map<String, dynamic>.from(data['counts']) : {};

  List<Map<String, dynamic>> _items(String key) {
    final value = data[key];
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  List<Map<String, dynamic>> _assignmentStatuses() {
    final statuses = _items('assignmentsByStatus');
    return [
      for (final name in const [
        'Draft',
        'Published',
        'Graded',
        'Late',
        'Hidden'
      ])
        {
          'name': name,
          'count': statuses
              .where((item) => item['name'] == name)
              .fold<int>(0, (total, item) => total + _number(item['count'])),
        },
    ];
  }

  @override
  Widget build(BuildContext context) {
    final counts = _counts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _statWrap(
          context,
          [
            for (final (label, key, icon) in DashboardPage._stats)
              AppCard(
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .primary
                          .withValues(alpha: 0.12),
                      child: Icon(icon,
                          color: Theme.of(context).colorScheme.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label,
                              style: Theme.of(context).textTheme.bodySmall),
                          Text(
                            _number(counts[key]) == 0
                                ? 'No data yet'
                                : '${counts[key] ?? 0}',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1100 ? 2 : 1;
            final width = columns == 1
                ? constraints.maxWidth
                : (constraints.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: width,
                  child: _BarChartCard(
                    title: 'Courses by Department',
                    items: _items('coursesByDepartment'),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _DonutChartCard(
                    title: 'Programs by Department',
                    items: _items('programsByDepartment'),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _DonutChartCard(
                    title: 'Courses by Category',
                    items: _items('coursesByCategory'),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _BarChartCard(
                    title: 'Courses by Program',
                    items: _items('coursesByProgram'),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _BarChartCard(
                    title: 'Courses by Semester',
                    items: _items('coursesBySemester'),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _EnrollmentTrendCard(
                    items: _items('enrollmentTrends'),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _BarChartCard(
                    title: 'Assignments by Status',
                    items: _assignmentStatuses(),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        _ActivityCard(items: _items('recentActivity')),
        const SizedBox(height: 16),
        const _QuickActionsCard(),
      ],
    );
  }
}

class _BarChartCard extends StatelessWidget {
  const _BarChartCard({required this.title, required this.items});
  final String title;
  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) {
    final maximum = items.fold<int>(
      0,
      (value, item) {
        final count = _number(item['count']);
        return value > count ? value : count;
      },
    );
    final scaleMaximum = maximum == 0 ? 1 : maximum;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          if ((items.isEmpty || maximum == 0) &&
              title != 'Assignments by Status')
            const EmptyState(message: 'No data yet.')
          else
            for (final item in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(
                        '${item['name'] ?? 'Unassigned'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: _number(item['count']) / scaleMaximum,
                          minHeight: 12,
                          backgroundColor:
                              Theme.of(context).colorScheme.surfaceContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 28,
                      child: Text('${item['count'] ?? 0}',
                          textAlign: TextAlign.end),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _DonutChartCard extends StatelessWidget {
  const _DonutChartCard({required this.title, required this.items});
  final String title;
  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) {
    final values = items.map((item) => _number(item['count'])).toList();
    final total = values.fold<int>(0, (a, b) => a + b);
    final colors = _chartColors();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          if (total == 0)
            const EmptyState(message: 'No data yet.')
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final legend = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var index = 0; index < items.length; index++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: colors[index % colors.length],
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                '${items[index]['name'] ?? 'Other'}',
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            Text('${items[index]['count'] ?? 0}'),
                          ],
                        ),
                      ),
                  ],
                );
                final chart = SizedBox(
                  width: 150,
                  height: 150,
                  child: CustomPaint(
                    painter: _DonutPainter(values: values, colors: colors),
                    child: Center(
                      child: Text('$total',
                          style: Theme.of(context).textTheme.titleLarge),
                    ),
                  ),
                );
                if (constraints.maxWidth < 340) {
                  return Column(
                    children: [
                      chart,
                      const SizedBox(height: 10),
                      legend,
                    ],
                  );
                }
                return Row(
                  children: [
                    chart,
                    const SizedBox(width: 14),
                    Expanded(child: legend),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _EnrollmentTrendCard extends StatelessWidget {
  const _EnrollmentTrendCard({required this.items});
  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) {
    final values = items.map((item) => _number(item['count'])).toList();
    final maximum = values.fold<int>(0, (a, b) => a > b ? a : b);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Enrollment Trends',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          if (items.isEmpty || maximum == 0)
            const EmptyState(message: 'No data yet.')
          else ...[
            SizedBox(
              height: 150,
              width: double.infinity,
              child: CustomPaint(
                painter: _TrendPainter(
                  values: values,
                  lineColor: Theme.of(context).colorScheme.primary,
                  fillColor: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.16),
                  gridColor: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final item in items)
                  Expanded(
                    child: Text(
                      '${item['month'] ?? ''}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.items});
  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('System Activity',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            if (items.isEmpty)
              const EmptyState(message: 'No data yet.')
            else
              for (final item in items)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(_activityIcon('${item['type']}')),
                  title: Text('${item['title'] ?? 'Academic activity'}'),
                  subtitle: Text(
                    '${item['meta'] ?? ''} · ${_relativeTime(item['at'])}',
                  ),
                ),
          ],
        ),
      );
}

class _QuickActionsCard extends StatelessWidget {
  const _QuickActionsCard();

  static const _actions = <(String, IconData, String)>[
    ('Academic Structure', Icons.account_tree_outlined, '/academic/structure'),
    ('Course Catalog', Icons.menu_book_outlined, '/academic/courses'),
    ('Curriculum', Icons.schema_outlined, '/academic/curriculum'),
    ('Reports', Icons.bar_chart_outlined, '/academic/reports'),
  ];

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Admin Quick Actions',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = (constraints.maxWidth - 8) / 2;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (label, icon, route) in _actions)
                      SizedBox(
                        width: width,
                        child: OutlinedButton.icon(
                          onPressed: () => context.go(route),
                          icon: Icon(icon, size: 18),
                          label: Text(label, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      );
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({required this.values, required this.colors});
  final List<int> values;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<int>(0, (a, b) => a + b);
    if (total == 0) return;
    final rect = Offset.zero & size;
    var start = -math.pi / 2;
    for (var index = 0; index < values.length; index++) {
      final sweep = 2 * math.pi * values[index] / total;
      canvas.drawArc(
        rect.deflate(5),
        start,
        sweep,
        false,
        Paint()
          ..color = colors[index % colors.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 22
          ..strokeCap = StrokeCap.butt,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.colors != colors;
}

class _TrendPainter extends CustomPainter {
  const _TrendPainter({
    required this.values,
    required this.lineColor,
    required this.fillColor,
    required this.gridColor,
  });
  final List<int> values;
  final Color lineColor;
  final Color fillColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const padding = 8.0;
    final chart = Rect.fromLTWH(
        padding, padding, size.width - padding * 2, size.height - padding * 2);
    final maximum = values.fold<int>(0, (a, b) => a > b ? a : b).toDouble();
    if (maximum <= 0) return;
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var row = 0; row < 4; row++) {
      final y = chart.top + chart.height * row / 3;
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), grid);
    }
    final points = <Offset>[
      for (var index = 0; index < values.length; index++)
        Offset(
          values.length == 1
              ? chart.center.dx
              : chart.left + chart.width * index / (values.length - 1),
          chart.bottom - chart.height * values[index] / maximum,
        ),
    ];
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      line.lineTo(point.dx, point.dy);
    }
    final area = Path.from(line)
      ..lineTo(points.last.dx, chart.bottom)
      ..lineTo(points.first.dx, chart.bottom)
      ..close();
    canvas.drawPath(area, Paint()..color = fillColor);
    canvas.drawPath(
      line,
      Paint()
        ..color = lineColor
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    for (final point in points) {
      canvas.drawCircle(point, 3.5, Paint()..color = lineColor);
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.fillColor != fillColor ||
      oldDelegate.gridColor != gridColor;
}

List<Color> _chartColors() => [
      Colors.blue,
      Colors.green,
      Colors.purple,
      Colors.yellow.shade800,
      Colors.red,
    ];

int _number(dynamic value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

IconData _activityIcon(String type) => switch (type) {
      'enrollment' => Icons.how_to_reg_outlined,
      'assignment' => Icons.assignment_outlined,
      'student' => Icons.person_add_alt_outlined,
      'course' => Icons.menu_book_outlined,
      _ => Icons.history_outlined,
    };

String _relativeTime(dynamic value) {
  final time = DateTime.tryParse('$value')?.toLocal();
  if (time == null) return 'recently';
  final difference = DateTime.now().difference(time);
  if (difference.isNegative || difference.inMinutes < 1) return 'just now';
  if (difference.inMinutes < 60) {
    final minutes = difference.inMinutes;
    return '$minutes ${minutes == 1 ? 'minute' : 'minutes'} ago';
  }
  if (difference.inHours < 24) {
    final hours = difference.inHours;
    return '$hours ${hours == 1 ? 'hour' : 'hours'} ago';
  }
  if (difference.inDays < 30) {
    final days = difference.inDays;
    return '$days ${days == 1 ? 'day' : 'days'} ago';
  }
  final months = (difference.inDays / 30).floor();
  return '$months ${months == 1 ? 'month' : 'months'} ago';
}
