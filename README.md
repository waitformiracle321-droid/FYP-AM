# TechRive Academic Management System

Academic administration and learning portals for Admin, Teacher, Student, and Parent roles.

## Requirements

- Flutter stable with web support
- Node.js 20+
- PostgreSQL 14+

## Backend setup

1. Create a PostgreSQL database (the suggested name is `techrive_academic`).
2. Follow [TechRive-Backend/README.md](./TechRive-Backend/README.md) to configure `TechRive-Backend/.env`.
3. From `TechRive-Backend` run:

```powershell
npm install
npx prisma generate
npx prisma migrate deploy
npm run seed
npm run dev
```

The API is available at `http://localhost:4000/api`; versioned endpoints are under `/api/v1`. Keep the existing Prisma migration history and deploy schema updates with `prisma migrate deploy` (never use `prisma migrate reset`).

## Flutter web setup

From the repository root:

```powershell
flutter pub get
flutter run -d chrome --web-port=3000
```

The default API URL is `http://localhost:4000/api/v1`. To use another API URL:

```powershell
flutter run -d chrome --web-port=3000 --dart-define=API_BASE_URL=http://localhost:4000/api/v1
```

## Demo credentials

| Role | Email | Password |
| --- | --- | --- |
| Admin | `admin@techrive.com` | `Admin@123` |
| Teacher | `teacher@techrive.com` | `teacher123` |
| Student | `student@techrive.com` | `student123` |
| Parent | `parent@techrive.com` | `parent123` |

The backend seed is idempotent and prints these credentials when it completes.

Persisted, per-user notification endpoints are available for all four authenticated roles. Assignment, grading, absence, registration, and admin enrollment events are currently covered; the Flutter notification bell/dropdown and announcement/result-publication triggers remain in progress. See [backend API details](./TechRive-Backend/README.md) and [known issues](./docs/KNOWN_ISSUES.md).

## Application structure

```text
lib/                    Flutter client
  app/                  Router, role shells, and theme
  core/                 Shared models, API client, and widgets
  features/             Academic administration, authentication, and portals
TechRive-Backend/       Express/TypeScript API and Prisma schema, migrations, and seed
docs/                   Progress, walkthrough, and known issues
```

## Demo and project status

- [10-minute demo walkthrough](./docs/DEMO_SCRIPT.md)
- [Known issues and verification status](./docs/KNOWN_ISSUES.md)
- [Implementation progress](./docs/PROGRESS.md)
