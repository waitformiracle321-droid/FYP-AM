import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:techrive_academic/core/constants/app_constants.dart';

import 'token_storage.dart';

class ApiClient {
  ApiClient(this._storage) {
    dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.apiBaseUrl,
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 12),
        headers: {'Content-Type': 'application/json'},
      ),
    );
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storage.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401 &&
              error.requestOptions.headers.containsKey('Authorization')) {
            await onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  final TokenStorage _storage;
  late final Dio dio;
  Future<void> Function()? onUnauthorized;

  Future<Response<T>> get<T>(String path, {Map<String, dynamic>? query}) {
    return _request(() => dio.get<T>(path, queryParameters: query));
  }

  Future<Response<T>> post<T>(String path, {Object? data}) {
    return _request(() => dio.post<T>(path, data: data));
  }

  Future<Response<T>> put<T>(String path, {Object? data}) {
    return _request(() => dio.put<T>(path, data: data));
  }

  Future<Response<T>> patch<T>(String path, {Object? data}) {
    return _request(() => dio.patch<T>(path, data: data));
  }

  Future<Response<T>> delete<T>(String path) {
    return _request(() => dio.delete<T>(path));
  }

  Future<Response<T>> _request<T>(Future<Response<T>> Function() send) async {
    try {
      return await send();
    } on DioException catch (error) {
      throw ApiException(
        _dioErrorMessage(error),
        statusCode: error.response?.statusCode,
      );
    }
  }

  static Map<String, dynamic> decode(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is String) return jsonDecode(data) as Map<String, dynamic>;
    return {};
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(ref.watch(tokenStorageProvider));
});

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

Future<T> runRemoteOrMock<T>({
  required Future<T> Function() remote,
  FutureOr<T> Function()? mock,
}) async {
  try {
    return await remote();
  } on DioException catch (error) {
    throw ApiException(
      _dioErrorMessage(error),
      statusCode: error.response?.statusCode,
    );
  }
}

String _dioErrorMessage(DioException error) {
  final response = error.response?.data;
  final errorBody = response is Map ? response['error'] : null;
  if (errorBody is Map && errorBody['message'] is String) {
    return errorBody['message'] as String;
  }
  if (response is Map && response['message'] is String) {
    return response['message'] as String;
  }
  switch (error.response?.statusCode) {
    case 400:
      return 'Please check the information and try again.';
    case 401:
      return 'Your session has expired. Please sign in again.';
    case 403:
      return 'You do not have permission to perform this action.';
    case 404:
      return 'The requested record could not be found.';
    case 409:
      return 'This change conflicts with existing academic records.';
  }
  if (error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.receiveTimeout ||
      error.type == DioExceptionType.sendTimeout ||
      error.type == DioExceptionType.connectionError) {
    return 'Unable to reach the academic service. Check your connection and try again.';
  }
  return 'The request could not be completed. Please try again.';
}
