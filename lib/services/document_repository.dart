import 'dart:io';

import '../models/app_settings.dart';
import '../models/scan_document.dart';
import '../models/scan_options.dart';
import 'database_service.dart';
import 'docx_service.dart';
import 'file_service.dart';
import 'naming_service.dart';
import 'ocr_service.dart';
import 'pdf_service.dart';

/// Báo tiến độ cho giao diện: [message] và tỉ lệ 0..1 (null = không rõ).
typedef ProgressCallback = void Function(String message, double? value);

/// Tạo, sửa, đổi tên, xoá tài liệu: gói các thao tác file + database.
class DocumentRepository {
  DocumentRepository._();
  static final DocumentRepository instance = DocumentRepository._();

  final _db = DatabaseService.instance;
  final _files = FileService.instance;

  /// Tên mới theo mẫu, không trùng tên đã có. Tăng bộ đếm {stt}.
  Future<String> newName(AppSettings s, String code, DateTime time,
      {Set<String> reserved = const {}}) async {
    final existing = {...await _db.allNames(), ...reserved};
    return NamingService.build(s.nameTemplate,
        id: code, time: time, stt: s.counter + 1, existingLower: existing);
  }

  /// Lưu một tài liệu mới từ ảnh các trang.
  Future<ScanDocument> createFromImages({
    required List<String> imagePaths,
    required String name,
    required String code,
    required PaperSize paper,
    required ScanOutput output,
    ProgressCallback? onProgress,
  }) async {
    final folder = await _files.newDocFolder();
    final pages = <String>[];
    for (var i = 0; i < imagePaths.length; i++) {
      final src = imagePaths[i];
      final ext = FileService.extensionOf(src);
      final page = 'p_${(i + 1).toString().padLeft(4, '0')}.'
          '${ext.isEmpty ? 'jpg' : ext}';
      await File(src).copy(await _files.pagePath(folder, page));
      pages.add(page);
    }
    final now = DateTime.now();
    var doc = ScanDocument(
      name: name,
      code: code,
      createdAt: now,
      updatedAt: now,
      kind: DocKind.images,
      folder: folder,
      pages: pages,
      pageCount: pages.length,
      paper: paper.key,
    );
    onProgress?.call('Đang tạo PDF…', null);
    await _buildPdf(doc);
    if (output != ScanOutput.quet) {
      doc = await runOcr(doc,
          makeDocx: output == ScanOutput.thanhWord, onProgress: onProgress);
    }
    return _db.insert(doc);
  }

  /// Nhập một file PDF có sẵn.
  Future<ScanDocument> importPdf({
    required String sourcePath,
    required String name,
    required String code,
  }) async {
    final folder = await _files.newDocFolder();
    final out = await _files.pdfPath(folder, name);
    await File(sourcePath).copy(out);
    final count = await PdfService.pageCount(out);
    final text = await PdfService.extractText(out);
    final now = DateTime.now();
    return _db.insert(ScanDocument(
      name: name,
      code: code,
      createdAt: now,
      updatedAt: now,
      kind: DocKind.pdf,
      folder: folder,
      pages: const [],
      pageCount: count,
      ocrText: text,
    ));
  }

  /// Lưu PDF đã tạo sẵn ở [tempPdf] thành tài liệu mới (ghép/tách PDF).
  Future<ScanDocument> saveGeneratedPdf(
      String tempPdf, String name, String code) async {
    final d = await importPdf(sourcePath: tempPdf, name: name, code: code);
    await File(tempPdf).delete();
    return d;
  }

  Future<void> _buildPdf(ScanDocument d) async {
    final paths = [for (final p in d.pages) await _files.pagePath(d.folder, p)];
    await PdfService.imagesToPdf(
      imagePaths: paths,
      outPath: await _files.pdfPath(d.folder, d.name),
      paper: PaperSizeX.fromKey(d.paper),
      title: d.name,
    );
  }

  /// OCR toàn bộ trang; lưu text (và .docx nếu cần).
  Future<ScanDocument> runOcr(ScanDocument d,
      {required bool makeDocx, ProgressCallback? onProgress}) async {
    if (d.kind == DocKind.pdf) {
      // PDF nhập vào: chỉ lấy được chữ có sẵn trong file.
      final text = await PdfService.extractText(await pdfPath(d));
      final pages = [OcrPage(text.split(RegExp(r'\n\s*\n')))];
      await File(await _files.txtPath(d.folder, d.name)).writeAsString(text);
      if (makeDocx) {
        await DocxService.write(pages, await _files.docxPath(d.folder, d.name),
            title: d.name);
      }
      return d.copyWith(
          ocrText: text,
          hasTxt: true,
          hasDocx: makeDocx || d.hasDocx,
          updatedAt: DateTime.now());
    }
    final ocr = OcrService();
    final results = <OcrPage>[];
    try {
      for (var i = 0; i < d.pages.length; i++) {
        onProgress?.call(
            'Đang nhận dạng chữ trang ${i + 1}/${d.pages.length}…',
            i / d.pages.length);
        results.add(await ocr.recognize(await _files.pagePath(d.folder, d.pages[i])));
      }
    } finally {
      await ocr.close();
    }
    final text = OcrService.joinPages(results);
    await File(await _files.txtPath(d.folder, d.name)).writeAsString(text);
    if (makeDocx) {
      onProgress?.call('Đang tạo file Word…', null);
      await DocxService.write(results, await _files.docxPath(d.folder, d.name),
          title: d.name);
    }
    return d.copyWith(
        ocrText: text,
        hasTxt: true,
        hasDocx: makeDocx || d.hasDocx,
        updatedAt: DateTime.now());
  }

  Future<ScanDocument> ocrAndSave(ScanDocument d,
      {required bool makeDocx, ProgressCallback? onProgress}) async {
    final updated =
        await runOcr(d, makeDocx: makeDocx, onProgress: onProgress);
    await _db.update(updated);
    return updated;
  }

  /// Cập nhật thứ tự/ảnh các trang rồi tạo lại PDF.
  Future<ScanDocument> updatePages(ScanDocument d, List<String> newPagePaths,
      {ProgressCallback? onProgress}) async {
    final pagesDir = '${await _files.folderPath(d.folder)}/pages';
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final newPages = <String>[];
    for (var i = 0; i < newPagePaths.length; i++) {
      final ext = FileService.extensionOf(newPagePaths[i]);
      final name = 'p_${stamp}_${(i + 1).toString().padLeft(4, '0')}.$ext';
      await File(newPagePaths[i]).copy('$pagesDir/$name');
      newPages.add(name);
    }
    // Xoá ảnh cũ không còn dùng (ảnh của chính tài liệu này).
    for (final old in d.pages) {
      final f = File('$pagesDir/$old');
      if (await f.exists()) await f.delete();
    }
    var updated = d.copyWith(
        pages: newPages, pageCount: newPages.length, updatedAt: DateTime.now());
    onProgress?.call('Đang tạo lại PDF…', null);
    await _buildPdf(updated);
    // Text/Word cũ không còn khớp thứ tự trang: tạo lại nếu đã có.
    if (d.hasTxt || d.hasDocx) {
      updated = await runOcr(updated,
          makeDocx: d.hasDocx, onProgress: onProgress);
    }
    await _db.update(updated);
    return updated;
  }

  /// Thay file PDF của tài liệu PDF (sau khi sắp xếp/xoá trang).
  Future<ScanDocument> replacePdf(ScanDocument d, String newPdf) async {
    final target = await pdfPath(d);
    await File(newPdf).copy(target);
    await File(newPdf).delete();
    final updated = d.copyWith(
        pageCount: await PdfService.pageCount(target),
        updatedAt: DateTime.now());
    await _db.update(updated);
    return updated;
  }

  Future<ScanDocument> rename(ScanDocument d, String newName,
      {String? code}) async {
    final existing = await _db.allNames()..remove(d.name.toLowerCase());
    final name = NamingService.unique(newName, existing);
    if (name != d.name) await _files.renameOutputs(d.folder, d.name, name);
    final updated =
        d.copyWith(name: name, code: code ?? d.code, updatedAt: DateTime.now());
    await _db.update(updated);
    return updated;
  }

  Future<void> delete(ScanDocument d) async {
    await _files.deleteFolder(d.folder);
    await _db.delete(d.id!);
  }

  Future<String> pdfPath(ScanDocument d) => _files.pdfPath(d.folder, d.name);
  Future<String> docxPath(ScanDocument d) => _files.docxPath(d.folder, d.name);
  Future<String> txtPath(ScanDocument d) => _files.txtPath(d.folder, d.name);
  Future<String> pagePath(ScanDocument d, String page) =>
      _files.pagePath(d.folder, page);

  Future<List<String>> pagePaths(ScanDocument d) async =>
      [for (final p in d.pages) await _files.pagePath(d.folder, p)];

  /// Các file đính kèm khi gửi/chia sẻ: PDF, thêm Word nếu đã xuất.
  Future<List<String>> outputFiles(ScanDocument d) async {
    final out = <String>[];
    final pdf = await pdfPath(d);
    if (await File(pdf).exists()) out.add(pdf);
    if (d.hasDocx) {
      final docx = await docxPath(d);
      if (await File(docx).exists()) out.add(docx);
    }
    return out;
  }
}
