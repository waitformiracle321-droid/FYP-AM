import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/models/models.dart';
import '../../../core/network/api_client.dart';

class TeacherStudentRosterEntry {
  const TeacherStudentRosterEntry(
      {required this.student, required this.courses});

  final StudentRecord student;
  final String courses;
}

class PortalRepository {
  PortalRepository(this._api);
  final ApiClient _api;

  List<Map<String, dynamic>> _list(dynamic data) =>
      data is Map && data['data'] is List
          ? (data['data'] as List)
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
          : data is List
              ? data
                  .whereType<Map>()
                  .map((item) => Map<String, dynamic>.from(item))
                  .toList()
              : const [];

  String _nested(dynamic value, [String key = 'name']) {
    if (value is Map) {
      return '${value[key] ?? value['title'] ?? value['code'] ?? ''}';
    }
    return '${value ?? ''}';
  }

  String _instructor(Map<String, dynamic> json) {
    final course = json['course'] is Map
        ? Map<String, dynamic>.from(json['course'] as Map)
        : json;
    final assignments = course['teacherAssignments'];
    if (assignments is List &&
        assignments.isNotEmpty &&
        assignments.first is Map) {
      return _nested((assignments.first as Map)['teacher'], 'fullName');
    }
    return '${course['instructor'] ?? ''}';
  }

  Course _course(Map<String, dynamic> json) => Course(
        id: '${json['id']}',
        code: '${json['code']}',
        title: '${json['title']}',
        department: _nested(json['department']),
        semester: '${json['semester'] ?? ''}',
        credits: json['credits'] as int? ?? 0,
        category: '${json['category'] ?? 'Core'}',
        status: '${json['status'] ?? 'Active'}',
        enrolledCount: json['enrollments'] is List
            ? (json['enrollments'] as List)
                .where((item) => item is Map && item['status'] == 'Enrolled')
                .length
            : 0,
        instructor: _instructor(json),
        enrolledStudentIds: json['enrollments'] is List
            ? [
                for (final enrollment in json['enrollments'] as List)
                  if (enrollment is Map && enrollment['status'] == 'Enrolled')
                    '${enrollment['studentId'] ?? (enrollment['student'] is Map ? enrollment['student']['id'] : '')}',
              ].where((id) => id.isNotEmpty).toList()
            : const [],
      );

  Assignment _assignment(Map<String, dynamic> json) => Assignment(
        id: '${json['id']}',
        title: '${json['title']}',
        description: '${json['description'] ?? ''}',
        course: json['course'] is Map
            ? '${json['course']['code']}'
            : '${json['course'] ?? ''}',
        deadline:
            DateTime.tryParse('${json['dueDate'] ?? json['deadline'] ?? ''}') ??
                DateTime.now(),
        maxPoints: json['totalMarks'] as int? ?? 0,
        submissions: json['submissions'] is List
            ? (json['submissions'] as List).length
            : 0,
        status:
            '${json['submissionStatus'] ?? json['visibilityStatus'] ?? json['status'] ?? 'Published'}',
        visibility:
            '${json['visibilityStatus'] ?? json['visibility'] ?? 'Published'}',
        attachmentUrl: json['attachmentUrl'] as String?,
        score: json['score'] as int?,
        feedback: json['feedback'] as String?,
        submissionUrl: json['submissionUrl'] as String?,
      );

  Submission _submission(Map<String, dynamic> json) {
    final assignment = json['assignment'] is Map
        ? Map<String, dynamic>.from(json['assignment'] as Map)
        : null;
    return Submission(
      id: '${json['id']}',
      assignmentId: assignment != null
          ? '${assignment['title']}'
          : '${json['assignmentId'] ?? json['title'] ?? ''}',
      studentName: json['student'] is Map
          ? '${json['student']['fullName']}'
          : '${json['studentName'] ?? ''}',
      studentId:
          '${json['studentId'] ?? (json['student'] is Map ? json['student']['id'] : '')}',
      submittedAt: DateTime.tryParse('${json['submittedAt'] ?? ''}') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      status: '${json['status'] ?? json['submissionStatus'] ?? ''}',
      grade: json['score'] as int?,
      feedback: json['feedback'] as String?,
      course: assignment != null
          ? (assignment['course'] is Map
              ? '${assignment['course']['code']}'
              : '${assignment['course'] ?? ''}')
          : _nested(json['course'], 'code'),
      maxPoints: assignment?['totalMarks'] as int? ??
          json['totalMarks'] as int? ??
          100,
      assignmentRefId: assignment != null
          ? '${assignment['id']}'
          : '${json['assignmentId'] ?? ''}',
      submissionUrl: json['submissionUrl'] as String?,
    );
  }

  Future<List<Course>> teacherCourses() async {
    final response = await _api.get('/me/teacher/courses');
    return _list(response.data).map(_course).toList();
  }

  Future<List<Map<String, dynamic>>> teacherTimetable() async =>
      _list((await _api.get('/me/teacher/timetable')).data);

  Future<List<Assignment>> teacherAssignments() async {
    final response = await _api.get('/me/teacher/assignments');
    return _list(response.data).map(_assignment).toList();
  }

  Map<String, dynamic> _assignmentPayload({
    required String title,
    required String description,
    required String course,
    required DateTime dueDate,
    required int totalMarks,
    required String visibility,
    String? attachmentUrl,
  }) =>
      {
        'title': title,
        'description': description,
        'course': course,
        'dueDate': dueDate.toIso8601String(),
        'totalMarks': totalMarks,
        'visibilityStatus': visibility,
        if (attachmentUrl != null && attachmentUrl.isNotEmpty)
          'attachmentUrl': attachmentUrl,
      };

  Future<void> createTeacherAssignment({
    required String title,
    required String description,
    required String course,
    required DateTime dueDate,
    required int totalMarks,
    required String visibility,
    String? attachmentUrl,
  }) async {
    await _api.post('/me/teacher/assignments',
        data: _assignmentPayload(
          title: title,
          description: description,
          course: course,
          dueDate: dueDate,
          totalMarks: totalMarks,
          visibility: visibility,
          attachmentUrl: attachmentUrl,
        ));
  }

  Future<void> updateTeacherAssignment({
    required String id,
    required String title,
    required String description,
    required String course,
    required DateTime dueDate,
    required int totalMarks,
    required String visibility,
    String? attachmentUrl,
  }) async {
    await _api.patch('/me/teacher/assignments/$id',
        data: _assignmentPayload(
          title: title,
          description: description,
          course: course,
          dueDate: dueDate,
          totalMarks: totalMarks,
          visibility: visibility,
          attachmentUrl: attachmentUrl,
        ));
  }

  Future<void> deleteTeacherAssignment(String id) async {
    await _api.delete('/me/teacher/assignments/$id');
  }

  Future<List<Submission>> teacherSubmissions() async {
    final response = await _api.get('/me/teacher/submissions');
    return _list(response.data).map(_submission).toList();
  }

  Future<void> gradeSubmission(String id, int score, String feedback) async {
    await _api.patch('/me/teacher/submissions/$id/grade',
        data: {'score': score, 'feedback': feedback});
  }

  Future<List<StudentRecord>> teacherStudents(String courseId) async {
    final response = await _api.get('/me/teacher/courses/$courseId/students');
    return _list(response.data).map(StudentRecord.fromJson).toList();
  }

  Future<List<TeacherStudentRosterEntry>> teacherAllStudents() async {
    final courses = await teacherCourses();
    final rosters = await Future.wait([
      for (final course in courses)
        teacherStudents(course.id)
            .then((students) => (course: course, students: students)),
    ]);
    final students = <String, StudentRecord>{};
    final courseCodes = <String, Set<String>>{};
    for (final roster in rosters) {
      for (final student in roster.students) {
        students[student.id] = student;
        courseCodes
            .putIfAbsent(student.id, () => <String>{})
            .add(roster.course.code);
      }
    }
    return [
      for (final student in students.values)
        TeacherStudentRosterEntry(
          student: student,
          courses: (courseCodes[student.id] ?? const <String>{}).join(', '),
        ),
    ];
  }

  Future<Map<String, dynamic>> updateTeacherProfile({
    required String fullName,
    required String username,
    required String email,
  }) async {
    final response = await _api.put('/users/profile', data: {
      'fullName': fullName,
      'username': username,
      'email': email,
    });
    return ApiClient.decode(response.data);
  }

  Future<Map<String, dynamic>> studentProfile() async {
    final response = await _api.get('/me/student/profile');
    return ApiClient.decode(response.data);
  }

  Future<Map<String, dynamic>> updateStudentProfile({
    required String fullName,
    required String username,
    required String email,
  }) async {
    final response = await _api.patch('/me/student/profile', data: {
      'fullName': fullName,
      'username': username,
      'email': email,
    });
    return ApiClient.decode(response.data);
  }

  Future<List<CourseEnrollment>> studentEnrollments() async {
    final response = await _api.get('/me/student/enrollments');
    return _list(response.data).map((json) {
      final course = json['course'] is Map
          ? Map<String, dynamic>.from(json['course'] as Map)
          : <String, dynamic>{};
      return CourseEnrollment.fromJson({
        ...json,
        'course': course['code'] ?? json['course'],
        'courseTitle': course['title'] ?? '',
        'credits': course['credits'] ?? 0,
        'instructor': _instructor(json),
        'studentName': json['student'] is Map
            ? json['student']['fullName']
            : json['studentName'],
        'rollNo':
            json['student'] is Map ? json['student']['rollNo'] : json['rollNo'],
      });
    }).toList();
  }

  Future<List<Assignment>> studentAssignments() async {
    final response = await _api.get('/me/student/assignments');
    return _list(response.data).map(_assignment).toList();
  }

  Future<List<Submission>> studentSubmissions() async {
    final response = await _api.get('/me/student/submissions');
    return _list(response.data).map(_submission).toList();
  }

  Future<Map<String, dynamic>> studentDashboard() async =>
      ApiClient.decode((await _api.get('/me/student/dashboard')).data);

  Future<List<Map<String, dynamic>>> studentAttendance() async =>
      _list((await _api.get('/me/student/attendance')).data);

  Future<List<Map<String, dynamic>>> studentTimetable() async =>
      _list((await _api.get('/me/student/timetable')).data);

  Future<List<Map<String, dynamic>>> studentRegistrationCatalog() async =>
      _list((await _api.get('/me/student/registration')).data);

  Future<void> registerStudentCourse(String courseId) async {
    await _api.post('/me/student/registration', data: {'courseId': courseId});
  }

  Future<void> dropStudentCourse(String courseId) async {
    await _api.delete('/me/student/registration/$courseId');
  }

  Future<List<Map<String, dynamic>>> studentMaterials() async =>
      _list((await _api.get('/me/student/materials')).data);

  Future<void> submitStudentAssignment({
    required String assignmentId,
    required String note,
    required String url,
    PlatformFile? file,
  }) async {
    if (file != null) {
      final bytes = file.bytes;
      if (bytes == null) {
        throw StateError('The selected file could not be read.');
      }
      await _api.post('/me/student/assignments/$assignmentId/submit',
          data: FormData.fromMap({
            'studentNote': note,
            'submissionUrl': url,
            'file': MultipartFile.fromBytes(bytes, filename: file.name),
          }));
    } else {
      await _api.post('/me/student/assignments/$assignmentId/submit', data: {
        'studentNote': note,
        'submissionUrl': url,
      });
    }
  }

  Future<Map<String, dynamic>> studentTranscript() async =>
      ApiClient.decode((await _api.get('/me/student/grades')).data);

  Future<List<Map<String, dynamic>>> teacherAttendance(
          String courseId, String date) async =>
      _list((await _api.get('/me/teacher/courses/$courseId/attendance',
              query: {'date': date}))
          .data);

  Future<void> saveTeacherAttendance(
      {required String courseId,
      required String date,
      required List<Map<String, String>> entries}) async {
    await _api.put('/me/teacher/courses/$courseId/attendance',
        data: {'date': date, 'entries': entries});
  }

  Future<List<Map<String, dynamic>>> teacherCourseGrades(
          String courseId) async =>
      _list((await _api.get('/me/teacher/courses/$courseId/grades')).data);

  Future<void> saveTeacherCourseGrade(
      {required String courseId,
      required String studentId,
      required String term,
      required String assessment,
      required int marks,
      required int totalMarks}) async {
    await _api.put('/me/teacher/courses/$courseId/grades', data: {
      'studentId': studentId,
      'term': term,
      'assessment': assessment,
      'marks': marks,
      'totalMarks': totalMarks,
    });
  }

  Future<List<Map<String, dynamic>>> teacherMaterials() async =>
      _list((await _api.get('/me/teacher/materials')).data);

  Future<void> uploadTeacherMaterial(
      {required String title,
      required String type,
      required String course,
      required PlatformFile file}) async {
    final bytes = file.bytes;
    if (bytes == null) throw StateError('The selected file could not be read.');
    final payload = FormData.fromMap({
      'title': title,
      'type': type,
      'course': course,
      'file': MultipartFile.fromBytes(bytes, filename: file.name),
    });
    await _api.post('/me/teacher/materials', data: payload);
  }

  Future<void> updateTeacherMaterial({
    required String id,
    required String title,
    required String type,
    required String course,
    PlatformFile? file,
  }) async {
    if (file == null) {
      await _api.patch('/me/teacher/materials/$id',
          data: {'title': title, 'type': type, 'course': course});
      return;
    }
    final bytes = file.bytes;
    if (bytes == null) throw StateError('The selected file could not be read.');
    await _api.patch(
      '/me/teacher/materials/$id',
      data: FormData.fromMap({
        'title': title,
        'type': type,
        'course': course,
        'file': MultipartFile.fromBytes(bytes, filename: file.name),
      }),
    );
  }

  Future<void> deleteTeacherMaterial(String id) async {
    await _api.delete('/me/teacher/materials/$id');
  }

  Future<Map<String, dynamic>> parentProfile() async {
    final response = await _api.get('/me/parent/profile');
    return ApiClient.decode(response.data);
  }

  Future<Map<String, dynamic>> updateParentProfile({
    required String fullName,
    required String email,
    required String phone,
  }) async {
    final response = await _api.patch('/me/parent/profile', data: {
      'fullName': fullName,
      'name': fullName,
      'email': email,
      'phone': phone,
    });
    return ApiClient.decode(response.data);
  }

  Future<List<StudentRecord>> parentChildren() async {
    final response = await _api.get('/me/parent/children');
    return _list(response.data).map(StudentRecord.fromJson).toList();
  }

  Future<Map<String, dynamic>> parentChildSummary(String studentId) async {
    final response = await _api.get('/me/parent/children/$studentId/summary');
    return ApiClient.decode(response.data);
  }

  Future<List<Submission>> parentChildGrades(String studentId) async {
    final response = await _api.get('/me/parent/children/$studentId/grades');
    return _list(response.data).map(_submission).toList();
  }

  Future<List<Map<String, dynamic>>> parentChildTimetable(
      String studentId) async {
    final response = await _api.get('/me/parent/children/$studentId/timetable');
    return _list(response.data);
  }

  Future<Map<String, dynamic>> parentChildResults(String studentId) async =>
      ApiClient.decode(
          (await _api.get('/me/parent/children/$studentId/results')).data);
}
