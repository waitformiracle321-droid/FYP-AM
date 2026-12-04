import 'dart:convert';

import '../../../core/constants/app_constants.dart';
import '../../../core/models/models.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/token_storage.dart';

class AuthRepository {
  AuthRepository(this._api, this._storage);

  final ApiClient _api;
  final TokenStorage _storage;

  Future<AuthUser> login(String email, String password) async {
    final normalizedEmail = email.trim().toLowerCase();
    return runRemoteOrMock(remote: () async {
      final res = await _api.post(
        ApiEndpoints.login,
        data: {'email': normalizedEmail, 'password': password},
      );
      final body = ApiClient.decode(res.data);
      final token = body['token'] as String? ?? body['accessToken'] as String?;
      if (token == null) {
        throw ApiException('Invalid email or password', statusCode: 401);
      }
      await _storage.saveToken(token);
      final user = AuthUser.fromJson(
        (body['user'] as Map<String, dynamic>?) ?? body,
      );
      await _storage.saveUserJson(jsonEncode(user.toJson()));
      return user;
    });
  }

  Future<AuthUser?> restore() async {
    final token = await _storage.readToken();
    if (token == null || token.isEmpty) return null;
    try {
      final response = await runRemoteOrMock(
        remote: () => _api.get(ApiEndpoints.me),
      );
      final body = ApiClient.decode(response.data);
      final user = AuthUser.fromJson(body);
      await _storage.saveUserJson(jsonEncode(user.toJson()));
      return user;
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        await _storage.clear();
        return null;
      }
      rethrow;
    }
  }

  Future<AuthUser> updateProfile(AuthUser user) async {
    return runRemoteOrMock(remote: () async {
      final res = await _api.put(ApiEndpoints.profile, data: user.toJson());
      final updated = AuthUser.fromJson(ApiClient.decode(res.data));
      await _storage.saveUserJson(jsonEncode(updated.toJson()));
      return updated;
    });
  }

  Future<void> changePassword({
    required String current,
    required String next,
  }) async {
    return runRemoteOrMock(remote: () async {
      await _api.put(ApiEndpoints.password, data: {
        'currentPassword': current,
        'newPassword': next,
      });
    });
  }

  Future<void> logout() => _storage.clear();
}
