import 'package:uuid/uuid.dart';

import '../models/models.dart';

/// In-memory academic store used when the REST API is unreachable.
/// Mirrors the Node/Express/Prisma resource shapes used by TechRive.
class MockAcademicDb {
  MockAcademicDb() {
    _seed();
  }

  final _uuid = const Uuid();

  late AuthUser user;
  late AppSettings settings;
  late List<Department> departments;
  late List<Course> courses;
  late List<Curriculum> curricula;
  late List<CurriculumVersion> versions;
  late List<CourseDependency> dependencies;
  late List<LmsMaterial> materials;
  late List<Assignment> assignments;
  late List<Submission> submissions;
  late List<StudentRecord> studentEnrollments;
  late List<FacultyRecord> teacherEnrollments;
  late List<CourseEnrollment> generalEnrollments;
  late List<ParentRecord> parents;
  late List<AcademicSession> sessions;

  static const demoEmail = 'admin@techrive.com';
  static const demoPassword = 'Admin@123';

  void _seed() {
    user = const AuthUser(
      id: 'usr-1',
      fullName: 'System Administrator',
      username: 'sysadmin',
      email: demoEmail,
      role: 'Admin',
    );
    settings = const AppSettings();

    departments = [
      const Department(
        id: 'dep-1',
        name: 'Computer Science',
        institutionType: 'University',
        description: 'Computing, software engineering, and AI programs.',
        university: 'TechRive University',
        campus: 'Main Campus',
      ),
      const Department(
        id: 'dep-2',
        name: 'Electrical Engineering',
        institutionType: 'University',
        description: 'Power systems, electronics, and communications.',
        university: 'TechRive University',
        campus: 'North Campus',
      ),
      const Department(
        id: 'dep-3',
        name: 'Business Administration',
        institutionType: 'University',
        description: 'Management, finance, and entrepreneurship.',
        university: 'TechRive University',
        campus: 'Main Campus',
      ),
    ];

    courses = [
      const Course(
        id: 'crs-1',
        code: 'CS101',
        title: 'Introduction to Programming',
        department: 'Computer Science',
        semester: 'Fall 2026',
        credits: 3,
        category: 'Core',
        status: 'Active',
        program: 'BS Computer Science',
      ),
      const Course(
        id: 'crs-2',
        code: 'CS201',
        title: 'Data Structures',
        department: 'Computer Science',
        semester: 'Spring 2027',
        credits: 4,
        category: 'Core',
        status: 'Active',
        program: 'BS Computer Science',
      ),
      const Course(
        id: 'crs-3',
        code: 'CS301',
        title: 'Database Systems',
        department: 'Computer Science',
        semester: 'Fall 2026',
        credits: 3,
        category: 'Major',
        status: 'Active',
        program: 'BS Computer Science',
      ),
      const Course(
        id: 'crs-4',
        code: 'EE110',
        title: 'Circuit Analysis',
        department: 'Electrical Engineering',
        semester: 'Fall 2026',
        credits: 3,
        category: 'Core',
        status: 'Draft',
        program: 'BS Electrical Engineering',
      ),
      const Course(
        id: 'crs-5',
        code: 'MGT101',
        title: 'Principles of Management',
        department: 'Business Administration',
        semester: 'Fall 2026',
        credits: 3,
        category: 'Elective',
        status: 'Active',
        program: 'BBA',
      ),
    ];

    curricula = [
      Curriculum(
        id: 'cur-1',
        code: 'CS-BS-2026',
        title: 'BS Computer Science Curriculum',
        department: 'Computer Science',
        program: 'BS Computer Science',
        academicYear: '2026-2027',
        assignedSemester: 'Fall 2026',
        totalSemesters: 8,
        totalCredits: 10,
        version: 'v1.0',
        status: 'Active',
        assignedCourseIds: {
          1: ['crs-1'],
          2: ['crs-2'],
          3: ['crs-3'],
        },
      ),
    ];

    versions = [
      const CurriculumVersion(
        id: 'ver-1',
        version: 'v1.0',
        changeLog: 'Initial accredited curriculum for 2026 intake.',
        effectiveDate: '2026-09-01',
        createdBy: 'System Administrator',
        status: 'Active',
      ),
      const CurriculumVersion(
        id: 'ver-2',
        version: 'v0.9',
        changeLog: 'Draft before HEC mapping updates.',
        effectiveDate: '2026-06-15',
        createdBy: 'System Administrator',
        status: 'Archived',
      ),
    ];

    dependencies = [
      const CourseDependency(
        id: 'dep-c-1',
        targetCourseId: 'crs-2',
        relatedCourseId: 'crs-1',
        minimumGrade: 'C',
      ),
      const CourseDependency(
        id: 'dep-c-2',
        targetCourseId: 'crs-3',
        relatedCourseId: 'crs-2',
        minimumGrade: 'C+',
      ),
    ];

    materials = [
      const LmsMaterial(
        id: 'mat-1',
        title: 'Week 1 — Programming Fundamentals',
        type: 'Lecture Note',
        course: 'CS101',
        fileSize: '1.2 MB',
        uploadedBy: 'Dr. Ayesha Khan',
      ),
      const LmsMaterial(
        id: 'mat-2',
        title: 'Course Outline 2026',
        type: 'Syllabus',
        course: 'CS201',
        fileSize: '420 KB',
        uploadedBy: 'System Administrator',
      ),
    ];

    assignments = [
      Assignment(
        id: 'asg-1',
        title: 'Lab 1 — Variables and Control Flow',
        description: 'Complete the lab exercises in chapter 2.',
        course: 'CS101',
        deadline: DateTime(2026, 9, 20, 23, 59),
        maxPoints: 100,
        submissions: 2,
        status: 'Active',
      ),
      Assignment(
        id: 'asg-2',
        title: 'Project Proposal',
        description: 'Submit a one-page proposal.',
        course: 'CS301',
        deadline: DateTime(2026, 10, 5, 17, 0),
        maxPoints: 50,
        submissions: 1,
        status: 'Active',
      ),
    ];

    submissions = [
      Submission(
        id: 'sub-1',
        assignmentId: 'asg-1',
        studentName: 'Ali Raza',
        studentId: '24012',
        submittedAt: DateTime(2026, 9, 18, 14, 22),
        status: 'Submitted',
      ),
      Submission(
        id: 'sub-2',
        assignmentId: 'asg-1',
        studentName: 'Sara Malik',
        studentId: '24018',
        submittedAt: DateTime(2026, 9, 17, 9, 5),
        status: 'Graded',
        grade: 88,
        feedback: 'Solid work. Watch nested conditionals.',
      ),
      Submission(
        id: 'sub-3',
        assignmentId: 'asg-2',
        studentName: 'Hassan Iqbal',
        studentId: '23101',
        submittedAt: DateTime(2026, 9, 30, 21, 11),
        status: 'Submitted',
      ),
    ];

    studentEnrollments = const [
      StudentRecord(
        id: 'se-1',
        fullName: 'Ali Raza',
        rollNo: '24CS-012',
        email: 'ali.raza@student.techrive.edu',
        program: 'BS Computer Science',
        department: 'Computer Science',
        semester: 'Fall 2026',
        enrollmentDate: '2026-09-01',
        status: 'Active',
        curriculum: 'BSCS Curriculum 2026',
      ),
      StudentRecord(
        id: 'se-2',
        fullName: 'Sara Malik',
        rollNo: '24CS-018',
        email: 'sara.malik@student.techrive.edu',
        program: 'BS Computer Science',
        department: 'Computer Science',
        semester: 'Fall 2026',
        enrollmentDate: '2026-09-01',
        status: 'Active',
        curriculum: 'BSCS Curriculum 2026',
      ),
    ];

    teacherEnrollments = const [
      FacultyRecord(
        id: 'te-1',
        fullName: 'Dr. Ayesha Khan',
        employeeId: 'FAC-1102',
        email: 'ayesha.khan@techrive.edu',
        department: 'Computer Science',
        designation: 'Associate Professor',
        status: 'Active',
        assignedCourses: ['CS101', 'CS201'],
        joiningDate: '2018-08-15',
      ),
    ];

    generalEnrollments = const [
      CourseEnrollment(
        id: 'en-1',
        studentName: 'Ali Raza',
        rollNo: '24CS-012',
        course: 'CS101',
        semester: 'Fall 2026',
        enrollmentDate: '2026-09-02',
        status: 'Enrolled',
        program: 'BS Computer Science',
      ),
    ];

    parents = const [
      ParentRecord(
        id: 'pr-1',
        fullName: 'Imran Raza',
        email: 'imran.raza@gmail.com',
        phone: '+92 300 5551212',
        status: 'Active',
        linkedStudents: ['Ali Raza (24CS-012)'],
        relationship: 'Father',
      ),
    ];

    sessions = const [
      AcademicSession(
        id: 'ses-1',
        name: 'Fall 2026',
        startDate: '2026-09-01',
        endDate: '2027-01-15',
        status: 'Active',
        campus: 'Main Campus',
        type: 'Semester',
      ),
      AcademicSession(
        id: 'ses-2',
        name: 'Spring 2026',
        startDate: '2026-02-01',
        endDate: '2026-06-15',
        status: 'Closed',
        campus: 'Main Campus',
        type: 'Semester',
      ),
    ];
  }

  String nextId(String prefix) => '$prefix-${_uuid.v4().substring(0, 8)}';
}

final mockDb = MockAcademicDb();
