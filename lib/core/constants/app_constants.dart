class ApiEndpoints {
  static const login = '/auth/login';
  static const me = '/auth/me';
  static const profile = '/users/profile';
  static const password = '/users/password';
  static const settings = '/users/settings';
  static const departments = '/academic/departments';
  static const programs = '/academic/programs';
  static const courses = '/academic/courses';
  static const curricula = '/academic/curricula';
  static const curriculumVersions = '/academic/curriculum-versions';
  static const prerequisites = '/academic/prerequisites';
  static const corequisites = '/academic/corequisites';
  static const lmsMaterials = '/academic/lms/materials';
  static const assignments = '/academic/lms/assignments';
  static const submissions = '/academic/lms/submissions';
  static const enrollments = '/academic/enrollments';
  static const reports = '/academic/reports';
  static const parents = '/academic/parents';
  static const studentEnrollments = '/academic/student-enrollments';
  static const teacherEnrollments = '/academic/teacher-enrollments';
  static const sessions = '/academic/sessions';
  static const activeSession = '/academic/sessions/active';
}

class AppConstants {
  static const appName = 'TechRive';
  static const moduleName = 'ACADEMIC MODULE';
  static const tagline = 'Academic Management with Confidence';
  static const supportCopy =
      'Unified academic operations for universities and campuses — structure, catalog, curriculum, LMS, and enrollment in one trusted workspace.';
  static const trustedBadge = 'Trusted by institutions';
  static const desktopBreakpoint = 1024.0;
  static const tabletBreakpoint = 720.0;
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:4000/api/v1',
  );
}
