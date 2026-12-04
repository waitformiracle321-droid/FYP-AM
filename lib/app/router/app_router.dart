import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/academic/presentation/academic_structure_page.dart';
import '../../features/academic/presentation/active_session_info_page.dart';
import '../../features/academic/presentation/course_catalog_page.dart';
import '../../features/academic/presentation/curriculum_page.dart';
import '../../features/academic/presentation/dashboard_page.dart';
import '../../features/academic/presentation/enrollment_page.dart';
import '../../features/academic/presentation/lms_page.dart';
import '../../features/academic/presentation/parents_page.dart';
import '../../features/academic/presentation/prerequisites_page.dart';
import '../../features/academic/presentation/reports_page.dart';
import '../../features/academic/presentation/session_management_page.dart';
import '../../features/academic/presentation/timetable_management_page.dart';
import '../../features/academic/presentation/student_enrollment_page.dart';
import '../../features/academic/presentation/teacher_enrollment_page.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/sign_in_page.dart';
import '../../features/profile/presentation/profile_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/portals/presentation/portal_pages.dart';
import '../../features/portals/presentation/student_academic_pages.dart';
import '../../features/portals/teacher/teacher_classroom_page.dart';
import '../shell/academic_shell.dart';

final _rootKey = GlobalKey<NavigatorState>();
final _shellKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  // Router sirf EK baar banta hai. Auth badalne par sirf redirect dobara chalta hai.
  final refresh = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/login',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final loggingIn = state.matchedLocation == '/login';
      final user = auth.valueOrNull;
      final loading = auth.isLoading && !auth.hasValue && !auth.hasError;
      if (loading) return null;
      if (user == null && !loggingIn) return '/login';
      if (user != null && loggingIn) return _landingForRole(user.role);
      if (user != null &&
          state.matchedLocation.startsWith('/academic') &&
          user.role != 'Admin') {
        return _landingForRole(user.role);
      }
      if (user != null) {
        final portalRole = switch (true) {
          _ when state.matchedLocation.startsWith('/teacher/') => 'Teacher',
          _ when state.matchedLocation.startsWith('/student/') => 'Student',
          _ when state.matchedLocation.startsWith('/parent/') => 'Parent',
          _ => null,
        };
        if (portalRole != null && portalRole != user.role) {
          return _landingForRole(user.role);
        }
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const SignInPage(),
      ),
      ShellRoute(
        navigatorKey: _shellKey,
        builder: (context, state, child) => AcademicShell(child: child),
        routes: [
          GoRoute(
            path: '/academic/dashboard',
            builder: (context, state) => const DashboardPage(),
          ),
          GoRoute(
            path: '/academic/structure',
            builder: (context, state) => const AcademicStructurePage(),
          ),
          GoRoute(
            path: '/academic/courses',
            builder: (context, state) => const CourseCatalogPage(),
          ),
          GoRoute(
            path: '/academic/curriculum',
            builder: (context, state) => const CurriculumPage(),
          ),
          GoRoute(
            path: '/academic/prerequisites',
            builder: (context, state) => const PrerequisitesPage(),
          ),
          GoRoute(
            path: '/academic/lms',
            builder: (context, state) => const LmsPage(),
          ),
          GoRoute(
            path: '/academic/enrollment',
            builder: (context, state) => const EnrollmentPage(),
          ),
          GoRoute(
            path: '/academic/reports',
            builder: (context, state) => const ReportsPage(),
          ),
          GoRoute(
            path: '/academic/parents',
            builder: (context, state) => const ParentsPage(),
          ),
          GoRoute(
            path: '/academic/student-enrollment',
            builder: (context, state) => const StudentEnrollmentPage(),
          ),
          GoRoute(
            path: '/academic/teacher-enrollment',
            builder: (context, state) => const TeacherEnrollmentPage(),
          ),
          GoRoute(
            path: '/academic/sessions',
            builder: (context, state) => const SessionManagementPage(),
          ),
          GoRoute(
            path: '/academic/active-session',
            builder: (context, state) => const ActiveSessionInfoPage(),
          ),
          GoRoute(
            path: '/academic/timetable',
            builder: (context, state) => const TimetableManagementPage(),
          ),
          GoRoute(
            path: '/academic/profile',
            builder: (context, state) => const ProfilePage(),
          ),
          GoRoute(
            path: '/academic/settings',
            builder: (context, state) => const SettingsPage(),
          ),
        ],
      ),
      GoRoute(
        path: '/teacher/dashboard',
        builder: (context, state) =>
            const PortalShell(role: 'Teacher', child: TeacherDashboardPage()),
      ),
      GoRoute(
        path: '/teacher/profile',
        builder: (context, state) => const PortalShell(
            role: 'Teacher',
            child: _PortalProfileWithSettings(
              profile: TeacherPortalProfilePage(),
              settingsRoute: '/teacher/settings',
            )),
      ),
      GoRoute(
        path: '/teacher/settings',
        builder: (context, state) =>
            const PortalShell(role: 'Teacher', child: SettingsPage()),
      ),
      GoRoute(
        path: '/teacher/courses',
        builder: (context, state) =>
            const PortalShell(role: 'Teacher', child: TeacherCoursesPage()),
      ),
      GoRoute(
        path: '/teacher/timetable',
        builder: (context, state) =>
            const PortalShell(role: 'Teacher', child: TeacherTimetablePage()),
      ),
      GoRoute(
        path: '/teacher/courses/:courseId/students',
        builder: (context, state) => PortalShell(
            role: 'Teacher',
            child:
                TeacherRosterPage(courseId: state.pathParameters['courseId']!)),
      ),
      GoRoute(
        path: '/teacher/assignments',
        builder: (context, state) =>
            const PortalShell(role: 'Teacher', child: TeacherAssignmentsPage()),
      ),
      GoRoute(
        path: '/teacher/students',
        builder: (context, state) =>
            const PortalShell(role: 'Teacher', child: TeacherStudentsPage()),
      ),
      GoRoute(
        path: '/teacher/grades',
        builder: (context, state) =>
            const PortalShell(role: 'Teacher', child: TeacherGradesPage()),
      ),
      GoRoute(
        path: '/teacher/classroom',
        builder: (context, state) =>
            const PortalShell(role: 'Teacher', child: TeacherClassroomPage()),
      ),
      GoRoute(
        path: '/student/dashboard',
        builder: (context, state) =>
            const PortalShell(role: 'Student', child: StudentDashboardPage()),
      ),
      GoRoute(
        path: '/student/courses',
        builder: (context, state) =>
            const PortalShell(role: 'Student', child: StudentCoursesPage()),
      ),
      GoRoute(
        path: '/student/registration',
        builder: (context, state) => const PortalShell(
            role: 'Student', child: StudentRegistrationPage()),
      ),
      GoRoute(
        path: '/student/timetable',
        builder: (context, state) =>
            const PortalShell(role: 'Student', child: StudentTimetablePage()),
      ),
      GoRoute(
        path: '/student/attendance',
        builder: (context, state) =>
            const PortalShell(role: 'Student', child: StudentAttendancePage()),
      ),
      GoRoute(
        path: '/student/assignments',
        builder: (context, state) =>
            const PortalShell(role: 'Student', child: StudentLmsPage()),
      ),
      GoRoute(
        path: '/student/grades',
        builder: (context, state) =>
            const PortalShell(role: 'Student', child: StudentGradesPage()),
      ),
      GoRoute(
        path: '/student/profile',
        builder: (context, state) => const PortalShell(
            role: 'Student',
            child: _PortalProfileWithSettings(
              profile: StudentPortalProfilePage(),
              settingsRoute: '/student/settings',
            )),
      ),
      GoRoute(
        path: '/student/settings',
        builder: (context, state) =>
            const PortalShell(role: 'Student', child: SettingsPage()),
      ),
      GoRoute(
        path: '/parent/dashboard',
        builder: (context, state) =>
            const PortalShell(role: 'Parent', child: ParentDashboardPage()),
      ),
      GoRoute(
        path: '/parent/summary',
        builder: (context, state) =>
            const PortalShell(role: 'Parent', child: ParentChildSummaryPage()),
      ),
      GoRoute(
        path: '/parent/grades',
        builder: (context, state) =>
            const PortalShell(role: 'Parent', child: ParentChildGradesPage()),
      ),
      GoRoute(
        path: '/parent/timetable',
        builder: (context, state) => const PortalShell(
            role: 'Parent', child: ParentChildTimetablePage()),
      ),
      GoRoute(
        path: '/parent/children/:studentId/timetable',
        builder: (context, state) => const PortalShell(
            role: 'Parent', child: ParentChildTimetablePage()),
      ),
      GoRoute(
        path: '/parent/children/:studentId/summary',
        builder: (context, state) =>
            const PortalShell(role: 'Parent', child: ParentChildSummaryPage()),
      ),
      GoRoute(
        path: '/parent/children/:studentId/grades',
        builder: (context, state) =>
            const PortalShell(role: 'Parent', child: ParentChildGradesPage()),
      ),
      GoRoute(
        path: '/parent/profile',
        builder: (context, state) => PortalShell(
          role: 'Parent',
          child: const _PortalProfileWithSettings(
            profile: ParentPortalProfilePage(),
            settingsRoute: '/parent/settings',
          ),
        ),
      ),
      GoRoute(
        path: '/parent/settings',
        builder: (context, state) =>
            const PortalShell(role: 'Parent', child: SettingsPage()),
      ),
    ],
  );
});

class _PortalProfileWithSettings extends StatelessWidget {
  const _PortalProfileWithSettings({
    required this.profile,
    required this.settingsRoute,
  });

  final Widget profile;
  final String settingsRoute;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => context.go(settingsRoute),
              icon: const Icon(Icons.manage_accounts_outlined),
              label: const Text('Account & password settings'),
            ),
          ),
          Expanded(child: profile),
        ],
      );
}

String _landingForRole(String role) {
  switch (role) {
    case 'Teacher':
      return '/teacher/dashboard';
    case 'Student':
      return '/student/dashboard';
    case 'Parent':
      return '/parent/dashboard';
    default:
      return '/academic/dashboard';
  }
}
