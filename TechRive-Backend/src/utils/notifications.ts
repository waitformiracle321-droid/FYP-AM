import { PrismaClient } from '@prisma/client';

export type NotificationMessage = {
  type: string;
  title: string;
  message: string;
  targetUrl?: string;
};

export const notifyUsers = async (
  prisma: PrismaClient,
  userIds: string[],
  notification: NotificationMessage,
) => {
  const uniqueIds = [...new Set(userIds.filter(Boolean))];
  if (!uniqueIds.length) return;
  await prisma.notification.createMany({
    data: uniqueIds.map((userId) => ({ ...notification, userId })),
  });
};

export const notifyStudentAndParents = async (
  prisma: PrismaClient,
  studentIds: string[],
  notification: NotificationMessage,
) => {
  const students = await prisma.student.findMany({
    where: { id: { in: [...new Set(studentIds)] } },
    select: {
      userId: true,
      parents: { select: { parent: { select: { userId: true } } } },
    },
  });
  const userIds = students.flatMap((student) => [
    ...(student.userId ? [student.userId] : []),
    ...student.parents.flatMap((link) =>
      link.parent.userId ? [link.parent.userId] : [],
    ),
  ]);
  await notifyUsers(prisma, userIds, notification);
};

export const notifyCourseStudents = async (
  prisma: PrismaClient,
  courseId: string,
  notification: NotificationMessage,
) => {
  const enrollments = await prisma.enrollment.findMany({
    where: { courseId, status: 'Enrolled' },
    select: { studentId: true },
  });
  await notifyStudentAndParents(
    prisma,
    enrollments.map((enrollment) => enrollment.studentId),
    notification,
  );
};
