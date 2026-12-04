import { PrismaClient } from '@prisma/client';
import bcrypt from 'bcrypt';
import { mkdir, writeFile } from 'node:fs/promises';
import { join, resolve } from 'node:path';
const db = new PrismaClient();
const uploadDir = resolve(process.env.UPLOAD_DIR ?? 'uploads');
const daysFromNow = (days: number) => new Date(Date.now() + days * 24 * 60 * 60 * 1000);
const letterGrade = (marks: number, total: number) => {
  const percent = marks * 100 / total;
  return percent >= 90 ? ['A', 4] : percent >= 85 ? ['A-', 3.7] : percent >= 80 ? ['B+', 3.3] : percent >= 75 ? ['B', 3] : percent >= 70 ? ['B-', 2.7] : percent >= 65 ? ['C+', 2.3] : percent >= 60 ? ['C', 2] : percent >= 50 ? ['D', 1] : ['F', 0];
};
const departments = [
  ['Business Administration', 'University', 'Management and commerce'],
  ['Computer Science', 'University', 'Computing and information systems'],
  ['Electrical Engineering', 'University', 'Electrical and embedded systems'],
  ['Mathematics', 'University', 'Mathematical sciences and analytics'],
];
async function main() {
  const seedNow = new Date();
  const currentMonthDate = new Date(seedNow.getFullYear(), seedNow.getMonth(), 1);
  const adminPasswordHash = await bcrypt.hash('Admin@123', 12);
  const admin = await db.user.upsert({ where: { email: 'admin@techrive.com' }, update: { passwordHash: adminPasswordHash, role: 'Admin', systemRole: 'Academic Administrator' }, create: { fullName: 'Amina Rahman', username: 'admin', email: 'admin@techrive.com', passwordHash: adminPasswordHash, role: 'Admin', systemRole: 'Academic Administrator' } });
  const deps: Record<string, string> = {};
  for (const [name, institutionType, description] of departments) deps[name] = (await db.department.upsert({ where: { name }, update: {}, create: { name, institutionType, description } })).id;
  const programSeeds: Array<[string, string, string]> = [
    ['seed-bba', 'BBA', 'Business Administration'],
    ['seed-bscs', 'BCS', 'Computer Science'],
    ['seed-bsee', 'BEE', 'Electrical Engineering'],
    ['seed-bm', 'BM', 'Mathematics'],
  ];
  const programs: Record<string, string> = {};
  for (const [id, name, dept] of programSeeds) {
    programs[dept] = (await db.program.upsert({
      where: { id },
      update: { name, departmentId: deps[dept] },
      create: { id, name, departmentId: deps[dept] },
    })).id;
  }
  const program = { id: programs['Computer Science'] };
  const courseData: Array<[string, string, string, number]> = [
    ['CS101', 'Programming Fundamentals', '1', 4], ['CS102', 'Discrete Mathematics', '1', 3], ['CS201', 'Data Structures', '2', 4], ['CS202', 'Database Systems', '2', 3], ['CS301', 'Algorithms', '3', 4], ['CS302', 'Operating Systems', '3', 4], ['CS401', 'Computer Networks', '4', 3], ['CS402', 'Software Engineering', '4', 3], ['CS501', 'Artificial Intelligence Fundamentals', '5', 3], ['CS601', 'Final Year Project', '7', 6],
  ];
  const courses: Record<string, string> = {};
  for (const [code, title, semester, credits] of courseData) courses[code] = (await db.course.upsert({ where: { code }, update: { title, semester, credits, category: code === 'CS601' ? 'Elective' : 'Core', departmentId: deps['Computer Science'], programId: program.id }, create: { code, title, semester, credits, category: code === 'CS601' ? 'Elective' : 'Core', departmentId: deps['Computer Science'], programId: program.id } })).id;
  const extraCourseData: Array<[string, string, string, string, number, 'Core' | 'Elective' | 'Optional' | 'Lab' | 'General']> = [
    ['SE101', 'Software Requirements Engineering', 'Computer Science', '1', 3, 'Core'],
    ['SE201', 'Software Architecture', 'Computer Science', '3', 3, 'Core'],
    ['SE301', 'Software Testing Lab', 'Computer Science', '5', 1, 'Lab'],
    ['SE401', 'DevOps Practices', 'Computer Science', '7', 3, 'Elective'],
    ['EE101', 'Circuit Analysis', 'Electrical Engineering', '1', 4, 'Core'],
    ['EE201', 'Signals and Systems', 'Electrical Engineering', '3', 3, 'Core'],
    ['EE301', 'Embedded Systems Lab', 'Electrical Engineering', '5', 1, 'Lab'],
    ['EE401', 'Power Systems', 'Electrical Engineering', '7', 3, 'Elective'],
    ['BA101', 'Principles of Management', 'Business Administration', '1', 3, 'Core'],
    ['BA201', 'Financial Accounting', 'Business Administration', '3', 3, 'Core'],
    ['BA301', 'Marketing Management', 'Business Administration', '5', 3, 'General'],
    ['BA401', 'Business Elective Seminar', 'Business Administration', '8', 3, 'Optional'],
    ['EE102', 'Digital Logic Design', 'Electrical Engineering', '2', 3, 'Core'],
    ['EE202', 'Electromagnetic Fields', 'Electrical Engineering', '4', 3, 'Core'],
    ['EE302', 'Control Systems Lab', 'Electrical Engineering', '6', 1, 'Lab'],
    ['BA102', 'Business Communication', 'Business Administration', '2', 3, 'General'],
    ['BA202', 'Managerial Economics', 'Business Administration', '4', 3, 'Core'],
    ['BA302', 'Marketing Analytics', 'Business Administration', '6', 3, 'Elective'],
    ['MATH101', 'Calculus I', 'Mathematics', '1', 4, 'Core'],
    ['MATH201', 'Linear Algebra', 'Mathematics', '3', 3, 'Core'],
    ['MATH301', 'Probability and Statistics', 'Mathematics', '5', 3, 'Core'],
    ['MATH401', 'Numerical Analysis', 'Mathematics', '7', 3, 'Elective'],
    ['MATH501', 'Mathematical Modeling', 'Mathematics', '8', 3, 'Optional'],
    ['EE203', 'Digital Signal Processing', 'Electrical Engineering', '4', 3, 'Core'],
    ['EE303', 'Renewable Energy Systems', 'Electrical Engineering', '6', 3, 'Elective'],
    ['BA103', 'Business Mathematics', 'Business Administration', '1', 3, 'General'],
    ['BA203', 'Organizational Behavior', 'Business Administration', '4', 3, 'Core'],
    ['MATH102', 'Calculus II', 'Mathematics', '2', 4, 'Core'],
  ];
  for (const [code, title, dept, semester, credits, category] of extraCourseData) courses[code] = (await db.course.upsert({ where: { code }, update: { title, semester, credits, category, departmentId: deps[dept], programId: programs[dept] }, create: { code, title, semester, credits, category, departmentId: deps[dept], programId: programs[dept] } })).id;
  const canonicalProgramIds: Record<string, string> = {
    'Business Administration': programs['Business Administration'],
    'Computer Science': programs['Computer Science'],
    'Electrical Engineering': programs['Electrical Engineering'],
    'Mathematics': programs['Mathematics'],
  };
  const unassignedCourses = await db.course.findMany({
    where: { programId: null },
    include: { department: true },
  });
  for (const course of unassignedCourses) {
    const programId = canonicalProgramIds[course.department.name];
    if (programId) {
      await db.course.update({
        where: { id: course.id },
        data: { programId },
      });
    }
  }
  await db.prerequisite.upsert({ where: { courseId_prerequisiteCourseId_type: { courseId: courses.CS201, prerequisiteCourseId: courses.CS101, type: 'prerequisite' } }, update: {}, create: { courseId: courses.CS201, prerequisiteCourseId: courses.CS101, minimumGrade: 'C', type: 'prerequisite' } });
  await db.prerequisite.upsert({ where: { courseId_prerequisiteCourseId_type: { courseId: courses.CS301, prerequisiteCourseId: courses.CS201, type: 'prerequisite' } }, update: {}, create: { courseId: courses.CS301, prerequisiteCourseId: courses.CS201, minimumGrade: 'C', type: 'prerequisite' } });
  const curriculum = await db.curriculum.upsert({ where: { code: 'CURR-BSCS' }, update: {}, create: { code: 'CURR-BSCS', title: 'BSCS Curriculum 2026', departmentId: deps['Computer Science'], programId: program.id, academicYear: '2026', assignedSemester: 'Fall', totalSemesters: 8, totalCredits: 120 } });
  await db.curriculum.upsert({
    where: { code: 'CURR-BBA-2026' },
    update: {},
    create: {
      code: 'CURR-BBA-2026',
      title: 'BBA Curriculum 2026',
      departmentId: deps['Business Administration'],
      programId: programs['Business Administration'],
      academicYear: '2026',
      assignedSemester: 'Fall',
      totalSemesters: 8,
      totalCredits: 120,
    },
  });
  for (const version of [{ version: 'v1.0', changeLog: 'Initial approved curriculum', effectiveDate: new Date('2026-01-01'), status: 'archived' as const }, { version: 'v2.0', changeLog: 'Updated computing core', effectiveDate: new Date('2026-08-01'), status: 'active' as const }]) {
    const existing = await db.curriculumVersion.findFirst({ where: { curriculumId: curriculum.id, version: version.version } });
    if (existing) await db.curriculumVersion.update({ where: { id: existing.id }, data: { ...version, createdById: admin.id } });
    else await db.curriculumVersion.create({ data: { ...version, curriculumId: curriculum.id, createdById: admin.id } });
  }
  for (const [code, , semester, credits] of courseData) {
    await db.curriculumSemesterCourse.upsert({
      where: {
        curriculumId_semesterNumber_courseId: {
          curriculumId: curriculum.id,
          semesterNumber: Number(semester),
          courseId: courses[code],
        },
      },
      update: { credits: Number(credits) },
      create: {
        curriculumId: curriculum.id,
        courseId: courses[code],
        semesterNumber: Number(semester),
        credits: Number(credits),
      },
    });
  }
  const students = ['Hassan Malik', 'Sara Ahmed', 'Bilal Khan', 'Noor Fatima', 'Omar Shah', 'Maya Iqbal', 'Zain Ali', 'Eman Raza', 'Usman Tariq', 'Hiba Saeed', 'Daniyal Noor', 'Areeba Khan', 'Hamza Aslam', 'Mariam Yusuf', 'Taha Javed', 'Laiba Imran', 'Rayan Khalid', 'Anaya Tariq', 'Saad Hussain', 'Amina Farooq', 'Ibrahim Qureshi', 'Zoya Siddiqui', 'Yusuf Mehmood', 'Ayesha Raza', 'Kamil Shah', 'Mina Asif'];
  for (let i = 0; i < students.length; i++) {
    const student = await db.student.upsert({ where: { rollNo: `FA23-BCS-${String(i + 1).padStart(2, '0')}` }, update: {}, create: { rollNo: `FA23-BCS-${String(i + 1).padStart(2, '0')}`, fullName: students[i], email: `${students[i].toLowerCase().replaceAll(' ', '.')}@students.techrive.edu`, programId: program.id, departmentId: deps['Computer Science'], curriculumId: curriculum.id, semester: String((i % 8) + 1), enrollmentDate: new Date('2023-09-01'), status: i === 14 ? 'Graduated' : i === 15 ? 'Suspended' : 'Active' } });
    await db.enrollment.upsert({ where: { studentId_courseId_semester: { studentId: student.id, courseId: courses.CS101, semester: 'Fall 2026' } }, update: { enrollmentDate: currentMonthDate }, create: { studentId: student.id, courseId: courses.CS101, semester: 'Fall 2026', enrollmentDate: currentMonthDate, status: i === 15 ? 'Dropped' : i === 14 ? 'Pending' : 'Enrolled' } });
  }
  const seedRollNos = students.map((_, index) => `FA23-BCS-${String(index + 1).padStart(2, '0')}`);
  const seededStudents = await db.student.findMany({ where: { rollNo: { in: seedRollNos } }, orderBy: { rollNo: 'asc' } });
  const studentHash = await bcrypt.hash('student123', 12);
  const studentUser = await db.user.upsert({ where: { email: 'student@techrive.com' }, update: { passwordHash: studentHash, role: 'Student', systemRole: 'Student Portal' }, create: { fullName: seededStudents[0].fullName, username: 'student', email: 'student@techrive.com', passwordHash: studentHash, role: 'Student', systemRole: 'Student Portal' } });
  await db.student.update({ where: { id: seededStudents[0].id }, data: { userId: studentUser.id } });
  for (const code of ['CS201', 'CS301'] as const) {
    await db.enrollment.upsert({
      where: { studentId_courseId_semester: { studentId: seededStudents[0].id, courseId: courses[code], semester: 'Fall 2026' } },
      update: { enrollmentDate: currentMonthDate },
      create: { studentId: seededStudents[0].id, courseId: courses[code], semester: 'Fall 2026', enrollmentDate: currentMonthDate, status: 'Enrolled' },
    });
  }

  // Spread enrollments across the last 6 months with a growing trend (idempotent, non-destructive).
  const trendCourseCodes = ['CS101', 'CS201', 'CS301', 'CS202', 'SE101', 'EE101', 'BA101'];
  let previousMonthCount = 0;
  for (let monthsAgo = 5; monthsAgo >= 0; monthsAgo--) {
    const date = new Date(seedNow.getFullYear(), seedNow.getMonth() - monthsAgo, 10);
    const nextMonth = new Date(date.getFullYear(), date.getMonth() + 1, 1);
    const monthStart = new Date(date.getFullYear(), date.getMonth(), 1);
    const monthLabel = `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}`;
    await db.enrollment.updateMany({
      where: { semester: monthLabel },
      data: { enrollmentDate: date },
    });
    const existingCount = await db.enrollment.count({
      where: { enrollmentDate: { gte: monthStart, lt: nextMonth } },
    });
    const targetCount = Math.max((6 - monthsAgo) * 2, previousMonthCount + 2, existingCount);
    const existingPairs = await db.enrollment.findMany({
      where: { semester: monthLabel },
      select: { studentId: true, courseId: true },
    });
    const usedPairs = new Set(existingPairs.map((item) => `${item.studentId}:${item.courseId}`));
    let remaining = targetCount - existingCount;
    for (const student of seededStudents) {
      for (const courseCode of trendCourseCodes) {
        const key = `${student.id}:${courses[courseCode]}`;
        if (usedPairs.has(key) || remaining === 0) continue;
      await db.enrollment.upsert({
          where: { studentId_courseId_semester: { studentId: student.id, courseId: courses[courseCode], semester: monthLabel } },
          update: { enrollmentDate: date, status: 'Enrolled' },
          create: { studentId: student.id, courseId: courses[courseCode], semester: monthLabel, enrollmentDate: date, status: 'Enrolled' },
      });
        usedPairs.add(key);
        remaining--;
      }
      if (remaining === 0) break;
    }
    if (remaining > 0) throw new Error(`Not enough unique seed enrollment pairs for ${monthLabel}`);
    previousMonthCount = targetCount;
  }

  const trendEnrollments = await db.enrollment.findMany({
    where: { enrollmentDate: { gte: new Date(seedNow.getFullYear(), seedNow.getMonth() - 5, 1), lt: new Date(seedNow.getFullYear(), seedNow.getMonth() + 1, 1) } },
    select: { id: true },
    orderBy: { id: 'asc' },
  });
  if (trendEnrollments.length < 21) throw new Error('At least 21 recent enrollments are required for a growing six-month trend');
  const baseMonthlyCount = Math.floor((trendEnrollments.length - 15) / 6);
  const monthlyCounts = Array.from({ length: 6 }, (_, index) => baseMonthlyCount + index);
  monthlyCounts[5] += trendEnrollments.length - monthlyCounts.reduce((sum, count) => sum + count, 0);
  let trendOffset = 0;
  for (let index = 0; index < monthlyCounts.length; index++) {
    const monthStart = new Date(seedNow.getFullYear(), seedNow.getMonth() - 5 + index, 1);
    const monthEnrollments = trendEnrollments.slice(trendOffset, trendOffset + monthlyCounts[index]);
    await db.enrollment.updateMany({
      where: { id: { in: monthEnrollments.map((enrollment) => enrollment.id) } },
      data: { enrollmentDate: new Date(monthStart.getFullYear(), monthStart.getMonth(), 10) },
    });
    trendOffset += monthlyCounts[index];
  }

  const teacherHash = await bcrypt.hash('teacher123', 12);
  const teacherUser = await db.user.upsert({ where: { email: 'teacher@techrive.com' }, update: { passwordHash: teacherHash, role: 'Teacher', systemRole: 'Teacher Portal' }, create: { fullName: 'Dr. Ayesha Khan', username: 'teacher', email: 'teacher@techrive.com', passwordHash: teacherHash, role: 'Teacher', systemRole: 'Teacher Portal' } });
  const existingTeacher = await db.teacher.findFirst({ where: { OR: [{ userId: teacherUser.id }, { email: 'teacher@techrive.com' }, { employeeId: 'FAC-1102' }] } });
  const teacher = existingTeacher
    ? await db.teacher.update({ where: { id: existingTeacher.id }, data: { userId: teacherUser.id, employeeId: 'FAC-1102', fullName: 'Dr. Ayesha Khan', email: 'teacher@techrive.com', departmentId: deps['Computer Science'], designation: 'Assistant Professor', joiningDate: new Date('2021-08-15'), status: 'Active' } })
    : await db.teacher.create({ data: { userId: teacherUser.id, employeeId: 'FAC-1102', fullName: 'Dr. Ayesha Khan', email: 'teacher@techrive.com', departmentId: deps['Computer Science'], designation: 'Assistant Professor', joiningDate: new Date('2021-08-15'), status: 'Active' } });
  for (const code of ['CS101', 'CS201', 'CS301']) await db.teacherCourseAssignment.upsert({ where: { teacherId_courseId: { teacherId: teacher.id, courseId: courses[code] } }, update: {}, create: { teacherId: teacher.id, courseId: courses[code] } });

  const faculty = [
    ['Dr. Sara Ahmed', 'FAC-1103', 'Associate Professor'],
    ['Engr. Bilal Khan', 'FAC-1104', 'Lecturer'],
    ['Dr. Noor Fatima', 'FAC-1105', 'Professor'],
    ['Ms. Maya Iqbal', 'FAC-1106', 'Assistant Professor'],
    ['Dr. Usman Tariq', 'FAC-1107', 'Associate Professor'],
    ['Ms. Hiba Saeed', 'FAC-1108', 'Lecturer'],
    ['Engr. Daniyal Noor', 'FAC-1109', 'Assistant Professor'],
    ['Dr. Areeba Khan', 'FAC-1110', 'Professor'],
    ['Mr. Hamza Aslam', 'FAC-1111', 'Lecturer'],
  ];
  for (const [fullName, employeeId, designation] of faculty) {
    const seededFaculty = await db.teacher.upsert({ where: { employeeId }, update: { fullName, designation, departmentId: deps['Computer Science'], status: 'Active' }, create: { fullName, employeeId, email: `${employeeId.toLowerCase()}@techrive.edu`, departmentId: deps['Computer Science'], designation, joiningDate: new Date('2022-08-15'), status: 'Active' } });
    await db.teacherCourseAssignment.upsert({ where: { teacherId_courseId: { teacherId: seededFaculty.id, courseId: courses.CS102 } }, update: {}, create: { teacherId: seededFaculty.id, courseId: courses.CS102 } });
  }

  const seededParents = [
    ['Sara Malik', 'sara.parent@techrive.edu', 'Mother', seededStudents[1]],
    ['Bilal Khan', 'bilal.parent@techrive.edu', 'Father', seededStudents[2]],
    ['Noor Fatima', 'noor.parent@techrive.edu', 'Guardian', seededStudents[3]],
  ] as const;
  for (const [fullName, email, relationship, student] of seededParents) {
    const existing = await db.parent.findFirst({ where: { email } });
    const record = existing
      ? await db.parent.update({ where: { id: existing.id }, data: { fullName, phone: '+92 300 5550000', relationship, status: 'Active' } })
      : await db.parent.create({ data: { fullName, email, phone: '+92 300 5550000', relationship, status: 'Active' } });
    await db.parentStudentLink.upsert({ where: { parentId_studentId: { parentId: record.id, studentId: student.id } }, update: {}, create: { parentId: record.id, studentId: student.id } });
  }
  for (const [index, student] of seededStudents.slice(0, 25).entries()) {
    const email = `guardian.${student.rollNo.toLowerCase()}@techrive.edu`;
    const existing = await db.parent.findFirst({ where: { email } });
    const guardian = existing
      ? await db.parent.update({
          where: { id: existing.id },
          data: {
            fullName: `Guardian ${student.fullName}`,
            phone: `+92 300 555${String(index).padStart(4, '0')}`,
            relationship: index % 2 === 0 ? 'Mother' : 'Father',
            status: 'Active',
          },
        })
      : await db.parent.create({
          data: {
            fullName: `Guardian ${student.fullName}`,
            email,
            phone: `+92 300 555${String(index).padStart(4, '0')}`,
            relationship: index % 2 === 0 ? 'Mother' : 'Father',
            status: 'Active',
          },
        });
    await db.parentStudentLink.upsert({
      where: {
        parentId_studentId: { parentId: guardian.id, studentId: student.id },
      },
      update: {},
      create: { parentId: guardian.id, studentId: student.id },
    });
  }

  await mkdir(uploadDir, { recursive: true });
  for (const material of [
    { title: 'CS101 Lecture 01 - Foundations of C++ & Pointers', type: 'Lecture Note', courseCode: 'CS101', courseId: courses.CS101 },
    { title: 'CS201 Reference Guide - Balanced Trees, AVL & Heaps', type: 'Reference Guide', courseCode: 'CS201', courseId: courses.CS201 },
    { title: 'CS301 Dynamic Programming & Greedy Approaches', type: 'Lecture Note', courseCode: 'CS301', courseId: courses.CS301 },
    { title: 'Programming Fundamentals Lecture Notes', type: 'Lecture Note', courseCode: 'CS101', courseId: courses.CS101 },
    { title: 'Database Systems Syllabus', type: 'Syllabus', courseCode: 'CS202', courseId: courses.CS202 },
    { title: 'Algorithms Reading Pack', type: 'Lecture Note', courseCode: 'CS301', courseId: courses.CS301 },
  ]) {
    const fileName = `${material.courseCode.toLowerCase()}_${material.title.toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_|_$/g, '')}.txt`;
    const content = `Material: ${material.title}\nCourse: ${material.courseCode}\n`;
    await writeFile(join(uploadDir, fileName), content, 'utf8');
    const data = {
      title: material.title,
      type: material.type,
      courseId: material.courseId,
      fileUrl: `/uploads/${fileName}`,
      fileSize: Buffer.byteLength(content),
      uploadedById: admin.id,
    };
    const existing = await db.learningMaterial.findFirst({ where: { title: material.title, courseId: material.courseId } });
    if (existing) await db.learningMaterial.update({ where: { id: existing.id }, data });
    else await db.learningMaterial.create({ data });
  }
  const assignmentSeeds = [
    { title: 'Programming Fundamentals Quiz', description: 'Functions, control flow, and data types.', courseId: courses.CS101, dueDate: daysFromNow(7), totalMarks: 100, visibilityStatus: 'Published' as const },
    { title: 'Database Design Project', description: 'Design a normalized relational schema.', courseId: courses.CS202, dueDate: daysFromNow(14), totalMarks: 100, visibilityStatus: 'Published' as const },
    { title: 'Algorithms Analysis', description: 'Compare algorithmic complexity and trade-offs.', courseId: courses.CS301, dueDate: daysFromNow(21), totalMarks: 100, visibilityStatus: 'Published' as const },
    { title: 'Software Requirements Draft Spec', description: 'Draft SRS for a campus system.', courseId: courses.SE101, dueDate: daysFromNow(28), totalMarks: 100, visibilityStatus: 'Draft' as const },
    { title: 'Circuit Theory Worksheet', description: 'Solve nodal and mesh analysis problems.', courseId: courses.EE101, dueDate: daysFromNow(35), totalMarks: 50, visibilityStatus: 'Graded' as const },
    { title: 'Marketing Case Response', description: 'Analyze the provided market case.', courseId: courses.BA301, dueDate: daysFromNow(42), totalMarks: 75, visibilityStatus: 'Late' as const },
    { title: 'Discrete Structures Problem Set', description: 'Proofs on sets, relations, and functions.', courseId: courses.CS102, dueDate: daysFromNow(49), totalMarks: 60, visibilityStatus: 'Hidden' as const },
    { title: 'Operating Systems Lab Report', description: 'Document your scheduling simulation.', courseId: courses.CS302, dueDate: daysFromNow(56), totalMarks: 100, visibilityStatus: 'Published' as const },
  ];
  const seededAssignments = await Promise.all(assignmentSeeds.map(async (assignment) => {
    const existing = await db.assignment.findFirst({ where: { title: assignment.title, courseId: assignment.courseId } });
    return existing
      ? db.assignment.update({ where: { id: existing.id }, data: assignment })
      : db.assignment.create({ data: assignment });
  }));
  for (let index = 0; index < 6; index++) {
    const assignment = seededAssignments[index % seededAssignments.length];
    const submissionData = { assignmentId: assignment.id, studentId: seededStudents[index].id, submittedAt: new Date('2026-09-10'), status: index % 2 === 0 ? 'Graded' as const : 'Submitted' as const, score: index % 2 === 0 ? 78 + index : null, feedback: index % 2 === 0 ? 'Good work with clear reasoning.' : null };
    const existing = await db.submission.findFirst({ where: { assignmentId: assignment.id, studentId: seededStudents[index].id } });
    if (existing) await db.submission.update({ where: { id: existing.id }, data: submissionData });
    else await db.submission.create({ data: submissionData });
  }
  const parentChildSubmission = {
    assignmentId: seededAssignments[2].id,
    studentId: seededStudents[0].id,
    submittedAt: new Date('2026-10-12'),
    status: 'Graded' as const,
    score: 91,
    feedback: 'Clear analysis and a well-supported solution.',
  };
  const existingParentChildSubmission = await db.submission.findFirst({
    where: {
      assignmentId: parentChildSubmission.assignmentId,
      studentId: parentChildSubmission.studentId,
    },
  });
  if (existingParentChildSubmission) {
    await db.submission.update({
      where: { id: existingParentChildSubmission.id },
      data: parentChildSubmission,
    });
  } else {
    await db.submission.create({ data: parentChildSubmission });
  }

  const attendanceDates = ['2026-10-05', '2026-10-07', '2026-10-09'];
  for (let studentIndex = 0; studentIndex < seededStudents.length; studentIndex++) {
    const enrollments = await db.enrollment.findMany({ where: { studentId: seededStudents[studentIndex].id, status: 'Enrolled' } });
    for (const enrollment of enrollments) {
      for (let dateIndex = 0; dateIndex < attendanceDates.length; dateIndex++) {
        const date = new Date(`${attendanceDates[dateIndex]}T00:00:00.000Z`);
        const statuses = ['Present', 'Present', 'Late', 'Absent'] as const;
        const attendanceStatus = statuses[(studentIndex + dateIndex) % statuses.length];
        await db.attendance.upsert({
          where: { studentId_courseId_date: { studentId: enrollment.studentId, courseId: enrollment.courseId, date } },
          update: { status: attendanceStatus, markedById: teacherUser.id },
          create: { studentId: enrollment.studentId, courseId: enrollment.courseId, date, status: attendanceStatus, markedById: teacherUser.id },
        });
      }
      const marks = 78 + (studentIndex * 3 % 18);
      const [grade, gradePoints] = letterGrade(marks, 100);
      await db.courseGrade.upsert({
        where: { studentId_courseId_term_assessment: { studentId: enrollment.studentId, courseId: enrollment.courseId, term: 'Fall 2026', assessment: 'Midterm' } },
        update: { marks, totalMarks: 100, letterGrade: String(grade), gradePoints: Number(gradePoints), recordedById: teacherUser.id },
        create: { studentId: enrollment.studentId, courseId: enrollment.courseId, term: 'Fall 2026', assessment: 'Midterm', marks, totalMarks: 100, letterGrade: String(grade), gradePoints: Number(gradePoints), recordedById: teacherUser.id },
      });
    }
  }
  for (const slot of [
    { courseId: courses.CS101, dayOfWeek: 1, startTime: '09:00', endTime: '10:30', room: 'Science 204' },
    { courseId: courses.CS201, dayOfWeek: 3, startTime: '11:00', endTime: '12:30', room: 'Science 210' },
    { courseId: courses.CS301, dayOfWeek: 5, startTime: '13:00', endTime: '14:30', room: 'Tech 105' },
  ]) {
    const existing = await db.timetableEntry.findFirst({ where: { courseId: slot.courseId, dayOfWeek: slot.dayOfWeek, startTime: slot.startTime } });
    if (existing) await db.timetableEntry.update({ where: { id: existing.id }, data: slot });
    else await db.timetableEntry.create({ data: slot });
  }

  const parentHash = await bcrypt.hash('parent123', 12);
  const parentUser = await db.user.upsert({ where: { email: 'parent@techrive.com' }, update: { passwordHash: parentHash, role: 'Parent', systemRole: 'Parent Portal' }, create: { fullName: 'Imran Raza', username: 'parent', email: 'parent@techrive.com', passwordHash: parentHash, role: 'Parent', systemRole: 'Parent Portal' } });
  const parent = (await db.parent.findFirst({ where: { email: 'parent@techrive.com' } })) ?? await db.parent.create({ data: { userId: parentUser.id, fullName: 'Imran Raza', email: 'parent@techrive.com', phone: '+92 300 1234567', relationship: 'Father', status: 'Active' } });
  await db.parent.update({ where: { id: parent.id }, data: { userId: parentUser.id } });
  for (const student of seededStudents.slice(0, 2)) await db.parentStudentLink.upsert({ where: { parentId_studentId: { parentId: parent.id, studentId: student.id } }, update: {}, create: { parentId: parent.id, studentId: student.id } });

  for (const session of [{ name: 'Fall 2026', type: 'Semester' as const, startDate: new Date('2026-08-01'), endDate: new Date('2026-12-20'), status: 'Active' as const, description: 'Current academic session' }, { name: 'Spring 2026', type: 'Semester' as const, startDate: new Date('2026-01-15'), endDate: new Date('2026-05-30'), status: 'Completed' as const, description: 'Completed academic session' }]) {
    const existing = await db.session.findFirst({ where: { name: session.name } });
    if (existing) await db.session.update({ where: { id: existing.id }, data: session });
    else await db.session.create({ data: session });
  }
  for (let index = 0; index < 18; index++) {
    const year = 2017 + Math.floor(index / 2);
    const term = index % 2 === 0 ? 'Fall' : 'Spring';
    const startDate = new Date(`${year}-${term === 'Fall' ? '08' : '01'}-15`);
    const session = {
      name: `${term} ${year} Archive`,
      type: 'Semester' as const,
      startDate,
      endDate: new Date(year, term === 'Fall' ? 11 : 4, term === 'Fall' ? 20 : 30),
      status: 'Completed' as const,
      description: 'Historical academic session for records and reporting.',
    };
    const existing = await db.session.findFirst({ where: { name: session.name } });
    if (existing) await db.session.update({ where: { id: existing.id }, data: session });
    else await db.session.create({ data: session });
  }

  const removedUnlinked = { departments: [] as string[], programs: [] as string[] };
  const linkedCandidates = { departments: [] as string[], programs: [] as string[] };
  for (const name of ['BCS', 'CS']) {
    const records = await db.department.findMany({
      where: { name },
      include: { _count: { select: { programs: true, courses: true, curricula: true, students: true, teachers: true } } },
    });
    for (const record of records) {
      const links = record._count;
      if (Object.values(links).every((count) => count === 0)) {
        await db.department.delete({ where: { id: record.id } });
        removedUnlinked.departments.push(name);
      } else linkedCandidates.departments.push(`${name}: ${JSON.stringify(links)}`);
    }
  }
  for (const name of [
    'Bachelor of Business Administration',
    'BS Electrical Engineering',
    'BS Software Engineering',
    'MS Computer Science',
    'BSE',
  ]) {
    const records = await db.program.findMany({
      where: { name },
      include: { _count: { select: { courses: true, students: true, curricula: true } } },
    });
    for (const record of records) {
      const links = record._count;
      if (Object.values(links).every((count) => count === 0)) {
        await db.program.delete({ where: { id: record.id } });
        removedUnlinked.programs.push(name);
      } else linkedCandidates.programs.push(`${name}: ${JSON.stringify(links)}`);
    }
  }
  console.log('Confirmed unlinked test records removed:', JSON.stringify(removedUnlinked));
  console.log('Linked test candidates preserved:', JSON.stringify(linkedCandidates));
  console.log('Demo credentials:');
  console.log('Admin: admin@techrive.com / Admin@123');
  console.log('Teacher: teacher@techrive.com / teacher123');
  console.log('Student: student@techrive.com / student123');
  console.log('Parent: parent@techrive.com / parent123');
}
main()
  .catch((error) => {
    console.error('Academic seed failed:', error);
    process.exitCode = 1;
  })
  .finally(() => db.$disconnect());
