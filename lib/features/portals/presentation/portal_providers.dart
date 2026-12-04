import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../data/portal_repository.dart';

final portalRepositoryProvider =
    Provider((ref) => PortalRepository(ref.watch(apiClientProvider)));
final teacherCoursesProvider = FutureProvider(
    (ref) => ref.watch(portalRepositoryProvider).teacherCourses());
final teacherTimetableProvider = FutureProvider(
    (ref) => ref.watch(portalRepositoryProvider).teacherTimetable());
final teacherAssignmentsProvider = FutureProvider(
    (ref) => ref.watch(portalRepositoryProvider).teacherAssignments());
final teacherSubmissionsProvider = FutureProvider(
    (ref) => ref.watch(portalRepositoryProvider).teacherSubmissions());
final teacherAllStudentsProvider = FutureProvider(
    (ref) => ref.watch(portalRepositoryProvider).teacherAllStudents());
final studentPortalEnrollmentsProvider = FutureProvider(
    (ref) => ref.watch(portalRepositoryProvider).studentEnrollments());
final studentPortalAssignmentsProvider = FutureProvider(
    (ref) => ref.watch(portalRepositoryProvider).studentAssignments());
final studentPortalSubmissionsProvider = FutureProvider(
    (ref) => ref.watch(portalRepositoryProvider).studentSubmissions());
final studentPortalProfileProvider = FutureProvider(
    (ref) => ref.watch(portalRepositoryProvider).studentProfile());
final studentDashboardProvider = FutureProvider(
    (ref) => ref.watch(portalRepositoryProvider).studentDashboard());
final studentAttendanceProvider = FutureProvider(
    (ref) => ref.watch(portalRepositoryProvider).studentAttendance());
final studentTimetableProvider = FutureProvider(
    (ref) => ref.watch(portalRepositoryProvider).studentTimetable());
final studentRegistrationCatalogProvider = FutureProvider(
    (ref) => ref.watch(portalRepositoryProvider).studentRegistrationCatalog());
final studentMaterialsProvider = FutureProvider(
    (ref) => ref.watch(portalRepositoryProvider).studentMaterials());
final studentTranscriptProvider = FutureProvider(
    (ref) => ref.watch(portalRepositoryProvider).studentTranscript());
final parentChildrenProvider = FutureProvider(
    (ref) => ref.watch(portalRepositoryProvider).parentChildren());
final parentPortalProfileProvider = FutureProvider(
    (ref) => ref.watch(portalRepositoryProvider).parentProfile());
final teacherStudentsProvider = FutureProvider.family((ref, String courseId) =>
    ref.watch(portalRepositoryProvider).teacherStudents(courseId));
final teacherRosterSearchProvider =
    StateProvider.family<String, String>((ref, courseId) => '');
final teacherAttendanceProvider = FutureProvider.family((ref,
        (String, String) args) =>
    ref.watch(portalRepositoryProvider).teacherAttendance(args.$1, args.$2));
final teacherCourseGradesProvider = FutureProvider.family(
    (ref, String courseId) =>
        ref.watch(portalRepositoryProvider).teacherCourseGrades(courseId));
final teacherMaterialsProvider = FutureProvider(
    (ref) => ref.watch(portalRepositoryProvider).teacherMaterials());
final parentChildSummaryProvider = FutureProvider.family(
    (ref, String studentId) =>
        ref.watch(portalRepositoryProvider).parentChildSummary(studentId));
final parentChildGradesProvider = FutureProvider.family(
    (ref, String studentId) =>
        ref.watch(portalRepositoryProvider).parentChildGrades(studentId));
final parentChildResultsProvider = FutureProvider.family(
    (ref, String studentId) =>
        ref.watch(portalRepositoryProvider).parentChildResults(studentId));
final parentChildTimetableProvider = FutureProvider.family(
    (ref, String studentId) =>
        ref.watch(portalRepositoryProvider).parentChildTimetable(studentId));
final selectedParentChildIdProvider = StateProvider<String?>((ref) => null);
