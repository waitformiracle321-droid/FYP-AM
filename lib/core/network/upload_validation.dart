import 'package:file_picker/file_picker.dart';

String? academicUploadValidationError(PlatformFile file) {
  final extension = (file.extension ?? file.name.split('.').last).toLowerCase();
  const allowedExtensions = {
    'pdf',
    'doc',
    'docx',
    'ppt',
    'pptx',
    'png',
    'jpg',
    'jpeg',
    'gif',
    'webp',
  };
  if (!allowedExtensions.contains(extension)) {
    return 'Choose a PDF, DOC, DOCX, PPT, PPTX, or supported image.';
  }
  if (file.size > 10 * 1024 * 1024) {
    return 'Choose a file that is 10 MB or smaller.';
  }
  return null;
}
