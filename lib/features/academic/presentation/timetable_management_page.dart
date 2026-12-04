import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/app_data_table.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/common_widgets.dart';

class TimetableManagementPage extends ConsumerStatefulWidget {
  const TimetableManagementPage({super.key});

  @override
  ConsumerState<TimetableManagementPage> createState() =>
      _TimetableManagementPageState();
}

class _TimetableManagementPageState
    extends ConsumerState<TimetableManagementPage> {
  final _room = TextEditingController();
  final _start = TextEditingController();
  final _end = TextEditingController();
  List<Map<String, dynamic>> _courses = [];
  List<Map<String, dynamic>> _entries = [];
  String? _courseId;
  String? _editingId;
  int _day = 1;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _room.dispose();
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final responses = await Future.wait([
        api.get('/academic/courses', query: {'perPage': 100}),
        api.get('/academic/timetable'),
      ]);
      if (!mounted) return;
      setState(() {
        _courses = _items(responses[0].data);
        _entries = _items(responses[1].data);
        if (_courseId == null && _courses.isNotEmpty) {
          _courseId = '${_courses.first['id']}';
        }
      });
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> _items(dynamic response) {
    final list = response is Map ? response['data'] : response;
    if (list is! List) return [];
    return list
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  String _message(Object error) {
    if (error is ApiException) return error.message;
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['error'] is Map) {
        return '${(data['error'] as Map)['message'] ?? 'Request failed.'}';
      }
      return 'Could not load timetable. Check the connection and try again.';
    }
    return 'Could not complete the timetable request.';
  }

  void _edit(Map<String, dynamic> entry) {
    setState(() {
      _editingId = '${entry['id']}';
      _courseId = '${entry['courseId']}';
      _day = entry['dayOfWeek'] as int? ?? 1;
      _start.text = '${entry['startTime'] ?? ''}';
      _end.text = '${entry['endTime'] ?? ''}';
      _room.text = '${entry['room'] ?? ''}';
    });
  }

  void _resetForm() {
    setState(() {
      _editingId = null;
      _start.clear();
      _end.clear();
      _room.clear();
      _day = 1;
    });
  }

  Future<void> _save() async {
    final room = _room.text.trim();
    final start = _start.text.trim();
    final end = _end.text.trim();
    if (_courseId == null || room.isEmpty) {
      AppToast.show(context,
          title: 'Required fields',
          message: 'Choose a course and enter a room.',
          error: true);
      return;
    }
    if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(start) ||
        !RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(end) ||
        start.compareTo(end) >= 0) {
      AppToast.show(context,
          title: 'Invalid time',
          message: 'Use 24-hour HH:mm times, with the end after the start.',
          error: true);
      return;
    }
    setState(() => _saving = true);
    final payload = {
      'courseId': _courseId,
      'dayOfWeek': _day,
      'startTime': start,
      'endTime': end,
      'room': room,
    };
    try {
      final api = ref.read(apiClientProvider);
      if (_editingId == null) {
        await api.post('/academic/timetable', data: payload);
      } else {
        await api.put('/academic/timetable/$_editingId', data: payload);
      }
      if (!mounted) return;
      AppToast.show(context,
          title: 'Timetable saved', message: 'The timetable entry was saved.');
      _resetForm();
      await _load();
    } catch (error) {
      if (mounted) {
        AppToast.show(context,
            title: 'Could not save timetable',
            message: _message(error),
            error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete(String entryId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete timetable entry?'),
        content: const Text('This removes only the selected schedule slot.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(apiClientProvider).delete('/academic/timetable/$entryId');
      if (mounted) await _load();
    } catch (error) {
      if (mounted) {
        AppToast.show(context,
            title: 'Could not delete timetable entry',
            message: _message(error),
            error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Timetable Management',
          subtitle:
              'Create and edit course schedules. Overlapping room or teacher assignments are blocked.',
          action: IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  _editingId == null
                      ? 'Add schedule entry'
                      : 'Edit schedule entry',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              LayoutBuilder(builder: (context, constraints) {
                final columns = constraints.maxWidth > 800 ? 3 : 1;
                final width = columns == 1
                    ? constraints.maxWidth
                    : (constraints.maxWidth - 24) / 3;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: width,
                      child: DropdownButtonFormField<String>(
                        value: _courseId,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Course'),
                        items: [
                          for (final course in _courses)
                            DropdownMenuItem(
                              value: '${course['id']}',
                              child: Text(
                                  '${course['code']} · ${course['title']}',
                                  overflow: TextOverflow.ellipsis),
                            ),
                        ],
                        onChanged: (value) => setState(() => _courseId = value),
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: DropdownButtonFormField<int>(
                        value: _day,
                        decoration: const InputDecoration(labelText: 'Day'),
                        items: [
                          for (var index = 0; index < _days.length; index++)
                            DropdownMenuItem(
                                value: index + 1, child: Text(_days[index])),
                        ],
                        onChanged: (value) =>
                            setState(() => _day = value ?? _day),
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: TextField(
                        controller: _room,
                        decoration: const InputDecoration(labelText: 'Room'),
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: TextField(
                        controller: _start,
                        decoration: const InputDecoration(
                            labelText: 'Start (HH:mm)', hintText: '09:00'),
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: TextField(
                        controller: _end,
                        decoration: const InputDecoration(
                            labelText: 'End (HH:mm)', hintText: '10:30'),
                      ),
                    ),
                  ],
                );
              }),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.save_outlined),
                    label: Text(_editingId == null ? 'Create entry' : 'Save'),
                  ),
                  if (_editingId != null)
                    TextButton(
                        onPressed: _resetForm,
                        child: const Text('Cancel edit')),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_loading)
          const LoadingSkeleton()
        else if (_error != null)
          ErrorBanner(message: _error!)
        else
          AppDataTable(
            columns: const [
              'Day',
              'Time',
              'Course',
              'Room',
              'Teachers',
              'Actions'
            ],
            rows: [
              for (final entry in _entries)
                [
                  Text(_days[
                      ((entry['dayOfWeek'] as int? ?? 1) - 1).clamp(0, 6)]),
                  Text('${entry['startTime']}–${entry['endTime']}'),
                  Text(entry['course'] is Map
                      ? '${entry['course']['code']} · ${entry['course']['title']}'
                      : '—'),
                  Text('${entry['room']}'),
                  Text(entry['course'] is Map &&
                          entry['course']['teacherAssignments'] is List
                      ? (entry['course']['teacherAssignments'] as List)
                          .whereType<Map>()
                          .map((item) => item['teacher'] is Map
                              ? '${item['teacher']['fullName']}'
                              : '')
                          .where((name) => name.isNotEmpty)
                          .join(', ')
                      : '—'),
                  Wrap(
                    children: [
                      IconButton(
                        tooltip: 'Edit',
                        onPressed: () => _edit(entry),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        onPressed: () => _delete('${entry['id']}'),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ],
            ],
            page: 1,
            totalPages: 1,
            totalEntries: _entries.length,
            emptyMessage: 'No timetable entries yet.',
          ),
      ],
    );
  }
}
