import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';

/// Đọc barcode/QR trên ảnh đã quét (chạy trên máy).
class BarcodeService {
  BarcodeService() : _scanner = BarcodeScanner();

  final BarcodeScanner _scanner;

  /// Trả về các mã tìm thấy trên ảnh (không trùng, theo thứ tự xuất hiện).
  Future<List<String>> read(String imagePath) async {
    final list = await _scanner.processImage(InputImage.fromFilePath(imagePath));
    final out = <String>[];
    for (final b in list) {
      final v = (b.rawValue ?? b.displayValue ?? '').trim();
      if (v.isNotEmpty && !out.contains(v)) out.add(v);
    }
    return out;
  }

  Future<void> close() => _scanner.close();
}
