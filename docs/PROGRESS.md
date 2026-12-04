# Academic App Progress

Last updated: 2026-11-26

## Final project gap audit (2026-11-25)

- Read this progress log, `docs/KNOWN_ISSUES.md`, and `lib/app/router/app_router.dart` before implementation. Completed a source audit of role routes, screen classes, repositories, Prisma schema, and Express endpoints; the per-screen Works/Partial/Missing/Broken inventory is in [GAP_REPORT.md](./GAP_REPORT.md).
- Audit outcome: core academic workflows exist, while timetable administration, announcements, user activation/management, persisted notifications, and several role-specific widgets/validations are missing or partial. Current progress entries represent source/live verification; the report explicitly distinguishes source presence from browser verification.
- No migration or database reset was performed in the audit phase.

## Full-stack audit (2026-11-26)

Reviewed `prisma/schema.prisma`, `prisma/seed.ts`, `src/server.ts`, `lib/app/router/app_router.dart`, Flutter repositories/providers, role screens, and the mock-data configuration before making this audit's implementation changes.

| Module / Requirement | Backend API (Done/Partial/Missing) | Flutter Screen (Done/Partial/Missing) | Live API Data (Yes/No) | Role-Guarded (Yes/No) |
|---|---|---|---|---|
| Login/JWT and role landing | Done | Done | Yes | Yes |
| Authenticated profile/password/logout | Partial (logout is client token-clear; profile/password API exist) | Done | Yes | Yes |
| Admin dashboard and academic reports | Done | Done | Yes | Yes |
| Academic departments/programs/courses | Partial (CRUD exists; generic collection GET lacked admin guard before this phase) | Partial (forms and search; page coverage varies) | Yes | Partial |
| Curriculum, semester mapping, prerequisites | Partial (CRUD exists; validation and mapping edges need broader audit) | Partial | Yes | Partial |
| Sessions and single active session | Partial (some create/toggle writes were not fully atomic before this phase) | Partial | Yes | Yes |
| Admin enrollment/prerequisite validation | Partial (admin writes did not enforce prerequisite graph) | Partial | Yes | Partial |
| Teachers/students/parents management | Partial (CRUD exists; account provisioning and validation gaps) | Partial | Yes | Partial |
| Teacher course/timetable | Done | Partial (timetable list rather than weekly grid) | Yes | Yes |
| Teacher attendance and grading | Partial (multi-record attendance write was not atomic) | Partial | Yes | Yes |
| Teacher materials uploads | Partial (ownership checked; file type/size restrictions absent) | Partial | Yes | Yes |
| Student courses/registration/timetable/attendance/grades/LMS | Partial (core APIs exist; registration transaction and pagination gaps) | Partial | Yes | Yes |
| Parent linked-child attendance/results/timetable | Partial (ownership check exists for summary/grades/results; timetable route absent) | Partial | Yes | Yes |
| Pagination on long lists | Partial (server accepts page/perPage but several portal lists are unbounded) | Partial (many lists paginate locally) | Yes | Yes |
| Loading/error/empty states and responsive screens | Partial (backend errors are enveloped) | Partial (no complete device/browser pass) | Yes | N/A |

### Hardcoded/mock-data inventory

These are source-defined fallback fixtures, not dashboard data. They are listed for transparency; this phase disables runtime mock fallback globally rather than deleting the fixture source from the repository.

| File | Lines | Inventory |
|---|---:|---|
| `lib/core/network/mock_db.dart` | 3-345 | In-memory fixture database: demo identity, departments, courses, curriculum, versions, prerequisites, materials, assignments, submissions, students, teachers, enrollments, parents, and sessions. |
| `lib/core/constants/app_constants.dart` | 38-42 | `USE_MOCK_DATA` build-time switch (default false). |
| `lib/core/network/api_client.dart` | 84-100 | `runRemoteOrMock` previously invoked mock callbacks on request failure or when the build flag was true. |
| `lib/features/auth/data/auth_repository.dart` | 17-44, 67, 71-101 | Demo login fallback, cached/mock user restore fallback, and mock profile/password callbacks. |
| `lib/features/academic/data/academic_repository.dart` | 67-1408 | Mock callbacks across academic read/write/report/session repository operations. |
| `lib/features/academic/presentation/course_catalog_page.dart` | 48-50, 89-92 | Static form defaults (`Fall 2026`, `Spring 2027`, Active); these are controls/default values, not records. |
| `lib/features/academic/presentation/enrollment_page.dart` | 48-49, 122 | Session-name fallback when the live session list is empty; this exposed a fake UI value. |
| `lib/features/academic/presentation/student_enrollment_page.dart` | 43-44 | Same fallback for student enrollment term. |
| `lib/features/academic/presentation/lms_page.dart` | 55-58, 131 | `CS101`, `0 KB`, and `System Administrator` form fallbacks; replace with live selections/explicit empty states. |
| `lib/features/academic/presentation/curriculum_page.dart` | 137 | Static session hint in a form, not a loaded record. |
| `lib/features/academic/presentation/timetable_management_page.dart` | 32 onward | Static day-of-week choices (required input options, not fake records). |
| `lib/features/portals/presentation/student_academic_pages.dart` | 131 onward | Static day-of-week choices (required input options). |

At audit time, the dashboard data provider itself called the authenticated API directly and had no mock callback. Seed fixtures use stable relational records; no test garbage strings were identified in the seed source.

## Phase 1 — Admin portal updates

- Added the admin Timetable Management page to the Academic router/sidebar with create/edit/delete controls and client-side 24-hour time validation.
- Added admin-only timetable list/create/update/delete endpoints. Server-side validation enforces valid days and time ranges; schedule overlaps are rejected with HTTP 409 when the same room or an assigned teacher conflicts.
- Prerequisite create/update now validate both courses and reject self-links or any edge that would introduce a cycle, including cycles through corequisite records. Session creation/activation now ensures only one session remains Active. Malformed JSON and common Prisma constraint/not-found errors now map to the shared JSON error envelope and appropriate 4xx statuses.
- HTTP verification: admin timetable GET/create/update/delete returned 200/201/200/204; overlapping room schedule returned 409; invalid time returned 400; wrong-role timetable request returned 403. A temporary prerequisite edge returned 201, its reverse was rejected with 409, and only the created edge was deleted (204). Invalid JSON returned 400.
- Validation: targeted Flutter analysis passed for the new page/router/sidebar. A backend `npx tsc --noEmit` attempt exceeded the one-minute command limit and was stopped; a subsequent backend type-check remains required. Admin campuses, user activation/management, announcements, report filter completeness, and full list search/pagination remain incomplete and are enumerated in `docs/GAP_REPORT.md`.

## Current phase status

- Phase 1: core known issues addressed. Parent endpoints and the requested admin CRUD routes were verified live; the modal lifecycle audit found and fixed one teacher marks-dialog issue. Targeted Dart analysis is clean; full `flutter analyze` previously exceeded the command limit.
- Phase 2: Student, Teacher, and Parent portal flows and real backend endpoints are present in source. Remaining: route-by-route integration and responsive UI verification.
- Phase 3: the idempotent seed covers 16 students, teacher records, five departments, five seeded programs, eight-semester courses, linked parents, enrollments, attendance, grades, assignments/submissions, materials, and timetable. Seed failures now set a non-zero process exit code. Backend `tsc --noEmit` passes. Remaining: broader endpoint input-validation/error-handling audit.
- Phase 4: backend and root setup documentation, demo walkthrough, and known-issues list are in place.

## Completed implementation

## Safety constraints

- Do not touch ERP code.
- Never run `prisma migrate reset`.
- Do not delete existing academic data. Seed operations must be idempotent and non-destructive.
- Run `flutter analyze` and `npx tsc --noEmit` once at the end of each phase; do not let either command hang beyond about one minute.
- Do not modify or apply any ERP migration; the existing ERP drop migration was already applied before the Academic-only migration.

## Implementation notes

- Role landing routes already exist in `lib/app/router/app_router.dart`.
- Attendance, timetable, and course-grade records are represented by additive Academic models and APIs.
- The seed uses non-destructive lookup/update/create operations.
- Role-aware sign-in and cross-portal route guards are implemented.
- Seed fixtures use non-destructive lookup/update/create logic, include attendance/grades/timetable, and print four demo login pairs.
- Student dashboard, course list, course registration with prerequisite checks, timetable, attendance, transcript, LMS material view/submission, and profile now use authenticated API calls.
- Added `Attendance`, `TimetableEntry`, and `CourseGrade` models plus optional submission fields in migration `20261010120000_portal_academics`.
- Migration status showed only `20261010120000_portal_academics` pending; it was applied with `prisma migrate deploy` after confirming the ERP drop migration was already applied. No reset was run.
- Teacher portal now includes course rosters, attendance marking, course-assessment marks, assignment management/grading, and multipart learning-material upload.
- Parent portal shows linked-child attendance, courses, assignment status, course results, assignment results, and profile.
- Academic Structure, Curriculum, and Prerequisites now have detail/edit/delete flows; server-side checks prevent deleting records that would cascade into linked academic data.
- Curriculum versions are tied to their selected curriculum, and visual-builder assignments are returned and upserted idempotently.
- Reports use database-backed queries and CSV file export; PDF export is not implemented.
- Admin LMS file uploads and student submissions use real multipart endpoints and stored file URLs.
- Session Management validates date ranges, confirms active-session changes/deletes, and preserves completed sessions when switching the active term.
- Added `GET /api/v1/academic/dashboard` (admin only) in `TechRive-Backend/src/server.ts`. It returns real Prisma `count`/`groupBy` data: `counts` (departments, programs, courses, curriculums, versions, materials, assignments), `coursesByDepartment`, `programsByDepartment`, `coursesByCategory`, `coursesByProgram`, `coursesBySemester` (Sem 1–8), `enrollmentTrends` (last 6 months, computed from `Enrollment.enrollmentDate`, 0 when empty), `assignmentsByStatus` (Draft, Published, Graded, Late, Hidden), and `recentActivity` (latest real enrollments, assignments, students, and courses with ISO timestamps). No numbers are hardcoded.
- New additive migration `20261010120000`-sibling `20261011120000_dashboard_analytics`: extends `CourseCategory` (Optional, Lab, General) and `AssignmentVisibility` (Graded, Late) enums, adds nullable `Course.programId` (+ index + FK) and defaulted `createdAt` on `Course` and `Assignment`. Applied with `prisma migrate deploy` (no reset, no edits to old migrations).
- Seed (`prisma/seed.ts`) extended idempotently and non-destructively: one program per department, extra courses across all departments/programs/categories and semesters 1–8, `Course.programId` backfilled, enrollments spread across the last 6 months with a growing trend (distinct per-month semester labels), and a mix of assignment statuses. Re-ran `prisma db seed` successfully.
- Dashboard backend (endpoint, migration, seed) was previously verified live against the running API with a clean backend type-check.
- Replaced the placeholder admin dashboard with a real `/academic/dashboard` consumer: seven endpoint-backed stats, department/program/category/semester/status charts, enrollment trend, recent academic activity, relative timestamps, and admin quick actions. Loading/error/empty states are shown, and custom-painted donut/line charts use theme colors without adding a package.
- The shared Dio client already attaches the stored Bearer token to all authenticated calls. Parent URLs match the backend `/me/parent/children/:studentId/{summary,grades}` routes; the server's `linkedChild` helper checks the parent-student link before returning a record. Added global handling for a 401 on an authenticated request to clear the expired session and trigger the router's login redirect. Live parent endpoint verification remains outstanding.
- Sign-in layout now scrolls on narrow/short viewports, and asynchronous error handling checks `mounted`. Added `/teacher/classroom`, which was already linked in teacher navigation, and restored Academic-only product branding.
- Backend seed shutdown now records a failing exit status after logging seed errors instead of resolving as a successful seed command.
- Fixed the authenticated password-change endpoint to accept the client's actual `PUT /users/password` method (while retaining the existing POST endpoint), enforce an eight-character minimum, and return errors through the shared handler. Teacher, Student, and Parent profile screens now link to account settings, where password changes are available with validation and duplicate-submit protection.
- Added root and backend setup/commands/credentials documentation, a 10-minute four-role demo script, and a known-issues/verification-gap list.
- Parent API requests were verified against the live database on 2026-11-24; see the verification section below.

## Admin dashboard data corrections (2026-11-23, historical snapshot)

- Kept the existing dashboard styling, section order, titles, and chart types. The greeting now uses the authenticated user's first name and time of day; the seven stats wrap to two columns on phones; semester labels are S1–S8; the assignment chart always includes Draft, Published, Graded, Late, and Hidden (including zero counts); activity comes from recent academic records and uses relative times.
- The dashboard provider directly requests `/academic/dashboard`; it does not use mock fallback. `lib/core/network/mock_db.dart` contains no ERP, payroll, or fee-payment text.
- Dashboard totals verified against the database after reseeding: 43 courses, with sums of 43 across department (24/7/7/5), program (22/7/7/5 plus 2 unassigned legacy records), category (Core 24, Elective 7, Optional 4, Lab 5, General 3), and semester (S1–S8: 7/5/6/6/6/4/5/4) groupings. The four canonical departments/programs are Business Administration/BBA, Computer Science/BCS, Electrical Engineering/BEE, and Mathematics/BM; all seeded programs are linked to their intended department. Programs-by-department totals 5, matching all programs.
- The 41 canonical seeded courses coexist with two pre-existing courses whose `programId` is null; these records were preserved and still appear in the all-course groupings. Enrollment counts for the six months ending November 2026 are Jun 4, Jul 6, Aug 36, Sep 38, Oct 40, Nov 42. The endpoint returns these actual monthly counts rather than smoothing or clamping them.
- Seed cleanup removed only records verified to have zero relationship counts: departments `BCS` and `CS`; programs `Bachelor of Business Administration`, `BS Electrical Engineering`, `BS Software Engineering` (two duplicate records), and `MS Computer Science`. No unlinked test department or program remains after cleanup. The noncanonical `Software Engineering` department was retained because it has one linked teacher; `BS Computer Science` was retained because it has linked students and a curriculum. The latest idempotent seed rerun removed no additional records and reported no linked cleanup candidates.
- Validation: `npx prisma db seed` completed successfully; backend `npx tsc --noEmit` completed successfully. `flutter analyze` was started once but exceeded the 60-second command limit and was stopped; editor diagnostics report no errors in the changed dashboard, endpoint, or seed files. No database reset or migration was run.

## Module continuation audit (2026-11-23)

- Continued the unfinished Admin module work in a live backend run. Verified successful authenticated API responses for departments, programs, courses, curricula, prerequisites, LMS materials, enrollments, reports, parents, student enrollment, teacher enrollment, sessions, and the dashboard.
- Backend module creation now rejects missing department, program, course, curriculum, student, teacher, and enrollment identifiers with clear 400-level messages. Session creates and updates validate date ranges, names, types, and statuses. Parent create/update validates email format, relationship/status values, duplicate email addresses, and linked student names.
- Delete protection now rejects departments, programs, students, teachers, and parents with linked academic records using the existing 409 `RECORD_IN_USE` error format. Live checks confirmed 409 responses for linked departments and students, while invalid parent emails and session ranges returned 400 responses.
- Parent edit preserves the existing parent status instead of silently changing it to Invited.
- Backend `npx tsc --noEmit` passed after the module changes. `flutter analyze` was started once and stopped after the 60-second limit without a reported result; editor diagnostics found no errors in the changed parent module.
- Remaining work: browser-driven CRUD/pagination/dialog verification for every sidebar page, and live end-to-end role walkthrough. No database reset or migration was used.

## Live verification and corrections (2026-11-24)

- Started `TechRive-Backend` with `npm run dev`; it reported listening on port 4000 and remains running. Ran `npx prisma db seed` once as requested. The final seed refinements below were not re-seeded to honor the one-run limit; equivalent dashboard data corrections were applied through the authenticated HTTP API without deleting linked data.
- Parent login returned 200. `GET /api/v1/me/parent/children`, and each linked child's `/summary` and `/grades` request returned 200 for `FA23-BCS-01` and `FA23-BCS-02`; no 401/403 occurred, so no token, path, or guard change was needed.
- Admin `GET /api/v1/academic/dashboard` returned 200. Counts: 5 departments, 6 programs, 43 courses, 3 curricula, 2 versions, 6 materials, and 15 assignments. Course grouping sums are 43 for department, program, category, and semester; programs-by-department sums to 6. The five assignment statuses are present: Draft 1, Published 11, Graded 1, Late 1, Hidden 1.
- Seed now includes Software Engineering as a department, links its `BSE` program, and assigns `SE101`, `SE201`, `SE301`, and `SE401` to that department/program. All five departments have courses: Computer Science 20, Business Administration 7, Electrical Engineering 7, Mathematics 5, and Software Engineering 4. Live totals remain 43 courses; program grouping includes 2 legacy unassigned courses.
- Enrollment trend seed logic now deterministically redistributes existing recent enrollments into a gradually increasing six-month series without deleting records. Verified live counts: Jun 25, Jul 26, Aug 27, Sep 28, Oct 29, Nov 31.
- Linked-record inventory: Computer Science (2 programs, 20 courses, 16 students, 9 teachers, 3 curricula); Software Engineering (1, 4, 0, 1, 0); Electrical Engineering (1, 7, 0, 1, 0); Business Administration (1, 7, 0, 0, 0); Mathematics (1, 5, 0, 0, 0). Programs: BS Computer Science (0 courses, 16 students, 1 curriculum); BBA (7, 0, 0); BM (5, 0, 0); BCS (18, 0, 2); BSE (4, 0, 0); BEE (7, 0, 0). No department or program has zero linked records under the requested relationship checks, so no existing department/program was deleted.
- Admin API CRUD smoke checks all passed: departments, courses, programs, curricula, prerequisites, parents, student enrollments, and teacher enrollments each returned 201 create, 200 update, and 204 delete. Temporary test records were confirmed absent afterward.
- Audited `showAppModal`/`showDialog` handling and controller ownership. Fixed the teacher classroom marks modal to use `AppModalForm` for all four controllers and `closeAppModal(dialogContext)` for its single guarded dismissal. No Payroll, Fee payment, or “Major created” text was found in `lib/`.
- Validation: backend `npx tsc --noEmit` passed; `flutter analyze lib/features/portals/teacher/teacher_classroom_page.dart` reported no issues. No migration or database reset was run.

## Admin dashboard and seed consistency verification (2026-11-26)

- Re-inspected the dashboard UI, `GET /api/v1/academic/dashboard`, Prisma schema, canonical seed, and mock-data configuration. The dashboard provider is a direct authenticated API call and has no mock fallback. `USE_MOCK_DATA` defaults to `false`; mock-fallback helpers do not affect this provider.
- Preserved the existing dashboard design and chart styling. Improved the phone layout for the program/category donut cards by stacking the chart and legend below 340 px of card width, preventing narrow-screen overflow. The dashboard already uses a 2-column phone stat grid, five assignment statuses including zeroes, dynamic first-name/time greeting, real academic activity, S1–S8 semester labels, and API-backed data.
- Searched mock and dashboard sources for ERP, payroll, and fee-payment text. No matching ERP, payroll, or fee-payment strings were present.
- Backfilled all courses that had a null `programId` by matching them to the corresponding canonical department program. The seed now performs this as a guarded idempotent update.
- Canonical seed programs remain BBA, BCS, BEE, and BM, with the existing linked legacy `BS Computer Science` and `BSE` records preserved because they have academic links. The seed no longer adds a Software Engineering department or BSE program fixture; existing linked records are retained.
- `npx prisma db seed` completed successfully. Cleanup logged zero deleted departments and zero deleted programs. `BSE` was preserved with four linked courses.
- Final database verification: 54 total courses. Course group sums are 54 for department (CS 24, EE 11, BA 9, SE 4, MATH 6), program (BCS 24, BEE 11, BBA 9, BSE 4, BM 6), category (Core 31, Elective 9, Lab 5, General 5, Optional 4), and semester (S1 10, S2 8, S3 6, S4 8, S5 6, S6 6, S7 5, S8 5). There are zero unassigned courses.
- Programs-by-department totals sum to six, matching the six existing programs. Every remaining department and program is linked or preserve-protected: no verified unlinked department/program was deleted.
- Six-month enrollment counts ending November 2026 verify as Jun 41, Jul 42, Aug 43, Sep 44, Oct 45, Nov 49, so the series is growing and no month drops to zero.
- Assignment status counts verify as Draft 1, Published 12, Graded 1, Late 1, Hidden 1.
- Commands: `flutter analyze` ran once and exceeded the 60-second limit before completion, so it was stopped. `npx tsc --noEmit` in `TechRive-Backend` passed. `npx prisma db seed` passed. No migration reset, migration apply, or record deletion with links was performed.

## Academic portal completion and live verification (2026-11-25)

- Seeded materials: the idempotent seed now upserts all six seeded learning materials with exact `/uploads/<filename>` paths and writes small text placeholders containing each material title and course code. It ran successfully from `TechRive-Backend`; `UPLOAD_DIR` is resolved once and shared by Multer and `express.static('/uploads')`. All six student-visible seeded files returned HTTP 200 and their content matched the stored title/course. A missing upload returned 404 to the HEAD preflight used by Flutter, which shows “File not available” instead of opening the raw server error. Teacher upload returned 201 and its new file downloaded with 200.
- Student dashboard now includes a real upcoming-assignment table and the transcript displays credit-weighted GPA. Parent per-child attendance summaries group records by course and display attendance percentages with a below-75% warning. Student course registration supports drop by marking enrollment `Dropped`, and re-registration upserts that same term enrollment rather than creating duplicate data. Teacher timetable is exposed through an authenticated endpoint and route.
- Teacher assignment seed deadlines now remain in the future relative to seeding so students have upcoming work and can submit/resubmit while deadlines are open. Submission endpoints reject past-deadline submissions. Assignment deletion is blocked with 409 when submissions are linked; the HTTP check confirmed the submitted test assignment was preserved.
- HTTP verification: teacher, student, parent, and admin login each returned 200. Student dashboard, enrollments, assignments, submissions, attendance, timetable, grades, registration, materials, and profile returned 200. Teacher courses, assignments, submissions, timetable, and materials returned 200. Parent children/profile and both linked children's summary/grades returned 200. Wrong-role calls returned 403.
- Write-flow verification: teacher attendance save/read returned 200/200; marks save returned 200; teacher assignment creation returned 201; student note submission returned 201; teacher grading returned 200 with the submission `Graded` and score 84; registration/drop returned 201/204 and the enrollment remained `Dropped`; teacher material upload/download returned 201/200. The linked assignment delete attempt returned 409, with no linked records removed.
- No Payroll, Fee payment, or “Major created” text was found in `lib/`. At the time of this 2026-11-25 snapshot, the notification bell remained hidden because no persisted notification endpoint existed; see the notifications backend slice below for the later API implementation. No migration or database reset was run in that earlier phase.
- Files changed for this phase: `TechRive-Backend/prisma/seed.ts`, `TechRive-Backend/src/server.ts`, `lib/core/network/uploaded_file_launcher.dart`, `lib/core/models/models.dart`, `lib/features/portals/data/portal_repository.dart`, `lib/features/portals/presentation/portal_providers.dart`, `lib/features/portals/presentation/portal_pages.dart`, `lib/app/router/app_router.dart`, `lib/features/portals/presentation/student_academic_pages.dart`, `lib/features/academic/data/academic_repository.dart`, and `lib/features/portals/teacher/teacher_classroom_page.dart`.
- Validation: backend `npm run build` passed; targeted `flutter analyze` across all nine changed Dart files reported no issues. Browser/device-level responsive-layout, modal repetition, and logout interaction testing was not performed; those remain the outstanding UI verification items.

## Phase 2 follow-up — Teacher and student guardrails (2026-11-25)

- Teacher attendance now rejects future dates in both read and save endpoints. The date picker is capped at today and includes a Mark all present action. Teacher dashboard includes today's classes, and the roster supports local search.
- Teacher materials now support edit and delete in the API and classroom UI. Edits can change title, type, course (within the logged-in teacher's assignments), and optionally replace the file. A temporary teacher material was uploaded, downloaded, updated and deleted over HTTP (201/200/200/204); its temporary local file and uploaded file were removed.
- Student registration now requires an active session, uses only that active session's name, checks prerequisites, prevents duplicate active registrations, and enforces an 18-credit semester cap on both catalog eligibility and API writes. Drop is scoped to the current active session. Live catalog returned 200 and clearly blocked registration because the demo student already has 18 credits; a write attempt returned the expected 409. No existing enrollment was changed for this check.
- HTTP verification: teacher future attendance read returned 400; material upload/download/update/delete returned 201/200/200/204; student registration catalog returned 200; an over-limit registration returned 409. No temporary database records or files remain from these checks.
- Validation: `npx tsc --noEmit` passed. Targeted Flutter analysis across the changed teacher and student portal files passed with no issues.
- Still partial: teacher attendance history endpoint, assessment definitions/class averages, weekly-grid timetables, announcements, complete LMS/assignment edge-case validation, and student course-detail/semester-GPA coverage. Parent timetable/GPA/overdue assignment views, persisted notifications, admin announcements/user activation, full filtering/pagination, browser responsiveness, dialog repetition and logout walkthrough remain outstanding; see [GAP_REPORT.md](./GAP_REPORT.md).

## SRS portal workflows and grade calculation (2026-11-26)

- Re-audited the `/student/registration`, `/student/assignments`, `/teacher/classroom`, and parent summary/timetable routes against their Flutter providers/repositories and role-guarded Express endpoints. The existing registration/drop UI, assignment submission modal, teacher grade-submissions connection, marks modal, linked-child attendance history, and selected-child timetable were already connected to authenticated APIs; no route redesign or database migration was needed.
- Corrected course-grade aggregation: marks are combined by course and term (sum of earned marks divided by sum of possible marks), then converted using the existing letter-grade/grade-point scale. Student dashboard/transcript and parent results now receive credit-weighted CGPA based on one aggregate grade per course-term, rather than counting each assessment as a separate course.
- Registration prerequisite checks now use the aggregate grade and require a recorded Final assessment meeting the configured minimum grade. This applies to student self-registration and admin enrollment validation; a Midterm alone is not treated as a passed prerequisite.
- Teacher grade writes now accept only Midterm, Sessional, or Final assessment names and continue to validate enrollment and mark ranges before upserting.
- Parent summary continues to expose the selected linked child's date-wise attendance; the separate read-only timetable endpoint and page remain restricted to linked children. No records were deleted or altered during verification.
- Live read-only API checks: student registration returned 54 courses; student transcript and linked-parent results included aggregate CGPA; teacher grade roster returned 25 students; parent summary returned 30 attendance rows and the timetable returned 3 entries. Student access to a teacher endpoint returned 403, an unmet-prerequisite registration returned 400, invalid teacher assessment returned 400, and an unlinked-child summary request returned 403.
- Assignment endpoints returned 14 student assignments and 12 teacher submissions. No existing submitted row matched the current demo student/teacher pair, so no submission or grade was created during this read-only verification. The existing form/API submission and grading flow remains in place.
- Changed in this continuation: `TechRive-Backend/src/server.ts`, `lib/features/portals/presentation/portal_pages.dart`, and this progress log. No schema or migration change.
- Validation: backend `npx tsc --noEmit` passed. Full `flutter analyze` reported five informational lints and no errors or warnings (web-only CSV import, collection literal, spread `toList`, interpolation braces, and a one-line conditional). Portal browser/mobile interaction testing remains outstanding.
- Parent attendance-history and weekly timetable requirements, previously noted as outstanding in the earlier follow-up section, are now implemented and live-read verified. Other historical gaps in that section remain.

## Notifications backend slice (2026-12-01)

- Added the additive `Notification` table with a cascading user relation, read timestamp, optional target route, and indexes for per-user chronological lists and unread counts. Migration `20261201090000_notifications` was applied with `npx prisma migrate deploy`; no reset or existing-record deletion was performed.
- Added authenticated `GET /api/v1/notifications` (paginated, optionally unread-only), `GET /api/v1/notifications/unread-count`, `PATCH /api/v1/notifications/:id/read`, and `PATCH /api/v1/notifications/read-all`. Reads and writes are scoped to the token's user ID; unauthorized requests return 401 and foreign notification IDs return 404.
- Notification events are generated for published assignments (admin and teacher create flows), newly graded assignment submissions (admin and teacher grading flows), newly recorded absences (student and linked parent accounts), student registration confirmations, and admin enrollment activation. Repeated grading/absence writes do not repeat the same event for unchanged state.
- HTTP verification: all four demo roles received 200 from list and unread-count routes; no-token access returned 401; student access to a teacher-only route returned 403. Temporary notification records verified list, unread count, single read, read-all, and per-user isolation, then were deleted. A temporary published assignment generated an enrolled-student notification and the assignment plus its generated notifications were deleted afterward.
- Backend `npx tsc --noEmit` passed. The backend was started with `npm run dev` and verified over HTTP on port 4000.
- No Dart files changed in this slice, so Flutter analysis was not applicable. A browser walkthrough of the notification dropdown remains outstanding because the UI is not wired yet.
- Deliberate scope boundary: result notifications are not emitted from grade entry because course-result publishing does not exist yet; low-attendance threshold jobs and announcements are also absent. The notification bell/dropdown is not yet wired into the four Flutter shells, and no notification fixtures are seeded. Those remain incomplete rather than being represented as finished.
- Files changed in this slice: `TechRive-Backend/prisma/schema.prisma`, `TechRive-Backend/prisma/migrations/20261201090000_notifications/migration.sql`, `TechRive-Backend/src/server.ts`, `TechRive-Backend/src/utils/notifications.ts`, `TechRive-Backend/README.md`, `docs/DEMO_SCRIPT.md`, `docs/GAP_REPORT.md`, `docs/KNOWN_ISSUES.md`, `docs/PROGRESS.md`, and the root `README.md`.
