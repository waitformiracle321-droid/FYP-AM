# TechRive Academic Management System — Backend

Node.js, Express, TypeScript, Prisma, and PostgreSQL API for the Academic Management System.

## Requirements

- Node.js 20+
- PostgreSQL 14+
- Flutter web toolchain for the client (see the root README)

## Configure and run

From this directory, install dependencies and create the environment file:

```powershell
npm install
Copy-Item .env.example .env
```

Set these values in `.env`:

| Variable | Purpose |
| --- | --- |
| `DATABASE_URL` | PostgreSQL connection string, including the database name and `schema=public` |
| `JWT_SECRET` | Long, random secret used to sign access tokens |
| `PORT` | API port; defaults to `4000` |
| `CORS_ORIGINS` | Comma-separated allowed web origins; includes `http://localhost:3000` for development |
| `UPLOAD_DIR` | Directory for uploaded course materials and assignment files |

Generate Prisma Client, apply the checked-in migrations, seed demo data, and start the development server:

```powershell
npx prisma generate
npx prisma migrate deploy
npm run seed
npm run dev
```

Do not use `prisma migrate reset`. Preserve the existing migration history; schema changes must be additive migrations and deployed with `prisma migrate deploy`.

The API base URL is `http://localhost:4000/api`, with versioned routes under `/api/v1`. The Flutter app defaults to `http://localhost:4000/api/v1`; override it with Flutter's `--dart-define=API_BASE_URL=...` when needed. Development CORS permits localhost web origins.

Authenticated notification routes are available to all four roles:

- `GET /api/v1/notifications?page=1&perPage=20` (optional `unreadOnly=true`)
- `GET /api/v1/notifications/unread-count`
- `PATCH /api/v1/notifications/:id/read`
- `PATCH /api/v1/notifications/read-all`

Notification records are private to the authenticated user. Current event triggers cover published assignment creation, assignment grading, newly recorded absences, student registration, and admin enrollment activation. The Flutter bell/dropdown and announcement, published-result, and low-attendance triggers are not implemented yet.

## Demo accounts

| Role | Email | Password |
| --- | --- | --- |
| Admin | `admin@techrive.com` | `Admin@123` |
| Teacher | `teacher@techrive.com` | `teacher123` |
| Student | `student@techrive.com` | `student123` |
| Parent | `parent@techrive.com` | `parent123` |

The seed is designed to be re-run without deleting academic records. It prints these credentials after successful completion.

## Useful commands

```powershell
npm run build
npx tsc --noEmit
npx prisma studio
npm start
```

`npm run build` emits the production server to `dist/`; `npm start` serves it. Protected API routes require a valid Bearer access token. List endpoints use `{ data, page, perPage, total }`; errors use `{ error: { message, code } }`.

## Project structure

```text
prisma/
  migrations/   Checked-in additive schema history
  schema.prisma PostgreSQL data model
  seed.ts       Idempotent academic demo data
src/
  server.ts     Versioned Express API, authentication, and route handlers
uploads/        Local development uploads
```
