import 'dart:io';

class RepositoryException implements Exception {
  const RepositoryException(this.message, {this.code});

  final String message;
  final int? code;

  @override
  String toString() => message;
}

class FileUploadValidator {
  const FileUploadValidator._();

  static const int maxFileSizeBytes = 5 * 1024 * 1024; // 5 MB

  static void validate(
    File file, {
    List<String> allowedExtensions = const ['jpg', 'jpeg', 'png', 'pdf'],
  }) {
    if (!file.existsSync()) {
      throw const RepositoryException('File tidak ditemukan di perangkat.');
    }

    final fileName = file.path.split(Platform.pathSeparator).last;
    final sizeInBytes = file.lengthSync();
    validateBytes(
      fileName: fileName,
      sizeBytes: sizeInBytes,
      allowedExtensions: allowedExtensions,
    );
  }

  static void validateBytes({
    required String fileName,
    required int sizeBytes,
    List<String> allowedExtensions = const ['jpg', 'jpeg', 'png', 'pdf'],
  }) {
    final dotIndex = fileName.lastIndexOf('.');
    final ext = dotIndex != -1
        ? fileName.substring(dotIndex + 1).toLowerCase()
        : '';

    if (!allowedExtensions.contains(ext)) {
      final formatLabel = allowedExtensions
          .map((e) => e.toUpperCase())
          .join(', ');
      throw RepositoryException(
        'Format file tidak didukung. Gunakan format $formatLabel.',
      );
    }

    if (sizeBytes <= 0) {
      throw const RepositoryException('File kosong atau tidak dapat dibaca.');
    }

    if (sizeBytes > maxFileSizeBytes) {
      throw const RepositoryException(
        'Ukuran file melebihi batas maksimal 5 MB.',
      );
    }
  }
}
