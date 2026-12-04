import 'package:equatable/equatable.dart';

class AuthUser extends Equatable {
  const AuthUser({
    required this.id,
    required this.fullName,
    required this.username,
    required this.email,
    required this.role,
    this.avatarInitial,
    this.systemRole,
    this.photoUrl,
    this.twoFactorEnabled = false,
  });

  final String id;
  final String fullName;
  final String username;
  final String email;
  final String role;
  final String? avatarInitial;
  final String? systemRole;
  final String? photoUrl;
  final bool twoFactorEnabled;

  String get initial =>
      avatarInitial ?? (fullName.isNotEmpty ? fullName[0].toUpperCase() : 'A');

  AuthUser copyWith({
    String? fullName,
    String? username,
    String? email,
    String? role,
    String? systemRole,
    String? photoUrl,
    bool? twoFactorEnabled,
  }) {
    return AuthUser(
      id: id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      email: email ?? this.email,
      role: role ?? this.role,
      avatarInitial: avatarInitial,
      systemRole: systemRole ?? this.systemRole,
      photoUrl: photoUrl ?? this.photoUrl,
      twoFactorEnabled: twoFactorEnabled ?? this.twoFactorEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'username': username,
        'email': email,
        'role': role,
        'systemRole': systemRole,
        'photoUrl': photoUrl,
        'twoFactorEnabled': twoFactorEnabled,
      };

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: '${json['id'] ?? ''}',
        fullName: '${json['fullName'] ?? ''}',
        username: '${json['username'] ?? ''}',
        email: '${json['email'] ?? ''}',
        role: '${json['role'] ?? 'Admin'}',
        systemRole: json['systemRole'] as String?,
        photoUrl: json['photoUrl'] as String?,
        twoFactorEnabled: json['twoFactorEnabled'] as bool? ?? false,
      );

  @override
  List<Object?> get props => [
        id,
        fullName,
        username,
        email,
        role,
        systemRole,
        photoUrl,
        twoFactorEnabled
      ];
}

class AppSettings extends Equatable {
  const AppSettings({
    this.themePreference = 'light',
    this.language = 'English',
    this.emailNotifications = true,
    this.pushNotifications = true,
    this.twoFactorEnabled = false,
  });

  final String themePreference; // light | dark
  final String language;
  final bool emailNotifications;
  final bool pushNotifications;
  final bool twoFactorEnabled;

  Map<String, dynamic> toJson() => {
        'themePreference': themePreference,
        'language': language,
        'emailNotifications': emailNotifications,
        'pushNotifications': pushNotifications,
        'twoFactorEnabled': twoFactorEnabled,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        themePreference: '${json['themePreference'] ?? 'light'}',
        language: '${json['language'] ?? 'English'}',
        emailNotifications: json['emailNotifications'] as bool? ?? true,
        pushNotifications: json['pushNotifications'] as bool? ?? true,
        twoFactorEnabled: json['twoFactorEnabled'] as bool? ?? false,
      );

  AppSettings copyWith({
    String? themePreference,
    String? language,
    bool? emailNotifications,
    bool? pushNotifications,
    bool? twoFactorEnabled,
  }) {
    return AppSettings(
      themePreference: themePreference ?? this.themePreference,
      language: language ?? this.language,
      emailNotifications: emailNotifications ?? this.emailNotifications,
      pushNotifications: pushNotifications ?? this.pushNotifications,
      twoFactorEnabled: twoFactorEnabled ?? this.twoFactorEnabled,
    );
  }

  @override
  List<Object?> get props => [
        themePreference,
        language,
        emailNotifications,
        pushNotifications,
        twoFactorEnabled,
      ];
}

class Department extends Equatable {
  const Department({
    required this.id,
    required this.name,
    required this.institutionType,
    required this.description,
    required this.university,
    required this.campus,
  });

  final String id;
  final String name;
  final String institutionType;
  final String description;
  final String university;
  final String campus;

  @override
  List<Object?> get props =>
      [id, name, institutionType, description, university, campus];
}

class ProgramRecord extends Equatable {
  const ProgramRecord({
    required this.id,
    required this.name,
    required this.departmentId,
    required this.department,
  });

  final String id;
  final String name;
  final String departmentId;
  final String department;

  @override
  List<Object?> get props => [id, name, departmentId, department];
}

class Course extends Equatable {
  const Course({
    required this.id,
    required this.code,
    required this.title,
    required this.department,
    required this.semester,
    required this.credits,
    required this.category,
    required this.status,
    this.program = '',
    this.enrolledCount = 0,
    this.instructor = '',
    this.enrolledStudentIds = const [],
  });

  final String id;
  final String code;
  final String title;
  final String department;
  final String semester;
  final int credits;
  final String category;
  final String status;
  final String program;
  final int enrolledCount;
  final String instructor;
  final List<String> enrolledStudentIds;

  @override
  List<Object?> get props => [
        id,
        code,
        title,
        department,
        semester,
        credits,
        category,
        status,
        enrolledCount
      ];
}

class Curriculum extends Equatable {
  const Curriculum({
    required this.id,
    required this.code,
    required this.title,
    required this.department,
    required this.program,
    required this.academicYear,
    required this.assignedSemester,
    required this.totalSemesters,
    required this.totalCredits,
    required this.version,
    required this.status,
    this.major = 'None',
    this.minor = 'None',
    this.assignedCourseIds = const {},
  });

  final String id;
  final String code;
  final String title;
  final String department;
  final String program;
  final String academicYear;
  final String assignedSemester;
  final int totalSemesters;
  final int totalCredits;
  final String version;
  final String status;
  final String major;
  final String minor;

  /// semesterIndex (1-based) -> course ids
  final Map<int, List<String>> assignedCourseIds;

  Curriculum copyWith({
    Map<int, List<String>>? assignedCourseIds,
    int? totalCredits,
    String? status,
    String? version,
  }) {
    return Curriculum(
      id: id,
      code: code,
      title: title,
      department: department,
      program: program,
      academicYear: academicYear,
      assignedSemester: assignedSemester,
      totalSemesters: totalSemesters,
      totalCredits: totalCredits ?? this.totalCredits,
      version: version ?? this.version,
      status: status ?? this.status,
      major: major,
      minor: minor,
      assignedCourseIds: assignedCourseIds ?? this.assignedCourseIds,
    );
  }

  @override
  List<Object?> get props => [
        id,
        code,
        title,
        department,
        program,
        academicYear,
        assignedSemester,
        totalSemesters,
        totalCredits,
        version,
        status,
      ];
}

class CurriculumVersion extends Equatable {
  const CurriculumVersion({
    required this.id,
    required this.version,
    required this.changeLog,
    required this.effectiveDate,
    required this.createdBy,
    required this.status,
    this.curriculumId = '',
  });

  final String id;
  final String version;
  final String changeLog;
  final String effectiveDate;
  final String createdBy;
  final String status;
  final String curriculumId;

  CurriculumVersion copyWith({String? status}) => CurriculumVersion(
        id: id,
        version: version,
        changeLog: changeLog,
        effectiveDate: effectiveDate,
        createdBy: createdBy,
        status: status ?? this.status,
        curriculumId: curriculumId,
      );

  @override
  List<Object?> get props =>
      [id, version, changeLog, effectiveDate, createdBy, status, curriculumId];
}

class CourseDependency extends Equatable {
  const CourseDependency({
    required this.id,
    required this.targetCourseId,
    required this.relatedCourseId,
    required this.minimumGrade,
    this.isCorequisite = false,
  });

  final String id;
  final String targetCourseId;
  final String relatedCourseId;
  final String minimumGrade;
  final bool isCorequisite;

  @override
  List<Object?> get props =>
      [id, targetCourseId, relatedCourseId, minimumGrade, isCorequisite];
}

class LmsMaterial extends Equatable {
  const LmsMaterial({
    required this.id,
    required this.title,
    required this.type,
    required this.course,
    required this.fileSize,
    required this.uploadedBy,
    this.fileUrl = '',
  });

  final String id;
  final String title;
  final String type;
  final String course;
  final String fileSize;
  final String uploadedBy;
  final String fileUrl;

  @override
  List<Object?> get props =>
      [id, title, type, course, fileSize, uploadedBy, fileUrl];
}

class Assignment extends Equatable {
  const Assignment({
    required this.id,
    required this.title,
    required this.description,
    required this.course,
    required this.deadline,
    required this.maxPoints,
    required this.submissions,
    required this.status,
    this.visibility = 'Published',
    this.attachmentUrl,
    this.score,
    this.feedback,
    this.submissionUrl,
  });

  final String id;
  final String title;
  final String description;
  final String course;
  final DateTime deadline;
  final int maxPoints;
  final int submissions;
  final String status;
  final String visibility;
  final String? attachmentUrl;
  final int? score;
  final String? feedback;
  final String? submissionUrl;

  @override
  List<Object?> get props => [
        id,
        title,
        course,
        deadline,
        maxPoints,
        submissions,
        status,
        attachmentUrl,
        score,
        feedback,
        submissionUrl,
      ];
}

class Submission extends Equatable {
  const Submission({
    required this.id,
    required this.assignmentId,
    required this.studentName,
    required this.studentId,
    required this.submittedAt,
    required this.status,
    this.grade,
    this.feedback,
    this.course = '',
    this.maxPoints = 100,
    this.assignmentRefId = '',
    this.submissionUrl,
  });

  final String id;
  final String assignmentId;
  final String studentName;
  final String studentId;
  final DateTime submittedAt;
  final String status;
  final int? grade;
  final String? feedback;
  final String course;
  final int maxPoints;
  final String assignmentRefId;
  final String? submissionUrl;

  Submission copyWith({String? status, int? grade, String? feedback}) =>
      Submission(
        id: id,
        assignmentId: assignmentId,
        studentName: studentName,
        studentId: studentId,
        submittedAt: submittedAt,
        status: status ?? this.status,
        grade: grade ?? this.grade,
        feedback: feedback ?? this.feedback,
        course: course,
        maxPoints: maxPoints,
        assignmentRefId: assignmentRefId,
        submissionUrl: submissionUrl,
      );

  @override
  List<Object?> get props => [
        id,
        assignmentId,
        assignmentRefId,
        studentName,
        studentId,
        status,
        grade,
        feedback,
        submissionUrl,
      ];
}

class CourseEnrollment extends Equatable {
  const CourseEnrollment({
    required this.id,
    required this.studentName,
    required this.rollNo,
    required this.course,
    required this.semester,
    required this.enrollmentDate,
    required this.status,
    this.studentId = '',
    this.courseId = '',
    this.program = '',
    this.credits = 0,
    this.instructor = '',
    this.courseTitle = '',
  });

  final String id;
  final String studentName;
  final String rollNo;
  final String course;
  final String semester;
  final String enrollmentDate;
  final String status;
  final String studentId;
  final String courseId;
  final String program;
  final int credits;
  final String instructor;
  final String courseTitle;

  factory CourseEnrollment.fromJson(Map<String, dynamic> json) {
    final student = json['student'] is Map ? json['student'] as Map : const {};
    final courseRecord =
        json['course'] is Map ? json['course'] as Map : const {};
    final programRecord =
        student['program'] is Map ? student['program'] as Map : const {};
    return CourseEnrollment(
      id: '${json['id']}',
      studentName:
          '${json['studentName'] ?? student['fullName'] ?? json['name'] ?? ''}',
      rollNo: '${json['rollNo'] ?? student['rollNo'] ?? json['code'] ?? ''}',
      course:
          '${courseRecord['code'] ?? json['courseCode'] ?? json['course'] ?? ''}',
      semester: '${json['semester'] ?? json['term'] ?? ''}',
      enrollmentDate: '${json['enrollmentDate'] ?? ''}'.split('T').first,
      status: '${json['status'] ?? ''}',
      studentId: '${json['studentId'] ?? student['id'] ?? ''}',
      courseId: '${json['courseId'] ?? courseRecord['id'] ?? ''}',
      program: '${json['program'] ?? programRecord['name'] ?? ''}',
      credits: json['credits'] as int? ?? courseRecord['credits'] as int? ?? 0,
      instructor: '${json['instructor'] ?? ''}',
      courseTitle: '${json['courseTitle'] ?? courseRecord['title'] ?? ''}',
    );
  }

  @override
  List<Object?> get props =>
      [id, studentName, rollNo, course, semester, enrollmentDate, status];
}

class StudentRecord extends Equatable {
  const StudentRecord({
    required this.id,
    required this.fullName,
    required this.rollNo,
    required this.email,
    required this.program,
    required this.department,
    required this.semester,
    required this.enrollmentDate,
    required this.status,
    this.curriculum = '',
  });

  final String id;
  final String fullName;
  final String rollNo;
  final String email;
  final String program;
  final String department;
  final String semester;
  final String enrollmentDate;
  final String status;
  final String curriculum;

  factory StudentRecord.fromJson(Map<String, dynamic> json) => StudentRecord(
        id: '${json['id']}',
        fullName: '${json['fullName'] ?? json['name'] ?? ''}',
        rollNo: '${json['rollNo'] ?? json['code'] ?? ''}',
        email: '${json['email'] ?? ''}',
        program: json['program'] is Map
            ? '${json['program']['name'] ?? ''}'
            : '${json['program'] ?? ''}',
        department: json['department'] is Map
            ? '${json['department']['name'] ?? ''}'
            : '${json['department'] ?? ''}',
        semester: '${json['semester'] ?? json['term'] ?? ''}',
        enrollmentDate: '${json['enrollmentDate'] ?? ''}'.split('T').first,
        status: '${json['status'] ?? ''}',
        curriculum: '${json['curriculum'] ?? ''}',
      );

  @override
  List<Object?> get props =>
      [id, fullName, rollNo, email, program, department, semester, status];
}

class FacultyRecord extends Equatable {
  const FacultyRecord({
    required this.id,
    required this.fullName,
    required this.employeeId,
    required this.email,
    required this.department,
    required this.designation,
    required this.status,
    this.assignedCourses = const [],
    this.joiningDate = '',
  });

  final String id;
  final String fullName;
  final String employeeId;
  final String email;
  final String department;
  final String designation;
  final String status;
  final List<String> assignedCourses;
  final String joiningDate;

  factory FacultyRecord.fromJson(Map<String, dynamic> json) => FacultyRecord(
        id: '${json['id']}',
        fullName: '${json['fullName'] ?? json['name'] ?? ''}',
        employeeId: '${json['employeeId'] ?? json['code'] ?? ''}',
        email: '${json['email'] ?? ''}',
        department: '${json['department'] ?? json['program'] ?? ''}',
        designation: '${json['designation'] ?? ''}',
        status: '${json['status'] ?? ''}',
        assignedCourses:
            (json['assignedCourses'] as List?)?.map((e) => '$e').toList() ??
                const [],
        joiningDate: '${json['joiningDate'] ?? ''}'.split('T').first,
      );

  @override
  List<Object?> get props =>
      [id, fullName, employeeId, department, designation, status];
}

class ParentRecord extends Equatable {
  const ParentRecord({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.status,
    this.linkedStudents = const [],
    this.relationship = 'Guardian',
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String status;
  final List<String> linkedStudents;
  final String relationship;

  factory ParentRecord.fromJson(Map<String, dynamic> json) => ParentRecord(
        id: '${json['id']}',
        fullName: '${json['fullName'] ?? json['name'] ?? ''}',
        email: '${json['email'] ?? ''}',
        phone: '${json['phone'] ?? ''}',
        status: '${json['status'] ?? ''}',
        linkedStudents:
            (json['linkedStudents'] as List?)?.map((e) => '$e').toList() ??
                const [],
        relationship: '${json['relationship'] ?? 'Guardian'}',
      );

  @override
  List<Object?> get props => [id, fullName, email, phone, status];
}

class ReportTable extends Equatable {
  const ReportTable({
    required this.title,
    required this.columns,
    required this.rows,
  });

  final String title;
  final List<String> columns;
  final List<List<String>> rows;

  factory ReportTable.fromJson(Map<String, dynamic> json) => ReportTable(
        title: '${json['title'] ?? ''}',
        columns:
            (json['columns'] as List?)?.map((e) => '$e').toList() ?? const [],
        rows: (json['rows'] as List?)
                ?.map((row) => (row as List).map((cell) => '$cell').toList())
                .toList() ??
            const [],
      );

  @override
  List<Object?> get props => [title, columns, rows];
}

class AcademicSession extends Equatable {
  const AcademicSession({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.campus,
    this.type = 'Semester',
    this.description = '',
  });

  final String id;
  final String name;
  final String startDate;
  final String endDate;
  final String status;
  final String campus;
  final String type;
  final String description;

  AcademicSession copyWith({
    String? name,
    String? startDate,
    String? endDate,
    String? status,
    String? campus,
    String? type,
    String? description,
  }) =>
      AcademicSession(
        id: id,
        name: name ?? this.name,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
        status: status ?? this.status,
        campus: campus ?? this.campus,
        type: type ?? this.type,
        description: description ?? this.description,
      );

  @override
  List<Object?> get props =>
      [id, name, startDate, endDate, status, campus, type, description];
}
