import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/models/models.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/mock_db.dart';

class AcademicRepository {
  AcademicRepository(this._api);
  final ApiClient _api;

  List<Map<String, dynamic>> _list(dynamic data) {
    if (data is List) {
      return data.cast<Map<String, dynamic>>();
    }
    if (data is Map && data['data'] is List) {
      return (data['data'] as List).cast<Map<String, dynamic>>();
    }
    return const [];
  }

  Map<int, List<String>> _assignedMap(dynamic raw) {
    if (raw is List) {
      final out = <int, List<String>>{};
      for (final item in raw.whereType<Map>()) {
        final semester = item['semesterNumber'] as int? ?? 0;
        final course =
            item['course'] is Map ? item['course']['id'] : item['courseId'];
        if (semester > 0 && course != null) {
          (out[semester] ??= []).add('$course');
        }
      }
      return out;
    }
    if (raw is! Map) return {};
    final out = <int, List<String>>{};
    raw.forEach((key, value) {
      final sem = int.tryParse('$key') ?? 0;
      if (sem == 0) return;
      out[sem] = (value as List).map((e) => '$e').toList();
    });
    return out;
  }

  String _displayName(dynamic value, {String fallback = ''}) {
    if (value is Map) {
      final code = value['code'];
      final title = value['title'];
      if (code != null && title != null) return '$code - $title';
      return '${value['name'] ?? value['fullName'] ?? value['title'] ?? value['code'] ?? fallback}';
    }
    if (value == null) return fallback;
    return '$value';
  }

  int _countValue(dynamic value) {
    if (value is List) return value.length;
    if (value is num) return value.toInt();
    return 0;
  }

  List<String> _courseCodes(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .map((item) => item is Map
            ? _displayName(item['course'],
                fallback: '${item['courseCode'] ?? ''}')
            : '$item')
        .where((code) => code.isNotEmpty)
        .toSet()
        .toList();
  }

  Future<List<Department>> departments() {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.get(ApiEndpoints.departments);
        return _list(res.data)
            .map((e) => Department(
                  id: '${e['id']}',
                  name: '${e['name']}',
                  institutionType: '${e['institutionType'] ?? 'University'}',
                  description: '${e['description'] ?? ''}',
                  university: '${e['university'] ?? ''}',
                  campus: '${e['campus'] ?? ''}',
                ))
            .toList();
      },
      mock: () async {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        return List.of(mockDb.departments);
      },
    );
  }

  Future<List<ProgramRecord>> programs() {
    return runRemoteOrMock(
      remote: () async {
        final response = await _api.get(ApiEndpoints.programs);
        return _list(response.data)
            .map((program) => ProgramRecord(
                  id: '${program['id'] ?? ''}',
                  name: '${program['name'] ?? ''}',
                  departmentId:
                      '${program['departmentId'] ?? program['department']?['id'] ?? ''}',
                  department: _displayName(program['department']),
                ))
            .toList();
      },
    );
  }

  Future<Department> createDepartment(Department d) {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.post(ApiEndpoints.departments, data: {
          'name': d.name,
          'institutionType': d.institutionType,
          'description': d.description,
        });
        final e = ApiClient.decode(res.data);
        return Department(
          id: '${e['id']}',
          name: '${e['name']}',
          institutionType: '${e['institutionType']}',
          description: '${e['description']}',
          university: '${e['university'] ?? ''}',
          campus: '${e['campus'] ?? ''}',
        );
      },
      mock: () async {
        final created = Department(
          id: mockDb.nextId('dep'),
          name: d.name,
          institutionType: d.institutionType,
          description: d.description,
          university: d.university,
          campus: d.campus,
        );
        mockDb.departments = [...mockDb.departments, created];
        return created;
      },
    );
  }

  Future<Department> updateDepartment(Department d) {
    return runRemoteOrMock(
      remote: () async {
        final response =
            await _api.put('${ApiEndpoints.departments}/${d.id}', data: {
          'name': d.name,
          'institutionType': d.institutionType,
          'description': d.description,
        });
        final e = ApiClient.decode(response.data);
        return Department(
            id: '${e['id']}',
            name: '${e['name']}',
            institutionType: '${e['institutionType']}',
            description: '${e['description'] ?? ''}',
            university: d.university,
            campus: d.campus);
      },
      mock: () async {
        mockDb.departments = mockDb.departments
            .map((item) => item.id == d.id ? d : item)
            .toList();
        return d;
      },
    );
  }

  Future<void> deleteDepartment(String id) async {
    await runRemoteOrMock(
      remote: () => _api.delete('${ApiEndpoints.departments}/$id'),
      mock: () {
        mockDb.departments =
            mockDb.departments.where((item) => item.id != id).toList();
      },
    );
  }

  Future<List<Course>> courses() {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.get(ApiEndpoints.courses);
        return _list(res.data)
            .map((e) => Course(
                  id: '${e['id']}',
                  code: '${e['code']}',
                  title: '${e['title']}',
                  department: _displayName(e['department'],
                      fallback: '${e['departmentName'] ?? ''}'),
                  semester: '${e['semester']}',
                  credits: e['credits'] as int? ?? 0,
                  category: '${e['category']}',
                  status: '${e['status']}',
                  program: _displayName(e['program'],
                      fallback: '${e['programName'] ?? ''}'),
                ))
            .toList();
      },
      mock: () async {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        return List.of(mockDb.courses);
      },
    );
  }

  Future<Course> createCourse(Course c) {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.post(ApiEndpoints.courses, data: {
          'code': c.code,
          'title': c.title,
          'department': c.department,
          'semester': c.semester,
          'credits': c.credits,
          'category': c.category,
          'status': c.status,
          'program': c.program,
        });
        final e = ApiClient.decode(res.data);
        return Course(
          id: '${e['id']}',
          code: '${e['code']}',
          title: '${e['title']}',
          department: _displayName(e['department'], fallback: c.department),
          semester: '${e['semester']}',
          credits: e['credits'] as int? ?? c.credits,
          category: '${e['category']}',
          status: '${e['status']}',
          program: _displayName(e['program'], fallback: c.program),
        );
      },
      mock: () async {
        final created = Course(
          id: mockDb.nextId('crs'),
          code: c.code,
          title: c.title,
          department: c.department,
          semester: c.semester,
          credits: c.credits,
          category: c.category,
          status: c.status,
          program: c.program,
        );
        mockDb.courses = [...mockDb.courses, created];
        return created;
      },
    );
  }

  Future<void> deleteCourse(String id) async {
    await runRemoteOrMock(
      remote: () => _api.delete('${ApiEndpoints.courses}/$id'),
      mock: () {
        mockDb.courses = mockDb.courses.where((c) => c.id != id).toList();
      },
    );
  }

  Future<Course> updateCourse(Course c) async {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.put('${ApiEndpoints.courses}/${c.id}', data: {
          'code': c.code,
          'title': c.title,
          'department': c.department,
          'semester': c.semester,
          'credits': c.credits,
          'category': c.category,
          'status': c.status,
          'program': c.program,
        });
        final e = ApiClient.decode(res.data);
        return Course(
            id: '${e['id']}',
            code: '${e['code']}',
            title: '${e['title']}',
            department: _displayName(e['department'], fallback: c.department),
            semester: '${e['semester'] ?? c.semester}',
            credits: e['credits'] as int? ?? c.credits,
            category: '${e['category'] ?? c.category}',
            status: '${e['status'] ?? c.status}',
            program: _displayName(e['program'], fallback: c.program));
      },
      mock: () async {
        mockDb.courses =
            mockDb.courses.map((item) => item.id == c.id ? c : item).toList();
        return c;
      },
    );
  }

  Future<List<Curriculum>> curricula() {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.get(ApiEndpoints.curricula);
        return _list(res.data).map(_curriculumFromJson).toList();
      },
      mock: () async => List.of(mockDb.curricula),
    );
  }

  Curriculum _curriculumFromJson(Map<String, dynamic> e) => Curriculum(
        id: '${e['id']}',
        code: '${e['code']}',
        title: '${e['title']}',
        department: _displayName(e['department'],
            fallback: '${e['departmentName'] ?? ''}'),
        program:
            _displayName(e['program'], fallback: '${e['programName'] ?? ''}'),
        academicYear: '${e['academicYear']}',
        assignedSemester: '${e['assignedSemester']}',
        totalSemesters: e['totalSemesters'] as int? ?? 8,
        totalCredits: e['totalCredits'] as int? ?? 0,
        version:
            '${e['version'] ?? ((e['versions'] is List && (e['versions'] as List).isNotEmpty) ? (e['versions'] as List).first['version'] : '')}',
        status:
            '${e['status'] ?? ((e['versions'] is List && (e['versions'] as List).isNotEmpty) ? (e['versions'] as List).first['status'] : 'active')}'
                        .toLowerCase() ==
                    'active'
                ? 'Active'
                : 'Archived',
        major: '${e['major'] ?? 'None'}',
        minor: '${e['minor'] ?? 'None'}',
        assignedCourseIds:
            _assignedMap(e['assignedCourseIds'] ?? e['semesterCourses']),
      );

  Future<Curriculum> createCurriculum(Curriculum c) {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.post(ApiEndpoints.curricula, data: {
          'code': c.code,
          'title': c.title,
          'department': c.department,
          'program': c.program,
          'academicYear': c.academicYear,
          'assignedSemester': c.assignedSemester,
          'totalSemesters': c.totalSemesters,
          'totalCredits': c.totalCredits,
          'major': c.major,
          'minor': c.minor,
        });
        return _curriculumFromJson(ApiClient.decode(res.data));
      },
      mock: () async {
        final created = Curriculum(
          id: mockDb.nextId('cur'),
          code: c.code,
          title: c.title,
          department: c.department,
          program: c.program,
          academicYear: c.academicYear,
          assignedSemester: c.assignedSemester,
          totalSemesters: c.totalSemesters,
          totalCredits: c.totalCredits,
          version: 'v1.0',
          status: 'Draft',
          major: c.major,
          minor: c.minor,
        );
        mockDb.curricula = [...mockDb.curricula, created];
        return created;
      },
    );
  }

  Future<Curriculum> updateCurriculum(Curriculum c) {
    return runRemoteOrMock(
      remote: () async {
        final response =
            await _api.put('${ApiEndpoints.curricula}/${c.id}', data: {
          'code': c.code,
          'title': c.title,
          'department': c.department,
          'program': c.program,
          'academicYear': c.academicYear,
          'assignedSemester': c.assignedSemester,
          'totalSemesters': c.totalSemesters,
          'totalCredits': c.totalCredits,
          'major': c.major,
          'minor': c.minor,
        });
        return _curriculumFromJson(ApiClient.decode(response.data));
      },
      mock: () async {
        mockDb.curricula =
            mockDb.curricula.map((item) => item.id == c.id ? c : item).toList();
        return c;
      },
    );
  }

  Future<void> deleteCurriculum(String id) async {
    await runRemoteOrMock(
      remote: () => _api.delete('${ApiEndpoints.curricula}/$id'),
      mock: () {
        mockDb.curricula =
            mockDb.curricula.where((item) => item.id != id).toList();
      },
    );
  }

  Future<void> assignCourse({
    required String curriculumId,
    required int semester,
    required String courseId,
  }) async {
    await runRemoteOrMock(
      remote: () => _api.post(
        '${ApiEndpoints.curricula}/$curriculumId/assign',
        data: {'semester': semester, 'courseId': courseId},
      ),
      mock: () {
        final list = [...mockDb.curricula];
        final i = list.indexWhere((c) => c.id == curriculumId);
        if (i < 0) return;
        final cur = list[i];
        final map = {
          for (final e in cur.assignedCourseIds.entries) e.key: [...e.value]
        };
        map[semester] = [...(map[semester] ?? []), courseId];
        final credits = mockDb.courses
            .where((c) => map.values.expand((x) => x).contains(c.id))
            .fold<int>(0, (p, c) => p + c.credits);
        list[i] = cur.copyWith(assignedCourseIds: map, totalCredits: credits);
        mockDb.curricula = list;
      },
    );
  }

  Future<List<CurriculumVersion>> versions() {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.get(ApiEndpoints.curriculumVersions);
        return _list(res.data)
            .map((e) => CurriculumVersion(
                  id: '${e['id']}',
                  version: '${e['version']}',
                  changeLog: '${e['changeLog']}',
                  effectiveDate: '${e['effectiveDate']}'.split('T').first,
                  createdBy: _displayName(e['createdBy'], fallback: ''),
                  status: '${e['status']}'.toLowerCase() == 'active'
                      ? 'Active'
                      : 'Archived',
                  curriculumId:
                      '${e['curriculumId'] ?? (e['curriculum'] is Map ? e['curriculum']['id'] : '')}',
                ))
            .toList();
      },
      mock: () async => List.of(mockDb.versions),
    );
  }

  Future<CurriculumVersion> createVersion(CurriculumVersion v) {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.post(ApiEndpoints.curriculumVersions, data: {
          'version': v.version,
          'changeLog': v.changeLog,
          'effectiveDate': v.effectiveDate,
          'createdBy': v.createdBy,
          'status': v.status,
          'curriculumId': v.curriculumId,
        });
        final e = ApiClient.decode(res.data);
        return CurriculumVersion(
          id: '${e['id']}',
          version: '${e['version']}',
          changeLog: '${e['changeLog']}',
          effectiveDate: '${e['effectiveDate']}'.split('T').first,
          createdBy: _displayName(e['createdBy'], fallback: v.createdBy),
          status: '${e['status'] ?? v.status}'.toLowerCase() == 'active'
              ? 'Active'
              : 'Archived',
          curriculumId: '${e['curriculumId'] ?? v.curriculumId}',
        );
      },
      mock: () async {
        final created = CurriculumVersion(
          id: mockDb.nextId('ver'),
          version: v.version,
          changeLog: v.changeLog,
          effectiveDate: v.effectiveDate,
          createdBy: v.createdBy,
          status: v.status,
          curriculumId: v.curriculumId,
        );
        mockDb.versions = [...mockDb.versions, created];
        return created;
      },
    );
  }

  Future<void> updateVersionStatus(String id, String status) async {
    await runRemoteOrMock(
      remote: () => _api.put(
        '${ApiEndpoints.curriculumVersions}/$id',
        data: {'status': status.toLowerCase()},
      ),
      mock: () {
        mockDb.versions = mockDb.versions
            .map((v) => v.id == id ? v.copyWith(status: status) : v)
            .toList();
      },
    );
  }

  Future<List<CourseDependency>> dependencies() {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.get(ApiEndpoints.prerequisites);
        return _list(res.data)
            .map((e) => CourseDependency(
                  id: '${e['id']}',
                  targetCourseId: '${e['targetCourseId'] ?? e['courseId']}',
                  relatedCourseId:
                      '${e['relatedCourseId'] ?? e['prerequisiteCourseId']}',
                  minimumGrade: '${e['minimumGrade']}',
                  isCorequisite:
                      e['isCorequisite'] as bool? ?? e['type'] == 'corequisite',
                ))
            .toList();
      },
      mock: () async => List.of(mockDb.dependencies),
    );
  }

  Future<CourseDependency> addDependency(CourseDependency d) {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.post(ApiEndpoints.prerequisites, data: {
          'targetCourseId': d.targetCourseId,
          'relatedCourseId': d.relatedCourseId,
          'minimumGrade': d.minimumGrade,
          'isCorequisite': d.isCorequisite,
        });
        final e = ApiClient.decode(res.data);
        return CourseDependency(
          id: '${e['id']}',
          targetCourseId:
              '${e['targetCourseId'] ?? e['courseId'] ?? d.targetCourseId}',
          relatedCourseId:
              '${e['relatedCourseId'] ?? e['prerequisiteCourseId'] ?? d.relatedCourseId}',
          minimumGrade: '${e['minimumGrade'] ?? d.minimumGrade}',
          isCorequisite: e['isCorequisite'] as bool? ??
              (e['type'] == 'corequisite' || d.isCorequisite),
        );
      },
      mock: () async {
        final created = CourseDependency(
          id: mockDb.nextId('dep'),
          targetCourseId: d.targetCourseId,
          relatedCourseId: d.relatedCourseId,
          minimumGrade: d.minimumGrade,
          isCorequisite: d.isCorequisite,
        );
        mockDb.dependencies = [...mockDb.dependencies, created];
        return created;
      },
    );
  }

  Future<CourseDependency> updateDependency(CourseDependency d) {
    return runRemoteOrMock(
      remote: () async {
        final response =
            await _api.put('${ApiEndpoints.prerequisites}/${d.id}', data: {
          'targetCourseId': d.targetCourseId,
          'relatedCourseId': d.relatedCourseId,
          'minimumGrade': d.minimumGrade,
          'isCorequisite': d.isCorequisite,
        });
        final e = ApiClient.decode(response.data);
        return CourseDependency(
            id: '${e['id']}',
            targetCourseId: '${e['courseId'] ?? d.targetCourseId}',
            relatedCourseId:
                '${e['prerequisiteCourseId'] ?? d.relatedCourseId}',
            minimumGrade: '${e['minimumGrade'] ?? d.minimumGrade}',
            isCorequisite: e['type'] == 'corequisite' || d.isCorequisite);
      },
      mock: () async {
        mockDb.dependencies = mockDb.dependencies
            .map((item) => item.id == d.id ? d : item)
            .toList();
        return d;
      },
    );
  }

  Future<void> removeDependency(String id) async {
    await runRemoteOrMock(
      remote: () => _api.delete('${ApiEndpoints.prerequisites}/$id'),
      mock: () {
        mockDb.dependencies =
            mockDb.dependencies.where((d) => d.id != id).toList();
      },
    );
  }

  Future<List<LmsMaterial>> materials() {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.get(ApiEndpoints.lmsMaterials);
        return _list(res.data)
            .map((e) => LmsMaterial(
                  id: '${e['id']}',
                  title: '${e['title']}',
                  type: '${e['type']}',
                  course: _displayName(e['course'],
                      fallback: '${e['courseCode'] ?? ''}'),
                  fileSize: '${e['fileSize'] ?? ''}',
                  uploadedBy: _displayName(e['uploadedBy'],
                      fallback: '${e['uploadedByName'] ?? ''}'),
                  fileUrl: '${e['fileUrl'] ?? ''}',
                ))
            .toList();
      },
      mock: () async => List.of(mockDb.materials),
    );
  }

  Future<LmsMaterial> addMaterial(LmsMaterial m, {PlatformFile? file}) {
    return runRemoteOrMock(
      remote: () async {
        final dynamic payload;
        if (file != null) {
          final bytes = file.bytes;
          if (bytes == null) {
            throw StateError('The selected file could not be read.');
          }
          payload = FormData.fromMap({
            'title': m.title,
            'type': m.type,
            'course': m.course,
            'file': MultipartFile.fromBytes(bytes, filename: file.name),
          });
        } else {
          payload = {
            'title': m.title,
            'type': m.type,
            'course': m.course,
            'fileSize': m.fileSize,
            'uploadedBy': m.uploadedBy
          };
        }
        final res = await _api.post(ApiEndpoints.lmsMaterials, data: payload);
        final e = ApiClient.decode(res.data);
        return LmsMaterial(
          id: '${e['id']}',
          title: '${e['title']}',
          type: '${e['type']}',
          course: _displayName(e['course'], fallback: m.course),
          fileSize: '${e['fileSize']}',
          uploadedBy: _displayName(e['uploadedBy'], fallback: m.uploadedBy),
          fileUrl: '${e['fileUrl'] ?? ''}',
        );
      },
      mock: () async {
        final created = LmsMaterial(
          id: mockDb.nextId('mat'),
          title: m.title,
          type: m.type,
          course: m.course,
          fileSize: m.fileSize,
          uploadedBy: m.uploadedBy,
          fileUrl: m.fileUrl,
        );
        mockDb.materials = [...mockDb.materials, created];
        return created;
      },
    );
  }

  Future<void> deleteMaterial(String id) async {
    await runRemoteOrMock(
      remote: () => _api.delete('${ApiEndpoints.lmsMaterials}/$id'),
      mock: () {
        mockDb.materials = mockDb.materials.where((m) => m.id != id).toList();
      },
    );
  }

  Future<LmsMaterial> updateMaterial(LmsMaterial m) {
    return runRemoteOrMock(
      remote: () async {
        final res =
            await _api.put('${ApiEndpoints.lmsMaterials}/${m.id}', data: {
          'title': m.title,
          'type': m.type,
          'course': m.course,
          'fileSize': m.fileSize,
        });
        final e = ApiClient.decode(res.data);
        return LmsMaterial(
            id: '${e['id']}',
            title: '${e['title']}',
            type: '${e['type']}',
            course: _displayName(e['course'], fallback: m.course),
            fileSize: '${e['fileSize'] ?? m.fileSize}',
            uploadedBy: m.uploadedBy,
            fileUrl: '${e['fileUrl'] ?? m.fileUrl}');
      },
      mock: () async {
        mockDb.materials =
            mockDb.materials.map((item) => item.id == m.id ? m : item).toList();
        return m;
      },
    );
  }

  Future<List<Assignment>> assignments() {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.get(ApiEndpoints.assignments);
        return _list(res.data)
            .map((e) => Assignment(
                  id: '${e['id']}',
                  title: '${e['title']}',
                  description: '${e['description'] ?? ''}',
                  course: _displayName(e['course'],
                      fallback: '${e['courseCode'] ?? ''}'),
                  deadline:
                      DateTime.tryParse('${e['deadline'] ?? e['dueDate']}') ??
                          DateTime.now(),
                  maxPoints: _countValue(e['maxPoints'] ?? e['totalMarks']) == 0
                      ? 100
                      : _countValue(e['maxPoints'] ?? e['totalMarks']),
                  submissions: _countValue(e['submissions']),
                  status: '${e['status'] ?? e['visibilityStatus'] ?? ''}',
                  visibility:
                      '${e['visibility'] ?? e['visibilityStatus'] ?? 'Published'}',
                ))
            .toList();
      },
      mock: () async => List.of(mockDb.assignments),
    );
  }

  Future<Assignment> createAssignment(Assignment a) {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.post(ApiEndpoints.assignments, data: {
          'title': a.title,
          'description': a.description,
          'course': a.course,
          'dueDate': a.deadline.toIso8601String(),
          'totalMarks': a.maxPoints,
          'visibilityStatus': a.visibility,
        });
        final e = ApiClient.decode(res.data);
        return Assignment(
          id: '${e['id']}',
          title: '${e['title']}',
          description: '${e['description'] ?? ''}',
          course: _displayName(e['course'], fallback: a.course),
          deadline: DateTime.tryParse('${e['deadline'] ?? e['dueDate']}') ??
              a.deadline,
          maxPoints: _countValue(e['maxPoints'] ?? e['totalMarks']) == 0
              ? a.maxPoints
              : _countValue(e['maxPoints'] ?? e['totalMarks']),
          submissions: _countValue(e['submissions']),
          status: '${e['status'] ?? e['visibilityStatus'] ?? a.status}',
          visibility:
              '${e['visibility'] ?? e['visibilityStatus'] ?? a.visibility}',
        );
      },
      mock: () async {
        final created = Assignment(
          id: mockDb.nextId('asg'),
          title: a.title,
          description: a.description,
          course: a.course,
          deadline: a.deadline,
          maxPoints: a.maxPoints,
          submissions: 0,
          status: a.status,
          visibility: a.visibility,
        );
        mockDb.assignments = [...mockDb.assignments, created];
        return created;
      },
    );
  }

  Future<void> deleteAssignment(String id) async {
    await runRemoteOrMock(
      remote: () => _api.delete('${ApiEndpoints.assignments}/$id'),
      mock: () {
        mockDb.assignments =
            mockDb.assignments.where((a) => a.id != id).toList();
      },
    );
  }

  Future<Assignment> updateAssignment(Assignment a) {
    return runRemoteOrMock(
      remote: () async {
        final res =
            await _api.put('${ApiEndpoints.assignments}/${a.id}', data: {
          'title': a.title,
          'description': a.description,
          'course': a.course,
          'dueDate': a.deadline.toIso8601String(),
          'totalMarks': a.maxPoints,
          'visibilityStatus': a.visibility,
        });
        final e = ApiClient.decode(res.data);
        return Assignment(
            id: '${e['id']}',
            title: '${e['title']}',
            description: '${e['description'] ?? a.description}',
            course: _displayName(e['course'], fallback: a.course),
            deadline: DateTime.tryParse('${e['dueDate'] ?? e['deadline']}') ??
                a.deadline,
            maxPoints: e['totalMarks'] as int? ??
                e['maxPoints'] as int? ??
                a.maxPoints,
            submissions: _countValue(e['submissions']),
            status: '${e['status'] ?? a.status}',
            visibility: '${e['visibilityStatus'] ?? a.visibility}');
      },
      mock: () async {
        mockDb.assignments = mockDb.assignments
            .map((item) => item.id == a.id ? a : item)
            .toList();
        return a;
      },
    );
  }

  Future<List<Submission>> submissions() {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.get(ApiEndpoints.submissions);
        return _list(res.data)
            .map((e) => Submission(
                  id: '${e['id']}',
                  assignmentId: '${e['assignmentId']}',
                  studentName: _displayName(e['student'],
                      fallback: '${e['studentName'] ?? ''}'),
                  studentId: '${e['studentId'] ?? e['student']?['id'] ?? ''}',
                  submittedAt: DateTime.tryParse('${e['submittedAt']}') ??
                      DateTime.now(),
                  status: '${e['status']}',
                  grade: e['grade'] as int? ?? e['score'] as int?,
                  feedback: e['feedback'] as String?,
                  submissionUrl: e['submissionUrl'] as String?,
                ))
            .toList();
      },
      mock: () async => List.of(mockDb.submissions),
    );
  }

  Future<Submission> gradeSubmission({
    required String id,
    required int score,
    required String feedback,
  }) {
    return runRemoteOrMock(
      remote: () async {
        final res =
            await _api.put('${ApiEndpoints.submissions}/$id/grade', data: {
          'score': score,
          'feedback': feedback,
        });
        final e = ApiClient.decode(res.data);
        return Submission(
          id: '${e['id']}',
          assignmentId: '${e['assignmentId']}',
          studentName: '${e['studentName']}',
          studentId: '${e['studentId']}',
          submittedAt:
              DateTime.tryParse('${e['submittedAt']}') ?? DateTime.now(),
          status: '${e['status']}',
          grade: e['grade'] as int?,
          feedback: e['feedback'] as String?,
          submissionUrl: e['submissionUrl'] as String?,
        );
      },
      mock: () async {
        mockDb.submissions = mockDb.submissions
            .map((s) => s.id == id
                ? s.copyWith(status: 'Graded', grade: score, feedback: feedback)
                : s)
            .toList();
        return mockDb.submissions.firstWhere((s) => s.id == id);
      },
    );
  }

  Future<List<CourseEnrollment>> enrollments() {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.get(ApiEndpoints.enrollments);
        return _list(res.data).map(CourseEnrollment.fromJson).toList();
      },
      mock: () async => List.of(mockDb.generalEnrollments),
    );
  }

  Future<CourseEnrollment> createEnrollment(CourseEnrollment e) {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.post(ApiEndpoints.enrollments, data: {
          'studentId': e.studentId,
          'studentName': e.studentName,
          'rollNo': e.rollNo,
          'courseId': e.courseId,
          'course': e.course,
          'semester': e.semester,
          'enrollmentDate': e.enrollmentDate,
          'status': e.status,
          'program': e.program,
        });
        return CourseEnrollment.fromJson(ApiClient.decode(res.data));
      },
      mock: () async {
        final created = CourseEnrollment(
          id: mockDb.nextId('en'),
          studentName: e.studentName,
          rollNo: e.rollNo,
          course: e.course,
          semester: e.semester,
          enrollmentDate: e.enrollmentDate,
          status: e.status,
          studentId: e.studentId,
          courseId: e.courseId,
          program: e.program,
        );
        mockDb.generalEnrollments = [...mockDb.generalEnrollments, created];
        return created;
      },
    );
  }

  Future<CourseEnrollment> updateEnrollment(CourseEnrollment e) {
    return runRemoteOrMock(
      remote: () async {
        final res =
            await _api.put('${ApiEndpoints.enrollments}/${e.id}', data: {
          'studentId': e.studentId,
          'courseId': e.courseId,
          'semester': e.semester,
          'enrollmentDate': e.enrollmentDate,
          'status': e.status,
        });
        return CourseEnrollment.fromJson(ApiClient.decode(res.data));
      },
      mock: () async {
        mockDb.generalEnrollments = mockDb.generalEnrollments
            .map((item) => item.id == e.id ? e : item)
            .toList();
        return e;
      },
    );
  }

  Future<void> deleteEnrollment(String id) async {
    await runRemoteOrMock(
      remote: () => _api.delete('${ApiEndpoints.enrollments}/$id'),
      mock: () {
        mockDb.generalEnrollments =
            mockDb.generalEnrollments.where((item) => item.id != id).toList();
      },
    );
  }

  Future<List<StudentRecord>> studentEnrollments() {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.get(ApiEndpoints.studentEnrollments);
        return _list(res.data)
            .map((e) => StudentRecord.fromJson({
                  ...e,
                  'program': _displayName(e['program'],
                      fallback: '${e['programName'] ?? ''}'),
                  'department': _displayName(e['department'],
                      fallback: '${e['departmentName'] ?? ''}'),
                  'curriculum': _displayName(e['curriculum'],
                      fallback: '${e['curriculumName'] ?? ''}'),
                }))
            .toList();
      },
      mock: () async => List.of(mockDb.studentEnrollments),
    );
  }

  Future<StudentRecord> createStudent(StudentRecord s) {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.post(ApiEndpoints.studentEnrollments, data: {
          'fullName': s.fullName,
          'rollNo': s.rollNo,
          'email': s.email,
          'program': s.program,
          'department': s.department,
          'semester': s.semester,
          'enrollmentDate': s.enrollmentDate,
          'status': s.status,
          'curriculum': s.curriculum,
        });
        final e = ApiClient.decode(res.data);
        return StudentRecord.fromJson({
          ...e,
          'program': _displayName(e['program'], fallback: s.program),
          'department': _displayName(e['department'], fallback: s.department),
          'curriculum': _displayName(e['curriculum'], fallback: s.curriculum),
        });
      },
      mock: () async {
        final created = StudentRecord(
          id: mockDb.nextId('stu'),
          fullName: s.fullName,
          rollNo: s.rollNo,
          email: s.email,
          program: s.program,
          department: s.department,
          semester: s.semester,
          enrollmentDate: s.enrollmentDate,
          status: s.status,
          curriculum: s.curriculum,
        );
        mockDb.studentEnrollments = [...mockDb.studentEnrollments, created];
        return created;
      },
    );
  }

  Future<StudentRecord> updateStudent(StudentRecord s) {
    return runRemoteOrMock(
      remote: () async {
        final res =
            await _api.put('${ApiEndpoints.studentEnrollments}/${s.id}', data: {
          'fullName': s.fullName,
          'rollNo': s.rollNo,
          'email': s.email,
          'program': s.program,
          'department': s.department,
          'semester': s.semester,
          'enrollmentDate': s.enrollmentDate,
          'status': s.status,
          'curriculum': s.curriculum,
        });
        final e = ApiClient.decode(res.data);
        return StudentRecord.fromJson({
          ...e,
          'program': _displayName(e['program'], fallback: s.program),
          'department': _displayName(e['department'], fallback: s.department),
          'curriculum': _displayName(e['curriculum'], fallback: s.curriculum),
        });
      },
      mock: () async {
        final updated = StudentRecord(
            id: s.id,
            fullName: s.fullName,
            rollNo: s.rollNo,
            email: s.email,
            program: s.program,
            department: s.department,
            semester: s.semester,
            enrollmentDate: s.enrollmentDate,
            status: s.status,
            curriculum: s.curriculum);
        mockDb.studentEnrollments = mockDb.studentEnrollments
            .map((item) => item.id == s.id ? updated : item)
            .toList();
        return updated;
      },
    );
  }

  Future<void> deleteStudent(String id) async {
    await runRemoteOrMock(
      remote: () => _api.delete('${ApiEndpoints.studentEnrollments}/$id'),
      mock: () {
        mockDb.studentEnrollments =
            mockDb.studentEnrollments.where((s) => s.id != id).toList();
      },
    );
  }

  Future<List<FacultyRecord>> teacherEnrollments() {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.get(ApiEndpoints.teacherEnrollments);
        return _list(res.data)
            .map((e) => FacultyRecord.fromJson({
                  ...e,
                  'department': _displayName(e['department'],
                      fallback: '${e['departmentName'] ?? ''}'),
                  'assignedCourses': _courseCodes(e['assignments']),
                }))
            .toList();
      },
      mock: () async => List.of(mockDb.teacherEnrollments),
    );
  }

  Future<FacultyRecord> createTeacher(FacultyRecord f) {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.post(ApiEndpoints.teacherEnrollments, data: {
          'fullName': f.fullName,
          'employeeId': f.employeeId,
          'email': f.email,
          'department': f.department,
          'designation': f.designation,
          'assignedCourses': f.assignedCourses,
          'joiningDate': f.joiningDate,
          'status': f.status,
        });
        final e = ApiClient.decode(res.data);
        return FacultyRecord.fromJson({
          ...e,
          'department': _displayName(e['department'], fallback: f.department),
          'assignedCourses': _courseCodes(e['assignments']),
        });
      },
      mock: () async {
        final created = FacultyRecord(
          id: mockDb.nextId('fac'),
          fullName: f.fullName,
          employeeId: f.employeeId,
          email: f.email,
          department: f.department,
          designation: f.designation,
          assignedCourses: f.assignedCourses,
          joiningDate: f.joiningDate,
          status: f.status,
        );
        mockDb.teacherEnrollments = [...mockDb.teacherEnrollments, created];
        return created;
      },
    );
  }

  Future<FacultyRecord> updateTeacher(FacultyRecord f) {
    return runRemoteOrMock(
      remote: () async {
        final res =
            await _api.put('${ApiEndpoints.teacherEnrollments}/${f.id}', data: {
          'fullName': f.fullName,
          'employeeId': f.employeeId,
          'email': f.email,
          'department': f.department,
          'designation': f.designation,
          'assignedCourses': f.assignedCourses,
          'joiningDate': f.joiningDate,
          'status': f.status,
        });
        final e = ApiClient.decode(res.data);
        return FacultyRecord.fromJson({
          ...e,
          'department': _displayName(e['department'], fallback: f.department),
          'assignedCourses': _courseCodes(e['assignments']),
        });
      },
      mock: () async {
        mockDb.teacherEnrollments = mockDb.teacherEnrollments
            .map((item) => item.id == f.id ? f : item)
            .toList();
        return f;
      },
    );
  }

  Future<void> deleteTeacher(String id) async {
    await runRemoteOrMock(
      remote: () => _api.delete('${ApiEndpoints.teacherEnrollments}/$id'),
      mock: () {
        mockDb.teacherEnrollments =
            mockDb.teacherEnrollments.where((f) => f.id != id).toList();
      },
    );
  }

  Future<List<ParentRecord>> parents() {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.get(ApiEndpoints.parents);
        return _list(res.data)
            .map((e) => ParentRecord.fromJson({
                  ...e,
                  'linkedStudents': (e['students'] is List)
                      ? (e['students'] as List).map((link) {
                          final student = link is Map ? link['student'] : null;
                          return student is Map
                              ? '${student['fullName'] ?? student['rollNo'] ?? ''}'
                              : '$link';
                        }).toList()
                      : e['linkedStudents'],
                }))
            .toList();
      },
      mock: () async => List.of(mockDb.parents),
    );
  }

  Future<ParentRecord> createParent(ParentRecord p) {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.post(ApiEndpoints.parents, data: {
          'fullName': p.fullName,
          'email': p.email,
          'phone': p.phone,
          'linkedStudents': p.linkedStudents,
          'relationship': p.relationship,
          'status': p.status,
        });
        final e = ApiClient.decode(res.data);
        return ParentRecord.fromJson({
          ...e,
          'linkedStudents': e['students'] is List
              ? (e['students'] as List).map((link) {
                  final student = link is Map ? link['student'] : null;
                  return student is Map
                      ? '${student['fullName'] ?? student['rollNo'] ?? ''}'
                      : '$link';
                }).toList()
              : p.linkedStudents,
        });
      },
      mock: () async {
        final created = ParentRecord(
          id: mockDb.nextId('par'),
          fullName: p.fullName,
          email: p.email,
          phone: p.phone,
          linkedStudents: p.linkedStudents,
          relationship: p.relationship,
          status: p.status,
        );
        mockDb.parents = [...mockDb.parents, created];
        return created;
      },
    );
  }

  Future<ParentRecord> updateParent(ParentRecord p) {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.put('${ApiEndpoints.parents}/${p.id}', data: {
          'fullName': p.fullName,
          'email': p.email,
          'phone': p.phone,
          'relationship': p.relationship,
          'status': p.status,
          'linkedStudents': p.linkedStudents,
        });
        final e = ApiClient.decode(res.data);
        return ParentRecord.fromJson({
          ...e,
          'linkedStudents': e['students'] is List
              ? (e['students'] as List)
                  .map((link) => link is Map && link['student'] is Map
                      ? '${link['student']['fullName'] ?? link['student']['rollNo'] ?? ''}'
                      : '$link')
                  .toList()
              : p.linkedStudents,
        });
      },
      mock: () async {
        mockDb.parents =
            mockDb.parents.map((item) => item.id == p.id ? p : item).toList();
        return p;
      },
    );
  }

  Future<void> deleteParent(String id) async {
    await runRemoteOrMock(
      remote: () => _api.delete('${ApiEndpoints.parents}/$id'),
      mock: () {
        mockDb.parents = mockDb.parents.where((p) => p.id != id).toList();
      },
    );
  }

  Future<ReportTable> generateReport({
    required String type,
    String? department,
    String? program,
    String? semester,
    String? startDate,
    String? endDate,
  }) {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.get(ApiEndpoints.reports, query: {
          'type': type,
          if (department != null) 'department': department,
          if (program != null) 'program': program,
          if (semester != null) 'semester': semester,
          if (startDate != null) 'startDate': startDate,
          if (endDate != null) 'endDate': endDate,
        });
        return ReportTable.fromJson(ApiClient.decode(res.data));
      },
      mock: () async {
        await Future<void>.delayed(const Duration(milliseconds: 400));
        final courses = mockDb.courses.where((c) {
          final matchDept = department == null ||
              department == 'All Departments' ||
              c.department == department;
          final matchSem = semester == null ||
              semester == 'All Semesters' ||
              c.semester == semester;
          final matchProg = program == null ||
              program == 'All Programs' ||
              c.program == program;
          return matchDept && matchSem && matchProg;
        }).toList();
        return ReportTable(
          title: type,
          columns: const [
            'Code',
            'Course',
            'Department',
            'Semester',
            'Credits',
            'Status'
          ],
          rows: [
            for (final c in courses)
              [
                c.code,
                c.title,
                c.department,
                c.semester,
                '${c.credits}',
                c.status
              ],
          ],
        );
      },
    );
  }

  Future<List<AcademicSession>> sessions() {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.get(ApiEndpoints.sessions);
        return _list(res.data).map(_sessionFromJson).toList();
      },
      mock: () async => List.of(mockDb.sessions),
    );
  }

  AcademicSession _sessionFromJson(Map<String, dynamic> json) =>
      AcademicSession(
        id: '${json['id']}',
        name: '${json['name']}',
        startDate: '${json['startDate']}'.split('T').first,
        endDate: '${json['endDate']}'.split('T').first,
        status: '${json['status']}',
        campus: '${json['campus'] ?? ''}',
        type: '${json['type'] ?? 'Semester'}',
        description: '${json['description'] ?? ''}',
      );

  Future<AcademicSession> createSession(AcademicSession session) {
    return runRemoteOrMock(
      remote: () async {
        final res = await _api.post(ApiEndpoints.sessions, data: {
          'name': session.name,
          'type': session.type,
          'startDate': session.startDate,
          'endDate': session.endDate,
          'description': session.description,
          'status': session.status,
        });
        return _sessionFromJson(ApiClient.decode(res.data));
      },
      mock: () async {
        final created = AcademicSession(
          id: mockDb.nextId('ses'),
          name: session.name,
          startDate: session.startDate,
          endDate: session.endDate,
          status: session.status,
          campus: session.campus,
          type: session.type,
          description: session.description,
        );
        mockDb.sessions = [...mockDb.sessions, created];
        return created;
      },
    );
  }

  Future<AcademicSession> updateSession(AcademicSession session) {
    return runRemoteOrMock(
      remote: () async {
        final res =
            await _api.put('${ApiEndpoints.sessions}/${session.id}', data: {
          'name': session.name,
          'type': session.type,
          'startDate': session.startDate,
          'endDate': session.endDate,
          'description': session.description,
          'status': session.status,
        });
        return _sessionFromJson(ApiClient.decode(res.data));
      },
      mock: () async {
        mockDb.sessions = mockDb.sessions
            .map((s) => s.id == session.id ? session : s)
            .toList();
        return session;
      },
    );
  }

  Future<void> deleteSession(String id) async {
    await runRemoteOrMock(
      remote: () => _api.delete('${ApiEndpoints.sessions}/$id'),
      mock: () {
        mockDb.sessions = mockDb.sessions.where((s) => s.id != id).toList();
      },
    );
  }

  Future<void> setActiveSession(String id) async {
    await runRemoteOrMock(
      remote: () => _api.put('${ApiEndpoints.sessions}/$id/active'),
      mock: () {
        mockDb.sessions = mockDb.sessions
            .map((s) => s.copyWith(status: s.id == id ? 'Active' : 'Upcoming'))
            .toList();
      },
    );
  }
}
