import 'dart:convert';

import 'package:file_picker/file_picker.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/models/models.dart';
import '../../../core/network/api_client.dart';
import '../data/academic_repository.dart';

final academicRepositoryProvider = Provider<AcademicRepository>((ref) {
  return AcademicRepository(ref.watch(apiClientProvider));
});

/// Re-runs [fetch] without ever dropping back to [AsyncValue.loading].
///
/// Swapping a rendered table for a loading skeleton while a modal is open on
/// top of it is what made the page flicker and crash, and a failed refresh
/// must not blow away data the user is already looking at.
Future<AsyncValue<T>> _reload<T>(
  AsyncValue<T> previous,
  Future<T> Function() fetch,
) async {
  final result = await AsyncValue.guard(fetch);
  if (result.hasError && previous.hasValue) {
    return AsyncError<T>(result.error!, result.stackTrace!)
        .copyWithPrevious(previous);
  }
  return result;
}

class ListState<T> {
  const ListState({
    this.items = const [],
    this.loading = false,
    this.error,
    this.page = 1,
    this.perPage = 10,
    this.search = '',
  });

  final List<T> items;
  final bool loading;
  final String? error;
  final int page;
  final int perPage;
  final String search;

  List<T> get filtered {
    if (search.trim().isEmpty) return items;
    final q = search.toLowerCase();
    return items.where((e) => e.toString().toLowerCase().contains(q)).toList();
  }

  int get totalPages {
    final n = filtered.length;
    if (n == 0) return 1;
    return (n / perPage).ceil();
  }

  List<T> get pageItems {
    final start = (page - 1) * perPage;
    final list = filtered;
    if (start >= list.length) return const [];
    return list.sublist(
        start, start + perPage > list.length ? list.length : start + perPage);
  }

  ListState<T> copyWith({
    List<T>? items,
    bool? loading,
    String? error,
    bool clearError = false,
    int? page,
    int? perPage,
    String? search,
  }) {
    return ListState<T>(
      items: items ?? this.items,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      page: page ?? this.page,
      perPage: perPage ?? this.perPage,
      search: search ?? this.search,
    );
  }
}

final departmentsProvider =
    AsyncNotifierProvider<DepartmentsNotifier, List<Department>>(
        DepartmentsNotifier.new);

final programsProvider = FutureProvider<List<ProgramRecord>>(
  (ref) => ref.read(academicRepositoryProvider).programs(),
);

class DepartmentsNotifier extends AsyncNotifier<List<Department>> {
  @override
  Future<List<Department>> build() =>
      ref.read(academicRepositoryProvider).departments();

  Future<void> create(Department d) async {
    final created =
        await ref.read(academicRepositoryProvider).createDepartment(d);
    state = AsyncValue.data([...?state.valueOrNull, created]);
  }

  Future<void> updateDepartment(Department d) async {
    final updated =
        await ref.read(academicRepositoryProvider).updateDepartment(d);
    state = AsyncValue.data((state.valueOrNull ?? [])
        .map((item) => item.id == d.id ? updated : item)
        .toList());
  }

  Future<void> remove(String id) async {
    await ref.read(academicRepositoryProvider).deleteDepartment(id);
    state = AsyncValue.data(
        (state.valueOrNull ?? []).where((item) => item.id != id).toList());
  }

  Future<void> refresh() async {
    state = await _reload(
      state,
      () => ref.read(academicRepositoryProvider).departments(),
    );
  }
}

final coursesProvider =
    AsyncNotifierProvider<CoursesNotifier, List<Course>>(CoursesNotifier.new);

class CoursesNotifier extends AsyncNotifier<List<Course>> {
  @override
  Future<List<Course>> build() =>
      ref.read(academicRepositoryProvider).courses();

  Future<Course> create(Course c) async {
    final created = await ref.read(academicRepositoryProvider).createCourse(c);
    state = AsyncValue.data([...?state.valueOrNull, created]);
    return created;
  }

  Future<void> updateCourse(Course c) async {
    final updated = await ref.read(academicRepositoryProvider).updateCourse(c);
    state = AsyncValue.data((state.valueOrNull ?? [])
        .map((item) => item.id == c.id ? updated : item)
        .toList());
  }

  Future<void> remove(String id) async {
    await ref.read(academicRepositoryProvider).deleteCourse(id);
    state = AsyncValue.data(
      (state.valueOrNull ?? []).where((c) => c.id != id).toList(),
    );
  }
}

final curriculaProvider =
    AsyncNotifierProvider<CurriculaNotifier, List<Curriculum>>(
        CurriculaNotifier.new);

class CurriculaNotifier extends AsyncNotifier<List<Curriculum>> {
  @override
  Future<List<Curriculum>> build() =>
      ref.read(academicRepositoryProvider).curricula();

  Future<void> create(Curriculum c) async {
    final created =
        await ref.read(academicRepositoryProvider).createCurriculum(c);
    state = AsyncValue.data([...?state.valueOrNull, created]);
  }

  Future<void> updateCurriculum(Curriculum c) async {
    final updated =
        await ref.read(academicRepositoryProvider).updateCurriculum(c);
    state = AsyncValue.data((state.valueOrNull ?? [])
        .map((item) => item.id == c.id ? updated : item)
        .toList());
  }

  Future<void> remove(String id) async {
    await ref.read(academicRepositoryProvider).deleteCurriculum(id);
    state = AsyncValue.data(
        (state.valueOrNull ?? []).where((item) => item.id != id).toList());
  }

  Future<void> assignCourse({
    required String curriculumId,
    required int semester,
    required String courseId,
  }) async {
    await ref.read(academicRepositoryProvider).assignCourse(
          curriculumId: curriculumId,
          semester: semester,
          courseId: courseId,
        );
    state = await _reload(
      state,
      () => ref.read(academicRepositoryProvider).curricula(),
    );
  }
}

final versionsProvider =
    AsyncNotifierProvider<VersionsNotifier, List<CurriculumVersion>>(
        VersionsNotifier.new);

class VersionsNotifier extends AsyncNotifier<List<CurriculumVersion>> {
  @override
  Future<List<CurriculumVersion>> build() =>
      ref.read(academicRepositoryProvider).versions();

  Future<void> create(CurriculumVersion v) async {
    final created = await ref.read(academicRepositoryProvider).createVersion(v);
    state = AsyncValue.data([...?state.valueOrNull, created]);
  }

  Future<void> setStatus(String id, String status) async {
    await ref.read(academicRepositoryProvider).updateVersionStatus(id, status);
    state = await _reload(
      state,
      () => ref.read(academicRepositoryProvider).versions(),
    );
  }
}

final dependenciesProvider =
    AsyncNotifierProvider<DependenciesNotifier, List<CourseDependency>>(
        DependenciesNotifier.new);

class DependenciesNotifier extends AsyncNotifier<List<CourseDependency>> {
  @override
  Future<List<CourseDependency>> build() =>
      ref.read(academicRepositoryProvider).dependencies();

  Future<void> add(CourseDependency d) async {
    final created = await ref.read(academicRepositoryProvider).addDependency(d);
    state = AsyncValue.data([...?state.valueOrNull, created]);
  }

  Future<void> updateDependency(CourseDependency d) async {
    final updated =
        await ref.read(academicRepositoryProvider).updateDependency(d);
    state = AsyncValue.data((state.valueOrNull ?? [])
        .map((item) => item.id == d.id ? updated : item)
        .toList());
  }

  Future<void> remove(String id) async {
    await ref.read(academicRepositoryProvider).removeDependency(id);
    state = AsyncValue.data(
      (state.valueOrNull ?? []).where((d) => d.id != id).toList(),
    );
  }
}

final materialsProvider =
    AsyncNotifierProvider<MaterialsNotifier, List<LmsMaterial>>(
        MaterialsNotifier.new);

class MaterialsNotifier extends AsyncNotifier<List<LmsMaterial>> {
  @override
  Future<List<LmsMaterial>> build() =>
      ref.read(academicRepositoryProvider).materials();

  Future<void> add(LmsMaterial m, {PlatformFile? file}) async {
    final created =
        await ref.read(academicRepositoryProvider).addMaterial(m, file: file);
    state = AsyncValue.data([...?state.valueOrNull, created]);
  }

  Future<void> updateMaterial(LmsMaterial m) async {
    final updated =
        await ref.read(academicRepositoryProvider).updateMaterial(m);
    state = AsyncValue.data((state.valueOrNull ?? [])
        .map((item) => item.id == m.id ? updated : item)
        .toList());
  }

  Future<void> remove(String id) async {
    await ref.read(academicRepositoryProvider).deleteMaterial(id);
    state = AsyncValue.data(
      (state.valueOrNull ?? []).where((m) => m.id != id).toList(),
    );
  }
}

final assignmentsProvider =
    AsyncNotifierProvider<AssignmentsNotifier, List<Assignment>>(
        AssignmentsNotifier.new);

class AssignmentsNotifier extends AsyncNotifier<List<Assignment>> {
  @override
  Future<List<Assignment>> build() =>
      ref.read(academicRepositoryProvider).assignments();

  Future<void> create(Assignment a) async {
    final created =
        await ref.read(academicRepositoryProvider).createAssignment(a);
    state = AsyncValue.data([...?state.valueOrNull, created]);
  }

  Future<void> updateAssignment(Assignment a) async {
    final updated =
        await ref.read(academicRepositoryProvider).updateAssignment(a);
    state = AsyncValue.data((state.valueOrNull ?? [])
        .map((item) => item.id == a.id ? updated : item)
        .toList());
  }

  Future<void> remove(String id) async {
    await ref.read(academicRepositoryProvider).deleteAssignment(id);
    state = AsyncValue.data(
      (state.valueOrNull ?? []).where((a) => a.id != id).toList(),
    );
  }
}

final submissionsProvider =
    AsyncNotifierProvider<SubmissionsNotifier, List<Submission>>(
        SubmissionsNotifier.new);

class SubmissionsNotifier extends AsyncNotifier<List<Submission>> {
  @override
  Future<List<Submission>> build() =>
      ref.read(academicRepositoryProvider).submissions();

  Future<void> grade({
    required String id,
    required int score,
    required String feedback,
  }) async {
    await ref.read(academicRepositoryProvider).gradeSubmission(
          id: id,
          score: score,
          feedback: feedback,
        );
    state = await _reload(
      state,
      () => ref.read(academicRepositoryProvider).submissions(),
    );
  }
}

final settingsProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

class SettingsController extends Notifier<AppSettings> {
  static const _storageKey = 'techrive_app_settings';

  @override
  AppSettings build() {
    _restore();
    return const AppSettings();
  }

  void apply(AppSettings s) {
    state = s;
    _persist(s);
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null) {
      state = AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    }
  }

  Future<void> _persist(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(settings.toJson()));
  }
}

final studentEnrollmentsListProvider =
    AsyncNotifierProvider<StudentEnrollmentsNotifier, List<StudentRecord>>(
        StudentEnrollmentsNotifier.new);

class StudentEnrollmentsNotifier extends AsyncNotifier<List<StudentRecord>> {
  @override
  Future<List<StudentRecord>> build() =>
      ref.read(academicRepositoryProvider).studentEnrollments();

  Future<void> create(StudentRecord record) async {
    final created =
        await ref.read(academicRepositoryProvider).createStudent(record);
    state = AsyncValue.data([...?state.valueOrNull, created]);
  }

  Future<void> updateRecord(StudentRecord record) async {
    final updated =
        await ref.read(academicRepositoryProvider).updateStudent(record);
    state = AsyncValue.data((state.valueOrNull ?? [])
        .map((item) => item.id == record.id ? updated : item)
        .toList());
  }

  Future<void> remove(String id) async {
    await ref.read(academicRepositoryProvider).deleteStudent(id);
    state = AsyncValue.data(
        (state.valueOrNull ?? []).where((item) => item.id != id).toList());
  }
}

final teacherEnrollmentsListProvider =
    AsyncNotifierProvider<TeacherEnrollmentsNotifier, List<FacultyRecord>>(
        TeacherEnrollmentsNotifier.new);

class TeacherEnrollmentsNotifier extends AsyncNotifier<List<FacultyRecord>> {
  @override
  Future<List<FacultyRecord>> build() =>
      ref.read(academicRepositoryProvider).teacherEnrollments();

  Future<void> create(FacultyRecord record) async {
    final created =
        await ref.read(academicRepositoryProvider).createTeacher(record);
    state = AsyncValue.data([...?state.valueOrNull, created]);
  }

  Future<void> updateRecord(FacultyRecord record) async {
    final updated =
        await ref.read(academicRepositoryProvider).updateTeacher(record);
    state = AsyncValue.data((state.valueOrNull ?? [])
        .map((item) => item.id == record.id ? updated : item)
        .toList());
  }

  Future<void> remove(String id) async {
    await ref.read(academicRepositoryProvider).deleteTeacher(id);
    state = AsyncValue.data(
        (state.valueOrNull ?? []).where((item) => item.id != id).toList());
  }
}

final enrollmentsListProvider =
    AsyncNotifierProvider<CourseEnrollmentsNotifier, List<CourseEnrollment>>(
        CourseEnrollmentsNotifier.new);

class CourseEnrollmentsNotifier extends AsyncNotifier<List<CourseEnrollment>> {
  @override
  Future<List<CourseEnrollment>> build() =>
      ref.read(academicRepositoryProvider).enrollments();

  Future<void> create(CourseEnrollment record) async {
    final created =
        await ref.read(academicRepositoryProvider).createEnrollment(record);
    state = AsyncValue.data([...?state.valueOrNull, created]);
  }

  Future<void> updateEnrollment(CourseEnrollment record) async {
    final updated =
        await ref.read(academicRepositoryProvider).updateEnrollment(record);
    state = AsyncValue.data((state.valueOrNull ?? [])
        .map((item) => item.id == record.id ? updated : item)
        .toList());
  }

  Future<void> remove(String id) async {
    await ref.read(academicRepositoryProvider).deleteEnrollment(id);
    state = AsyncValue.data(
        (state.valueOrNull ?? []).where((item) => item.id != id).toList());
  }
}

final parentsListProvider =
    AsyncNotifierProvider<ParentsNotifier, List<ParentRecord>>(
        ParentsNotifier.new);

class ParentsNotifier extends AsyncNotifier<List<ParentRecord>> {
  @override
  Future<List<ParentRecord>> build() =>
      ref.read(academicRepositoryProvider).parents();

  Future<void> create(ParentRecord record) async {
    final created =
        await ref.read(academicRepositoryProvider).createParent(record);
    state = AsyncValue.data([...?state.valueOrNull, created]);
  }

  Future<void> updateRecord(ParentRecord record) async {
    final updated =
        await ref.read(academicRepositoryProvider).updateParent(record);
    state = AsyncValue.data((state.valueOrNull ?? [])
        .map((item) => item.id == record.id ? updated : item)
        .toList());
  }

  Future<void> remove(String id) async {
    await ref.read(academicRepositoryProvider).deleteParent(id);
    state = AsyncValue.data(
        (state.valueOrNull ?? []).where((item) => item.id != id).toList());
  }
}

final sessionsListProvider =
    AsyncNotifierProvider<SessionsNotifier, List<AcademicSession>>(
        SessionsNotifier.new);

class SessionsNotifier extends AsyncNotifier<List<AcademicSession>> {
  @override
  Future<List<AcademicSession>> build() =>
      ref.read(academicRepositoryProvider).sessions();

  Future<void> create(AcademicSession session) async {
    final created =
        await ref.read(academicRepositoryProvider).createSession(session);
    state = AsyncValue.data([...?state.valueOrNull, created]);
  }

  Future<void> updateSession(AcademicSession session) async {
    await ref.read(academicRepositoryProvider).updateSession(session);
    state = await _reload(
      state,
      () => ref.read(academicRepositoryProvider).sessions(),
    );
  }

  Future<void> remove(String id) async {
    await ref.read(academicRepositoryProvider).deleteSession(id);
    state = AsyncValue.data(
      (state.valueOrNull ?? []).where((s) => s.id != id).toList(),
    );
  }

  Future<void> setActive(String id) async {
    await ref.read(academicRepositoryProvider).setActiveSession(id);
    state = await _reload(
      state,
      () => ref.read(academicRepositoryProvider).sessions(),
    );
  }
}

final previewSessionIdProvider = StateProvider<String?>((ref) => null);

final selectedCurriculumIdProvider = StateProvider<String?>((ref) => null);
final selectedTargetCourseIdProvider = StateProvider<String?>((ref) => null);
final selectedAssignmentIdProvider = StateProvider<String?>((ref) => null);

final academicDashboardProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  final response =
      await ref.watch(apiClientProvider).get('/academic/dashboard');
  return ApiClient.decode(response.data);
});
