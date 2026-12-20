import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quet_van_ban/models/scan_options.dart';
import 'package:quet_van_ban/screens/documents/documents_screen.dart';
import 'package:quet_van_ban/services/docx_service.dart';
import 'package:quet_van_ban/services/naming_service.dart';
import 'package:quet_van_ban/services/ocr_service.dart';
import 'package:quet_van_ban/services/pdf_service.dart';

void main() {
  test('đặt tên theo mẫu, bỏ ký tự lạ, thêm _2 khi trùng', () {
    final t = DateTime(2026, 12, 20, 9, 5);
    expect(
        NamingService.fill('{ID}_{yyyyMMdd}_{HHmm}', id: 'NV/001', time: t, stt: 7),
        'NV001_20261220_0905');
    expect(NamingService.fill('{stt}-{ID}', id: '', time: t, stt: 7),
        '007-Ban_quet');
    expect(NamingService.unique('a:b*c', {'abc', 'abc_2'}), 'abc_3');
    expect(NamingService.sanitize('  Hợp đồng <NV 01>?  '), 'Hợp đồng NV 01');
  });

  test('đọc khoảng trang', () {
    expect(PdfService.parseRanges('1-3, 5', 6), [
      [0, 1, 2],
      [4]
    ]);
    expect(() => PdfService.parseRanges('4-2', 6), throwsFormatException);
    expect(() => PdfService.parseRanges('7', 6), throwsFormatException);
  });

  test('tìm kiếm không dấu', () {
    expect(foldVietnamese('Quyết Định Đơn'), 'quyet dinh don');
  });

  test('tạo PDF từ ảnh, ghép, tách, đếm trang', () async {
    final dir = await Directory.systemTemp.createTemp('qvb');
    final a = '${dir.path}/a.pdf';
    await PdfService.imagesToPdf(
        imagePaths: ['test/p1.jpg', 'test/p2.jpg'],
        outPath: a,
        paper: PaperSize.autoA4);
    expect(await PdfService.pageCount(a), 2);
    final b = '${dir.path}/b.pdf';
    await PdfService.imagesToPdf(
        imagePaths: ['test/p1.jpg'], outPath: b, paper: PaperSize.cccd);
    final m = '${dir.path}/m.pdf';
    await PdfService.merge([a, b], m);
    expect(await PdfService.pageCount(m), 3);
    final s = '${dir.path}/s.pdf';
    await PdfService.extractPages(m, [2, 0], s);
    expect(await PdfService.pageCount(s), 2);
    stdout.writeln('PDF out: $m $s');
  });

  test('tạo docx hợp lệ', () async {
    final dir = await Directory.systemTemp.createTemp('qvb');
    final out = '${dir.path}/t.docx';
    await DocxService.write([
      OcrPage(['Cộng hoà xã hội chủ nghĩa Việt Nam', 'A & B <c>']),
      OcrPage(['Trang hai'])
    ], out, title: 'Thử');
    final z = ZipDecoder().decodeBytes(await File(out).readAsBytes());
    expect(z.findFile('word/document.xml'), isNotNull);
    File('/tmp/qvb_test.docx').writeAsBytesSync(File(out).readAsBytesSync());
  });
}
