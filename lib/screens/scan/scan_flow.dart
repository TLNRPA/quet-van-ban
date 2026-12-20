import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_settings.dart';
import '../../models/scan_document.dart';
import '../../models/scan_options.dart';
import '../../providers/providers.dart';
import '../../services/document_repository.dart';
import '../../services/naming_service.dart';
import '../../widgets/common.dart';
import '../documents/document_detail_screen.dart';

/// Nhập các file PDF thành tài liệu (giữ tên gốc, thêm _2 nếu trùng).
/// Với tab Trích xuất/Thành Word thì lấy luôn chữ có sẵn trong PDF.
Future<List<ScanDocument>> importPdfFiles(
  BuildContext context,
  WidgetRef ref,
  List<({String path, String name})> pdfs, {
  ScanOutput output = ScanOutput.quet,
}) async {
  final repo = DocumentRepository.instance;
  final saved = await runWithProgress<List<ScanDocument>>(
      context, 'Đang nhập PDF…', (progress) async {
    final out = <ScanDocument>[];
    for (var i = 0; i < pdfs.length; i++) {
      progress('Đang nhập PDF ${i + 1}/${pdfs.length}…', i / pdfs.length);
      final base = NamingService.sanitize(pdfs[i].name);
      final name = NamingService.unique(
          base.isEmpty ? 'Tai_lieu' : base,
          {for (final d in out) d.name.toLowerCase()}
            ..addAll(await _existingNames(ref)));
      var d = await repo.importPdf(
          sourcePath: pdfs[i].path, name: name, code: '');
      if (output != ScanOutput.quet) {
        d = await repo.ocrAndSave(d,
            makeDocx: output == ScanOutput.thanhWord, onProgress: progress);
      }
      out.add(d);
    }
    return out;
  });
  await ref.read(documentsProvider.notifier).reload();
  return saved ?? const [];
}

Future<Set<String>> _existingNames(WidgetRef ref) async {
  final docs = await ref.read(documentsProvider.future);
  return {for (final d in docs) d.name.toLowerCase()};
}

/// Mở chi tiết tài liệu vừa lưu, hoặc báo số tài liệu nếu nhiều.
void openSavedDocuments(BuildContext context, List<ScanDocument> docs,
    {bool showText = false}) {
  if (docs.isEmpty) return;
  if (docs.length == 1) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) =>
            DocumentDetailScreen(docId: docs.first.id!, showText: showText),
      ),
    );
  } else {
    showSnack(context, 'Đã lưu ${docs.length} tài liệu');
    Navigator.pop(context);
  }
}

/// Lấy cài đặt hiện tại (đợi nếu đang tải).
Future<AppSettings> readSettings(WidgetRef ref) =>
    ref.read(settingsProvider.future);
