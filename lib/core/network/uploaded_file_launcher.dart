import 'package:dio/dio.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/app_constants.dart';

Future<bool> openUploadedFile(String? filePath) async {
  if (filePath == null || filePath.trim().isEmpty) return false;
  final api = Uri.parse(AppConstants.apiBaseUrl);
  final suppliedUri = Uri.tryParse(filePath.trim());
  final fileUri = suppliedUri?.hasScheme == true
      ? suppliedUri!
      : api.replace(path: filePath.trim(), query: null, fragment: null);
  if (fileUri.host == api.host && fileUri.port == api.port) {
    late final Response<void> response;
    try {
      response = await Dio().headUri(
        fileUri,
        options: Options(validateStatus: (status) => status != null),
      );
    } on DioException {
      return false;
    }
    if (response.statusCode == null ||
        response.statusCode! < 200 ||
        response.statusCode! >= 300) {
      return false;
    }
  }
  return launchUrl(fileUri, mode: LaunchMode.externalApplication);
}
