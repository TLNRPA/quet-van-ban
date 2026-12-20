import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

import '../models/app_settings.dart';
import 'file_service.dart';
import 'permission_service.dart';

class PickedFiles {
  PickedFiles(this.images, this.pdfs);
  final List<String> images;
  /// PDF đã chép vào thư mục tạm, kèm tên gốc (không có đuôi).
  final List<({String path, String name})> pdfs;
  bool get isEmpty => images.isEmpty && pdfs.isEmpty;
}

/// Nhập ảnh từ thư viện và tập tin (PDF, ảnh) từ bộ nhớ máy.
class ImportService {
  static Future<List<String>> pickImages(ImageQuality q) async {
    await PermissionService.storage();
    final files = await ImagePicker().pickMultiImage(
      imageQuality: q.jpegQuality,
      maxWidth: q.maxSide,
      maxHeight: q.maxSide,
    );
    return files.map((f) => f.path).toList();
  }

  /// Chọn nhiều file PDF/ảnh, chép vào thư mục tạm của app.
  static Future<PickedFiles> pickFiles({bool pdfOnly = false}) async {
    await PermissionService.storage();
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions:
          pdfOnly ? const ['pdf'] : const ['pdf', 'jpg', 'jpeg', 'png'],
    );
    final tmp = await FileService.instance.tempDir();
    final images = <String>[];
    final pdfs = <({String path, String name})>[];
    var i = 0;
    for (final f in picked) {
      final ext = (f.extension ?? FileService.extensionOf(f.name)).toLowerCase();
      if (!['pdf', 'jpg', 'jpeg', 'png'].contains(ext)) continue;
      final safe = f.name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final out = File(
          '${tmp.path}/${DateTime.now().microsecondsSinceEpoch}_${i++}_$safe');
      await out.writeAsBytes(await f.readAsBytes(), flush: true);
      if (ext == 'pdf') {
        pdfs.add((path: out.path, name: FileService.baseName(f.name)));
      } else {
        images.add(out.path);
      }
    }
    return PickedFiles(images, pdfs);
  }
}
