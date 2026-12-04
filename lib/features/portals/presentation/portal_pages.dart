import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/theme/theme_controller.dart';
import '../../../core/models/models.dart';
import '../../../core/network/uploaded_file_launcher.dart';
import '../../../core/widgets/app_data_table.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/presentation/auth_controller.dart';
import 'portal_providers.dart';

class PortalShell extends ConsumerWidget {
  const PortalShell({super.key, required this.child, required this.role});
  final Widget child;
  final String role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final items = _portalItems(role);
    final compact = MediaQuery.sizeOf(context).width < 900;
    final location = GoRouterState.of(context).matchedLocation;
    final pageTitle = _portalPageTitle(role, location);

    Widget navigation() => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 14, 18),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.school_outlined,
                      color: Theme.of(context).colorScheme.onPrimary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$role Portal',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: context.tokens.heading,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        Text(
                          'TECHRIVE ACADEMIC',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: context.tokens.sidebarMuted,
                                    fontSize: 10,
                                    letterSpacing: 1,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Divider(
                height: 1, color: Theme.of(context).colorScheme.outlineVariant),
            Expanded(
              child: ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                children: [
                  for (final item in items)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Builder(
                        builder: (itemContext) {
                          final selected = location == item.route ||
                              location.startsWith('${item.route}/');
                          return ListTile(
                            selected: selected,
                            selectedTileColor:
                                context.tokens.sidebarActiveBackground,
                            selectedColor:
                                context.tokens.sidebarActiveForeground,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            minLeadingWidth: 22,
                            leading: Icon(item.icon, size: 20),
                            title: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                            onTap: () {
                              if (compact) Navigator.of(itemContext).pop();
                              GoRouter.of(itemContext).go(item.route);
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            Divider(
                height: 1, color: Theme.of(context).colorScheme.outlineVariant),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
              child: ListTile(
                leading: Icon(Icons.logout, color: context.tokens.danger),
                title: Text(
                  'Sign Out',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.tokens.danger,
                        fontSize: 13,
                      ),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                onTap: () async {
                  try {
                    await ref.read(authControllerProvider.notifier).logout();
                    if (context.mounted) context.go('/login');
                  } catch (error) {
                    if (context.mounted) {
                      AppToast.show(
                        context,
                        title: 'Sign out failed',
                        message: '$error',
                        error: true,
                      );
                    }
                  }
                },
              ),
            ),
          ],
        );
    return Scaffold(
      drawer: compact ? Drawer(child: SafeArea(child: navigation())) : null,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: _PortalTopBar(
          role: role,
          userName: user?.fullName ?? role,
          userRole: user?.role ?? role,
          compact: compact,
        ),
      ),
      body: Row(
        children: [
          if (!compact)
            SizedBox(
              width: 260,
              child: Material(
                color: context.tokens.sidebarBackground,
                child: SafeArea(child: navigation()),
              ),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    pageTitle,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: context.tokens.heading,
                          fontSize: 22,
                        ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(child: child),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'portal-theme-toggle-$role',
        tooltip: Theme.of(context).brightness == Brightness.dark
            ? 'Switch to light theme'
            : 'Switch to dark theme',
        onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
        child: Icon(
          Theme.of(context).brightness == Brightness.dark
              ? Icons.light_mode_outlined
              : Icons.dark_mode_outlined,
        ),
      ),
    );
  }

  List<_PortalNavItem> _portalItems(String role) {
    if (role == 'Teacher') {
      return const [
        _PortalNavItem(
            'Dashboard', Icons.dashboard_outlined, '/teacher/dashboard'),
        _PortalNavItem(
            'My Courses', Icons.menu_book_outlined, '/teacher/courses'),
        _PortalNavItem(
            'Timetable', Icons.calendar_month_outlined, '/teacher/timetable'),
        _PortalNavItem('My Assignments', Icons.assignment_outlined,
            '/teacher/assignments'),
        _PortalNavItem(
            'Grade Submissions', Icons.grade_outlined, '/teacher/grades'),
        _PortalNavItem(
            'Classroom Tools', Icons.fact_check_outlined, '/teacher/classroom'),
        _PortalNavItem(
            'My Students', Icons.groups_outlined, '/teacher/students'),
        _PortalNavItem('My Profile', Icons.person_outline, '/teacher/profile'),
      ];
    }
    if (role == 'Student') {
      return const [
        _PortalNavItem(
            'Dashboard', Icons.dashboard_outlined, '/student/dashboard'),
        _PortalNavItem(
            'My Courses', Icons.menu_book_outlined, '/student/courses'),
        _PortalNavItem('Course Registration', Icons.add_circle_outline,
            '/student/registration'),
        _PortalNavItem(
            'Timetable', Icons.calendar_month_outlined, '/student/timetable'),
        _PortalNavItem(
            'Attendance', Icons.fact_check_outlined, '/student/attendance'),
        _PortalNavItem('My Assignments', Icons.assignment_outlined,
            '/student/assignments'),
        _PortalNavItem('My Grades', Icons.grade_outlined, '/student/grades'),
        _PortalNavItem('My Profile', Icons.person_outline, '/student/profile'),
      ];
    }
    return const [
      _PortalNavItem(
          'Dashboard', Icons.dashboard_outlined, '/parent/dashboard'),
      _PortalNavItem(
          'Academic Summary', Icons.school_outlined, '/parent/summary'),
      _PortalNavItem('Child Grades', Icons.grade_outlined, '/parent/grades'),
      _PortalNavItem('Child Timetable', Icons.calendar_month_outlined,
          '/parent/timetable'),
      _PortalNavItem('My Profile', Icons.person_outline, '/parent/profile'),
    ];
  }
}

String _portalPageTitle(String role, String location) {
  if (location.contains('/profile')) return 'My Profile';
  if (role == 'Teacher') {
    if (location.contains('/courses/') && location.endsWith('/students')) {
      return 'Course Roster';
    }
    if (location.endsWith('/courses')) return 'My Courses';
    if (location.endsWith('/timetable')) return 'Timetable';
    if (location.endsWith('/assignments')) return 'My Assignments';
    if (location.endsWith('/grades')) return 'Grade Submissions';
    if (location.endsWith('/classroom')) return 'Classroom Tools';
    if (location.endsWith('/students')) return 'My Students';
    return 'Dashboard Overview';
  }
  if (role == 'Student') {
    if (location.endsWith('/courses')) return 'My Courses';
    if (location.endsWith('/registration')) return 'Course Registration';
    if (location.endsWith('/timetable')) return 'Timetable';
    if (location.endsWith('/attendance')) return 'Attendance';
    if (location.endsWith('/assignments')) {
      return 'Assignments & Learning Materials';
    }
    if (location.endsWith('/grades')) return 'Exams & Results';
    return 'Dashboard Overview';
  }
  if (location.endsWith('/summary') || location.contains('/summary')) {
    return 'Student Info';
  }
  if (location.endsWith('/grades') || location.contains('/grades')) {
    return 'Results';
  }
  if (location.endsWith('/timetable') || location.contains('/timetable')) {
    return 'Child Timetable';
  }
  return 'Dashboard Overview';
}

class _PortalTopBar extends StatefulWidget {
  const _PortalTopBar({
    required this.role,
    required this.userName,
    required this.userRole,
    required this.compact,
  });

  final String role;
  final String userName;
  final String userRole;
  final bool compact;

  @override
  State<_PortalTopBar> createState() => _PortalTopBarState();
}

class _PortalTopBarState extends State<_PortalTopBar> {
  late DateTime _now;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    return Material(
      color: tokens.sidebarBackground,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: scheme.outlineVariant),
          ),
        ),
        child: Row(
          children: [
            if (widget.compact)
              Builder(
                builder: (context) => IconButton(
                  tooltip: 'Open navigation',
                  onPressed: () => Scaffold.of(context).openDrawer(),
                  icon: const Icon(Icons.menu),
                ),
              ),
            Expanded(
              flex: 2,
              child: Text.rich(
                TextSpan(
                  text: 'Home  ›  ',
                  style: Theme.of(context).textTheme.bodySmall,
                  children: [
                    TextSpan(
                      text: '${widget.role} Portal',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: tokens.heading,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (!widget.compact)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  DateFormat('h:mm:ss a').format(_now),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            CircleAvatar(
              radius: 16,
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              child: Text(
                widget.userName.isEmpty
                    ? widget.role.characters.first
                    : widget.userName.characters.first.toUpperCase(),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (!widget.compact) ...[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      widget.userRole,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PortalNavItem {
  const _PortalNavItem(this.label, this.icon, this.route);
  final String label;
  final IconData icon;
  final String route;
}

class _PortalStat extends StatelessWidget {
  const _PortalStat(
      {required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 220,
        child: AppCard(
          child: Row(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text(value,
                        style: Theme.of(context).textTheme.headlineMedium),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class TeacherPortalProfilePage extends ConsumerStatefulWidget {
  const TeacherPortalProfilePage({super.key});

  @override
  ConsumerState<TeacherPortalProfilePage> createState() =>
      _TeacherPortalProfilePageState();
}

class _TeacherPortalProfilePageState
    extends ConsumerState<TeacherPortalProfilePage> {
  late final TextEditingController _name;
  late final TextEditingController _username;
  late final TextEditingController _email;
  late final TextEditingController _role;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).valueOrNull;
    _name = TextEditingController(text: user?.fullName ?? '');
    _username = TextEditingController(text: user?.username ?? '');
    _email = TextEditingController(text: user?.email ?? '');
    _role = TextEditingController(text: user?.role ?? 'Teacher');
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _email.dispose();
    _role.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final fullName = _name.text.trim();
    final username = _username.text.trim();
    final email = _email.text.trim();
    if (fullName.isEmpty || username.isEmpty || email.isEmpty) {
      AppToast.show(
        context,
        title: 'Required details missing',
        message: 'Name, username, and email are required.',
        error: true,
      );
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      AppToast.show(
        context,
        title: 'Invalid email',
        message: 'Enter a valid email address.',
        error: true,
      );
      return;
    }
    try {
      final updated =
          await ref.read(portalRepositoryProvider).updateTeacherProfile(
                fullName: fullName,
                username: username,
                email: email,
              );
      final current = ref.read(authControllerProvider).valueOrNull;
      if (current != null) {
        await ref.read(authControllerProvider.notifier).updateProfile(
              current.copyWith(
                fullName: '${updated['fullName']}',
                username: '${updated['username']}',
                email: '${updated['email']}',
              ),
            );
      }
      if (mounted) {
        AppToast.show(
          context,
          title: 'Profile updated',
          message: 'Your changes have been saved.',
        );
      }
    } catch (error) {
      if (mounted) {
        AppToast.show(
          context,
          title: 'Save failed',
          message: '$error',
          error: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    return ListView(
      children: [
        Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor:
                            Theme.of(context).colorScheme.onPrimary,
                        child: Text(user?.initial ?? 'T'),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          _name.text,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final fields = [
                        AppTextField(
                          label: 'Full Name',
                          controller: _name,
                          requiredField: true,
                        ),
                        AppTextField(label: 'Username', controller: _username),
                        AppTextField(
                          label: 'Email Address',
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          requiredField: true,
                        ),
                        AppTextField(
                          label: 'System Role',
                          controller: _role,
                          readOnly: true,
                        ),
                      ];
                      if (constraints.maxWidth < 640) {
                        return Column(
                          children: [
                            for (final field in fields) ...[
                              field,
                              const SizedBox(height: 12),
                            ],
                          ],
                        );
                      }
                      return Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: fields[0]),
                              const SizedBox(width: 16),
                              Expanded(child: fields[1]),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(child: fields[2]),
                              const SizedBox(width: 16),
                              Expanded(child: fields[3]),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      onPressed: _save,
                      child: const Text('Save Changes'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class TeacherDashboardPage extends ConsumerWidget {
  const TeacherDashboardPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courses = ref.watch(teacherCoursesProvider);
    final assignments = ref.watch(teacherAssignmentsProvider);
    final submissions = ref.watch(teacherSubmissionsProvider);
    final timetable = ref.watch(teacherTimetableProvider);
    if (courses.isLoading ||
        assignments.isLoading ||
        submissions.isLoading ||
        timetable.isLoading) {
      return const LoadingSkeleton();
    }
    if (courses.hasError) return ErrorBanner(message: '${courses.error}');
    if (assignments.hasError) {
      return ErrorBanner(message: '${assignments.error}');
    }
    if (submissions.hasError) {
      return ErrorBanner(message: '${submissions.error}');
    }
    if (timetable.hasError) {
      return ErrorBanner(message: '${timetable.error}');
    }
    return courses.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (items) {
        final studentCount =
            items.expand((course) => course.enrolledStudentIds).toSet().length;
        final teacherAssignments = assignments.valueOrNull ?? [];
        final teacherSubmissions = submissions.valueOrNull ?? [];
        final todaysClasses = (timetable.valueOrNull ?? [])
            .where((item) => item['dayOfWeek'] == DateTime.now().weekday)
            .toList();
        return ListView(
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _PortalStat(
                    label: 'My Courses',
                    value: '${items.length}',
                    icon: Icons.menu_book_outlined),
                _PortalStat(
                    label: 'Total Students',
                    value: '$studentCount',
                    icon: Icons.groups_outlined),
                _PortalStat(
                    label: 'Pending Grading',
                    value:
                        '${teacherSubmissions.where((item) => item.status != 'Graded').length}',
                    icon: Icons.assignment_late_outlined),
                _PortalStat(
                    label: 'Upcoming Deadlines',
                    value:
                        '${teacherAssignments.where((item) => item.deadline.isAfter(DateTime.now())).length}',
                    icon: Icons.event_outlined),
              ],
            ),
            const SizedBox(height: 16),
            Text("Today's Classes",
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            AppDataTable(
              columns: const ['Time', 'Course', 'Room'],
              rows: [
                for (final item in todaysClasses)
                  [
                    Text('${item['startTime']}–${item['endTime']}'),
                    Text(item['course'] is Map
                        ? '${item['course']['code']} · ${item['course']['title']}'
                        : '—'),
                    Text('${item['room'] ?? '—'}'),
                  ],
              ],
              page: 1,
              totalPages: 1,
              totalEntries: todaysClasses.length,
              emptyMessage: 'No classes scheduled for today.',
            ),
            const SizedBox(height: 16),
            AppDataTable(
              columns: const [
                'Code',
                'Course',
                'Department',
                'Semester',
                'Students'
              ],
              rows: [
                for (final course in items)
                  [
                    Text(course.code),
                    Text(course.title),
                    Text(course.department),
                    Text(course.semester),
                    Text('${course.enrolledCount}')
                  ],
              ],
              page: 1,
              totalPages: 1,
              totalEntries: items.length,
              emptyMessage: 'No assigned courses.',
            ),
          ],
        );
      },
    );
  }
}

class TeacherCoursesPage extends ConsumerWidget {
  const TeacherCoursesPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courses = ref.watch(teacherCoursesProvider);
    return courses.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (items) => AppDataTable(
        columns: const [
          'Code',
          'Course',
          'Department',
          'Semester',
          'Credits',
          'Students'
        ],
        rows: [
          for (final course in items)
            [
              TextButton(
                onPressed: () =>
                    context.go('/teacher/courses/${course.id}/students'),
                child: Text(course.code),
              ),
              Text(course.title),
              Text(course.department),
              Text(course.semester),
              Text('${course.credits}'),
              Text('${course.enrolledCount}'),
            ],
        ],
        page: 1,
        totalPages: 1,
        totalEntries: items.length,
        emptyMessage: 'No assigned courses.',
      ),
    );
  }
}

class TeacherTimetablePage extends ConsumerWidget {
  const TeacherTimetablePage({super.key});

  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timetable = ref.watch(teacherTimetableProvider);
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
              Text(item['course'] is Map
                  ? '${item['course']['code']} · ${item['course']['title']}'
                  : '—'),
              Text('${item['room'] ?? '—'}'),
            ],
        ],
        page: 1,
        totalPages: 1,
        totalEntries: items.length,
        emptyMessage: 'No timetable entries for your assigned courses.',
      ),
    );
  }
}

class TeacherRosterPage extends ConsumerWidget {
  const TeacherRosterPage({super.key, required this.courseId});
  final String courseId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final students = ref.watch(teacherStudentsProvider(courseId));
    final query =
        ref.watch(teacherRosterSearchProvider(courseId)).trim().toLowerCase();
    return students.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (items) {
        final filtered = items
            .where((student) =>
                query.isEmpty ||
                student.rollNo.toLowerCase().contains(query) ||
                student.fullName.toLowerCase().contains(query) ||
                student.program.toLowerCase().contains(query))
            .toList();
        return ListView(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                onChanged: (value) => ref
                    .read(teacherRosterSearchProvider(courseId).notifier)
                    .state = value,
                decoration: const InputDecoration(
                  labelText: 'Search roster',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            SingleChildScrollView(
              child: AppDataTable(
                columns: const ['Roll No', 'Student Name', 'Program', 'Status'],
                rows: [
                  for (final student in filtered)
                    [
                      Text(student.rollNo),
                      Text(student.fullName),
                      Text(student.program),
                      StatusPill(label: student.status)
                    ],
                ],
                page: 1,
                totalPages: 1,
                totalEntries: filtered.length,
                paginationResetKey: query,
                emptyMessage: 'No students match this search.',
              ),
            ),
          ],
        );
      },
    );
  }
}

class TeacherStudentsPage extends ConsumerWidget {
  const TeacherStudentsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final students = ref.watch(teacherAllStudentsProvider);
    return students.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (items) => SingleChildScrollView(
        child: AppDataTable(
          columns: const [
            'Roll No',
            'Student Name',
            'Program',
            'Courses',
            'Status'
          ],
          rows: [
            for (final entry in items)
              [
                Text(entry.student.rollNo),
                Text(entry.student.fullName),
                Text(entry.student.program),
                Text(entry.courses),
                StatusPill(label: entry.student.status),
              ],
          ],
          page: 1,
          totalPages: 1,
          totalEntries: items.length,
          emptyMessage: 'No students enrolled in your courses.',
        ),
      ),
    );
  }
}

class TeacherAssignmentsPage extends ConsumerStatefulWidget {
  const TeacherAssignmentsPage({super.key});
  @override
  ConsumerState<TeacherAssignmentsPage> createState() =>
      _TeacherAssignmentsPageState();
}

class _TeacherAssignmentsPageState
    extends ConsumerState<TeacherAssignmentsPage> {
  Future<void> _openForm({Assignment? existing}) async {
    final courses = ref.read(teacherCoursesProvider).valueOrNull ?? [];
    if (courses.isEmpty) {
      AppToast.show(context,
          title: 'No assigned courses',
          message: 'Assign a course before creating an assignment.',
          error: true);
      return;
    }
    final title = TextEditingController(text: existing?.title ?? '');
    final description =
        TextEditingController(text: existing?.description ?? '');
    final marks = TextEditingController(text: '${existing?.maxPoints ?? 100}');
    var course = courses.any((item) => item.code == existing?.course)
        ? existing!.course
        : courses.first.code;
    var due = existing?.deadline ?? DateTime.now().add(const Duration(days: 7));
    var visibility = existing?.visibility ?? 'Published';
    final dueField = TextEditingController(
      text: DateFormat('yyyy-MM-dd HH:mm').format(due),
    );

    await showAppModal(
      context: context,
      title: existing == null ? 'Create Assignment' : 'Edit Assignment',
      primaryLabel: existing == null ? 'Create' : 'Save Changes',
      body: AppModalForm(
        controllers: [title, description, marks, dueField],
        builder: (context, setModal) => Column(
          children: [
            AppTextField(
                label: 'Assignment Title',
                controller: title,
                requiredField: true),
            const SizedBox(height: 12),
            AppTextField(
                label: 'Description/Instructions',
                controller: description,
                maxLines: 4),
            const SizedBox(height: 12),
            AppDropdown<String>(
              label: 'Course',
              requiredField: true,
              value: course,
              items: [
                for (final item in courses)
                  DropdownMenuItem(
                      value: item.code,
                      child: Text('${item.code} — ${item.title}')),
              ],
              onChanged: (value) => setModal(() => course = value ?? course),
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Due Date',
              requiredField: true,
              readOnly: true,
              controller: dueField,
              onTap: () async {
                final picked = await showDatePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                    initialDate: due);
                if (picked == null) return;
                final time = await showTimePicker(
                    context: context, initialTime: TimeOfDay.fromDateTime(due));
                setModal(() {
                  due = DateTime(picked.year, picked.month, picked.day,
                      time?.hour ?? 23, time?.minute ?? 59);
                  dueField.text = DateFormat('yyyy-MM-dd HH:mm').format(due);
                });
              },
            ),
            const SizedBox(height: 12),
            AppTextField(
                label: 'Total Marks',
                controller: marks,
                keyboardType: TextInputType.number,
                requiredField: true),
            const SizedBox(height: 12),
            AppDropdown<String>(
              label: 'Visibility Status',
              requiredField: true,
              value: visibility,
              items: const [
                DropdownMenuItem(value: 'Published', child: Text('Published')),
                DropdownMenuItem(value: 'Draft', child: Text('Draft')),
                DropdownMenuItem(value: 'Hidden', child: Text('Hidden')),
              ],
              onChanged: (value) =>
                  setModal(() => visibility = value ?? visibility),
            ),
          ],
        ),
      ),
      onPrimary: (dialogContext) async {
        final totalMarks = int.tryParse(marks.text.trim());
        if (title.text.trim().isEmpty) {
          AppToast.show(context,
              title: 'Title required',
              message: 'Enter an assignment title.',
              error: true);
          return;
        }
        if (totalMarks == null || totalMarks <= 0) {
          AppToast.show(context,
              title: 'Invalid total marks',
              message: 'Enter a whole number greater than zero.',
              error: true);
          return;
        }
        try {
          final payload = (
            title: title.text.trim(),
            description: description.text.trim(),
            course: course,
            dueDate: due,
            totalMarks: totalMarks,
            visibility: visibility,
            attachmentUrl: existing?.attachmentUrl,
          );
          if (existing == null) {
            await ref.read(portalRepositoryProvider).createTeacherAssignment(
                  title: payload.title,
                  description: payload.description,
                  course: payload.course,
                  dueDate: payload.dueDate,
                  totalMarks: payload.totalMarks,
                  visibility: payload.visibility,
                  attachmentUrl: payload.attachmentUrl,
                );
          } else {
            await ref.read(portalRepositoryProvider).updateTeacherAssignment(
                  id: existing.id,
                  title: payload.title,
                  description: payload.description,
                  course: payload.course,
                  dueDate: payload.dueDate,
                  totalMarks: payload.totalMarks,
                  visibility: payload.visibility,
                  attachmentUrl: payload.attachmentUrl,
                );
          }
          ref.invalidate(teacherAssignmentsProvider);
          closeAppModal(dialogContext);
          if (context.mounted) {
            AppToast.show(context,
                title: existing == null
                    ? 'Assignment created'
                    : 'Assignment updated',
                message: title.text.trim());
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

  Future<void> _delete(Assignment item) async {
    await showAppModal(
      context: context,
      title: 'Delete Assignment',
      primaryLabel: 'Delete',
      body: Text('Delete "${item.title}"? This cannot be undone.'),
      onPrimary: (dialogContext) async {
        try {
          await ref
              .read(portalRepositoryProvider)
              .deleteTeacherAssignment(item.id);
          ref.invalidate(teacherAssignmentsProvider);
          closeAppModal(dialogContext);
          if (context.mounted) {
            AppToast.show(context,
                title: 'Assignment deleted', message: item.title);
          }
        } catch (error) {
          if (context.mounted) {
            AppToast.show(context,
                title: 'Delete failed', message: '$error', error: true);
          }
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final assignments = ref.watch(teacherAssignmentsProvider);
    return assignments.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (items) => ListView(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
                onPressed: () => _openForm(),
                icon: const Icon(Icons.add),
                label: const Text('Create Assignment')),
          ),
          const SizedBox(height: 12),
          AppDataTable(
            columns: const [
              'Title',
              'Course',
              'Due Date',
              'Marks',
              'Submissions',
              'Status',
              'Actions'
            ],
            rows: [
              for (final item in items)
                [
                  Text(item.title),
                  Text(item.course),
                  Text(DateFormat('yyyy-MM-dd HH:mm').format(item.deadline)),
                  Text('${item.maxPoints}'),
                  Text('${item.submissions}'),
                  StatusPill(label: item.visibility),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => _openForm(existing: item)),
                      IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () => _delete(item)),
                    ],
                  ),
                ],
            ],
            page: 1,
            totalPages: 1,
            totalEntries: items.length,
            emptyMessage: 'No assignments found.',
          ),
        ],
      ),
    );
  }
}

class TeacherGradesPage extends ConsumerStatefulWidget {
  const TeacherGradesPage({super.key});
  @override
  ConsumerState<TeacherGradesPage> createState() => _TeacherGradesPageState();
}

class _TeacherGradesPageState extends ConsumerState<TeacherGradesPage> {
  String? _assignmentTitle;

  Future<void> _grade(Submission submission) async {
    final score = TextEditingController(text: '${submission.grade ?? ''}');
    final feedback = TextEditingController(text: submission.feedback ?? '');
    await showAppModal(
      context: context,
      title: 'Grade Submission — ${submission.studentName}',
      primaryLabel: 'Save Grade',
      body: AppModalForm(
        controllers: [score, feedback],
        builder: (context, setModal) => Column(
          children: [
            AppTextField(
                label: 'Score (Out of ${submission.maxPoints})',
                requiredField: true,
                controller: score,
                keyboardType: TextInputType.number),
            const SizedBox(height: 12),
            AppTextField(
                label: 'Feedback',
                controller: feedback,
                maxLines: 5,
                hint: 'Provide constructive feedback for student...'),
          ],
        ),
      ),
      onPrimary: (dialogContext) async {
        final parsedScore = int.tryParse(score.text.trim());
        if (parsedScore == null ||
            parsedScore < 0 ||
            parsedScore > submission.maxPoints) {
          AppToast.show(
            context,
            title: 'Invalid score',
            message: 'Enter a whole number from 0 to ${submission.maxPoints}.',
            error: true,
          );
          return;
        }
        try {
          await ref
              .read(portalRepositoryProvider)
              .gradeSubmission(submission.id, parsedScore, feedback.text);
          ref.invalidate(teacherSubmissionsProvider);
          closeAppModal(dialogContext);
          if (context.mounted) {
            AppToast.show(context,
                title: 'Grade saved',
                message: '${submission.studentName} · ${score.text}');
          }
        } catch (error) {
          if (context.mounted) {
            AppToast.show(context,
                title: 'Grading failed', message: '$error', error: true);
          }
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final assignments = ref.watch(teacherAssignmentsProvider);
    final submissions = ref.watch(teacherSubmissionsProvider);
    if (assignments.isLoading || submissions.isLoading) {
      return const LoadingSkeleton();
    }
    if (assignments.hasError) {
      return ErrorBanner(message: '${assignments.error}');
    }
    if (submissions.hasError) {
      return ErrorBanner(message: '${submissions.error}');
    }
    return submissions.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (items) {
        final ownAssignments = assignments.valueOrNull ?? [];
        final selected =
            ownAssignments.any((item) => item.id == _assignmentTitle)
                ? _assignmentTitle
                : null;
        final filtered = items
            .where(
                (item) => selected == null || item.assignmentRefId == selected)
            .toList();
        return ListView(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: DropdownButtonFormField<String?>(
                value: selected,
                isExpanded: true,
                decoration:
                    const InputDecoration(hintText: 'Filter by assignment'),
                items: [
                  const DropdownMenuItem<String?>(
                      value: null, child: Text('All assignments')),
                  for (final assignment in ownAssignments)
                    DropdownMenuItem<String?>(
                        value: assignment.id,
                        child:
                            Text('${assignment.title} — ${assignment.course}')),
                ],
                onChanged: (value) => setState(() => _assignmentTitle = value),
              ),
            ),
            const SizedBox(height: 12),
            AppDataTable(
              columns: const [
                'Student',
                'Assignment',
                'Course',
                'Submitted',
                'Status',
                'Grade',
                'Submission',
                'Action'
              ],
              rows: [
                for (final item in filtered)
                  [
                    Text(item.studentName),
                    Text(item.assignmentId),
                    Text(item.course),
                    Text(item.submittedAt.millisecondsSinceEpoch == 0
                        ? '—'
                        : DateFormat('yyyy-MM-dd HH:mm')
                            .format(item.submittedAt)),
                    StatusPill(label: item.status),
                    Text(item.grade == null
                        ? '—'
                        : '${item.grade}/${item.maxPoints}'),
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
                    ElevatedButton(
                        onPressed: () => _grade(item),
                        child: Text(
                            item.status == 'Graded' ? 'Re-grade' : 'Grade')),
                  ],
              ],
              page: 1,
              totalPages: 1,
              totalEntries: filtered.length,
              paginationResetKey: selected,
              emptyMessage: 'No submissions found.',
            ),
          ],
        );
      },
    );
  }
}

class StudentDashboardPage extends ConsumerWidget {
  const StudentDashboardPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enrollments = ref.watch(studentPortalEnrollmentsProvider);
    final assignments = ref.watch(studentPortalAssignmentsProvider);
    final submissions = ref.watch(studentPortalSubmissionsProvider);
    final dashboard = ref.watch(studentDashboardProvider);
    if (enrollments.isLoading ||
        assignments.isLoading ||
        submissions.isLoading ||
        dashboard.isLoading) {
      return const LoadingSkeleton();
    }
    if (enrollments.hasError) {
      return ErrorBanner(message: '${enrollments.error}');
    }
    if (assignments.hasError) {
      return ErrorBanner(message: '${assignments.error}');
    }
    if (submissions.hasError) {
      return ErrorBanner(message: '${submissions.error}');
    }
    if (dashboard.hasError) return ErrorBanner(message: '${dashboard.error}');
    return enrollments.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (items) {
        final activeEnrollments =
            items.where((item) => item.status == 'Enrolled').toList();
        final studentAssignments = assignments.valueOrNull ?? [];
        final graded = (submissions.valueOrNull ?? [])
            .where((item) =>
                item.status == 'Graded' &&
                item.grade != null &&
                item.maxPoints > 0)
            .toList();
        final averagePercent = graded.isEmpty
            ? null
            : graded
                    .map((item) => item.grade! * 100 / item.maxPoints)
                    .reduce((first, next) => first + next) /
                graded.length;
        final metrics = dashboard.valueOrNull ?? const <String, dynamic>{};
        return ListView(
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _PortalStat(
                    label: 'Enrolled Courses',
                    value:
                        '${metrics['enrolledCourses'] ?? activeEnrollments.length}',
                    icon: Icons.menu_book_outlined),
                _PortalStat(
                    label: 'Current Semester',
                    value: activeEnrollments.firstOrNull?.semester ?? '—',
                    icon: Icons.calendar_month_outlined),
                _PortalStat(
                    label: 'Pending Assignments',
                    value:
                        '${metrics['upcomingAssignments'] ?? studentAssignments.where((item) => item.status == 'Not Submitted').length}',
                    icon: Icons.assignment_outlined),
                _PortalStat(
                  label: 'Attendance',
                  value: '${metrics['attendancePercent'] ?? 0}%',
                  icon: Icons.fact_check_outlined,
                ),
                _PortalStat(
                  label: 'CGPA',
                  value: (metrics['cgpa'] as num?)?.toStringAsFixed(2) ??
                      (averagePercent == null
                          ? '—'
                          : (averagePercent / 25).toStringAsFixed(2)),
                  icon: Icons.grade_outlined,
                ),
              ],
            ),
            const SizedBox(height: 16),
            AppDataTable(
              columns: const [
                'Course',
                'Semester',
                'Enrollment Date',
                'Status'
              ],
              rows: [
                for (final item in items)
                  [
                    Text(item.course),
                    Text(item.semester),
                    Text(item.enrollmentDate),
                    StatusPill(label: item.status)
                  ],
              ],
              page: 1,
              totalPages: 1,
              totalEntries: items.length,
              emptyMessage: 'No enrollments found.',
            ),
            const SizedBox(height: 16),
            Text('Upcoming assignments',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            AppDataTable(
              columns: const ['Assignment', 'Course', 'Due Date', 'Status'],
              rows: [
                for (final item in studentAssignments
                    .where((item) => item.deadline.isAfter(DateTime.now()))
                    .toList()
                  ..sort((first, second) =>
                      first.deadline.compareTo(second.deadline)))
                  [
                    Text(item.title),
                    Text(item.course),
                    Text(DateFormat('yyyy-MM-dd').format(item.deadline)),
                    StatusPill(label: item.status),
                  ],
              ],
              page: 1,
              totalPages: 1,
              totalEntries: studentAssignments
                  .where((item) => item.deadline.isAfter(DateTime.now()))
                  .length,
              emptyMessage: 'No upcoming assignments.',
            ),
          ],
        );
      },
    );
  }
}

class StudentCoursesPage extends ConsumerWidget {
  const StudentCoursesPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enrollments = ref.watch(studentPortalEnrollmentsProvider);
    return enrollments.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (items) => ListView(
        padding: const EdgeInsets.all(12),
        children: [
          AppDataTable(
            columns: const [
              'Code',
              'Course',
              'Credits',
              'Instructor',
              'Semester',
              'Status'
            ],
            rows: [
              for (final item in items)
                [
                  Text(item.course),
                  Text(item.courseTitle.isEmpty
                      ? item.course
                      : item.courseTitle),
                  Text('${item.credits}'),
                  Text(item.instructor.isEmpty ? '—' : item.instructor),
                  Text(item.semester),
                  StatusPill(label: item.status),
                ],
            ],
            page: 1,
            totalPages: 1,
            totalEntries: items.length,
            emptyMessage: 'No enrolled courses found.',
          ),
        ],
      ),
    );
  }
}

class StudentAssignmentsPage extends ConsumerWidget {
  const StudentAssignmentsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignments = ref.watch(studentPortalAssignmentsProvider);
    return assignments.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (items) => AppDataTable(
        columns: const ['Assignment', 'Course', 'Due Date', 'Status', 'Score'],
        rows: [
          for (final item in items)
            [
              Text(item.title),
              Text(item.course),
              Text(DateFormat('yyyy-MM-dd').format(item.deadline)),
              StatusPill(label: item.status),
              Text(
                  item.score == null ? '—' : '${item.score}/${item.maxPoints}'),
            ],
        ],
        page: 1,
        totalPages: 1,
        totalEntries: items.length,
        emptyMessage: 'No assignments found.',
      ),
    );
  }
}

class StudentGradesPage extends ConsumerWidget {
  const StudentGradesPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transcript = ref.watch(studentTranscriptProvider);
    return transcript.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (data) {
        final grades = data['courseGrades'] is List
            ? (data['courseGrades'] as List).whereType<Map>().toList()
            : const <Map>[];
        final submissions = data['submissions'] is List
            ? (data['submissions'] as List).whereType<Map>().toList()
            : const <Map>[];
        final cgpaValue = data['cgpa'];
        final gpa = cgpaValue is num
            ? cgpaValue.toStringAsFixed(2)
            : '${cgpaValue ?? '—'}';
        return ListView(children: [
          AppCard(
            child: Row(
              children: [
                const Icon(Icons.school_outlined),
                const SizedBox(width: 12),
                const Expanded(child: Text('Cumulative GPA')),
                Text(
                  gpa,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Course Results', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          AppDataTable(
            columns: const [
              'Course',
              'Term',
              'Assessment',
              'Marks',
              'Grade',
              'Grade Points'
            ],
            rows: [
              for (final item in grades)
                [
                  Text(
                      '${item['course'] is Map ? item['course']['code'] : ''}'),
                  Text('${item['term']}'),
                  Text('${item['assessment']}'),
                  Text('${item['marks']}/${item['totalMarks']}'),
                  Text('${item['letterGrade']}'),
                  Text('${item['gradePoints']}'),
                ]
            ],
            page: 1,
            totalPages: 1,
            totalEntries: grades.length,
            emptyMessage: 'No course marks have been recorded.',
          ),
          const SizedBox(height: 20),
          Text('Assignment Results',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          AppDataTable(
            columns: const ['Assignment', 'Course', 'Score', 'Feedback'],
            rows: [
              for (final item in submissions)
                [
                  Text(
                      '${item['assignment'] is Map ? item['assignment']['title'] : ''}'),
                  Text(
                      '${item['assignment'] is Map && item['assignment']['course'] is Map ? item['assignment']['course']['code'] : '—'}'),
                  Text(
                      '${item['score'] ?? '—'}/${item['assignment'] is Map ? item['assignment']['totalMarks'] : ''}'),
                  Text('${item['feedback'] ?? '—'}'),
                ]
            ],
            page: 1,
            totalPages: 1,
            totalEntries: submissions.length,
            emptyMessage: 'No graded assignment submissions yet.',
          ),
        ]);
      },
    );
  }
}

class StudentPortalProfilePage extends ConsumerStatefulWidget {
  const StudentPortalProfilePage({super.key});
  @override
  ConsumerState<StudentPortalProfilePage> createState() =>
      _StudentPortalProfilePageState();
}

class _StudentPortalProfilePageState
    extends ConsumerState<StudentPortalProfilePage> {
  late final TextEditingController _name;
  late final TextEditingController _username;
  late final TextEditingController _email;
  late final TextEditingController _role;
  late final TextEditingController _program;
  var _loaded = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).valueOrNull;
    _name = TextEditingController(text: user?.fullName ?? '');
    _username = TextEditingController(text: user?.username ?? '');
    _email = TextEditingController(text: user?.email ?? '');
    _role = TextEditingController(text: user?.role ?? 'Student');
    _program = TextEditingController();
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _email.dispose();
    _role.dispose();
    _program.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final fullName = _name.text.trim();
    final username = _username.text.trim();
    final email = _email.text.trim();
    if (fullName.isEmpty || username.isEmpty || email.isEmpty) {
      AppToast.show(context,
          title: 'Required details missing',
          message: 'Name, username, and email are required.',
          error: true);
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      AppToast.show(context,
          title: 'Invalid email',
          message: 'Enter a valid email address.',
          error: true);
      return;
    }
    try {
      final updated =
          await ref.read(portalRepositoryProvider).updateStudentProfile(
                fullName: fullName,
                username: username,
                email: email,
              );
      final current = ref.read(authControllerProvider).valueOrNull;
      if (current != null) {
        await ref.read(authControllerProvider.notifier).updateProfile(
              current.copyWith(
                  fullName: '${updated['fullName']}',
                  username: '${updated['username']}',
                  email: '${updated['email']}'),
            );
      }
      ref.invalidate(studentPortalProfileProvider);
      if (mounted) {
        AppToast.show(context,
            title: 'Profile updated', message: 'Your changes have been saved.');
      }
    } catch (error) {
      if (mounted) {
        AppToast.show(context,
            title: 'Save failed', message: '$error', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(studentPortalProfileProvider);
    final user = ref.watch(authControllerProvider).valueOrNull;
    if (profile.isLoading) return const LoadingSkeleton();
    if (profile.hasError) return ErrorBanner(message: '${profile.error}');
    final data = profile.valueOrNull;
    if (data == null) {
      return const EmptyState(message: 'Student profile is unavailable.');
    }
    if (!_loaded) {
      _loaded = true;
      _name.text = '${data['fullName'] ?? _name.text}';
      _username.text = '${data['username'] ?? _username.text}';
      _email.text = '${data['email'] ?? _email.text}';
      _role.text = '${data['role'] ?? _role.text}';
      final student = data['student'];
      if (student is Map) {
        _program.text = student['program'] is Map
            ? '${student['program']['name']}'
            : '${student['program'] ?? student['semester'] ?? ''}';
      }
    }

    return ListView(
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(child: Text(user?.initial ?? 'S')),
                  const SizedBox(width: 16),
                  Expanded(
                      child: Text(_name.text,
                          style: Theme.of(context).textTheme.titleLarge)),
                ],
              ),
              const SizedBox(height: 24),
              LayoutBuilder(
                builder: (context, constraints) {
                  final stacked = constraints.maxWidth < 640;
                  final fields = [
                    AppTextField(
                        label: 'Full Name',
                        controller: _name,
                        requiredField: true),
                    AppTextField(
                        label: 'Username',
                        controller: _username,
                        requiredField: true),
                    AppTextField(
                        label: 'Email Address',
                        controller: _email,
                        requiredField: true),
                    AppTextField(
                        label: 'System Role',
                        controller: _role,
                        readOnly: true),
                    AppTextField(
                        label: 'Program', controller: _program, readOnly: true),
                  ];
                  if (stacked) {
                    return Column(children: [
                      for (final field in fields) ...[
                        field,
                        const SizedBox(height: 12)
                      ]
                    ]);
                  }
                  return Column(
                    children: [
                      Row(children: [
                        Expanded(child: fields[0]),
                        const SizedBox(width: 12),
                        Expanded(child: fields[1])
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(child: fields[2]),
                        const SizedBox(width: 12),
                        Expanded(child: fields[3])
                      ]),
                      const SizedBox(height: 12),
                      fields[4],
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),
              Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                      onPressed: _save, child: const Text('Save Changes'))),
            ],
          ),
        ),
      ],
    );
  }
}

class ParentDashboardPage extends ConsumerWidget {
  const ParentDashboardPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final children = ref.watch(parentChildrenProvider);
    return children.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (items) => ListView(
        children: [
          if (items.isEmpty)
            const EmptyState(message: 'No linked children found.'),
          for (final child in items)
            Builder(
              builder: (context) {
                final summary = ref.watch(parentChildSummaryProvider(child.id));
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(child.fullName,
                            style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 4),
                        Text(
                            '${child.program} · Semester ${child.semester} · ${child.rollNo}'),
                        const SizedBox(height: 16),
                        summary.when(
                          loading: () => const LinearProgressIndicator(),
                          error: (error, _) => ErrorBanner(message: '$error'),
                          data: (data) {
                            final enrollments = data['enrollments'] is List
                                ? (data['enrollments'] as List)
                                    .whereType<Map>()
                                    .toList()
                                : const <Map>[];
                            final assignments = data['assignments'] is List
                                ? (data['assignments'] as List)
                                    .whereType<Map>()
                                    .toList()
                                : const <Map>[];
                            final submissions = data['submissions'] is List
                                ? (data['submissions'] as List)
                                    .whereType<Map>()
                                    .toList()
                                : const <Map>[];
                            final attendance = data['attendance'] is List
                                ? (data['attendance'] as List)
                                    .whereType<Map>()
                                    .toList()
                                : const <Map>[];
                            final attendanceRate = attendance.isEmpty
                                ? 0
                                : (attendance
                                            .where((row) =>
                                                row['status'] != 'Absent')
                                            .length *
                                        100 /
                                        attendance.length)
                                    .round();
                            final gradedPercentages = <double>[];
                            for (final submission in submissions) {
                              final assignment = submission['assignment'];
                              final score = submission['score'];
                              final total = assignment is Map
                                  ? assignment['totalMarks']
                                  : null;
                              if (submission['status'] == 'Graded' &&
                                  score is num &&
                                  total is num &&
                                  total > 0) {
                                gradedPercentages.add(score * 100 / total);
                              }
                            }
                            final average = gradedPercentages.isEmpty
                                ? '—'
                                : '${(gradedPercentages.reduce((first, next) => first + next) / gradedPercentages.length).toStringAsFixed(1)}%';
                            return Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                _PortalStat(
                                  label: 'Enrolled Courses',
                                  value:
                                      '${enrollments.where((item) => item['status'] == 'Enrolled').length}',
                                  icon: Icons.menu_book_outlined,
                                ),
                                _PortalStat(
                                  label: 'Pending Assignments',
                                  value:
                                      '${assignments.where((item) => item['submissionStatus'] == 'Not Submitted').length}',
                                  icon: Icons.assignment_outlined,
                                ),
                                _PortalStat(
                                    label: 'Average Grade',
                                    value: average,
                                    icon: Icons.grade_outlined),
                                _PortalStat(
                                    label: 'Attendance',
                                    value: '$attendanceRate%',
                                    icon: Icons.fact_check_outlined),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          children: [
                            TextButton(
                              onPressed: () {
                                ref
                                    .read(
                                        selectedParentChildIdProvider.notifier)
                                    .state = child.id;
                                context.go('/parent/summary');
                              },
                              child: const Text('Academic Summary'),
                            ),
                            TextButton(
                              onPressed: () {
                                ref
                                    .read(
                                        selectedParentChildIdProvider.notifier)
                                    .state = child.id;
                                context.go('/parent/grades');
                              },
                              child: const Text('Grades'),
                            ),
                            TextButton(
                              onPressed: () {
                                ref
                                    .read(
                                        selectedParentChildIdProvider.notifier)
                                    .state = child.id;
                                context.go('/parent/timetable');
                              },
                              child: const Text('Timetable'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _ParentChildSelector extends ConsumerWidget {
  const _ParentChildSelector();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final children = ref.watch(parentChildrenProvider).valueOrNull ?? [];
    if (children.isEmpty) return const SizedBox.shrink();
    final routeId = GoRouterState.of(context).pathParameters['studentId'];
    final selected = ref.watch(selectedParentChildIdProvider) ?? routeId;
    final value = children.any((child) => child.id == selected)
        ? selected
        : children.first.id;
    if (ref.watch(selectedParentChildIdProvider) != value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(selectedParentChildIdProvider.notifier).state = value;
      });
    }
    if (children.length == 1) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: AppDropdown<String>(
          label: 'Child',
          value: value,
          items: [
            for (final child in children)
              DropdownMenuItem(
                  value: child.id,
                  child: Text('${child.fullName} (${child.rollNo})'))
          ],
          onChanged: (id) =>
              ref.read(selectedParentChildIdProvider.notifier).state = id,
        ),
      ),
    );
  }
}

class ParentChildSummaryPage extends ConsumerWidget {
  const ParentChildSummaryPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final children = ref.watch(parentChildrenProvider);
    final selected = ref.watch(selectedParentChildIdProvider) ??
        GoRouterState.of(context).pathParameters['studentId'];
    return children.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (items) {
        if (items.isEmpty) {
          return const EmptyState(message: 'No linked children found.');
        }
        final studentId = items.any((child) => child.id == selected)
            ? selected!
            : items.first.id;
        final summary = ref.watch(parentChildSummaryProvider(studentId));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _ParentChildSelector(),
            Expanded(
              child: summary.when(
                loading: () => const LoadingSkeleton(),
                error: (error, _) => ErrorBanner(message: '$error'),
                data: (data) {
                  final enrollments = data['enrollments'] is List
                      ? data['enrollments'] as List
                      : const [];
                  final assignments = data['assignments'] is List
                      ? (data['assignments'] as List).whereType<Map>().toList()
                      : const <Map>[];
                  final attendance = data['attendance'] is List
                      ? (data['attendance'] as List).whereType<Map>().toList()
                      : const <Map>[];
                  final attendanceByCourse = <String, List<Map>>{};
                  for (final row in attendance) {
                    final course = row['course'];
                    final courseId = course is Map
                        ? '${course['id'] ?? row['courseId'] ?? ''}'
                        : '${row['courseId'] ?? ''}';
                    if (courseId.isNotEmpty) {
                      (attendanceByCourse[courseId] ??= []).add(row);
                    }
                  }
                  final attendanceRate = attendance.isEmpty
                      ? 0
                      : (attendance
                                  .where((row) => row['status'] != 'Absent')
                                  .length *
                              100 /
                              attendance.length)
                          .round();
                  return ListView(
                    children: [
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${data['fullName'] ?? 'Child'}',
                                style:
                                    Theme.of(context).textTheme.headlineMedium),
                            const SizedBox(height: 8),
                            Text('Roll No: ${data['rollNo'] ?? '—'}'),
                            Text(
                                'Program: ${data['program'] is Map ? data['program']['name'] : data['program'] ?? '—'}'),
                            Text(
                                'Department: ${data['department'] is Map ? data['department']['name'] : data['department'] ?? '—'}'),
                            Text('Semester: ${data['semester'] ?? '—'}'),
                            Text('Status: ${data['status'] ?? '—'}'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text('Current enrollments',
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 8),
                      AppDataTable(
                        columns: const [
                          'Course',
                          'Title',
                          'Credits',
                          'Semester',
                          'Status'
                        ],
                        rows: [
                          for (final raw in enrollments)
                            if (raw is Map)
                              [
                                Text(raw['course'] is Map
                                    ? '${raw['course']['code']}'
                                    : '${raw['course'] ?? ''}'),
                                Text(raw['course'] is Map
                                    ? '${raw['course']['title']}'
                                    : '—'),
                                Text(raw['course'] is Map
                                    ? '${raw['course']['credits'] ?? ''}'
                                    : '—'),
                                Text('${raw['semester'] ?? ''}'),
                                StatusPill(label: '${raw['status'] ?? ''}'),
                              ],
                        ],
                        page: 1,
                        totalPages: 1,
                        totalEntries: enrollments.length,
                        emptyMessage: 'No enrollments found.',
                      ),
                      const SizedBox(height: 16),
                      Text('Assignments',
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 8),
                      AppDataTable(
                        columns: const [
                          'Assignment',
                          'Course',
                          'Due',
                          'Status'
                        ],
                        rows: [
                          for (final item in assignments)
                            [
                              Text('${item['title']}'),
                              Text(
                                  '${item['course'] is Map ? item['course']['code'] : ''}'),
                              Text(item['dueDate'] == null
                                  ? '—'
                                  : DateFormat('yyyy-MM-dd').format(
                                      DateTime.parse('${item['dueDate']}')
                                          .toLocal())),
                              StatusPill(label: '${item['submissionStatus']}'),
                            ]
                        ],
                        page: 1,
                        totalPages: 1,
                        totalEntries: assignments.length,
                        emptyMessage: 'No assignments for this child.',
                      ),
                      const SizedBox(height: 16),
                      Text('Attendance',
                          style: Theme.of(context).textTheme.titleLarge),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text('Overall attendance: $attendanceRate%'),
                      ),
                      AppDataTable(
                        columns: const ['Course', 'Attendance', 'Status'],
                        rows: [
                          for (final records in attendanceByCourse.values)
                            [
                              Text(records.first['course'] is Map
                                  ? '${records.first['course']['code']} · ${records.first['course']['title']}'
                                  : '—'),
                              Text(
                                '${(records.where((row) => row['status'] != 'Absent').length * 100 / records.length).round()}%',
                              ),
                              (records
                                              .where((row) =>
                                                  row['status'] != 'Absent')
                                              .length *
                                          100 /
                                          records.length) <
                                      75
                                  ? const StatusPill(label: 'Below 75%')
                                  : const StatusPill(label: 'On track'),
                            ]
                        ],
                        page: 1,
                        totalPages: 1,
                        totalEntries: attendanceByCourse.length,
                        emptyMessage: 'No per-course attendance summaries yet.',
                      ),
                      const SizedBox(height: 12),
                      const SizedBox(height: 8),
                      AppDataTable(
                        columns: const ['Date', 'Course', 'Status'],
                        rows: [
                          for (final item in attendance)
                            [
                              Text(item['date'] == null
                                  ? '—'
                                  : DateFormat('yyyy-MM-dd').format(
                                      DateTime.parse('${item['date']}')
                                          .toLocal())),
                              Text(
                                  '${item['course'] is Map ? item['course']['code'] : ''}'),
                              StatusPill(label: '${item['status']}'),
                            ]
                        ],
                        page: 1,
                        totalPages: 1,
                        totalEntries: attendance.length,
                        emptyMessage: 'No attendance records for this child.',
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class ParentChildTimetablePage extends ConsumerWidget {
  const ParentChildTimetablePage({super.key});

  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final children = ref.watch(parentChildrenProvider);
    final selected = ref.watch(selectedParentChildIdProvider) ??
        GoRouterState.of(context).pathParameters['studentId'];
    return children.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (items) {
        if (items.isEmpty)
          return const EmptyState(message: 'No linked children found.');
        final studentId = items.any((child) => child.id == selected)
            ? selected!
            : items.first.id;
        final timetable = ref.watch(parentChildTimetableProvider(studentId));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _ParentChildSelector(),
            Expanded(
              child: timetable.when(
                loading: () => const LoadingSkeleton(),
                error: (error, _) => ErrorBanner(message: '$error'),
                data: (entries) => AppDataTable(
                  columns: const ['Day', 'Time', 'Course', 'Room'],
                  rows: [
                    for (final entry in entries)
                      [
                        Text(entry['dayOfWeek'] is int &&
                                entry['dayOfWeek'] >= 1 &&
                                entry['dayOfWeek'] <= 7
                            ? _days[entry['dayOfWeek'] - 1]
                            : '—'),
                        Text('${entry['startTime']}–${entry['endTime']}'),
                        Text(entry['course'] is Map
                            ? '${entry['course']['code']} · ${entry['course']['title']}'
                            : '—'),
                        Text('${entry['room'] ?? '—'}'),
                      ],
                  ],
                  page: 1,
                  totalPages: 1,
                  totalEntries: entries.length,
                  emptyMessage: 'No timetable entries for this child.',
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class ParentChildGradesPage extends ConsumerWidget {
  const ParentChildGradesPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final children = ref.watch(parentChildrenProvider);
    final selected = ref.watch(selectedParentChildIdProvider) ??
        GoRouterState.of(context).pathParameters['studentId'];
    return children.when(
      loading: () => const LoadingSkeleton(),
      error: (error, _) => ErrorBanner(message: '$error'),
      data: (items) {
        if (items.isEmpty) {
          return const EmptyState(message: 'No linked children found.');
        }
        final studentId = items.any((child) => child.id == selected)
            ? selected!
            : items.first.id;
        final grades = ref.watch(parentChildResultsProvider(studentId));
        return ListView(
          children: [
            const _ParentChildSelector(),
            Text('Academic records are read-only for parent accounts.',
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 12),
            grades.when(
              loading: () => const LoadingSkeleton(),
              error: (error, _) => ErrorBanner(message: '$error'),
              data: (result) {
                final courseGrades = result['courseGrades'] is List
                    ? (result['courseGrades'] as List).whereType<Map>().toList()
                    : const <Map>[];
                final submissions = result['submissions'] is List
                    ? (result['submissions'] as List).whereType<Map>().toList()
                    : const <Map>[];
                final cgpaValue = result['cgpa'];
                final cgpa = cgpaValue is num
                    ? cgpaValue.toStringAsFixed(2)
                    : '${cgpaValue ?? '—'}';
                return ListView(children: [
                  AppCard(
                    child: Row(
                      children: [
                        const Icon(Icons.school_outlined),
                        const SizedBox(width: 12),
                        const Expanded(child: Text('Cumulative GPA')),
                        Text(
                          cgpa,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Course Results',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  AppDataTable(
                    columns: const [
                      'Course',
                      'Term',
                      'Assessment',
                      'Marks',
                      'Grade',
                      'Points'
                    ],
                    rows: [
                      for (final item in courseGrades)
                        [
                          Text(
                              '${item['course'] is Map ? item['course']['code'] : ''}'),
                          Text('${item['term']}'),
                          Text('${item['assessment']}'),
                          Text('${item['marks']}/${item['totalMarks']}'),
                          Text('${item['letterGrade']}'),
                          Text('${item['gradePoints']}'),
                        ]
                    ],
                    page: 1,
                    totalPages: 1,
                    totalEntries: courseGrades.length,
                    emptyMessage: 'No course results recorded.',
                  ),
                  const SizedBox(height: 16),
                  Text('Assignment Results',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  AppDataTable(
                    columns: const [
                      'Assignment',
                      'Course',
                      'Score',
                      'Feedback'
                    ],
                    rows: [
                      for (final item in submissions)
                        [
                          Text(
                              '${item['assignment'] is Map ? item['assignment']['title'] : ''}'),
                          Text(
                              '${item['assignment'] is Map && item['assignment']['course'] is Map ? item['assignment']['course']['code'] : '—'}'),
                          Text(
                              '${item['score'] ?? '—'}/${item['assignment'] is Map ? item['assignment']['totalMarks'] : ''}'),
                          Text('${item['feedback'] ?? '—'}'),
                        ]
                    ],
                    page: 1,
                    totalPages: 1,
                    totalEntries: submissions.length,
                    emptyMessage: 'No graded submissions found.',
                  ),
                ]);
              },
            ),
          ],
        );
      },
    );
  }
}

class ParentPortalProfilePage extends ConsumerStatefulWidget {
  const ParentPortalProfilePage({super.key});
  @override
  ConsumerState<ParentPortalProfilePage> createState() =>
      _ParentPortalProfilePageState();
}

class _ParentPortalProfilePageState
    extends ConsumerState<ParentPortalProfilePage> {
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  var _loaded = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).valueOrNull;
    _name = TextEditingController(text: user?.fullName ?? '');
    _email = TextEditingController(text: user?.email ?? '');
    _phone = TextEditingController();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final fullName = _name.text.trim();
    final email = _email.text.trim();
    if (fullName.isEmpty || email.isEmpty) {
      AppToast.show(context,
          title: 'Required details missing',
          message: 'Name and email are required.',
          error: true);
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      AppToast.show(context,
          title: 'Invalid email',
          message: 'Enter a valid email address.',
          error: true);
      return;
    }
    try {
      final updated =
          await ref.read(portalRepositoryProvider).updateParentProfile(
                fullName: fullName,
                email: email,
                phone: _phone.text.trim(),
              );
      final current = ref.read(authControllerProvider).valueOrNull;
      if (current != null) {
        await ref.read(authControllerProvider.notifier).updateProfile(
              current.copyWith(
                  fullName: '${updated['fullName']}',
                  email: '${updated['email']}'),
            );
      }
      ref.invalidate(parentPortalProfileProvider);
      if (mounted) {
        AppToast.show(context,
            title: 'Profile updated',
            message: 'Your contact details have been saved.');
      }
    } catch (error) {
      if (mounted) {
        AppToast.show(context,
            title: 'Save failed', message: '$error', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(parentPortalProfileProvider);
    if (profile.isLoading) return const LoadingSkeleton();
    if (profile.hasError) return ErrorBanner(message: '${profile.error}');
    final data = profile.valueOrNull;
    if (data == null) {
      return const EmptyState(message: 'Parent profile is unavailable.');
    }
    if (!_loaded) {
      _loaded = true;
      _name.text = '${data['fullName'] ?? _name.text}';
      _email.text = '${data['email'] ?? _email.text}';
      _phone.text =
          '${data['phone'] ?? (data['parent'] is Map ? data['parent']['phone'] : '')}';
    }
    return ListView(
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final stacked = constraints.maxWidth < 640;
                  final fields = [
                    AppTextField(
                        label: 'Name', controller: _name, requiredField: true),
                    AppTextField(
                        label: 'Email',
                        controller: _email,
                        requiredField: true),
                    AppTextField(
                        label: 'Phone',
                        controller: _phone,
                        keyboardType: TextInputType.phone),
                  ];
                  if (stacked) {
                    return Column(children: [
                      for (final field in fields) ...[
                        field,
                        const SizedBox(height: 12)
                      ]
                    ]);
                  }
                  return Column(
                    children: [
                      Row(children: [
                        Expanded(child: fields[0]),
                        const SizedBox(width: 12),
                        Expanded(child: fields[1])
                      ]),
                      const SizedBox(height: 12),
                      fields[2],
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),
              Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                      onPressed: _save, child: const Text('Save Changes'))),
            ],
          ),
        ),
      ],
    );
  }
}
