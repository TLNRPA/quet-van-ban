import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Một trang sau OCR: danh sách đoạn văn theo thứ tự đọc.
class OcrPage {
  OcrPage(this.paragraphs);
  final List<String> paragraphs;
  String get text => paragraphs.join('\n\n');
}

/// Nhận dạng chữ Latin (có tiếng Việt) trên máy bằng ML Kit.
class OcrService {
  OcrService() : _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  Future<OcrPage> recognize(String imagePath) async {
    final result =
        await _recognizer.processImage(InputImage.fromFilePath(imagePath));
    final blocks = [...result.blocks];
    // Sắp xếp theo hàng (trên xuống), cùng hàng thì trái sang phải.
    blocks.sort((a, b) {
      final dy = a.boundingBox.top - b.boundingBox.top;
      final tolerance =
          (a.boundingBox.height < b.boundingBox.height
                  ? a.boundingBox.height
                  : b.boundingBox.height) /
              2;
      if (dy.abs() > tolerance) return dy < 0 ? -1 : 1;
      return a.boundingBox.left.compareTo(b.boundingBox.left);
    });
    final paragraphs = <String>[];
    for (final b in blocks) {
      final lines = b.lines.map((l) => l.text.trim()).where((t) => t.isNotEmpty);
      final p = lines.join(' ');
      if (p.isNotEmpty) paragraphs.add(p);
    }
    return OcrPage(paragraphs);
  }

  Future<void> close() => _recognizer.close();

  /// Ghép text nhiều trang để hiển thị và lưu tìm kiếm.
  static String joinPages(List<OcrPage> pages) {
    if (pages.length == 1) return pages.first.text;
    final sb = StringBuffer();
    for (var i = 0; i < pages.length; i++) {
      if (i > 0) sb.write('\n\n');
      sb.writeln('— Trang ${i + 1} —');
      sb.write(pages[i].text);
    }
    return sb.toString();
  }
}
