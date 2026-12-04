# Academic Portal Gap Audit

Audit date: 2026-11-25  
Scope: static source review of the configured router, role screens, repositories, and Express routes. “Works” means the requested behavior is represented by a real screen/API path; it does not imply a browser walkthrough. Live API checks are recorded in `docs/PROGRESS.md`.

The notifications row reflects the backend implementation and HTTP verification completed on 2026-12-01; other rows retain the original audit snapshot.

## Admin

| Screen / requirement | Status | UI | API / evidence |
|---|---|---|---|
| Dashboard, live counts/charts/activity/quick actions | Works | `lib/features/academic/presentation/dashboard_page.dart` | `GET /api/v1/academic/dashboard` |
| Academic Structure: departments/programs | Partial | `academic_structure_page.dart` | Generic department/program resource CRUD; delete guards exist |
| Campuses | Missing | `academic_structure_page.dart` | No Campus model or endpoint |
| Course Catalog CRUD and search/filter | Partial | `course_catalog_page.dart` | `GET/POST/PUT/DELETE /api/v1/academic/courses`; list supports query filters; UI pagination/search is incomplete |
| Curriculum versions/semester course builder/credit totals | Partial | `curriculum_page.dart` | Curriculum and version resources, `POST /api/v1/academic/curricula/:id/assign`; cycle/credit consistency validation is incomplete |
| Prerequisites/corequisites | Partial | `prerequisites_page.dart` | CRUD at `/api/v1/academic/prerequisites`; server rejects circular dependencies; UI CRUD/pagination coverage remains incomplete |
| Sessions and active-session info | Partial | `session_management_page.dart`, `active_session_info_page.dart` | Session CRUD and active endpoint; server now demotes any previous active session when a new one is created/activated; close/reopen semantics and UI coverage need verification |
| Student enrollment records | Partial | `student_enrollment_page.dart` | Generic `/api/v1/academic/student-enrollments`; user/login provisioning and validation are incomplete |
| Teacher enrollment/course assignment | Partial | `teacher_enrollment_page.dart` | Generic `/api/v1/academic/teacher-enrollments`; update replaces assignments; account provisioning/validation incomplete |
| Parents and student links | Partial | `parents_page.dart` | `/api/v1/academic/parents`; create handles initial links, update/unlink workflow needs verification |
| Course enrollment/withdrawal | Partial | `enrollment_page.dart` | `/api/v1/academic/enrollments`; no demonstrated capacity/prerequisite enforcement on admin writes |
| Timetable management and clash detection | Partial | `timetable_management_page.dart` | Admin CRUD at `/api/v1/academic/timetable`; overlapping room/teacher entries are rejected; list search/filters/pagination remain absent |
| LMS content oversight, show/hide | Partial | `lms_page.dart` | Materials/assignments resources; assignment status update is not a dedicated validated visibility API |
| Announcements | Missing | No admin route/page | No announcement model or endpoint |
| Six reports/filters/CSV | Partial | `reports_page.dart` | `/api/v1/reports/*`; CSV exists, report-level filter coverage and each requested report require verification; PDF absent |
| User/role management, reset password, deactivate | Missing | No admin route/page | No account-active field or admin user-management API |
| Profile/settings/theme | Partial | Profile/settings screens in `lib/features/profile` and `lib/features/settings` | Profile/password APIs exist; theme is local; two-factor/preferences are not full server-side features |

## Teacher

| Screen / requirement | Status | UI | API / evidence |
|---|---|---|---|
| Dashboard: courses/count/pending grading | Partial | `portal_pages.dart` (`TeacherDashboardPage`) | `/api/v1/me/teacher/{courses,assignments,submissions,timetable}`; today’s classes are shown, announcements absent |
| Courses and searchable roster | Partial | `portal_pages.dart` (`TeacherCoursesPage`, `TeacherRosterPage`) | `/api/v1/me/teacher/courses/:courseId/students`; roster search is available, course-detail coverage remains incomplete |
| Attendance with mark-all, date guard, history/reopen | Partial | `teacher_classroom_page.dart` | GET/PUT `/api/v1/me/teacher/courses/:courseId/attendance`; mark-all and future-date rejection are implemented; explicit history endpoint remains absent |
| Assessment definitions, grades, GPA/class average | Partial | `teacher_classroom_page.dart`, `TeacherGradesPage` | GET/PUT `/api/v1/me/teacher/courses/:courseId/grades`; one-off assessment field, no assessment-definition entity |
| Materials upload/edit/delete | Partial | `teacher_classroom_page.dart` | GET/POST/PATCH/DELETE `/api/v1/me/teacher/materials`; CRUD is implemented and HTTP-tested; validation/empty-file and replacement-file lifecycle edge cases remain |
| Assignments, submissions, grading, late state | Partial | `portal_pages.dart` (`TeacherAssignmentsPage`) | Assignment CRUD, submission list and grade endpoints; late status automation/UI incomplete |
| Timetable weekly grid | Partial | `portal_pages.dart` (`TeacherTimetablePage`) | `GET /api/v1/me/teacher/timetable`; renders tabular list, not weekly grid |
| Announcements | Missing | No teacher announcement screen | No announcement API |
| Profile/password | Works | `portal_pages.dart` profile route and Settings | Existing profile/password APIs |

## Student

| Screen / requirement | Status | UI | API / evidence |
|---|---|---|---|
| Dashboard metrics/upcoming assignments | Partial | `portal_pages.dart` (`StudentDashboardPage`) | `/api/v1/me/student/dashboard`, enrollments and assignments; today’s classes and announcements absent |
| My Courses with teacher/materials | Partial | `portal_pages.dart` (`StudentCoursesPage`) | `/api/v1/me/student/enrollments`; course details/materials not integrated in this screen |
| Registration/prerequisites/credit limit/open-session rules | Partial | `student_academic_pages.dart` (`StudentRegistrationPage`) | GET/POST/DELETE `/api/v1/me/student/registration`; prerequisite, 18-credit cap, and active-session guards are implemented; registration/drop success remains dependent on having an available eligible course |
| Timetable weekly grid | Partial | `student_academic_pages.dart` (`StudentTimetablePage`) | `/api/v1/me/student/timetable`; list, not weekly grid |
| Attendance percentages/warning | Works | `student_academic_pages.dart` (`StudentAttendancePage`) | `/api/v1/me/student/attendance`; per-course percent and 75% warning |
| Grades/GPA/transcript | Partial | `portal_pages.dart` (`StudentGradesPage`) | `/api/v1/me/student/grades`; course and assignment results exist; semester GPA/transcript presentation incomplete |
| LMS materials/submissions/status/feedback | Partial | `student_academic_pages.dart` (`StudentLmsPage`) | `/api/v1/me/student/materials`, assignments and submission endpoint; overdue/Late state and full validation need work |
| Announcements | Missing | No student announcement screen | No announcement API |
| Profile/password | Works | `portal_pages.dart` profile route and Settings | Existing profile/password APIs |

## Parent

| Screen / requirement | Status | UI | API / evidence |
|---|---|---|---|
| Dashboard linked children with attendance/GPA/announcements | Partial | `portal_pages.dart` (`ParentDashboardPage`) | `/api/v1/me/parent/children`; cards and attendance exist; GPA/announcements incomplete |
| Per-child attendance/courses/results/assignments | Partial | `ParentChildSummaryPage`, `ParentChildGradesPage` | `/api/v1/me/parent/children/:studentId/{summary,grades,results}`; linked-child authorization exists; timetable/GPA/overdue status incomplete |
| Child data isolation | Works in server source | Parent pages | `linkedChild` checks `ParentStudentLink` for summary/grade/result endpoints |
| Profile/password | Works | `ParentPortalProfilePage` and Settings | Existing parent profile/password APIs |

## Cross-cutting

| Requirement | Status | Evidence |
|---|---|---|
| Real notifications, unread badge/dropdown, generated events | Partial | Persisted per-user table and list/unread/read endpoints exist; assignment, grading, absence, registration, and admin-enrollment triggers are wired. Flutter bell/dropdown, announcement/result-publish/low-attendance triggers, and seeded notification examples remain missing. |
| JWT expiry / role redirects / logout | Partial | Router role redirects and client logout exist; expired-token handling exists; backend does not check account deactivation |
| Consistent validation/error shape | Partial | Shared `{error:{message,code}}` helper and top-level handler exist; several CRUD routes rely on Prisma failures and return generic 500 |
| Pagination | Partial | Generic list helper supports pagination; portal-specific lists return unpaginated arrays |
| No mock fallback | Partial | Academic/portal repositories still contain `runRemoteOrMock`; app config has a use-mock-data setting, requiring audit/removal |
| Responsive layouts, dialogs, loading/error/empty states | Partial | State widgets are common; no browser/device walkthrough has confirmed overflow or all dialogs |

## Highest-priority gaps selected for follow-up

1. Remove user-visible mock-data fallback and make remote errors explicit.
2. Harden authentication and server-side validation/error handling against malformed requests.
3. Implement absent timetable management and announcements only if their UI/API surfaces can be added safely without a broad rewrite.
4. Wire the persisted notification APIs to a shared bell/dropdown in each role shell; add announcement, published-result, and low-attendance triggers with those modules.
