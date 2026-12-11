import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/apk_inspector.dart';

/// Lets the Owner choose the signed APK on this device. The file never leaves
/// the device: only its size, SHA-256 and manifest values fill the form.
abstract interface class ApkPicker {
  /// Null when the Owner cancels the picker.
  Future<ApkInfo?> pick();
}

class FilePickerApkPicker implements ApkPicker {
  const FilePickerApkPicker();

  @override
  Future<ApkInfo?> pick() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['apk'],
    );
    if (file == null) return null;
    if (!file.name.toLowerCase().endsWith('.apk')) {
      throw const ApkInspectException('not_apk');
    }
    return ApkInspector.inspect(file.name, file.readAsByteStream());
  }
}

final apkPickerProvider = Provider<ApkPicker>(
  (ref) => const FilePickerApkPicker(),
);
