import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' show Offset, Size;

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

import '../models/scan_options.dart';

/// Tạo và xử lý PDF. Mọi việc nặng chạy trong isolate riêng để không treo
/// giao diện.
class PdfService {
  /// Tạo PDF từ các ảnh trang. [paper] quyết định khổ trang.
  static Future<void> imagesToPdf({
    required List<String> imagePaths,
    required String outPath,
    required PaperSize paper,
    String title = '',
  }) async {
    final bytes = <Uint8List>[];
    for (final p in imagePaths) {
      bytes.add(await File(p).readAsBytes());
    }
    final pdf = await Isolate.run(() => _buildImagePdf(bytes, paper, title));
    await File(outPath).writeAsBytes(pdf, flush: true);
  }

  static Future<Uint8List> _buildImagePdf(
      List<Uint8List> pages, PaperSize paper, String title) async {
    final doc = pw.Document(title: title, creator: 'Quét Văn Bản');
    for (final b in pages) {
      final img = pw.MemoryImage(b);
      final w = (img.width ?? 1000).toDouble();
      final h = (img.height ?? 1414).toDouble();
      final landscape = w > h;
      PdfPageFormat format;
      double margin;
      switch (paper) {
        case PaperSize.autoA4:
          format = landscape ? PdfPageFormat.a4.landscape : PdfPageFormat.a4;
          margin = 0;
        case PaperSize.letter:
          format =
              landscape ? PdfPageFormat.letter.landscape : PdfPageFormat.letter;
          margin = 0;
        case PaperSize.cccd:
          // Thẻ CCCD 85,6 x 53,98 mm.
          const cw = 85.6 * PdfPageFormat.mm;
          const ch = 53.98 * PdfPageFormat.mm;
          format = landscape
              ? const PdfPageFormat(cw, ch)
              : const PdfPageFormat(ch, cw);
          margin = 0;
        case PaperSize.tuDo:
          // Giữ đúng tỉ lệ ảnh, quy đổi ~200 dpi.
          format = PdfPageFormat(w * 72 / 200, h * 72 / 200);
          margin = 0;
      }
      doc.addPage(pw.Page(
        pageFormat: format.copyWith(
            marginLeft: margin,
            marginRight: margin,
            marginTop: margin,
            marginBottom: margin),
        build: (ctx) => pw.Center(child: pw.Image(img, fit: pw.BoxFit.contain)),
      ));
    }
    return doc.save();
  }

  static Future<int> pageCount(String path) async {
    final bytes = await File(path).readAsBytes();
    return Isolate.run(() {
      final d = sf.PdfDocument(inputBytes: bytes);
      final c = d.pages.count;
      d.dispose();
      return c;
    });
  }

  /// Lấy text có sẵn trong PDF (PDF dạng chữ, không phải ảnh scan).
  static Future<String> extractText(String path) async {
    final bytes = await File(path).readAsBytes();
    return Isolate.run(() {
      try {
        final d = sf.PdfDocument(inputBytes: bytes);
        final t = sf.PdfTextExtractor(d).extractText();
        d.dispose();
        return t.trim();
      } catch (_) {
        return '';
      }
    });
  }

  /// Ghép nhiều PDF thành một.
  static Future<void> merge(List<String> paths, String outPath) async {
    final inputs = <Uint8List>[];
    for (final p in paths) {
      inputs.add(await File(p).readAsBytes());
    }
    final out = await Isolate.run(() {
      final pages = <_PageRef>[];
      for (var i = 0; i < inputs.length; i++) {
        final d = sf.PdfDocument(inputBytes: inputs[i]);
        for (var p = 0; p < d.pages.count; p++) {
          pages.add(_PageRef(i, p));
        }
        d.dispose();
      }
      return _compose(inputs, pages);
    });
    await File(outPath).writeAsBytes(out, flush: true);
  }

  /// Tạo PDF mới gồm các trang [pageIndexes] (đếm từ 0, theo thứ tự cho trước)
  /// của file [path]. Dùng cho tách, sắp xếp và xoá trang.
  static Future<void> extractPages(
      String path, List<int> pageIndexes, String outPath) async {
    final input = await File(path).readAsBytes();
    final out = await Isolate.run(() =>
        _compose([input], [for (final i in pageIndexes) _PageRef(0, i)]));
    await File(outPath).writeAsBytes(out, flush: true);
  }

  static Uint8List _compose(List<Uint8List> inputs, List<_PageRef> pages) {
    final sources = [for (final b in inputs) sf.PdfDocument(inputBytes: b)];
    final out = sf.PdfDocument();
    for (final ref in pages) {
      final src = sources[ref.doc].pages[ref.page];
      final size = src.size;
      final template = src.createTemplate();
      final section = out.sections!.add();
      section.pageSettings.margins.all = 0;
      // Phải đặt hướng trước, nếu không trang ngang bị đổi thành dọc.
      section.pageSettings.orientation = size.width > size.height
          ? sf.PdfPageOrientation.landscape
          : sf.PdfPageOrientation.portrait;
      section.pageSettings.size = Size(size.width, size.height);
      section.pageSettings.rotate = src.rotation;
      final page = section.pages.add();
      page.graphics.drawPdfTemplate(
          template, Offset.zero, Size(size.width, size.height));
    }
    final bytes = Uint8List.fromList(out.saveSync());
    out.dispose();
    for (final s in sources) {
      s.dispose();
    }
    return bytes;
  }

  /// Đọc chuỗi khoảng trang như "1-3, 5, 7-9" thành các nhóm (đếm từ 0).
  /// Ném [FormatException] nếu sai.
  static List<List<int>> parseRanges(String input, int pageCount) {
    final groups = <List<int>>[];
    for (final raw in input.split(RegExp(r'[,;]'))) {
      final part = raw.trim();
      if (part.isEmpty) continue;
      final m = RegExp(r'^(\d+)\s*(?:-\s*(\d+))?$').firstMatch(part);
      if (m == null) throw FormatException('Không hiểu "$part"');
      final a = int.parse(m.group(1)!);
      final b = m.group(2) == null ? a : int.parse(m.group(2)!);
      if (a < 1 || b < 1 || a > pageCount || b > pageCount) {
        throw FormatException('Trang trong "$part" vượt quá 1–$pageCount');
      }
      if (b < a) throw FormatException('Khoảng "$part" bị ngược');
      groups.add([for (var i = a; i <= b; i++) i - 1]);
    }
    if (groups.isEmpty) throw const FormatException('Chưa nhập khoảng trang');
    return groups;
  }
}

class _PageRef {
  const _PageRef(this.doc, this.page);
  final int doc;
  final int page;
}
