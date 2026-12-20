import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Quản lý thư mục lưu tài liệu bên trong app (không cần quyền bộ nhớ).
class FileService {
  FileService._();
  static final FileService instance = FileService._();

  Directory? _root;

  Future<Directory> root() async {
    if (_root != null) return _root!;
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/docs');
    if (!await dir.exists()) await dir.create(recursive: true);
    _root = dir;
    return dir;
  }

  Future<Directory> tempDir() async {
    final base = await getTemporaryDirectory();
    final dir = Directory('${base.path}/work');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Tạo thư mục mới cho một tài liệu, trả về tên thư mục (tương đối).
  Future<String> newDocFolder() async {
    final r = await root();
    var name = 'd${DateTime.now().microsecondsSinceEpoch}';
    while (await Directory('${r.path}/$name').exists()) {
      name = '${name}x';
    }
    await Directory('${r.path}/$name/pages').create(recursive: true);
    return name;
  }

  Future<String> folderPath(String folder) async =>
      '${(await root()).path}/$folder';

  Future<String> pagePath(String folder, String page) async =>
      '${await folderPath(folder)}/pages/$page';

  Future<String> pdfPath(String folder, String name) async =>
      '${await folderPath(folder)}/$name.pdf';

  Future<String> docxPath(String folder, String name) async =>
      '${await folderPath(folder)}/$name.docx';

  Future<String> txtPath(String folder, String name) async =>
      '${await folderPath(folder)}/$name.txt';

  Future<void> deleteFolder(String folder) async {
    final d = Directory(await folderPath(folder));
    if (await d.exists()) await d.delete(recursive: true);
  }

  /// Đổi tên các file xuất (pdf/docx/txt) khi tài liệu đổi tên.
  Future<void> renameOutputs(String folder, String from, String to) async {
    for (final ext in ['pdf', 'docx', 'txt']) {
      final f = File('${await folderPath(folder)}/$from.$ext');
      if (await f.exists()) {
        await f.rename('${await folderPath(folder)}/$to.$ext');
      }
    }
  }

  static String extensionOf(String path) {
    final i = path.lastIndexOf('.');
    if (i < 0 || i < path.lastIndexOf('/')) return '';
    return path.substring(i + 1).toLowerCase();
  }

  static String baseName(String path) {
    final slash = path.lastIndexOf(RegExp(r'[/\\]'));
    final file = slash >= 0 ? path.substring(slash + 1) : path;
    final dot = file.lastIndexOf('.');
    return dot > 0 ? file.substring(0, dot) : file;
  }
}
