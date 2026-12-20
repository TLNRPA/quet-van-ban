import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../models/scan_document.dart';
import 'database_service.dart';
import 'file_service.dart';
import 'naming_service.dart';

/// Sao lưu toàn bộ tài liệu + cài đặt ra một file .zip và nhập lại.
class BackupService {
  static const _manifest = 'quet_van_ban_backup.json';

  static Future<Uint8List> export() async {
    final db = DatabaseService.instance;
    final files = FileService.instance;
    final docs = await db.allDocuments();
    final settings = await db.readSettings();
    final archive = Archive();
    archive.addFile(ArchiveFile.bytes(
      _manifest,
      utf8.encode(jsonEncode({
        'version': 1,
        'exported_at': DateTime.now().toIso8601String(),
        'settings': settings,
        'documents': [
          for (final d in docs) d.toMap()..remove('id'),
        ],
      })),
    ));
    for (final d in docs) {
      final dir = Directory(await files.folderPath(d.folder));
      if (!await dir.exists()) continue;
      await for (final e in dir.list(recursive: true)) {
        if (e is! File) continue;
        final rel = e.path.substring(dir.parent.path.length + 1);
        archive.addFile(ArchiveFile.bytes('docs/$rel', await e.readAsBytes()));
      }
    }
    return ZipEncoder().encodeBytes(archive);
  }

  /// Thêm tài liệu từ bản sao lưu (không xoá tài liệu đang có). Trả về số
  /// tài liệu đã nhập.
  static Future<int> import(Uint8List zipBytes,
      {required bool restoreSettings}) async {
    final db = DatabaseService.instance;
    final files = FileService.instance;
    final archive = ZipDecoder().decodeBytes(zipBytes);
    final manifest = archive.findFile(_manifest);
    if (manifest == null) {
      throw const FormatException('File không phải bản sao lưu của Quét Văn Bản');
    }
    final data = jsonDecode(utf8.decode(manifest.content)) as Map;
    final docs = (data['documents'] as List).cast<Map>();
    final names = await db.allNames();
    var count = 0;
    for (final raw in docs) {
      final old = ScanDocument.fromMap(raw.cast<String, Object?>());
      if (!_safeSegment(old.folder)) continue;
      final folder = await files.newDocFolder();
      final target = await files.folderPath(folder);
      final name = NamingService.unique(old.name, names);
      names.add(name.toLowerCase());
      final prefix = 'docs/${old.folder}/';
      for (final f in archive.files) {
        if (!f.isFile || !f.name.startsWith(prefix)) continue;
        var rel = f.name.substring(prefix.length);
        if (rel.contains('..') || rel.startsWith('/')) continue;
        // Đổi tên file xuất nếu tên tài liệu bị đổi vì trùng.
        for (final ext in ['pdf', 'docx', 'txt']) {
          if (rel == '${old.name}.$ext') rel = '$name.$ext';
        }
        final out = File('$target/$rel');
        await out.parent.create(recursive: true);
        await out.writeAsBytes(f.content, flush: true);
      }
      final restored = ScanDocument.fromMap({
        ...old.toMap(),
        'folder': folder,
        'name': name,
      }..remove('id'));
      await db.insert(restored);
      count++;
    }
    if (restoreSettings && data['settings'] is Map) {
      await db.writeSettings((data['settings'] as Map).map(
          (k, v) => MapEntry(k.toString(), v.toString())));
    }
    return count;
  }

  static bool _safeSegment(String s) =>
      s.isNotEmpty && !s.contains('/') && !s.contains('\\') && !s.contains('..');
}
