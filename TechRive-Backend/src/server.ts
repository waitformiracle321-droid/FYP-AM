import 'dotenv/config';
import express, { NextFunction, Request, Response } from 'express';
import cors from 'cors';
import bcrypt from 'bcrypt';
import jwt from 'jsonwebtoken';
import multer from 'multer';
import { PrismaClient, Prisma } from '@prisma/client';
import { mkdirSync } from 'node:fs';
import { unlink } from 'node:fs/promises';
import { basename, extname, resolve } from 'node:path';
import {
  notifyCourseStudents,
  notifyStudentAndParents,
} from './utils/notifications.js';

const prisma = new PrismaClient();
const app = express();
const port = Number(process.env.PORT ?? 4000);
const secret = process.env.JWT_SECRET ?? 'development-secret-change-me';
const uploadDir = resolve(process.env.UPLOAD_DIR ?? 'uploads');
mkdirSync(uploadDir, { recursive: true });
const allowedUploadTypes: Record<string, string[]> = {
  '.pdf': ['application/pdf'],
  '.doc': ['application/msword', 'application/octet-stream'],
  '.docx': ['application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'application/zip'],
  '.ppt': ['application/vnd.ms-powerpoint', 'application/octet-stream'],
  '.pptx': ['application/vnd.openxmlformats-officedocument.presentationml.presentation', 'application/zip'],
  '.png': ['image/png'],
  '.jpg': ['image/jpeg'],
  '.jpeg': ['image/jpeg'],
  '.gif': ['image/gif'],
  '.webp': ['image/webp'],
};
const upload = multer({
  dest: uploadDir,
  limits: { fileSize: 10 * 1024 * 1024 },
  fileFilter: (_req, file, callback) => {
    const extension = extname(file.originalname).toLowerCase();
    if (!allowedUploadTypes[extension]?.includes(file.mimetype)) {
      return callback(Object.assign(new Error('Unsupported file type'), { code: 'INVALID_FILE_TYPE' }));
    }
    callback(null, true);
  },
});

type AuthedRequest = Request & { user?: { id: string; role: string } };
app.use(cors({
  origin: true,
  credentials: true,
  methods: ['GET', 'HEAD', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization'],
}));
app.use(express.json());
app.use('/uploads', express.static(uploadDir));

const fail = (res: Response, message: string, code = 'BAD_REQUEST', status = 400) =>
  res.status(status).json({ error: { message, code } });
const parseCourseCodes = (value: unknown): string[] | null => {
  if (value == null) return [];
  if (!Array.isArray(value) || value.some((code) => typeof code !== 'string' || !code.trim())) return null;
  return [...new Set(value.map((code: string) => code.trim()))];
};
const auth = (req: AuthedRequest, res: Response, next: NextFunction) => {
  const value = req.headers.authorization;
  if (!value?.startsWith('Bearer ')) return fail(res, 'Authentication required', 'UNAUTHORIZED', 401);
  try {
    const payload = jwt.verify(value.slice(7), secret) as { sub: string; role: string };
    req.user = { id: payload.sub, role: payload.role };
    next();
  } catch { return fail(res, 'Invalid or expired token', 'UNAUTHORIZED', 401); }
};
const adminOnly = (req: AuthedRequest, res: Response, next: NextFunction) =>
  req.user?.role === 'Admin' ? next() : fail(res, 'Administrator access required', 'FORBIDDEN', 403);
const roleOnly = (role: string) => (req: AuthedRequest, res: Response, next: NextFunction) =>
  req.user?.role === role ? next() : fail(res, `${role} access required`, 'FORBIDDEN', 403);
const page = (req: Request) => {
  const requestedPage = Number(req.query.page ?? 1);
  const requestedPerPage = Number(req.query.perPage ?? req.query.limit ?? 50);
  return {
    page: Number.isInteger(requestedPage) && requestedPage > 0 ? requestedPage : 1,
    perPage: Number.isInteger(requestedPerPage) && requestedPerPage > 0
      ? Math.min(100, requestedPerPage)
      : 50,
  };
};
const pageArray = <T>(items: T[], req: Request) => {
  if (req.query.page == null && req.query.perPage == null) {
    return {
      data: items,
      page: 1,
      perPage: items.length || 50,
      total: items.length,
    };
  }
  const { page: currentPage, perPage } = page(req);
  const start = (currentPage - 1) * perPage;
  return {
    data: items.slice(start, start + perPage),
    page: currentPage,
    perPage,
    total: items.length,
  };
};
const sendPage = <T>(res: Response, items: T[], req: Request) =>
  res.json(pageArray(items, req));
const list = async (res: Response, query: any, req: Request) => {
  const requestedPagination = req.query.page != null || req.query.perPage != null;
  const { page: currentPage, perPage } = page(req);
  const [data, total] = await Promise.all([
    query.findMany(requestedPagination
      ? { skip: (currentPage - 1) * perPage, take: perPage }
      : {}),
    query.count(),
  ]);
  res.json({
    data,
    page: requestedPagination ? currentPage : 1,
    perPage: requestedPagination ? perPage : total || 50,
    total,
  });
};
const id = (req: Request) => String(req.params.id ?? req.params.courseId ?? req.params.studentId ?? '');
const param = (req: Request, name: string) => String(req.params[name] ?? '');
const enumValue = (value: unknown, fallback: string) => String(value ?? fallback).replaceAll(' ', '');
const assignmentVisibility = (value: unknown): 'Published' | 'Draft' => {
  const visibility = String(value ?? 'Published');
  return visibility === 'Draft' ? 'Draft' : 'Published';
};
const teacherOf = (userId: string) => prisma.teacher.findUniqueOrThrow({ where: { userId } });
const studentOf = (userId: string) => prisma.student.findUniqueOrThrow({ where: { userId } });
const parentOf = (userId: string) => prisma.parent.findUniqueOrThrow({ where: { userId } });
const safeUser = { id: true, fullName: true, username: true, email: true, role: true, photoUrl: true, systemRole: true, twoFactorEnabled: true } as const;
const enrollmentPrerequisiteError = async (
  tx: Prisma.TransactionClient,
  studentId: string,
  courseId: string,
) => {
  const course = await tx.course.findUnique({
    where: { id: courseId },
    include: {
      prerequisites: {
        where: { type: 'prerequisite' },
        include: { prerequisiteCourse: { select: { code: true } } },
      },
    },
  });
  if (!course) return 'Course was not found';
  if (!course.prerequisites.length) return null;
  const grades = await tx.courseGrade.findMany({
    where: { studentId, courseId: { in: course.prerequisites.map((item) => item.prerequisiteCourseId) } },
    select: { courseId: true, term: true, assessment: true, marks: true, totalMarks: true },
  });
  const summaries = summarizeCourseGrades(grades);
  const unmet = course.prerequisites.find((item) => {
    const grade = summaries.find((record) =>
      record.courseId === item.prerequisiteCourseId &&
      record.assessments.includes('Final'));
    return !grade ||
      grade.gradePoints < gradePointFor(item.minimumGrade);
  });
  return unmet
    ? `Prerequisite not met: ${unmet.prerequisiteCourse.code} requires ${unmet.minimumGrade}`
    : null;
};

app.post('/api/v1/auth/login', async (req, res) => {
  const user = await prisma.user.findUnique({ where: { email: String(req.body.email ?? '').toLowerCase() } });
  if (!user || !(await bcrypt.compare(String(req.body.password ?? ''), user.passwordHash))) return fail(res, 'Invalid email or password', 'INVALID_CREDENTIALS', 401);
  const token = jwt.sign({ sub: user.id, role: user.role }, secret, { expiresIn: '8h' });
  const { passwordHash, ...safe } = user;
  res.json({ token, user: safe });
});
app.use('/api/v1', auth);
app.get('/api/v1/notifications', async (req: AuthedRequest, res, next) => {
  try {
    const currentPage = page(req);
    const unreadOnly = String(req.query.unreadOnly ?? '') === 'true';
    const where = {
      userId: req.user!.id,
      ...(unreadOnly ? { readAt: null } : {}),
    };
    const [data, total, unreadCount] = await Promise.all([
      prisma.notification.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip: (currentPage.page - 1) * currentPage.perPage,
        take: currentPage.perPage,
      }),
      prisma.notification.count({ where }),
      prisma.notification.count({
        where: { userId: req.user!.id, readAt: null },
      }),
    ]);
    res.json({ data, page: currentPage.page, perPage: currentPage.perPage, total, unreadCount });
  } catch (e) { next(e); }
});
app.get('/api/v1/notifications/unread-count', async (req: AuthedRequest, res, next) => {
  try {
    const count = await prisma.notification.count({
      where: { userId: req.user!.id, readAt: null },
    });
    res.json({ count });
  } catch (e) { next(e); }
});
app.patch('/api/v1/notifications/read-all', async (req: AuthedRequest, res, next) => {
  try {
    const result = await prisma.notification.updateMany({
      where: { userId: req.user!.id, readAt: null },
      data: { readAt: new Date() },
    });
    res.json({ updated: result.count });
  } catch (e) { next(e); }
});
app.patch('/api/v1/notifications/:id/read', async (req: AuthedRequest, res, next) => {
  try {
    const notificationId = param(req, 'id');
    const existing = await prisma.notification.findFirst({
      where: { id: notificationId, userId: req.user!.id },
      select: { id: true, readAt: true },
    });
    if (!existing) return fail(res, 'Notification was not found', 'NOT_FOUND', 404);
    if (!existing.readAt) {
      await prisma.notification.update({
        where: { id: existing.id },
        data: { readAt: new Date() },
      });
    }
    res.sendStatus(204);
  } catch (e) { next(e); }
});
app.get('/api/v1/me/teacher/timetable', roleOnly('Teacher'), async (req: AuthedRequest, res, next) => {
  try {
    const teacher = await teacherOf(req.user!.id);
    sendPage(res, await prisma.timetableEntry.findMany({
        where: { course: { teacherAssignments: { some: { teacherId: teacher.id } } } },
        include: { course: true },
        orderBy: [{ dayOfWeek: 'asc' }, { startTime: 'asc' }],
      }), req);
  } catch (e) { next(e); }
});
type ParsedTimetableEntry =
  | { valid: false; error: string }
  | { valid: true; courseId: string; room: string; dayOfWeek: number; startTime: string; endTime: string };
const parseTimetableEntry = (body: Record<string, unknown>): ParsedTimetableEntry => {
  const courseId = String(body.courseId ?? '').trim();
  const room = String(body.room ?? '').trim();
  const dayOfWeek = Number(body.dayOfWeek);
  const startTime = String(body.startTime ?? '').trim();
  const endTime = String(body.endTime ?? '').trim();
  if (!courseId || !room) return { valid: false, error: 'Choose a course and enter a room' };
  if (!Number.isInteger(dayOfWeek) || dayOfWeek < 1 || dayOfWeek > 7) return { valid: false, error: 'Choose a valid day of the week' };
  if (!/^([01]\d|2[0-3]):[0-5]\d$/.test(startTime) || !/^([01]\d|2[0-3]):[0-5]\d$/.test(endTime) || startTime >= endTime) {
    return { valid: false, error: 'Enter valid 24-hour times with the end after the start' };
  }
  return { valid: true, courseId, room, dayOfWeek, startTime, endTime };
};
app.get('/api/v1/academic/timetable', adminOnly, async (req, res, next) => {
  try {
    sendPage(res, await prisma.timetableEntry.findMany({
        include: { course: { include: { teacherAssignments: { include: { teacher: true } } } } },
        orderBy: [{ dayOfWeek: 'asc' }, { startTime: 'asc' }],
      }), req);
  } catch (e) { next(e); }
});
const findTimetableClash = async (
  entry: { courseId: string; dayOfWeek: number; startTime: string; endTime: string; room: string },
  excludeId?: string,
) => {
  const conflicts = await prisma.timetableEntry.findMany({
    where: {
      dayOfWeek: entry.dayOfWeek,
      startTime: { lt: entry.endTime },
      endTime: { gt: entry.startTime },
      ...(excludeId ? { id: { not: excludeId } } : {}),
    },
    include: { course: { include: { teacherAssignments: true } } },
  });
  const teacherIds = new Set((await prisma.teacherCourseAssignment.findMany({
    where: { courseId: entry.courseId },
    select: { teacherId: true },
  })).map((assignment) => assignment.teacherId));
  return conflicts.find((conflict) =>
    conflict.room.toLowerCase() === entry.room.toLowerCase() ||
    conflict.course.teacherAssignments.some((assignment) => teacherIds.has(assignment.teacherId)),
  );
};
app.post('/api/v1/academic/timetable', adminOnly, async (req, res, next) => {
  try {
    const entry = parseTimetableEntry(req.body);
    if (!entry.valid) return fail(res, entry.error);
    const { valid: _valid, ...data } = entry;
    const course = await prisma.course.findUnique({ where: { id: data.courseId } });
    if (!course) return fail(res, 'Course was not found', 'NOT_FOUND', 404);
    const clash = await findTimetableClash(data);
    if (clash) return fail(res, `Timetable clashes with ${clash.course.code} in ${clash.room}`, 'TIMETABLE_CLASH', 409);
    res.status(201).json(await prisma.timetableEntry.create({ data, include: { course: true } }));
  } catch (e) { next(e); }
});
app.put('/api/v1/academic/timetable/:id', adminOnly, async (req, res, next) => {
  try {
    const recordId = id(req);
    const entry = parseTimetableEntry(req.body);
    if (!entry.valid) return fail(res, entry.error);
    const { valid: _valid, ...data } = entry;
    const existing = await prisma.timetableEntry.findUnique({ where: { id: recordId } });
    if (!existing) return fail(res, 'Timetable entry was not found', 'NOT_FOUND', 404);
    const course = await prisma.course.findUnique({ where: { id: data.courseId } });
    if (!course) return fail(res, 'Course was not found', 'NOT_FOUND', 404);
    const clash = await findTimetableClash(data, recordId);
    if (clash) return fail(res, `Timetable clashes with ${clash.course.code} in ${clash.room}`, 'TIMETABLE_CLASH', 409);
    res.json(await prisma.timetableEntry.update({ where: { id: recordId }, data, include: { course: true } }));
  } catch (e) { next(e); }
});
app.delete('/api/v1/academic/timetable/:id', adminOnly, async (req, res, next) => {
  try {
    const existing = await prisma.timetableEntry.findUnique({ where: { id: id(req) }, select: { id: true } });
    if (!existing) return fail(res, 'Timetable entry was not found', 'NOT_FOUND', 404);
    await prisma.timetableEntry.delete({ where: { id: existing.id } });
    res.sendStatus(204);
  } catch (e) { next(e); }
});
app.get('/api/v1/auth/me', async (req: AuthedRequest, res) => res.json(await prisma.user.findUnique({ where: { id: req.user!.id }, select: { id: true, fullName: true, username: true, email: true, role: true, photoUrl: true, systemRole: true, twoFactorEnabled: true } })));
app.post('/api/v1/auth/logout', (_req, res) => res.sendStatus(204));
const changePassword = async (req: AuthedRequest, res: Response, next: NextFunction) => {
  try {
    const currentPassword = String(req.body.currentPassword ?? '');
    const newPassword = String(req.body.newPassword ?? '');
    if (newPassword.length < 8) return fail(res, 'New password must be at least 8 characters', 'INVALID_PASSWORD');
    const user = await prisma.user.findUnique({ where: { id: req.user!.id } });
    if (!user || !(await bcrypt.compare(currentPassword, user.passwordHash))) return fail(res, 'Current password is incorrect', 'INVALID_PASSWORD');
    await prisma.user.update({ where: { id: user.id }, data: { passwordHash: await bcrypt.hash(newPassword, 12) } });
    res.sendStatus(204);
  } catch (error) {
    next(error);
  }
};
app.post('/api/v1/auth/change-password', changePassword);
app.patch('/api/v1/auth/2fa', async (req: AuthedRequest, res, next) => {
  try {
    if (typeof req.body.enabled !== 'boolean') return fail(res, 'Two-factor setting must be true or false');
    res.json(await prisma.user.update({ where: { id: req.user!.id }, data: { twoFactorEnabled: req.body.enabled }, select: { twoFactorEnabled: true } }));
  } catch (e) { next(e); }
});
app.put('/api/v1/users/profile', async (req: AuthedRequest, res, next) => {
  try {
    const fullName = String(req.body.fullName ?? '').trim();
    const username = String(req.body.username ?? '').trim();
    const email = String(req.body.email ?? '').trim().toLowerCase();
    if (!fullName || !username || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) return fail(res, 'Enter a name, username, and valid email address');
    res.json(await prisma.user.update({ where: { id: req.user!.id }, data: { fullName, username, email }, select: safeUser }));
  } catch (e) { next(e); }
});
app.put('/api/v1/users/password', changePassword);
app.patch('/api/v1/users/:id/settings', async (req: AuthedRequest, res) => {
  if (id(req) !== req.user!.id) return fail(res, 'User settings access denied', 'FORBIDDEN', 403);
  res.json({ id: req.user!.id });
});
app.post('/api/v1/users/:id/photo', upload.single('photo'), async (req: AuthedRequest, res, next) => {
  try {
    if (id(req) !== req.user!.id) return fail(res, 'Profile photo access denied', 'FORBIDDEN', 403);
    res.json(await prisma.user.update({ where: { id: req.user!.id }, data: { photoUrl: req.file ? `/uploads/${req.file.filename}` : undefined }, select: { photoUrl: true } }));
  } catch (e) { next(e); }
});

const resource = (name: string, path: string, options: { admin?: boolean; include?: any } = {}) => {
  const model = (prisma as any)[name];
  const adminGuard = options.admin ? adminOnly : (_req: Request, _res: Response, next: NextFunction) => next();
  const uploadMiddleware = name === 'learningMaterial' ? upload.single('file') : (_req: Request, _res: Response, next: NextFunction) => next();
  app.get(`/api/v1${path}`, adminGuard, async (req, res, next) => {
    try {
      const where: any = {};
      const search = String(req.query.search ?? '').trim();
      if (name === 'course') {
        if (req.query.department) where.department = { name: String(req.query.department) };
        if (req.query.semester) where.semester = String(req.query.semester);
        if (req.query.category) where.category = String(req.query.category).replaceAll(' ', '');
        if (req.query.status) where.status = String(req.query.status);
        if (search) where.OR = [{ code: { contains: search, mode: 'insensitive' } }, { title: { contains: search, mode: 'insensitive' } }];
      } else if (name === 'enrollment') {
        if (req.query.course) where.course = { code: String(req.query.course) };
        if (req.query.semester) where.semester = String(req.query.semester);
        if (req.query.status) where.status = String(req.query.status);
        if (search) where.OR = [{ student: { fullName: { contains: search, mode: 'insensitive' } } }, { student: { rollNo: { contains: search, mode: 'insensitive' } } }];
      } else if (name === 'student') {
        if (req.query.department) where.department = { name: String(req.query.department) };
        if (req.query.program) where.program = { name: String(req.query.program) };
        if (req.query.semester) where.semester = String(req.query.semester);
        if (req.query.status) where.status = String(req.query.status);
        if (search) where.OR = [{ fullName: { contains: search, mode: 'insensitive' } }, { rollNo: { contains: search, mode: 'insensitive' } }];
      } else if (name === 'teacher') {
        if (req.query.department) where.department = { name: String(req.query.department) };
        if (req.query.designation) where.designation = String(req.query.designation);
        if (req.query.status) where.status = String(req.query.status).replaceAll(' ', '');
        if (search) where.OR = [{ fullName: { contains: search, mode: 'insensitive' } }, { employeeId: { contains: search, mode: 'insensitive' } }];
      } else if (search) {
        const fields = name === 'department' || name === 'program' || name === 'session' ? ['name'] : ['title', 'code'];
        where.OR = fields.map((field) => ({ [field]: { contains: search, mode: 'insensitive' } }));
      }
      await list(res, { findMany: (args: any) => model.findMany({ ...args, where, include: options.include }), count: () => model.count({ where }) }, req);
    } catch (e) { next(e); }
  });
  app.post(`/api/v1${path}`, adminGuard, uploadMiddleware, async (req: AuthedRequest, res, next) => {
    try {
      const body = req.body as Record<string, any>;
      const data: Record<string, any> = { ...body };
      if (name === 'department' && !String(data.name ?? '').trim()) return fail(res, 'Department name is required');
      if (name === 'program' && (!String(data.name ?? '').trim() || !String(data.department ?? data.departmentId ?? '').trim())) return fail(res, 'Program name and department are required');
      if (name === 'course' && (!String(data.code ?? '').trim() || !String(data.title ?? '').trim() || !String(data.department ?? data.departmentId ?? '').trim())) return fail(res, 'Course code, title, and department are required');
      if (name === 'curriculum' && (!String(data.code ?? '').trim() || !String(data.title ?? '').trim() || !String(data.department ?? data.departmentId ?? '').trim() || !String(data.program ?? data.programId ?? '').trim())) return fail(res, 'Curriculum code, title, department, and program are required');
      if (name === 'student' && (!String(data.fullName ?? '').trim() || !String(data.rollNo ?? '').trim() || !String(data.department ?? data.departmentId ?? '').trim() || !String(data.program ?? data.programId ?? '').trim())) return fail(res, 'Student name, roll number, department, and program are required');
      if (name === 'teacher' && (!String(data.fullName ?? '').trim() || !String(data.employeeId ?? '').trim() || !String(data.email ?? '').trim() || !String(data.department ?? data.departmentId ?? '').trim())) return fail(res, 'Teacher name, employee ID, email, and department are required');
      if (name === 'enrollment' && (!String(data.studentId ?? data.rollNo ?? '').trim() || !String(data.courseId ?? data.course ?? '').trim() || !String(data.semester ?? '').trim())) return fail(res, 'Student, course, and semester are required');

      if (name === 'curriculumVersion') {
        data.createdById = req.user!.id;
        data.curriculumId = data.curriculumId ?? (await prisma.curriculum.findFirstOrThrow()).id;
        data.status = String(data.status ?? 'active').toLowerCase() === 'archived' ? 'archived' : 'active';
        delete data.createdBy;
      }
      if (name === 'learningMaterial') {
        data.uploadedById = req.user!.id;
        data.courseId = data.courseId ?? (await prisma.course.findUniqueOrThrow({ where: { code: String(data.course) } })).id;
        data.fileSize = req.file?.size ?? (data.fileSize == null
            ? null
            : Number.parseInt(String(data.fileSize).replace(/[^0-9]/g, ''), 10) || 0);
        if (req.file) data.fileUrl = `/uploads/${req.file.filename}`;
        delete data.course;
        delete data.uploadedBy;
      }
      if (name === 'assignment') {
        data.courseId = data.courseId ?? (await prisma.course.findUniqueOrThrow({ where: { code: String(data.course) } })).id;
        data.dueDate = new Date(data.dueDate ?? data.deadline);
        data.totalMarks = Number(data.totalMarks ?? data.maxPoints ?? 100);
        data.visibilityStatus = data.visibilityStatus ?? data.visibility ?? 'Published';
        if (!Number.isFinite(data.dueDate.getTime())) return fail(res, 'Enter a valid assignment due date');
        if (!Number.isInteger(data.totalMarks) || data.totalMarks <= 0) return fail(res, 'Total marks must be a positive whole number');
        if (!['Published', 'Draft', 'Hidden', 'Graded', 'Late'].includes(String(data.visibilityStatus))) return fail(res, 'Choose a valid assignment status');
        delete data.course;
        delete data.deadline;
        delete data.maxPoints;
        delete data.visibility;
        delete data.status;
      }
      if (name === 'course') {
        data.departmentId = data.departmentId ?? (await prisma.department.findFirstOrThrow({ where: { name: String(data.department) } })).id;
        if (data.program || data.programId) {
          const program = await prisma.program.findFirstOrThrow({
            where: data.programId ? { id: String(data.programId) } : { name: String(data.program) },
          });
          if (program.departmentId !== data.departmentId) return fail(res, 'Course program must belong to the selected department');
          data.programId = program.id;
        }
        if (!['Core', 'Elective', 'Optional', 'Lab', 'General'].includes(String(data.category ?? 'Core').replaceAll(' ', ''))) return fail(res, 'Choose a valid course category');
        if (!['Active', 'Inactive'].includes(String(data.status ?? 'Active'))) return fail(res, 'Choose a valid course status');
        if (!/^[1-8]$/.test(String(data.semester ?? ''))) return fail(res, 'Semester must be between 1 and 8');
        data.category = String(data.category ?? 'Core').replaceAll(' ', '');
        delete data.department;
        delete data.program;
      }
      if (name === 'curriculum') {
        data.departmentId = data.departmentId ?? (await prisma.department.findFirstOrThrow({ where: { name: String(data.department) } })).id;
        data.programId = data.programId ?? (await prisma.program.findFirstOrThrow({ where: { name: String(data.program) } })).id;
        delete data.department;
        delete data.program;
        delete data.status;
        delete data.version;
      }
      if (name === 'curriculumVersion' && data.status) data.status = String(data.status).toLowerCase();
      if (name === 'enrollment') {
        data.studentId = data.studentId ?? (await prisma.student.findFirstOrThrow({ where: { rollNo: String(data.rollNo) } })).id;
        data.courseId = data.courseId ?? (await prisma.course.findUniqueOrThrow({ where: { code: String(data.course) } })).id;
        data.enrollmentDate = new Date(data.enrollmentDate ?? Date.now());
        if (!Number.isFinite(data.enrollmentDate.getTime())) return fail(res, 'Enter a valid enrollment date');
        if (!['Enrolled', 'Pending', 'Dropped'].includes(String(data.status ?? 'Pending'))) return fail(res, 'Choose a valid enrollment status');
        delete data.studentName;
        delete data.rollNo;
        delete data.course;
        delete data.program;
      }
      if (name === 'enrollment') {
        const result = await prisma.$transaction(async (tx) => {
          if (data.status === 'Enrolled') {
            const prerequisiteError = await enrollmentPrerequisiteError(
              tx,
              String(data.studentId),
              String(data.courseId),
            );
            if (prerequisiteError) return {
              error: prerequisiteError,
              code: prerequisiteError.startsWith('Prerequisite not met')
                ? 'PREREQUISITE_NOT_MET'
                : 'NOT_FOUND',
              status: prerequisiteError.startsWith('Prerequisite not met') ? 400 : 404,
            };
          }
          const enrollment = await tx.enrollment.create({
            data: {
              studentId: String(data.studentId),
              courseId: String(data.courseId),
              semester: String(data.semester),
              enrollmentDate: data.enrollmentDate,
              status: data.status,
            },
            include: options.include,
          });
          return { enrollment };
        }, { isolationLevel: Prisma.TransactionIsolationLevel.Serializable });
        if (!result.enrollment) {
          return fail(res, result.error ?? 'Enrollment could not be created', result.code ?? 'ENROLLMENT_FAILED', result.status ?? 400);
        }
        if (result.enrollment.status === 'Enrolled') {
          await notifyStudentAndParents(prisma, [result.enrollment.studentId], {
            type: 'enrollment',
            title: 'Enrollment updated',
            message: `A course enrollment was confirmed for ${result.enrollment.semester}.`,
            targetUrl: '/student/courses',
          });
        }
        return res.status(201).json(result.enrollment);
      }
      if (name === 'session') {
        data.startDate = new Date(data.startDate);
        data.endDate = new Date(data.endDate);
        if (!Number.isFinite(data.startDate.getTime()) || !Number.isFinite(data.endDate.getTime()) || data.endDate <= data.startDate) return fail(res, 'Enter a valid session date range');
        if (!String(data.name ?? '').trim()) return fail(res, 'Session name is required');
        if (!['Semester', 'Summer', 'Annual'].includes(String(data.type))) return fail(res, 'Choose a valid session type');
        if (!['Upcoming', 'Active', 'Completed'].includes(String(data.status ?? 'Upcoming'))) return fail(res, 'Choose a valid session status');
        data.name = String(data.name).trim();
      }
      if (name === 'parent') {
        const fullName = String(data.fullName ?? '').trim();
        const email = String(data.email ?? '').trim().toLowerCase();
        const relationship = String(data.relationship ?? 'Guardian');
        const status = String(data.status ?? 'Invited');
        if (!fullName) return fail(res, 'Parent name is required');
        if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) return fail(res, 'Enter a valid parent email address');
        if (!['Father', 'Mother', 'Guardian'].includes(relationship)) return fail(res, 'Choose a valid parent relationship');
        if (!['Active', 'Invited'].includes(status)) return fail(res, 'Choose a valid parent status');
        const existing = await prisma.parent.findFirst({ where: { email: { equals: email, mode: 'insensitive' } } });
        if (existing) return fail(res, 'A parent with this email already exists', 'DUPLICATE_PARENT', 409);
        const studentValues = data.linkedStudents ?? [];
        if (!Array.isArray(studentValues)) return fail(res, 'Linked students must be a list');
        const studentIds: string[] = [];
        for (const value of [...new Set(studentValues.map(String))]) {
          const match = value.match(/\(([^)]+)\)/);
          const student = await prisma.student.findFirst({
            where: match ? { rollNo: match[1] } : { fullName: value },
            select: { id: true },
          });
          if (!student) return fail(res, `Student "${value}" was not found`);
          studentIds.push(student.id);
        }
        const parent = await prisma.$transaction(async (tx) => {
          const created = await tx.parent.create({
            data: {
              fullName,
              email,
              phone: String(data.phone ?? '').trim() || null,
              relationship,
              status: status as 'Active' | 'Invited',
            },
          });
          if (studentIds.length) {
            await tx.parentStudentLink.createMany({
              data: studentIds.map((studentId) => ({ parentId: created.id, studentId })),
              skipDuplicates: true,
            });
          }
          return tx.parent.findUniqueOrThrow({ where: { id: created.id }, include: options.include });
        });
        return res.status(201).json(parent);
      }
      if (name === 'student') {
        data.departmentId = data.departmentId ?? (await prisma.department.findFirstOrThrow({ where: { name: String(data.department) } })).id;
        data.programId = data.programId ?? (await prisma.program.findFirstOrThrow({ where: { name: String(data.program) } })).id;
        if (data.curriculum && data.curriculum !== 'None') data.curriculumId = data.curriculumId ?? (await prisma.curriculum.findFirstOrThrow({ where: { title: String(data.curriculum) } })).id;
        data.enrollmentDate = new Date(data.enrollmentDate ?? Date.now());
        delete data.department;
        delete data.program;
        delete data.curriculum;
      }
      if (name === 'teacher') {
        const fullName = String(data.fullName).trim();
        const employeeId = String(data.employeeId).trim();
        const email = String(data.email).trim().toLowerCase();
        const designation = String(data.designation ?? '').trim();
        if (!fullName || !employeeId || !designation || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) return fail(res, 'Enter a name, employee ID, designation, and valid email');
        const departmentId = data.departmentId ?? (await prisma.department.findFirstOrThrow({ where: { name: String(data.department) } })).id;
        const courseCodes = parseCourseCodes(data.assignedCourses);
        if (!courseCodes) return fail(res, 'Assigned courses must be a list of course codes');
        const courses = courseCodes.length
          ? await prisma.course.findMany({ where: { code: { in: courseCodes } }, select: { id: true, code: true } })
          : [];
        if (courses.length !== courseCodes.length) return fail(res, 'One or more assigned courses were not found');
        const joiningDate = String(data.joiningDate ?? '').trim()
          ? new Date(String(data.joiningDate))
          : new Date();
        if (!Number.isFinite(joiningDate.getTime())) return fail(res, 'Enter a valid joining date');
        const status = String(data.status ?? 'Active').replaceAll(' ', '');
        if (!['Active', 'OnLeave'].includes(status)) return fail(res, 'Choose a valid teacher status');
        const teacher = await prisma.$transaction(async (tx) => {
          const created = await tx.teacher.create({
            data: { fullName, employeeId, email, departmentId, designation, joiningDate, status: status as 'Active' | 'OnLeave' },
          });
          if (courses.length) {
            await tx.teacherCourseAssignment.createMany({
              data: courses.map((course) => ({ teacherId: created.id, courseId: course.id })),
            });
          }
          return tx.teacher.findUniqueOrThrow({ where: { id: created.id }, include: options.include });
        });
        return res.status(201).json(teacher);
      }
      if (name === 'session' && data.status === 'Active') {
        const session = await prisma.$transaction(async (tx) => {
          await tx.session.updateMany({ where: { status: 'Active' }, data: { status: 'Upcoming' } });
          return tx.session.create({ data: data as Prisma.SessionCreateInput });
        }, { isolationLevel: Prisma.TransactionIsolationLevel.Serializable });
        return res.status(201).json(session);
      }
      const created = await model.create({ data, include: options.include });
      if (name === 'assignment' && created.visibilityStatus === 'Published') {
        await notifyCourseStudents(prisma, created.courseId, {
          type: 'assignment',
          title: 'New assignment',
          message: `${created.title} is available for your course.`,
          targetUrl: '/student/assignments',
        });
      }
      if (name === 'enrollment' && created.status === 'Enrolled') {
        await notifyStudentAndParents(prisma, [created.studentId], {
          type: 'enrollment',
          title: 'Enrollment updated',
          message: `A course enrollment was confirmed for ${created.semester}.`,
          targetUrl: '/student/courses',
        });
      }
      res.status(201).json(created);
    } catch (e) { next(e); }
  });
  const updateResource = async (req: Request, res: Response, next: NextFunction) => {
    try {
      const recordId = id(req);
      const data = { ...req.body };
      if (name === 'student') {
        if (data.department) data.departmentId = (await prisma.department.findFirstOrThrow({ where: { name: String(data.department) } })).id;
        if (data.program) data.programId = (await prisma.program.findFirstOrThrow({ where: { name: String(data.program) } })).id;
        if (data.curriculum && data.curriculum !== 'None') data.curriculumId = (await prisma.curriculum.findFirstOrThrow({ where: { title: String(data.curriculum) } })).id;
        else if (data.curriculum === 'None') data.curriculumId = null;
        if (data.enrollmentDate) data.enrollmentDate = new Date(data.enrollmentDate);
        delete data.department; delete data.program; delete data.curriculum;
      }
      if (name === 'course') {
        if (data.department) data.departmentId = (await prisma.department.findFirstOrThrow({ where: { name: String(data.department) } })).id;
        const current = await prisma.course.findUnique({ where: { id: recordId }, select: { programId: true, semester: true } });
        if (!current) return fail(res, 'Course was not found', 'NOT_FOUND', 404);
        const programId = data.programId ?? (data.program
          ? (await prisma.program.findFirstOrThrow({ where: { name: String(data.program) } })).id
          : current.programId);
        if (programId) {
          const program = await prisma.program.findUniqueOrThrow({ where: { id: String(programId) } });
          if (data.departmentId && program.departmentId !== data.departmentId) return fail(res, 'Course program must belong to the selected department');
          data.programId = program.id;
        }
        if (data.category !== undefined && !['Core', 'Elective', 'Optional', 'Lab', 'General'].includes(String(data.category).replaceAll(' ', ''))) return fail(res, 'Choose a valid course category');
        if (data.status !== undefined && !['Active', 'Inactive'].includes(String(data.status))) return fail(res, 'Choose a valid course status');
        if (data.semester !== undefined &&
            !/^[1-8]$/.test(String(data.semester)) &&
            String(data.semester) !== current.semester) {
          return fail(res, 'Semester must be between 1 and 8');
        }
        data.category = String(data.category ?? 'Core').replaceAll(' ', '');
        delete data.department; delete data.program;
      }
      if (name === 'curriculum') {
        if (data.department) data.departmentId = (await prisma.department.findFirstOrThrow({ where: { name: String(data.department) } })).id;
        if (data.program) data.programId = (await prisma.program.findFirstOrThrow({ where: { name: String(data.program) } })).id;
        delete data.department; delete data.program; delete data.status; delete data.version;
      }
      if (name === 'curriculumVersion' && data.status) data.status = String(data.status).toLowerCase();
      if (name === 'learningMaterial') {
        if (data.course) data.courseId = (await prisma.course.findUniqueOrThrow({ where: { code: String(data.course) } })).id;
        if (data.fileSize != null) data.fileSize = Number.parseInt(String(data.fileSize).replace(/[^0-9]/g, ''), 10) || 0;
        delete data.course; delete data.uploadedBy;
      }
      if (name === 'assignment') {
        if (data.course) data.courseId = (await prisma.course.findUniqueOrThrow({ where: { code: String(data.course) } })).id;
        if (data.deadline) data.dueDate = new Date(data.deadline);
        if (data.maxPoints != null) data.totalMarks = Number(data.maxPoints);
        if (data.visibility) data.visibilityStatus = data.visibility;
        if (data.dueDate && !Number.isFinite(data.dueDate.getTime())) return fail(res, 'Enter a valid assignment due date');
        if (data.totalMarks !== undefined && (!Number.isInteger(data.totalMarks) || data.totalMarks <= 0)) return fail(res, 'Total marks must be a positive whole number');
        if (data.visibilityStatus !== undefined && !['Published', 'Draft', 'Hidden', 'Graded', 'Late'].includes(String(data.visibilityStatus))) return fail(res, 'Choose a valid assignment status');
        delete data.course; delete data.deadline; delete data.maxPoints;
        delete data.visibility; delete data.status;
      }
      if (name === 'session') {
        if (data.startDate) data.startDate = new Date(data.startDate);
        if (data.endDate) data.endDate = new Date(data.endDate);
        if ((data.startDate && !Number.isFinite(data.startDate.getTime())) || (data.endDate && !Number.isFinite(data.endDate.getTime()))) return fail(res, 'Enter valid session dates');
        const current = await prisma.session.findUnique({ where: { id: recordId }, select: { name: true, type: true, startDate: true, endDate: true, status: true } });
        if (!current) return fail(res, 'Session not found', 'NOT_FOUND', 404);
        const startDate = data.startDate ?? current.startDate;
        const endDate = data.endDate ?? current.endDate;
        if (endDate <= startDate) return fail(res, 'Session end date must be after its start date');
        if (data.name !== undefined && !String(data.name).trim()) return fail(res, 'Session name is required');
        if (data.type !== undefined && !['Semester', 'Summer', 'Annual'].includes(String(data.type))) return fail(res, 'Choose a valid session type');
        if (data.status !== undefined && !['Upcoming', 'Active', 'Completed'].includes(String(data.status))) return fail(res, 'Choose a valid session status');
        if (data.name !== undefined) data.name = String(data.name).trim();
        if (data.status === 'Active') {
          const updated = await prisma.$transaction(async (tx) => {
            const session = await tx.session.update({ where: { id: recordId }, data });
            await tx.session.updateMany({ where: { status: 'Active', id: { not: recordId } }, data: { status: 'Upcoming' } });
            return session;
          }, { isolationLevel: Prisma.TransactionIsolationLevel.Serializable });
          return res.json(updated);
        }
      }
      if (name === 'enrollment') {
        if (data.enrollmentDate) data.enrollmentDate = new Date(data.enrollmentDate);
        if (data.enrollmentDate && !Number.isFinite(data.enrollmentDate.getTime())) return fail(res, 'Enter a valid enrollment date');
        if (data.status !== undefined && !['Enrolled', 'Pending', 'Dropped'].includes(String(data.status))) return fail(res, 'Choose a valid enrollment status');
        if (data.course && !data.courseId) data.courseId = (await prisma.course.findUniqueOrThrow({ where: { code: String(data.course) } })).id;
        if (data.rollNo && !data.studentId) data.studentId = (await prisma.student.findFirstOrThrow({ where: { rollNo: String(data.rollNo) } })).id;
        delete data.studentName; delete data.rollNo; delete data.course; delete data.program;
        const result = await prisma.$transaction(async (tx) => {
          const current = await tx.enrollment.findUnique({ where: { id: recordId } });
          if (!current) return { error: 'Enrollment was not found', code: 'NOT_FOUND', status: 404 };
          const studentId = data.studentId ?? current.studentId;
          const courseId = data.courseId ?? current.courseId;
          if (data.status === 'Enrolled') {
            const prerequisiteError = await enrollmentPrerequisiteError(tx, String(studentId), String(courseId));
            if (prerequisiteError) return {
              error: prerequisiteError,
              code: prerequisiteError.startsWith('Prerequisite not met')
                ? 'PREREQUISITE_NOT_MET'
                : 'NOT_FOUND',
              status: prerequisiteError.startsWith('Prerequisite not met') ? 400 : 404,
            };
          }
          const enrollment = await tx.enrollment.update({
            where: { id: recordId },
            data,
            include: options.include,
          });
          return { enrollment, notify: current.status !== 'Enrolled' && enrollment.status === 'Enrolled' };
        }, { isolationLevel: Prisma.TransactionIsolationLevel.Serializable });
        if (!('enrollment' in result)) return fail(res, result.error, result.code, result.status);
        if (result.notify) {
          await notifyStudentAndParents(prisma, [result.enrollment.studentId], {
            type: 'enrollment',
            title: 'Enrollment updated',
            message: `A course enrollment was confirmed for ${result.enrollment.semester}.`,
            targetUrl: '/student/courses',
          });
        }
        return res.json(result.enrollment);
      }
      if (name === 'teacher') {
        if (data.department) data.departmentId = (await prisma.department.findFirstOrThrow({ where: { name: String(data.department) } })).id;
        if (data.email !== undefined) {
          data.email = String(data.email).trim().toLowerCase();
          if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(data.email)) return fail(res, 'Enter a valid teacher email address');
        }
        if (data.joiningDate !== undefined) {
          if (String(data.joiningDate).trim()) {
            data.joiningDate = new Date(String(data.joiningDate));
            if (!Number.isFinite(data.joiningDate.getTime())) return fail(res, 'Enter a valid joining date');
          } else {
            delete data.joiningDate;
          }
        }
        if (data.status !== undefined) {
          data.status = String(data.status).replaceAll(' ', '');
          if (!['Active', 'OnLeave'].includes(data.status)) return fail(res, 'Choose a valid teacher status');
        }
        const courseCodes = data.assignedCourses === undefined
          ? undefined
          : parseCourseCodes(data.assignedCourses);
        if (courseCodes === null) return fail(res, 'Assigned courses must be a list of course codes');
        const courses = courseCodes?.length
          ? await prisma.course.findMany({ where: { code: { in: courseCodes } }, select: { id: true, code: true } })
          : [];
        if (courseCodes && courses.length !== courseCodes.length) return fail(res, 'One or more assigned courses were not found');
        delete data.department; delete data.assignedCourses;
        const updated = await prisma.$transaction(async (tx) => {
          await tx.teacher.update({ where: { id: recordId }, data });
          if (courseCodes !== undefined) {
            await tx.teacherCourseAssignment.deleteMany({ where: { teacherId: recordId } });
            if (courses.length) {
              await tx.teacherCourseAssignment.createMany({
                data: courses.map((course) => ({ teacherId: recordId, courseId: course.id })),
              });
            }
          }
          return tx.teacher.findUniqueOrThrow({ where: { id: recordId }, include: options.include });
        });
        return res.json(updated);
      }
      if (name === 'session' && data.status === 'Active') {
        const updated = await prisma.$transaction(async (tx) => {
          const session = await tx.session.update({ where: { id: recordId }, data });
          await tx.session.updateMany({ where: { status: 'Active', id: { not: recordId } }, data: { status: 'Upcoming' } });
          return session;
        }, { isolationLevel: Prisma.TransactionIsolationLevel.Serializable });
        return res.json(updated);
      }
      if (name === 'parent') {
        const fullName = data.fullName === undefined ? undefined : String(data.fullName).trim();
        const email = data.email === undefined ? undefined : String(data.email).trim().toLowerCase();
        const relationship = data.relationship === undefined ? undefined : String(data.relationship);
        const status = data.status === undefined ? undefined : String(data.status);
        if (fullName !== undefined && !fullName) return fail(res, 'Parent name is required');
        if (email !== undefined && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) return fail(res, 'Enter a valid parent email address');
        if (relationship !== undefined && !['Father', 'Mother', 'Guardian'].includes(relationship)) return fail(res, 'Choose a valid parent relationship');
        if (status !== undefined && !['Active', 'Invited'].includes(status)) return fail(res, 'Choose a valid parent status');
        if (email !== undefined) {
          const duplicate = await prisma.parent.findFirst({
            where: { email: { equals: email, mode: 'insensitive' }, id: { not: recordId } },
            select: { id: true },
          });
          if (duplicate) return fail(res, 'A parent with this email already exists', 'DUPLICATE_PARENT', 409);
        }
        const rawStudentValues: unknown = data.linkedStudents;
        if (rawStudentValues !== undefined && !Array.isArray(rawStudentValues)) return fail(res, 'Linked students must be a list');
        const studentValues: string[] | undefined = Array.isArray(rawStudentValues)
          ? rawStudentValues.map(String)
          : undefined;
        const studentIds: string[] = [];
        for (const value of [...new Set(studentValues ?? [])]) {
          const match = value.match(/\(([^)]+)\)/);
          const student = await prisma.student.findFirst({
            where: match ? { rollNo: match[1] } : { fullName: value },
            select: { id: true },
          });
          if (!student) return fail(res, `Student "${value}" was not found`);
          studentIds.push(student.id);
        }
        const parentData = {
          ...(fullName !== undefined ? { fullName } : {}),
          ...(email !== undefined ? { email } : {}),
          ...(data.phone !== undefined ? { phone: String(data.phone).trim() || null } : {}),
          ...(relationship !== undefined ? { relationship } : {}),
          ...(status !== undefined ? { status: status as 'Active' | 'Invited' } : {}),
        };
        const parent = await prisma.$transaction(async (tx) => {
          await tx.parent.update({ where: { id: recordId }, data: parentData });
          if (studentValues !== undefined) {
            await tx.parentStudentLink.deleteMany({ where: { parentId: recordId } });
            if (studentIds.length) {
              await tx.parentStudentLink.createMany({
                data: studentIds.map((studentId) => ({ parentId: recordId, studentId })),
                skipDuplicates: true,
              });
            }
          }
          return tx.parent.findUniqueOrThrow({ where: { id: recordId }, include: options.include });
        });
        return res.json(parent);
      }
      return res.json(await model.update({ where: { id: recordId }, data, include: options.include }));
    } catch (e) { next(e); }
  };
  app.patch(`/api/v1${path}/:id`, adminGuard, updateResource);
  app.put(`/api/v1${path}/:id`, adminGuard, updateResource);
  app.delete(`/api/v1${path}/:id`, adminGuard, async (req, res, next) => {
    try {
      const recordId = id(req);
      if (name === 'department') {
        const [students, teachers, courses, curricula, programs] = await Promise.all([
          prisma.student.count({ where: { departmentId: recordId } }),
          prisma.teacher.count({ where: { departmentId: recordId } }),
          prisma.course.count({ where: { departmentId: recordId } }),
          prisma.curriculum.count({ where: { departmentId: recordId } }),
          prisma.program.count({ where: { departmentId: recordId } }),
        ]);
        if (students + teachers + courses + curricula + programs > 0) return fail(res, 'Department still has linked academic records', 'RECORD_IN_USE', 409);
      }
      if (name === 'program') {
        const [students, courses, curricula] = await Promise.all([
          prisma.student.count({ where: { programId: recordId } }),
          prisma.course.count({ where: { programId: recordId } }),
          prisma.curriculum.count({ where: { programId: recordId } }),
        ]);
        if (students + courses + curricula > 0) return fail(res, 'Program has linked students, courses, or curricula and cannot be deleted', 'RECORD_IN_USE', 409);
      }
      if (name === 'student') {
        const [enrollments, submissions, links, attendance, grades] = await Promise.all([
          prisma.enrollment.count({ where: { studentId: recordId } }),
          prisma.submission.count({ where: { studentId: recordId } }),
          prisma.parentStudentLink.count({ where: { studentId: recordId } }),
          prisma.attendance.count({ where: { studentId: recordId } }),
          prisma.courseGrade.count({ where: { studentId: recordId } }),
        ]);
        if (enrollments + submissions + links + attendance + grades > 0) return fail(res, 'Student has linked academic records and cannot be deleted', 'RECORD_IN_USE', 409);
      }
      if (name === 'teacher') {
        const teacher = await prisma.teacher.findUnique({ where: { id: recordId }, select: { userId: true } });
        const [assignments, attendance] = await Promise.all([
          prisma.teacherCourseAssignment.count({ where: { teacherId: recordId } }),
          teacher?.userId
            ? prisma.attendance.count({ where: { markedById: teacher.userId } })
            : Promise.resolve(0),
        ]);
        if (assignments + attendance > 0) return fail(res, 'Teacher has course or attendance assignments and cannot be deleted', 'RECORD_IN_USE', 409);
      }
      if (name === 'parent') {
        const links = await prisma.parentStudentLink.count({ where: { parentId: recordId } });
        if (links > 0) return fail(res, 'Parent has linked students and cannot be deleted', 'RECORD_IN_USE', 409);
      }
      if (name === 'curriculum') {
        const [students, versions, semesterCourses] = await Promise.all([
          prisma.student.count({ where: { curriculumId: recordId } }),
          prisma.curriculumVersion.count({ where: { curriculumId: recordId } }),
          prisma.curriculumSemesterCourse.count({ where: { curriculumId: recordId } }),
        ]);
        if (students + versions + semesterCourses > 0) return fail(res, 'Curriculum has assigned students, versions, or courses and cannot be deleted', 'RECORD_IN_USE', 409);
      }
      if (name === 'course') {
        const [enrollments, assignments, materials, lmsAssignments, prerequisites, dependents, semesterCourses, attendance, grades, timetable] = await Promise.all([
          prisma.enrollment.count({ where: { courseId: recordId } }),
          prisma.teacherCourseAssignment.count({ where: { courseId: recordId } }),
          prisma.learningMaterial.count({ where: { courseId: recordId } }),
          prisma.assignment.count({ where: { courseId: recordId } }),
          prisma.prerequisite.count({ where: { courseId: recordId } }),
          prisma.prerequisite.count({ where: { prerequisiteCourseId: recordId } }),
          prisma.curriculumSemesterCourse.count({ where: { courseId: recordId } }),
          prisma.attendance.count({ where: { courseId: recordId } }),
          prisma.courseGrade.count({ where: { courseId: recordId } }),
          prisma.timetableEntry.count({ where: { courseId: recordId } }),
        ]);
        if (enrollments + assignments + materials + lmsAssignments + prerequisites + dependents + semesterCourses + attendance + grades + timetable > 0) return fail(res, 'Course has linked records and cannot be deleted', 'RECORD_IN_USE', 409);
      }
      if (name === 'assignment') {
        const submissions = await prisma.submission.count({ where: { assignmentId: recordId } });
        if (submissions > 0) return fail(res, 'Cannot delete assignment because student submissions already exist', 'RECORD_IN_USE', 409);
      }
      await model.delete({ where: { id: recordId } });
      res.sendStatus(204);
    } catch (e) { next(e); }
  });
};
resource('department', '/academic/departments', { admin: true });
resource('program', '/academic/programs', { admin: true, include: { department: true } });
resource('course', '/academic/courses', { admin: true, include: { department: true, program: true } });
resource('curriculum', '/academic/curricula', { admin: true, include: { department: true, program: true, semesterCourses: { include: { course: true } }, versions: { orderBy: { effectiveDate: 'desc' }, take: 1 } } });
resource('curriculumVersion', '/academic/curriculum-versions', { admin: true, include: { curriculum: true, createdBy: true } });
resource('enrollment', '/academic/enrollments', { admin: true, include: { student: { include: { program: true } }, course: true } });
resource('student', '/academic/student-enrollments', { admin: true, include: { department: true, program: true } });
resource('teacher', '/academic/teacher-enrollments', { admin: true, include: { department: true, assignments: { include: { course: true } } } });
resource('parent', '/academic/parents', { admin: true, include: { students: { include: { student: true } } } });
resource('session', '/academic/sessions', { admin: true });
resource('assignment', '/academic/lms/assignments', { admin: true, include: { course: true, submissions: true } });
resource('learningMaterial', '/academic/lms/materials', { admin: true, include: { course: true, uploadedBy: true } });

app.post('/api/v1/academic/curricula/:id/assign', adminOnly, async (req, res, next) => { try { const course = await prisma.course.findUniqueOrThrow({ where: { id: String(req.body.courseId) } }); res.json(await prisma.curriculumSemesterCourse.upsert({ where: { curriculumId_semesterNumber_courseId: { curriculumId: id(req), courseId: course.id, semesterNumber: Number(req.body.semester) } }, update: {}, create: { curriculumId: id(req), courseId: course.id, semesterNumber: Number(req.body.semester), credits: course.credits } })); } catch (e) { next(e); } });
app.get('/api/v1/academic/prerequisites', adminOnly, async (req, res, next) => {
  try { sendPage(res, await prisma.prerequisite.findMany(), req); } catch (e) { next(e); }
});
const prerequisiteCycle = async (courseId: string, prerequisiteCourseId: string, excludeId?: string) => {
  if (courseId === prerequisiteCourseId) return true;
  const dependencies = await prisma.prerequisite.findMany({
    where: excludeId ? { id: { not: excludeId } } : undefined,
    select: { courseId: true, prerequisiteCourseId: true },
  });
  const graph = new Map<string, string[]>();
  for (const dependency of dependencies) {
    const adjacent = graph.get(dependency.courseId) ?? [];
    adjacent.push(dependency.prerequisiteCourseId);
    graph.set(dependency.courseId, adjacent);
  }
  const pending = [prerequisiteCourseId];
  const visited = new Set<string>();
  while (pending.length) {
    const current = pending.pop()!;
    if (current === courseId) return true;
    if (visited.has(current)) continue;
    visited.add(current);
    pending.push(...(graph.get(current) ?? []));
  }
  return false;
};
const prerequisitePayload = (body: Record<string, unknown>) => ({
  courseId: String(body.targetCourseId ?? '').trim(),
  prerequisiteCourseId: String(body.relatedCourseId ?? '').trim(),
  minimumGrade: String(body.minimumGrade ?? 'C').trim(),
  type: body.isCorequisite ? 'corequisite' as const : 'prerequisite' as const,
});
app.post('/api/v1/academic/prerequisites', adminOnly, async (req, res, next) => {
  try {
    const data = prerequisitePayload(req.body);
    if (!data.courseId || !data.prerequisiteCourseId || !data.minimumGrade) return fail(res, 'Choose both courses and a minimum grade');
    const [target, related] = await Promise.all([
      prisma.course.findUnique({ where: { id: data.courseId }, select: { id: true } }),
      prisma.course.findUnique({ where: { id: data.prerequisiteCourseId }, select: { id: true } }),
    ]);
    if (!target || !related) return fail(res, 'Both courses must exist', 'NOT_FOUND', 404);
    if (await prerequisiteCycle(data.courseId, data.prerequisiteCourseId)) return fail(res, 'This dependency would create a circular course requirement', 'CIRCULAR_DEPENDENCY', 409);
    res.status(201).json(await prisma.prerequisite.create({ data }));
  } catch (e) { next(e); }
});
app.put('/api/v1/academic/prerequisites/:id', adminOnly, async (req, res, next) => {
  try {
    const recordId = id(req);
    const data = prerequisitePayload(req.body);
    if (!data.courseId || !data.prerequisiteCourseId || !data.minimumGrade) return fail(res, 'Choose both courses and a minimum grade');
    const [existing, target, related] = await Promise.all([
      prisma.prerequisite.findUnique({ where: { id: recordId }, select: { id: true } }),
      prisma.course.findUnique({ where: { id: data.courseId }, select: { id: true } }),
      prisma.course.findUnique({ where: { id: data.prerequisiteCourseId }, select: { id: true } }),
    ]);
    if (!existing) return fail(res, 'Course dependency was not found', 'NOT_FOUND', 404);
    if (!target || !related) return fail(res, 'Both courses must exist', 'NOT_FOUND', 404);
    if (await prerequisiteCycle(data.courseId, data.prerequisiteCourseId, recordId)) return fail(res, 'This dependency would create a circular course requirement', 'CIRCULAR_DEPENDENCY', 409);
    res.json(await prisma.prerequisite.update({ where: { id: recordId }, data }));
  } catch (e) { next(e); }
});
app.delete('/api/v1/academic/prerequisites/:id', adminOnly, async (req, res, next) => { try { await prisma.prerequisite.delete({ where: { id: id(req) } }); res.sendStatus(204); } catch (e) { next(e); } });
app.get('/api/v1/academic/lms/submissions', adminOnly, async (req, res, next) => {
  try { sendPage(res, await prisma.submission.findMany({ include: { student: true } }), req); } catch (e) { next(e); }
});
app.put('/api/v1/academic/lms/submissions/:id/grade', adminOnly, async (req, res, next) => {
  try {
    const score = Number(req.body.score);
    if (!Number.isInteger(score) || score < 0) return fail(res, 'Enter a valid non-negative grade');
    const submission = await prisma.submission.findUniqueOrThrow({
      where: { id: id(req) },
      select: { studentId: true, status: true, assignment: { select: { title: true } } },
    });
    const updated = await prisma.submission.update({ where: { id: id(req) }, data: { score, feedback: String(req.body.feedback ?? '').trim(), status: 'Graded' }, include: { student: true } });
    if (submission.status !== 'Graded') {
      await notifyStudentAndParents(prisma, [submission.studentId], {
        type: 'assignment-graded',
        title: 'Assignment graded',
        message: `${submission.assignment.title} has been graded.`,
        targetUrl: '/student/grades',
      });
    }
    res.json(updated);
  } catch (e) { next(e); }
});
app.put('/api/v1/academic/sessions/:id/active', adminOnly, async (req, res, next) => {
  try {
    const session = await prisma.$transaction(async (tx) => {
      const target = await tx.session.findUnique({ where: { id: id(req) } });
      if (!target) return null;
      await tx.session.updateMany({ where: { status: 'Active', id: { not: target.id } }, data: { status: 'Upcoming' } });
      return tx.session.update({ where: { id: target.id }, data: { status: 'Active' } });
    }, { isolationLevel: Prisma.TransactionIsolationLevel.Serializable });
    if (!session) return fail(res, 'Session was not found', 'NOT_FOUND', 404);
    res.json(session);
  } catch (e) { next(e); }
});
app.get('/api/v1/academic/sessions/active', adminOnly, async (_req, res, next) => {
  try { res.json(await prisma.session.findFirst({ where: { status: 'Active' } })); } catch (e) { next(e); }
});
app.get('/api/v1/dashboard/summary', adminOnly, async (_req, res, next) => {
  try { res.json({ totalStudents: await prisma.student.count(), activeStaff: await prisma.teacher.count({ where: { status: 'Active' } }), totalCourses: await prisma.course.count(), activeSessions: await prisma.session.count({ where: { status: 'Active' } }) }); } catch (e) { next(e); }
});
app.get('/api/v1/academic/dashboard', adminOnly, async (req, res, next) => {
  try {
    const now = new Date();
    const monthsBack = 5;
    const windowStart = new Date(now.getFullYear(), now.getMonth() - monthsBack, 1);
    const windowEnd = new Date(now.getFullYear(), now.getMonth() + 1, 1);
    const [
      departments, programs, courses, curriculums, versions, materials, assignments,
      coursesByDepartment, coursesByCategory, coursesByProgram, programsByDepartment, assignmentsByStatus,
      recentEnrollments, recentAssignments, recentStudents, recentCourses,
      deptRows, programRows, enrollmentsInWindow, semesterCourses,
    ] = await Promise.all([
      prisma.department.count(),
      prisma.program.count(),
      prisma.course.count(),
      prisma.curriculum.count(),
      prisma.curriculumVersion.count(),
      prisma.learningMaterial.count(),
      prisma.assignment.count(),
      prisma.course.groupBy({ by: ['departmentId'], _count: { _all: true } }),
      prisma.course.groupBy({ by: ['category'], _count: { _all: true } }),
      prisma.course.groupBy({ by: ['programId'], _count: { _all: true } }),
      prisma.program.groupBy({ by: ['departmentId'], _count: { _all: true } }),
      prisma.assignment.groupBy({ by: ['visibilityStatus'], _count: { _all: true } }),
      prisma.enrollment.findMany({ take: 6, orderBy: { enrollmentDate: 'desc' }, include: { student: true, course: true } }),
      prisma.assignment.findMany({ take: 6, orderBy: { createdAt: 'desc' }, include: { course: true } }),
      prisma.student.findMany({ take: 6, orderBy: { enrollmentDate: 'desc' } }),
      prisma.course.findMany({ take: 6, orderBy: { createdAt: 'desc' } }),
      prisma.department.findMany({ select: { id: true, name: true } }),
      prisma.program.findMany({ select: { id: true, name: true } }),
      prisma.enrollment.findMany({ where: { enrollmentDate: { gte: windowStart, lt: windowEnd } }, select: { enrollmentDate: true } }),
      prisma.course.findMany({ select: { code: true, semester: true } }),
    ]);
    const deptName = Object.fromEntries(deptRows.map((d) => [d.id, d.name]));
    const programName = Object.fromEntries(programRows.map((p) => [p.id, p.name]));
    const departmentLabel = (name: string) => ({
      'Business Administration': 'BA',
      'Computer Science': 'CS',
      'Electrical Engineering': 'EE',
      Mathematics: 'MATH',
      'Software Engineering': 'SE',
    }[name] ?? name);
    const semesterCounts = Array.from({ length: 8 }, () => 0);
    for (const course of semesterCourses) {
      const semester = Number(course.semester);
      const codeSemester = course.code.match(/\d{3}$/)?.[0][0];
      const semesterNumber = Number.isInteger(semester) && semester >= 1 && semester <= 8
        ? semester
        : codeSemester && Number(codeSemester) >= 1 && Number(codeSemester) <= 8
          ? Number(codeSemester)
          : 1;
      semesterCounts[semesterNumber - 1]++;
    }
    const monthKey = (d: Date) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`;
    const trendCounts: Record<string, number> = {};
    for (const e of enrollmentsInWindow) trendCounts[monthKey(e.enrollmentDate)] = (trendCounts[monthKey(e.enrollmentDate)] ?? 0) + 1;
    const monthlyEnrollmentCounts = Array.from({ length: monthsBack + 1 }, (_, i) => {
      const d = new Date(now.getFullYear(), now.getMonth() - (monthsBack - i), 1);
      const key = monthKey(d);
      return { month: d.toLocaleString('en-US', { month: 'short' }), year: d.getFullYear(), count: trendCounts[key] ?? 0 };
    });
    const recentActivity = [
      ...recentEnrollments.map((e) => ({ type: 'enrollment', title: `${e.student.fullName} enrolled in ${e.course.code}`, meta: e.course.title, at: e.enrollmentDate })),
      ...recentAssignments.map((a) => ({ type: 'assignment', title: `Assignment: ${a.title}`, meta: a.course.code, at: a.createdAt })),
      ...recentStudents.map((s) => ({ type: 'student', title: `New student: ${s.fullName}`, meta: s.rollNo, at: s.enrollmentDate })),
      ...recentCourses.map((c) => ({ type: 'course', title: `Course added: ${c.title}`, meta: c.code, at: c.createdAt })),
    ].sort((a, b) => b.at.getTime() - a.at.getTime()).slice(0, 8).map((a) => ({ ...a, at: a.at.toISOString() }));
    res.json({
      counts: { departments, programs, courses, curriculums, versions, materials, assignments },
      coursesByDepartment: coursesByDepartment.map((r) => ({ name: departmentLabel(deptName[r.departmentId] ?? 'Unassigned'), count: r._count._all })).sort((a, b) => b.count - a.count),
      programsByDepartment: programsByDepartment.map((r) => ({ name: departmentLabel(deptName[r.departmentId] ?? 'Unassigned'), count: r._count._all })).sort((a, b) => b.count - a.count),
      coursesByCategory: ['Core', 'Elective', 'Optional', 'Lab', 'General'].map((name) => ({ name, count: coursesByCategory.find((r) => r.category === name)?._count._all ?? 0 })),
      coursesByProgram: coursesByProgram.map((r) => ({ name: r.programId ? (programName[r.programId] ?? 'Unassigned') : 'Unassigned', count: r._count._all })).sort((a, b) => b.count - a.count),
      coursesBySemester: semesterCounts.map((count, i) => ({ name: `S${i + 1}`, count })),
      enrollmentTrends: monthlyEnrollmentCounts,
      assignmentsByStatus: ['Draft', 'Published', 'Graded', 'Late', 'Hidden'].map((name) => ({ name, count: assignmentsByStatus.find((r) => r.visibilityStatus === name)?._count._all ?? 0 })),
      recentActivity,
    });
  } catch (e) { next(e); }
});


app.get('/api/v1/academic/reports', adminOnly, async (req, res, next) => {
  try {
    const reportPage = (title: string, columns: string[], rows: string[][]) => {
      const result = pageArray(rows, req);
      return {
        title,
        columns,
        rows: result.data,
        page: result.page,
        perPage: result.perPage,
        total: result.total,
      };
    };
    const type = String(req.query.type ?? 'Course Enrollment Summary');
    const department = String(req.query.department ?? 'All Departments');
    const semester = String(req.query.semester ?? 'All Semesters');
    const program = String(req.query.program ?? 'All Programs');
    const startDate = req.query.startDate ? new Date(`${String(req.query.startDate)}T00:00:00.000Z`) : null;
    const endDate = req.query.endDate ? new Date(`${String(req.query.endDate)}T23:59:59.999Z`) : null;
    if ((startDate && !Number.isFinite(startDate.getTime())) || (endDate && !Number.isFinite(endDate.getTime())) || (startDate && endDate && startDate > endDate)) return fail(res, 'Invalid report date range');
    const courseWhere = {
      ...(department === 'All Departments' ? {} : { department: { name: department } }),
      ...(semester === 'All Semesters' ? {} : { semester }),
    };
    if (type === 'Course Enrollment Summary') {
      const courses = await prisma.course.findMany({ where: courseWhere, include: { department: true, _count: { select: { enrollments: { where: { status: 'Enrolled' } } } } }, orderBy: { code: 'asc' } });
      return res.json(reportPage(type, ['Code', 'Course', 'Department', 'Semester', 'Enrollments'], courses.map((course) => [course.code, course.title, course.department.name, course.semester, String(course._count.enrollments)])));
    }
    if (type === 'Assignment Performance') {
      const assignments = await prisma.assignment.findMany({ where: { course: courseWhere, dueDate: { ...(startDate ? { gte: startDate } : {}), ...(endDate ? { lte: endDate } : {}) } }, include: { course: true, submissions: true }, orderBy: { dueDate: 'desc' } });
      return res.json(reportPage(type, ['Assignment', 'Course', 'Submissions', 'Graded', 'Average Score'], assignments.map((assignment) => { const graded = assignment.submissions.filter((submission) => submission.status === 'Graded' && submission.score != null); const average = graded.length ? (graded.reduce((sum, submission) => sum + (submission.score ?? 0), 0) / graded.length).toFixed(1) : '—'; return [assignment.title, assignment.course.code, String(assignment.submissions.length), String(graded.length), average]; })));
    }
    if (type === 'Grade Distribution') {
      const grades = await prisma.courseGrade.findMany({ where: { course: department === 'All Departments' ? undefined : { department: { name: department } }, ...(semester === 'All Semesters' ? {} : { term: semester }) }, include: { course: true }, orderBy: { course: { code: 'asc' } } });
      return res.json(reportPage(type, ['Course', 'Term', 'Assessment', 'Student', 'Marks', 'Grade', 'Points'], grades.map((grade) => [grade.course.code, grade.term, grade.assessment, grade.studentId, `${grade.marks}/${grade.totalMarks}`, grade.letterGrade, String(grade.gradePoints)])));
    }
    if (type === 'Faculty Workload') {
      const teachers = await prisma.teacher.findMany({ where: department === 'All Departments' ? {} : { department: { name: department } }, include: { department: true, _count: { select: { assignments: true } } }, orderBy: { fullName: 'asc' } });
      return res.json(reportPage(type, ['Faculty', 'Employee ID', 'Department', 'Designation', 'Assigned Courses'], teachers.map((teacher) => [teacher.fullName, teacher.employeeId, teacher.department.name, teacher.designation, String(teacher._count.assignments)])));
    }
    if (type === 'Curriculum Completion') {
      const students = await prisma.student.findMany({ where: { ...(department === 'All Departments' ? {} : { department: { name: department } }), ...(program === 'All Programs' ? {} : { program: { name: program } }) }, include: { program: true, curriculum: { include: { semesterCourses: true } }, enrollments: { where: { status: 'Enrolled' } } }, orderBy: { rollNo: 'asc' } });
      return res.json(reportPage(type, ['Roll No', 'Student', 'Program', 'Enrolled Courses', 'Curriculum Courses', 'Completion'], students.map((student) => { const required = student.curriculum?.semesterCourses.length ?? 0; const completed = Math.min(student.enrollments.length, required); const percent = required ? `${Math.round(completed * 100 / required)}%` : '—'; return [student.rollNo, student.fullName, student.program.name, String(student.enrollments.length), String(required), percent]; })));
    }
    const prerequisites = await prisma.prerequisite.findMany({ where: { type: 'prerequisite', course: department === 'All Departments' ? undefined : { department: { name: department } } }, include: { course: true, prerequisiteCourse: true } });
    return res.json(reportPage('Prerequisite Compliance', ['Course', 'Required Course', 'Minimum Grade', 'Students Enrolled'], await Promise.all(prerequisites.map(async (item) => [item.course.code, item.prerequisiteCourse.code, item.minimumGrade, String(await prisma.enrollment.count({ where: { courseId: item.courseId, status: 'Enrolled' } }))]))));
  } catch (e) { next(e); }
});

const teacherCourseInclude = { department: true, enrollments: { include: { student: true } }, teacherAssignments: { include: { teacher: true } } };
const assignmentInclude = { course: true, submissions: true };
const submissionInclude = { student: true, assignment: { include: { course: true } } };
const enrollmentInclude = { course: { include: { department: true, teacherAssignments: { include: { teacher: true } } } } };
const gradePointFor = (grade: string) => ({ 'A+': 4, A: 4, 'A-': 3.7, 'B+': 3.3, B: 3, 'B-': 2.7, 'C+': 2.3, C: 2, 'C-': 1.7, D: 1, F: 0 }[grade.toUpperCase()] ?? 0);
const letterGradeFor = (percentage: number) => percentage >= 90 ? 'A' : percentage >= 85 ? 'A-' : percentage >= 80 ? 'B+' : percentage >= 75 ? 'B' : percentage >= 70 ? 'B-' : percentage >= 65 ? 'C+' : percentage >= 60 ? 'C' : percentage >= 50 ? 'D' : 'F';
type GradeSummaryInput = {
  courseId: string;
  term: string;
  assessment: string;
  marks: number;
  totalMarks: number;
  course?: { credits: number; code?: string; title?: string };
};
const summarizeCourseGrades = (grades: GradeSummaryInput[]) => {
  const grouped = new Map<string, {
    courseId: string;
    term: string;
    marks: number;
    totalMarks: number;
    assessments: Set<string>;
    course?: GradeSummaryInput['course'];
  }>();
  for (const grade of grades) {
    const key = `${grade.courseId}\u0000${grade.term}`;
    const summary = grouped.get(key) ?? {
      courseId: grade.courseId,
      term: grade.term,
      marks: 0,
      totalMarks: 0,
      assessments: new Set<string>(),
      course: grade.course,
    };
    summary.marks += grade.marks;
    summary.totalMarks += grade.totalMarks;
    summary.assessments.add(grade.assessment);
    summary.course ??= grade.course;
    grouped.set(key, summary);
  }
  return [...grouped.values()].map((summary) => {
    const percentage = summary.totalMarks > 0
      ? summary.marks * 100 / summary.totalMarks
      : 0;
    const letterGrade = letterGradeFor(percentage);
    return {
      courseId: summary.courseId,
      term: summary.term,
      marks: summary.marks,
      totalMarks: summary.totalMarks,
      percentage: Number(percentage.toFixed(2)),
      letterGrade,
      gradePoints: gradePointFor(letterGrade),
      assessments: [...summary.assessments],
      ...(summary.course ? { course: summary.course } : {}),
    };
  });
};
const cgpaForCourseGrades = (grades: GradeSummaryInput[]) => {
  const summaries = summarizeCourseGrades(grades);
  const credits = summaries.reduce((total, grade) => total + (grade.course?.credits ?? 0), 0);
  const points = summaries.reduce((total, grade) =>
    total + grade.gradePoints * (grade.course?.credits ?? 0), 0);
  return credits === 0 ? 0 : Number((points / credits).toFixed(2));
};

const ownedTeacherAssignment = async (userId: string, assignmentId: string) => {
  const teacher = await teacherOf(userId);
  return prisma.assignment.findFirst({
    where: { id: assignmentId, course: { teacherAssignments: { some: { teacherId: teacher.id } } } },
    include: assignmentInclude,
  });
};

const linkedChild = async (userId: string, studentId: string) => {
  const parent = await parentOf(userId);
  const link = await prisma.parentStudentLink.findUnique({ where: { parentId_studentId: { parentId: parent.id, studentId } } });
  if (!link) return null;
  return prisma.student.findUniqueOrThrow({
    where: { id: studentId },
    include: { program: true, department: true, enrollments: { include: enrollmentInclude }, submissions: { include: submissionInclude }, attendance: { include: { course: true } }, grades: { include: { course: true } } },
  });
};

app.get('/api/v1/me/teacher/courses', roleOnly('Teacher'), async (req: AuthedRequest, res, next) => {
  try {
    const teacher = await teacherOf(req.user!.id);
    sendPage(res, await prisma.course.findMany({ where: { teacherAssignments: { some: { teacherId: teacher.id } } }, include: teacherCourseInclude }), req);
  } catch (e) { next(e); }
});
app.get('/api/v1/me/teacher/courses/:courseId/students', roleOnly('Teacher'), async (req: AuthedRequest, res, next) => {
  try {
    const teacher = await teacherOf(req.user!.id);
    const course = await prisma.course.findFirst({
      where: { id: param(req, 'courseId'), teacherAssignments: { some: { teacherId: teacher.id } } },
      include: { enrollments: { include: { student: { include: { program: true, department: true } } } } },
    });
    if (!course) return fail(res, 'Course access denied', 'FORBIDDEN', 403);
    const roster = [...new Map(course.enrollments.map((enrollment) => [
      enrollment.student.id,
      { ...enrollment.student, status: enrollment.status, enrollmentDate: enrollment.enrollmentDate },
    ])).values()].sort((a, b) => a.rollNo.localeCompare(b.rollNo));
    sendPage(res, roster, req);
  } catch (e) { next(e); }
});
app.get('/api/v1/me/teacher/assignments', roleOnly('Teacher'), async (req: AuthedRequest, res, next) => {
  try {
    const teacher = await teacherOf(req.user!.id);
    sendPage(res, await prisma.assignment.findMany({ where: { course: { teacherAssignments: { some: { teacherId: teacher.id } } } }, include: assignmentInclude }), req);
  } catch (e) { next(e); }
});
app.post('/api/v1/me/teacher/assignments', roleOnly('Teacher'), async (req: AuthedRequest, res, next) => {
  try {
    const title = String(req.body.title ?? '').trim();
    const dueDate = new Date(String(req.body.dueDate ?? ''));
    const totalMarks = Number(req.body.totalMarks);
    const visibility = String(req.body.visibilityStatus ?? 'Published');
    if (!title) return fail(res, 'Assignment title is required');
    if (!Number.isFinite(dueDate.getTime())) return fail(res, 'A valid due date is required');
    if (!Number.isInteger(totalMarks) || totalMarks <= 0) return fail(res, 'Total marks must be a positive whole number');
    if (!['Published', 'Draft'].includes(visibility)) return fail(res, 'Invalid assignment visibility');
    const teacher = await teacherOf(req.user!.id);
    const course = await prisma.course.findFirst({ where: { code: String(req.body.course ?? ''), teacherAssignments: { some: { teacherId: teacher.id } } } });
    if (!course) return fail(res, 'Course access denied', 'FORBIDDEN', 403);
    const assignment = await prisma.assignment.create({
      data: {
        title,
        description: String(req.body.description ?? ''),
        courseId: course.id,
        dueDate,
        totalMarks,
        attachmentUrl: req.body.attachmentUrl ? String(req.body.attachmentUrl) : null,
        visibilityStatus: assignmentVisibility(visibility),
      },
      include: assignmentInclude,
    });
    if (assignment.visibilityStatus === 'Published') {
      await notifyCourseStudents(prisma, assignment.courseId, {
        type: 'assignment',
        title: 'New assignment',
        message: `${assignment.title} is available for your course.`,
        targetUrl: '/student/assignments',
      });
    }
    res.status(201).json(assignment);
  } catch (e) { next(e); }
});
app.patch('/api/v1/me/teacher/assignments/:id', roleOnly('Teacher'), async (req: AuthedRequest, res, next) => {
  try {
    const assignment = await ownedTeacherAssignment(req.user!.id, id(req));
    if (!assignment) return fail(res, 'Assignment access denied', 'FORBIDDEN', 403);
    const title = req.body.title == null ? undefined : String(req.body.title).trim();
    const dueDate = req.body.dueDate == null ? undefined : new Date(String(req.body.dueDate));
    const totalMarks = req.body.totalMarks == null ? undefined : Number(req.body.totalMarks);
    const visibility = req.body.visibilityStatus == null ? undefined : String(req.body.visibilityStatus);
    if (title !== undefined && !title) return fail(res, 'Assignment title is required');
    if (dueDate !== undefined && !Number.isFinite(dueDate.getTime())) return fail(res, 'A valid due date is required');
    if (totalMarks !== undefined && (!Number.isInteger(totalMarks) || totalMarks <= 0)) return fail(res, 'Total marks must be a positive whole number');
    if (visibility !== undefined && !['Published', 'Draft'].includes(visibility)) return fail(res, 'Invalid assignment visibility');
    const teacher = await teacherOf(req.user!.id);
    const course = req.body.course
      ? await prisma.course.findFirst({ where: { code: String(req.body.course), teacherAssignments: { some: { teacherId: teacher.id } } } })
      : null;
    if (req.body.course && !course) return fail(res, 'Course access denied', 'FORBIDDEN', 403);
    res.json(await prisma.assignment.update({
      where: { id: assignment.id },
      data: {
        title,
        description: req.body.description == null ? undefined : String(req.body.description),
        courseId: course?.id,
        dueDate,
        totalMarks,
        attachmentUrl: req.body.attachmentUrl == null ? undefined : String(req.body.attachmentUrl),
        visibilityStatus: visibility == null ? undefined : assignmentVisibility(visibility),
      },
      include: assignmentInclude,
    }));
  } catch (e) { next(e); }
});
app.delete('/api/v1/me/teacher/assignments/:id', roleOnly('Teacher'), async (req: AuthedRequest, res, next) => {
  try {
    const assignment = await ownedTeacherAssignment(req.user!.id, id(req));
    if (!assignment) return fail(res, 'Assignment access denied', 'FORBIDDEN', 403);
    const submissionCount = await prisma.submission.count({ where: { assignmentId: assignment.id } });
    if (submissionCount > 0) return fail(res, 'Cannot delete assignment because student submissions already exist', 'RECORD_IN_USE', 409);
    await prisma.assignment.delete({ where: { id: assignment.id } });
    res.sendStatus(204);
  } catch (e) { next(e); }
});
app.get('/api/v1/me/teacher/submissions', roleOnly('Teacher'), async (req: AuthedRequest, res, next) => {
  try {
    const teacher = await teacherOf(req.user!.id);
    sendPage(res, await prisma.submission.findMany({ where: { assignment: { course: { teacherAssignments: { some: { teacherId: teacher.id } } } } }, include: submissionInclude }), req);
  } catch (e) { next(e); }
});
app.patch('/api/v1/me/teacher/submissions/:id/grade', roleOnly('Teacher'), async (req: AuthedRequest, res, next) => {
  try {
    const teacher = await teacherOf(req.user!.id);
    const submission = await prisma.submission.findFirst({
      where: { id: id(req), assignment: { course: { teacherAssignments: { some: { teacherId: teacher.id } } } } },
      include: { assignment: true },
    });
    if (!submission) return fail(res, 'Submission access denied', 'FORBIDDEN', 403);
    const score = Number(req.body.score);
    if (!Number.isInteger(score) || score < 0 || score > submission.assignment.totalMarks) {
      return fail(res, `Score must be a whole number from 0 to ${submission.assignment.totalMarks}`);
    }
    const updated = await prisma.submission.update({
      where: { id: submission.id },
      data: { score, feedback: String(req.body.feedback ?? ''), status: 'Graded' },
      include: submissionInclude,
    });
    if (submission.status !== 'Graded') {
      await notifyStudentAndParents(prisma, [submission.studentId], {
        type: 'assignment-graded',
        title: 'Assignment graded',
        message: `${submission.assignment.title} has been graded.`,
        targetUrl: '/student/grades',
      });
    }
    res.json(updated);
  } catch (e) { next(e); }
});

app.get('/api/v1/me/teacher/courses/:courseId/attendance', roleOnly('Teacher'), async (req: AuthedRequest, res, next) => {
  try {
    const teacher = await teacherOf(req.user!.id);
    const course = await prisma.course.findFirst({ where: { id: param(req, 'courseId'), teacherAssignments: { some: { teacherId: teacher.id } } } });
    if (!course) return fail(res, 'Course access denied', 'FORBIDDEN', 403);
    const dateValue = String(req.query.date ?? new Date().toISOString().slice(0, 10));
    const date = new Date(`${dateValue}T00:00:00.000Z`);
    if (!/^\d{4}-\d{2}-\d{2}$/.test(dateValue) || !Number.isFinite(date.getTime()) || date.toISOString().slice(0, 10) !== dateValue) return fail(res, 'A valid attendance date is required');
    if (date > new Date(`${new Date().toISOString().slice(0, 10)}T00:00:00.000Z`)) return fail(res, 'Attendance cannot be viewed for a future date');
    const enrollments = await prisma.enrollment.findMany({ where: { courseId: course.id, status: 'Enrolled' }, include: { student: { include: { program: true } } }, orderBy: { student: { rollNo: 'asc' } } });
    const records = await prisma.attendance.findMany({ where: { courseId: course.id, date } });
    const roster = [...new Map(enrollments.map(({ student }) => [
      student.id,
      { ...student, attendanceStatus: records.find((record) => record.studentId === student.id)?.status ?? null },
    ])).values()].sort((a, b) => a.rollNo.localeCompare(b.rollNo));
    sendPage(res, roster, req);
  } catch (e) { next(e); }
});
app.put('/api/v1/me/teacher/courses/:courseId/attendance', roleOnly('Teacher'), async (req: AuthedRequest, res, next) => {
  try {
    const teacher = await teacherOf(req.user!.id);
    const course = await prisma.course.findFirst({ where: { id: param(req, 'courseId'), teacherAssignments: { some: { teacherId: teacher.id } } } });
    if (!course) return fail(res, 'Course access denied', 'FORBIDDEN', 403);
    const dateValue = String(req.body.date ?? '');
    const date = new Date(`${dateValue}T00:00:00.000Z`);
    const entries: Array<{ studentId?: unknown; status?: unknown }> =
      Array.isArray(req.body.entries) ? req.body.entries : [];
    if (!/^\d{4}-\d{2}-\d{2}$/.test(dateValue) || !Number.isFinite(date.getTime()) || date.toISOString().slice(0, 10) !== dateValue || entries.length === 0) return fail(res, 'A valid date and attendance records are required');
    if (date > new Date(`${new Date().toISOString().slice(0, 10)}T00:00:00.000Z`)) return fail(res, 'Attendance cannot be marked for a future date');
    const eligible = await prisma.enrollment.findMany({ where: { courseId: course.id, status: 'Enrolled' }, select: { studentId: true } });
    const eligibleIds = new Set(eligible.map((item) => item.studentId));
    const submittedIds = new Set<string>();
    for (const entry of entries) {
      const studentId = String(entry.studentId ?? '');
      const status = String(entry.status ?? '');
      if (!eligibleIds.has(studentId)) return fail(res, 'Student is not enrolled in this course');
      if (!['Present', 'Absent', 'Late'].includes(status)) return fail(res, 'Invalid attendance status');
      if (submittedIds.has(studentId)) return fail(res, 'Attendance contains a duplicate student');
      submittedIds.add(studentId);
    }
    const existingAttendance = await prisma.attendance.findMany({
      where: {
        courseId: course.id,
        date,
        studentId: { in: entries.map((entry) => String(entry.studentId)) },
      },
      select: { studentId: true, status: true },
    });
    const previouslyAbsent = new Set(
      existingAttendance
        .filter((record) => record.status === 'Absent')
        .map((record) => record.studentId),
    );
    await prisma.$transaction(entries.map((entry) => {
      const studentId = String(entry.studentId);
      const status = String(entry.status) as 'Present' | 'Absent' | 'Late';
      return prisma.attendance.upsert({
        where: { studentId_courseId_date: { studentId, courseId: course.id, date } },
        update: { status, markedById: req.user!.id },
        create: { studentId, courseId: course.id, date, status, markedById: req.user!.id },
      });
    }));
    const newlyAbsent = entries
      .filter((entry) =>
        String(entry.status) === 'Absent' &&
        !previouslyAbsent.has(String(entry.studentId)),
      )
      .map((entry) => String(entry.studentId));
    if (newlyAbsent.length) {
      await notifyStudentAndParents(prisma, newlyAbsent, {
        type: 'absence',
        title: 'Absence recorded',
        message: `An absence was recorded for ${course.code} on ${dateValue}.`,
        targetUrl: '/student/attendance',
      });
    }
    res.json({ saved: entries.length });
  } catch (e) { next(e); }
});
app.get('/api/v1/me/teacher/courses/:courseId/grades', roleOnly('Teacher'), async (req: AuthedRequest, res, next) => {
  try {
    const teacher = await teacherOf(req.user!.id);
    const course = await prisma.course.findFirst({ where: { id: param(req, 'courseId'), teacherAssignments: { some: { teacherId: teacher.id } } } });
    if (!course) return fail(res, 'Course access denied', 'FORBIDDEN', 403);
    const students = await prisma.enrollment.findMany({ where: { courseId: course.id, status: 'Enrolled' }, include: { student: true }, orderBy: { student: { rollNo: 'asc' } } });
    const grades = await prisma.courseGrade.findMany({ where: { courseId: course.id }, orderBy: [{ term: 'desc' }, { assessment: 'asc' }] });
    const roster = [...new Map(students.map(({ student }) => [
      student.id,
      { ...student, grades: grades.filter((grade) => grade.studentId === student.id) },
    ])).values()].sort((a, b) => a.rollNo.localeCompare(b.rollNo));
    sendPage(res, roster, req);
  } catch (e) { next(e); }
});
app.put('/api/v1/me/teacher/courses/:courseId/grades', roleOnly('Teacher'), async (req: AuthedRequest, res, next) => {
  try {
    const teacher = await teacherOf(req.user!.id);
    const course = await prisma.course.findFirst({ where: { id: param(req, 'courseId'), teacherAssignments: { some: { teacherId: teacher.id } } } });
    if (!course) return fail(res, 'Course access denied', 'FORBIDDEN', 403);
    const studentId = String(req.body.studentId ?? '');
    const term = String(req.body.term ?? '').trim();
    const assessment = String(req.body.assessment ?? '').trim();
    const marks = Number(req.body.marks);
    const totalMarks = Number(req.body.totalMarks);
    const enrolled = await prisma.enrollment.findFirst({ where: { studentId, courseId: course.id, status: 'Enrolled' } });
    if (!enrolled) return fail(res, 'Student is not enrolled in this course');
    if (!term || !['Midterm', 'Sessional', 'Final'].includes(assessment) || !Number.isInteger(marks) || !Number.isInteger(totalMarks) || totalMarks <= 0 || marks < 0 || marks > totalMarks) return fail(res, 'Enter a valid term, Midterm/Sessional/Final assessment, and marks');
    const letterGrade = letterGradeFor(marks * 100 / totalMarks);
    const where = { studentId_courseId_term_assessment: { studentId, courseId: course.id, term, assessment } };
    const grade = await prisma.courseGrade.upsert({ where, update: { marks, totalMarks, letterGrade, gradePoints: gradePointFor(letterGrade), recordedById: req.user!.id }, create: { studentId, courseId: course.id, term, assessment, marks, totalMarks, letterGrade, gradePoints: gradePointFor(letterGrade), recordedById: req.user!.id } });
    res.json(grade);
  } catch (e) { next(e); }
});
app.get('/api/v1/me/teacher/materials', roleOnly('Teacher'), async (req: AuthedRequest, res, next) => {
  try {
    const teacher = await teacherOf(req.user!.id);
    sendPage(res, await prisma.learningMaterial.findMany({ where: { course: { teacherAssignments: { some: { teacherId: teacher.id } } } }, include: { course: true }, orderBy: { uploadedAt: 'desc' } }), req);
  } catch (e) { next(e); }
});
app.post('/api/v1/me/teacher/materials', roleOnly('Teacher'), upload.single('file'), async (req: AuthedRequest, res, next) => {
  try {
    const teacher = await teacherOf(req.user!.id);
    const course = await prisma.course.findFirst({ where: { code: String(req.body.course ?? ''), teacherAssignments: { some: { teacherId: teacher.id } } } });
    if (!course) return fail(res, 'Course access denied', 'FORBIDDEN', 403);
    if (!req.file) return fail(res, 'Choose a file to upload');
    const title = String(req.body.title ?? '').trim();
    if (!title) return fail(res, 'Material title is required');
    res.status(201).json(await prisma.learningMaterial.create({ data: { title, type: String(req.body.type ?? 'Lecture Note'), courseId: course.id, fileUrl: `/uploads/${req.file.filename}`, fileSize: req.file.size, uploadedById: req.user!.id }, include: { course: true } }));
  } catch (e) { next(e); }
});
app.patch('/api/v1/me/teacher/materials/:id', roleOnly('Teacher'), upload.single('file'), async (req: AuthedRequest, res, next) => {
  try {
    const teacher = await teacherOf(req.user!.id);
    const material = await prisma.learningMaterial.findFirst({
      where: { id: id(req), course: { teacherAssignments: { some: { teacherId: teacher.id } } } },
    });
    if (!material) return fail(res, 'Material access denied', 'FORBIDDEN', 403);
    const title = req.body.title == null ? material.title : String(req.body.title).trim();
    const type = req.body.type == null ? material.type : String(req.body.type).trim();
    if (!title || !type) return fail(res, 'Material title and type are required');
    const course = req.body.course == null
      ? null
      : await prisma.course.findFirst({
          where: {
            code: String(req.body.course),
            teacherAssignments: { some: { teacherId: teacher.id } },
          },
          select: { id: true },
        });
    if (req.body.course != null && !course) return fail(res, 'Course access denied', 'FORBIDDEN', 403);
    res.json(await prisma.learningMaterial.update({
      where: { id: material.id },
      data: {
        title,
        type,
        ...(course ? { courseId: course.id } : {}),
        ...(req.file
          ? { fileUrl: `/uploads/${req.file.filename}`, fileSize: req.file.size }
          : {}),
      },
      include: { course: true },
    }));
  } catch (e) { next(e); }
});
app.delete('/api/v1/me/teacher/materials/:id', roleOnly('Teacher'), async (req: AuthedRequest, res, next) => {
  try {
    const teacher = await teacherOf(req.user!.id);
    const material = await prisma.learningMaterial.findFirst({
      where: { id: id(req), course: { teacherAssignments: { some: { teacherId: teacher.id } } } },
    });
    if (!material) return fail(res, 'Material access denied', 'FORBIDDEN', 403);
    await prisma.learningMaterial.delete({ where: { id: material.id } });
    if (material.fileUrl?.startsWith('/uploads/')) {
      try {
        await unlink(resolve(uploadDir, basename(material.fileUrl)));
      } catch (error) {
        if ((error as NodeJS.ErrnoException).code !== 'ENOENT') return next(error);
      }
    }
    res.sendStatus(204);
  } catch (e) { next(e); }
});

app.get('/api/v1/me/student/profile', roleOnly('Student'), async (req: AuthedRequest, res, next) => {
  try {
    const user = await prisma.user.findUniqueOrThrow({ where: { id: req.user!.id }, select: safeUser });
    const student = await prisma.student.findUnique({ where: { userId: user.id }, include: { program: true, department: true } });
    res.json({ ...user, student });
  } catch (e) { next(e); }
});
app.patch('/api/v1/me/student/profile', roleOnly('Student'), async (req: AuthedRequest, res, next) => {
  try {
    const fullName = String(req.body.fullName ?? '').trim();
    const username = String(req.body.username ?? '').trim();
    const email = String(req.body.email ?? '').trim().toLowerCase();
    if (!fullName || !username || !email) return fail(res, 'Name, username, and email are required');
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) return fail(res, 'A valid email address is required');
    const updatedProfile = await prisma.$transaction(async (tx) => {
      const user = await tx.user.update({
        where: { id: req.user!.id },
        data: { fullName, username, email },
        select: safeUser,
      });
      const student = await tx.student.findUnique({ where: { userId: user.id } });
      if (student) {
        await tx.student.update({ where: { id: student.id }, data: { fullName, email } });
      }
      const updatedStudent = await tx.student.findUnique({ where: { userId: user.id }, include: { program: true, department: true } });
      return { ...user, student: updatedStudent };
    });
    res.json(updatedProfile);
  } catch (e) { next(e); }
});
app.get('/api/v1/me/student/enrollments', roleOnly('Student'), async (req: AuthedRequest, res, next) => {
  try {
    const student = await studentOf(req.user!.id);
    sendPage(res, await prisma.enrollment.findMany({ where: { studentId: student.id }, include: enrollmentInclude }), req);
  } catch (e) { next(e); }
});
app.get('/api/v1/me/student/assignments', roleOnly('Student'), async (req: AuthedRequest, res, next) => {
  try {
    const student = await studentOf(req.user!.id);
    const enrollments = await prisma.enrollment.findMany({ where: { studentId: student.id, status: 'Enrolled' }, select: { courseId: true } });
    const courseIds = enrollments.map((item) => item.courseId);
    const assignments = await prisma.assignment.findMany({
      where: { courseId: { in: courseIds }, visibilityStatus: 'Published' },
      include: { course: true, submissions: { where: { studentId: student.id } } },
    });
    sendPage(res, assignments.map((assignment) => {
        const submission = assignment.submissions[0];
        return {
          ...assignment,
          submissionStatus: submission?.status ?? 'Not Submitted',
          score: submission?.score ?? null,
          feedback: submission?.feedback ?? null,
          submittedAt: submission?.submittedAt ?? null,
          submissionUrl: submission?.submissionUrl ?? null,
        };
      }), req);
  } catch (e) { next(e); }
});
app.get('/api/v1/me/student/submissions', roleOnly('Student'), async (req: AuthedRequest, res, next) => {
  try {
    const student = await studentOf(req.user!.id);
    sendPage(res, await prisma.submission.findMany({ where: { studentId: student.id }, include: submissionInclude }), req);
  } catch (e) { next(e); }
});
app.get('/api/v1/me/student/dashboard', roleOnly('Student'), async (req: AuthedRequest, res, next) => {
  try {
    const student = await studentOf(req.user!.id);
    const [enrollments, attendance, grades, upcomingAssignments] = await Promise.all([
      prisma.enrollment.findMany({ where: { studentId: student.id, status: 'Enrolled' }, include: { course: true } }),
      prisma.attendance.findMany({ where: { studentId: student.id }, select: { status: true } }),
      prisma.courseGrade.findMany({ where: { studentId: student.id }, include: { course: true } }),
      prisma.assignment.count({ where: { visibilityStatus: 'Published', dueDate: { gte: new Date() }, course: { enrollments: { some: { studentId: student.id, status: 'Enrolled' } } }, submissions: { none: { studentId: student.id } } } }),
    ]);
    const attendancePercent = attendance.length ? Math.round(attendance.filter((item) => item.status !== 'Absent').length * 100 / attendance.length) : 0;
    res.json({ enrolledCourses: enrollments.length, attendancePercent, cgpa: cgpaForCourseGrades(grades), upcomingAssignments });
  } catch (e) { next(e); }
});
app.get('/api/v1/me/student/attendance', roleOnly('Student'), async (req: AuthedRequest, res, next) => {
  try {
    const student = await studentOf(req.user!.id);
    const records = await prisma.attendance.findMany({ where: { studentId: student.id }, include: { course: true }, orderBy: [{ date: 'desc' }, { course: { code: 'asc' } }] });
    const byCourse = new Map<string, { courseId: string; courseCode: string; courseTitle: string; attended: number; total: number }>();
    for (const record of records) {
      const summary = byCourse.get(record.courseId) ?? {
        courseId: record.courseId,
        courseCode: record.course.code,
        courseTitle: record.course.title,
        attended: 0,
        total: 0,
      };
      summary.total++;
      if (record.status !== 'Absent') summary.attended++;
      byCourse.set(record.courseId, summary);
    }
    res.json({
      ...pageArray(records, req),
      byCourse: [...byCourse.values()].map((item) => ({
        ...item,
        attendancePercent: Math.round(item.attended * 100 / item.total),
      })),
    });
  } catch (e) { next(e); }
});
app.get('/api/v1/me/student/timetable', roleOnly('Student'), async (req: AuthedRequest, res, next) => {
  try {
    const student = await studentOf(req.user!.id);
    const courseIds = (await prisma.enrollment.findMany({ where: { studentId: student.id, status: 'Enrolled' }, select: { courseId: true } })).map((item) => item.courseId);
    sendPage(res, await prisma.timetableEntry.findMany({ where: { courseId: { in: courseIds } }, include: { course: true }, orderBy: [{ dayOfWeek: 'asc' }, { startTime: 'asc' }] }), req);
  } catch (e) { next(e); }
});
app.get('/api/v1/me/student/grades', roleOnly('Student'), async (req: AuthedRequest, res, next) => {
  try {
    const student = await studentOf(req.user!.id);
    const [courseGrades, submissions] = await Promise.all([
      prisma.courseGrade.findMany({ where: { studentId: student.id }, include: { course: true }, orderBy: [{ term: 'desc' }, { course: { code: 'asc' } }] }),
      prisma.submission.findMany({ where: { studentId: student.id, status: 'Graded' }, include: { assignment: { include: { course: true } } }, orderBy: { submittedAt: 'desc' } }),
    ]);
    res.json({
      courseGrades,
      courseSummaries: summarizeCourseGrades(courseGrades),
      cgpa: cgpaForCourseGrades(courseGrades),
      submissions,
    });
  } catch (e) { next(e); }
});
app.get('/api/v1/me/student/registration', roleOnly('Student'), async (req: AuthedRequest, res, next) => {
  try {
    const student = await studentOf(req.user!.id);
    const [courses, enrollments, grades, activeSession] = await Promise.all([
      prisma.course.findMany({ where: { status: 'Active' }, include: { department: true, prerequisites: { include: { prerequisiteCourse: true } } }, orderBy: { code: 'asc' } }),
      prisma.enrollment.findMany({ where: { studentId: student.id, status: 'Enrolled' }, include: { course: { select: { credits: true } } } }),
      prisma.courseGrade.findMany({
        where: { studentId: student.id },
        select: { courseId: true, term: true, assessment: true, marks: true, totalMarks: true },
      }).then(summarizeCourseGrades),
      prisma.session.findFirst({ where: { status: 'Active' } }),
    ]);
    const currentEnrollments = activeSession
      ? enrollments.filter((item) => item.semester === activeSession.name)
      : [];
    const currentCredits = currentEnrollments.reduce((total, item) => total + item.course.credits, 0);
    sendPage(res, courses.map((course) => {
      const existing = currentEnrollments.find((item) => item.courseId === course.id);
      const unmet = course.prerequisites
        .filter((prerequisite) => prerequisite.type === 'prerequisite')
        .find((prerequisite) => !grades.some((grade) =>
          grade.courseId === prerequisite.prerequisiteCourseId &&
          grade.assessments.includes('Final') &&
          grade.gradePoints >= gradePointFor(prerequisite.minimumGrade)));
      const exceedsCreditLimit = currentCredits + course.credits > 18;
      const reason = existing
        ? 'Already enrolled'
        : !activeSession
          ? 'Registration is closed; no active session'
          : unmet
            ? `Requires ${unmet.prerequisiteCourse.code} with at least ${unmet.minimumGrade}`
            : exceedsCreditLimit
              ? 'This course exceeds the 18-credit semester limit'
              : null;
      return { ...course, enrolled: Boolean(existing), canRegister: !reason, currentCreditHours: currentCredits, maxCreditHours: 18, reason };
    }), req);
  } catch (e) { next(e); }
});
app.post('/api/v1/me/student/registration', roleOnly('Student'), async (req: AuthedRequest, res, next) => {
  try {
    const student = await studentOf(req.user!.id);
    const courseId = String(req.body.courseId ?? '');
    if (!courseId) return fail(res, 'Choose a course to register');
    const result = await prisma.$transaction(async (tx) => {
      const activeSession = await tx.session.findFirst({ where: { status: 'Active' } });
      if (!activeSession) return { error: { message: 'Registration is closed; no active session', code: 'REGISTRATION_CLOSED', status: 409 } };
      const course = await tx.course.findUnique({
        where: { id: courseId },
        include: { prerequisites: { include: { prerequisiteCourse: true } } },
      });
      if (!course || course.status !== 'Active') return { error: { message: 'Course is not available for registration', code: 'COURSE_UNAVAILABLE', status: 400 } };
      const grades = summarizeCourseGrades(await tx.courseGrade.findMany({
        where: { studentId: student.id },
        select: { courseId: true, term: true, assessment: true, marks: true, totalMarks: true },
      }));
      const unmet = course.prerequisites
        .filter((prerequisite) => prerequisite.type === 'prerequisite')
        .find((prerequisite) => !grades.some((grade) =>
          grade.courseId === prerequisite.prerequisiteCourseId &&
          grade.assessments.includes('Final') &&
          grade.gradePoints >= gradePointFor(prerequisite.minimumGrade)));
      if (unmet) return { error: { message: `Prerequisite not met: ${unmet.prerequisiteCourse.code} requires ${unmet.minimumGrade}`, code: 'PREREQUISITE_NOT_MET', status: 400 } };
      const currentEnrollments = await tx.enrollment.findMany({
        where: { studentId: student.id, semester: activeSession.name, status: 'Enrolled' },
        include: { course: { select: { credits: true } } },
      });
      if (currentEnrollments.some((item) => item.courseId === course.id)) return { error: { message: 'Already registered for this course', code: 'ALREADY_ENROLLED', status: 409 } };
      const currentCredits = currentEnrollments.reduce((total, item) => total + item.course.credits, 0);
      if (currentCredits + course.credits > 18) return { error: { message: 'Registration exceeds the 18-credit semester limit', code: 'CREDIT_LIMIT_EXCEEDED', status: 409 } };
      return {
        enrollment: await tx.enrollment.upsert({
          where: { studentId_courseId_semester: { studentId: student.id, courseId: course.id, semester: activeSession.name } },
          update: { status: 'Enrolled', enrollmentDate: new Date() },
          create: { studentId: student.id, courseId: course.id, semester: activeSession.name, status: 'Enrolled' },
          include: enrollmentInclude,
        }),
      };
    }, { isolationLevel: Prisma.TransactionIsolationLevel.Serializable });
    if (!result.enrollment) {
      return fail(res, result.error.message, result.error.code, result.error.status);
    }
    await notifyStudentAndParents(prisma, [student.id], {
      type: 'enrollment',
      title: 'Registration confirmed',
      message: `You are registered for ${result.enrollment.course.code}.`,
      targetUrl: '/student/courses',
    });
    res.status(201).json(result.enrollment);
  } catch (e) { next(e); }
});
app.delete('/api/v1/me/student/registration/:courseId', roleOnly('Student'), async (req: AuthedRequest, res, next) => {
  try {
    const student = await studentOf(req.user!.id);
    const activeSession = await prisma.session.findFirst({ where: { status: 'Active' } });
    if (!activeSession) return fail(res, 'Registration is closed; no active session', 'REGISTRATION_CLOSED', 409);
    const courseId = param(req, 'courseId');
    const enrollment = await prisma.enrollment.findFirst({
      where: { studentId: student.id, courseId, semester: activeSession.name, status: 'Enrolled' },
      orderBy: { enrollmentDate: 'desc' },
    });
    if (!enrollment) return fail(res, 'Active course registration was not found', 'NOT_FOUND', 404);
    await prisma.enrollment.update({ where: { id: enrollment.id }, data: { status: 'Dropped' } });
    res.sendStatus(204);
  } catch (e) { next(e); }
});
app.get('/api/v1/me/student/materials', roleOnly('Student'), async (req: AuthedRequest, res, next) => {
  try {
    const student = await studentOf(req.user!.id);
    const courseIds = (await prisma.enrollment.findMany({ where: { studentId: student.id, status: 'Enrolled' }, select: { courseId: true } })).map((item) => item.courseId);
    sendPage(res, await prisma.learningMaterial.findMany({ where: { courseId: { in: courseIds } }, include: { course: true, uploadedBy: { select: { fullName: true } } }, orderBy: { uploadedAt: 'desc' } }), req);
  } catch (e) { next(e); }
});
app.post('/api/v1/me/student/assignments/:assignmentId/submit', roleOnly('Student'), upload.single('file'), async (req: AuthedRequest, res, next) => {
  try {
    const student = await studentOf(req.user!.id);
    const assignmentId = param(req, 'assignmentId');
    const assignment = await prisma.assignment.findFirst({ where: { id: assignmentId, visibilityStatus: 'Published', course: { enrollments: { some: { studentId: student.id, status: 'Enrolled' } } } } });
    if (!assignment) return fail(res, 'Assignment unavailable for this student', 'NOT_FOUND', 404);
    if (assignment.dueDate < new Date()) return fail(res, 'The assignment deadline has passed', 'DEADLINE_PASSED', 409);
    const studentNote = String(req.body.studentNote ?? '').trim();
    const submissionUrl = req.file ? `/uploads/${req.file.filename}` : String(req.body.submissionUrl ?? '').trim();
    if (!studentNote && !submissionUrl) return fail(res, 'Add a submission note or a valid file/link');
    if (!req.file && submissionUrl && !/^https?:\/\//i.test(submissionUrl)) return fail(res, 'Submission links must start with http:// or https://');
    const existing = await prisma.submission.findFirst({ where: { assignmentId, studentId: student.id } });
    const data = { studentNote, submissionUrl: submissionUrl || null, submittedAt: new Date(), status: 'Submitted' as const, score: null, feedback: null };
    res.status(existing ? 200 : 201).json(existing
      ? await prisma.submission.update({ where: { id: existing.id }, data, include: submissionInclude })
      : await prisma.submission.create({ data: { ...data, assignmentId, studentId: student.id }, include: submissionInclude }));
  } catch (e) { next(e); }
});

app.get('/api/v1/me/parent/profile', roleOnly('Parent'), async (req: AuthedRequest, res, next) => {
  try {
    const user = await prisma.user.findUniqueOrThrow({ where: { id: req.user!.id }, select: safeUser });
    const parent = await prisma.parent.findUnique({ where: { userId: user.id } });
    res.json({ ...user, phone: parent?.phone ?? '', parent });
  } catch (e) { next(e); }
});
app.patch('/api/v1/me/parent/profile', roleOnly('Parent'), async (req: AuthedRequest, res, next) => {
  try {
    const fullName = String(req.body.fullName ?? req.body.name ?? '').trim();
    const email = String(req.body.email ?? '').trim().toLowerCase();
    if (!fullName || !email) return fail(res, 'Name and email are required');
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) return fail(res, 'A valid email address is required');
    const phone = req.body.phone == null ? undefined : String(req.body.phone).trim();
    const updatedProfile = await prisma.$transaction(async (tx) => {
      const user = await tx.user.update({
        where: { id: req.user!.id },
        data: { fullName, email },
        select: safeUser,
      });
      const parent = await tx.parent.findUnique({ where: { userId: user.id } });
      const updatedParent = parent
        ? await tx.parent.update({
            where: { id: parent.id },
            data: {
              fullName,
              email,
              phone,
            },
          })
        : null;
      return { ...user, phone: updatedParent?.phone ?? '', parent: updatedParent };
    });
    res.json(updatedProfile);
  } catch (e) { next(e); }
});
app.get('/api/v1/me/parent/children', roleOnly('Parent'), async (req: AuthedRequest, res, next) => {
  try {
    const parent = await prisma.parent.findUniqueOrThrow({ where: { userId: req.user!.id }, include: { students: { include: { student: { include: { program: true, department: true } } } } } });
    sendPage(res, parent.students.map((link) => link.student), req);
  } catch (e) { next(e); }
});
app.get('/api/v1/me/parent/children/:studentId/timetable', roleOnly('Parent'), async (req: AuthedRequest, res, next) => {
  try {
    const student = await linkedChild(req.user!.id, param(req, 'studentId'));
    if (!student) return fail(res, 'Child access denied', 'FORBIDDEN', 403);
    sendPage(res, await prisma.timetableEntry.findMany({
      where: { course: { enrollments: { some: { studentId: student.id, status: 'Enrolled' } } } },
      include: { course: true },
      orderBy: [{ dayOfWeek: 'asc' }, { startTime: 'asc' }],
    }), req);
  } catch (e) { next(e); }
});
app.get('/api/v1/me/parent/children/:studentId/summary', roleOnly('Parent'), async (req: AuthedRequest, res, next) => {
  try {
    const student = await linkedChild(req.user!.id, param(req, 'studentId'));
    if (!student) return fail(res, 'Child access denied', 'FORBIDDEN', 403);
    const courseIds = student.enrollments.filter((enrollment) => enrollment.status === 'Enrolled').map((enrollment) => enrollment.courseId);
    const assignments = await prisma.assignment.findMany({
      where: { courseId: { in: courseIds }, visibilityStatus: 'Published' },
      include: { submissions: { where: { studentId: student.id }, select: { status: true } } },
    });
    res.json({
      ...student,
      assignments: assignments.map((assignment) => ({
        ...assignment,
        submissionStatus: assignment.submissions[0]?.status ?? 'Not Submitted',
      })),
    });
  } catch (e) { next(e); }
});
app.get('/api/v1/me/parent/children/:studentId/grades', roleOnly('Parent'), async (req: AuthedRequest, res, next) => {
  try {
    const student = await linkedChild(req.user!.id, param(req, 'studentId'));
    if (!student) return fail(res, 'Child access denied', 'FORBIDDEN', 403);
    sendPage(res, student.submissions.filter((item) => item.status === 'Graded'), req);
  } catch (e) { next(e); }
});
app.get('/api/v1/me/parent/children/:studentId/results', roleOnly('Parent'), async (req: AuthedRequest, res, next) => {
  try {
    const student = await linkedChild(req.user!.id, param(req, 'studentId'));
    if (!student) return fail(res, 'Child access denied', 'FORBIDDEN', 403);
    res.json({
      courseGrades: student.grades,
      courseSummaries: summarizeCourseGrades(student.grades),
      cgpa: cgpaForCourseGrades(student.grades),
      submissions: student.submissions.filter((item) => item.status === 'Graded'),
    });
  } catch (e) { next(e); }
});

app.use((err: any, _req: Request, res: Response, _next: NextFunction) => {
  console.error(err);
  if (err?.code === 'INVALID_FILE_TYPE') return fail(res, 'Upload a PDF, DOC, DOCX, PPT, PPTX, or supported image file', 'INVALID_FILE_TYPE', 400);
  if (err?.code === 'LIMIT_FILE_SIZE') return fail(res, 'File must be 10 MB or smaller', 'FILE_TOO_LARGE', 413);
  if (err instanceof Prisma.PrismaClientKnownRequestError) {
    if (err.code === 'P2002') return fail(res, 'A record with this value already exists', 'CONFLICT', 409);
    if (err.code === 'P2025') return fail(res, 'The requested record was not found', 'NOT_FOUND', 404);
    if (err.code === 'P2003') return fail(res, 'The record is still linked to other academic data', 'RECORD_IN_USE', 409);
  }
  if (err?.type === 'entity.parse.failed' || err?.status === 400) {
    return fail(res, 'Request body must be valid JSON', 'INVALID_REQUEST_BODY', 400);
  }
  if (err instanceof multer.MulterError) return fail(res, err.message, 'INVALID_UPLOAD', 400);
  fail(res, 'Request could not be completed', 'SERVER_ERROR', 500);
});
app.listen(port, () => console.log(`TechRive Academic API listening on http://localhost:${port}/api`));
