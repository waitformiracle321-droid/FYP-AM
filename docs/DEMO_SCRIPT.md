# TechRive Academic Management System — 10-Minute Demo

## Before the demo

- Start PostgreSQL and configure `TechRive-Backend/.env`.
- From `TechRive-Backend`, run `npm install`, `npx prisma generate`, `npx prisma migrate deploy`, `npm run seed`, and `npm run dev`.
- From the repository root, run `flutter pub get` and `flutter run -d chrome --web-port=3000`.
- Open `http://localhost:3000`. The demo records are seeded idempotently; avoid deleting the demo student or linked records before the walkthrough.

## Walkthrough

### 0:00–1:00 — Sign in as Admin

Sign in with `admin@techrive.com` / `Admin@123`. Show the live Academic Dashboard: endpoint-backed counts, department/program/category charts, semester and assignment charts, enrollment trend, and recent activity. Point out that quick actions open Academic Structure, Course Catalog, Curriculum, and Reports.

### 1:00–3:00 — Add an academic course and student

1. Open **Course Catalog** and create a course with a unique code, title, department, semester, credits, and category. Use the form's required-field validation.
2. Open **Student Enrollment** and create an active student with a unique roll number, name, department, program, and semester.
3. Show that the list refreshes to include the saved records.

For the remaining portal steps, use the seeded Student and Parent accounts so that course registrations, attendance, grades, and parent-child links are already present.

### 3:00–5:00 — Register as Student

Sign out and sign in with `student@techrive.com` / `student123`. Show the dashboard's enrolled courses, attendance, CGPA, and upcoming assignments. Open **Course Registration** and inspect the prerequisite information; the seeded student has completed the prerequisite for the next course. Register for an eligible course and show the refreshed course list/dashboard.

### 5:00–7:30 — Record attendance and marks as Teacher

Sign out and sign in with `teacher@techrive.com` / `teacher123`. Open **Classroom** (Attendance, Course Marks, and Learning Materials). Select an assigned course and date, mark a student Present/Absent/Late, and save. Reopen the same course/date to demonstrate that saved attendance can be edited. Open Course Marks, enter a score and total marks for a student, and save.

### 7:30–9:30 — Review results as Parent

Sign out and sign in with `parent@techrive.com` / `parent123`. Open **Dashboard** and choose a linked child. Show the child's academic summary, course list, attendance, assignment status, and graded results. Only students linked to this parent are available through the parent endpoints.

### 9:30–10:00 — Close

Show the role-specific navigation and logout behavior. Summarize that the four portals share authenticated API data and that the demo database can be reseeded without resetting or deleting migrations. The notification API is persisted and role-authenticated, but its bell/dropdown is not yet connected to the UI; do not present it as a visible demo feature.

## Credentials

| Role | Email | Password |
| --- | --- | --- |
| Admin | `admin@techrive.com` | `Admin@123` |
| Teacher | `teacher@techrive.com` | `teacher123` |
| Student | `student@techrive.com` | `student123` |
| Parent | `parent@techrive.com` | `parent123` |
