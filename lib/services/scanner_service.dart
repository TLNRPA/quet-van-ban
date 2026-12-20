import 'package:flutter/services.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';

/// Mở trình quét tài liệu của ML Kit (tự bắt 4 mép giấy, lọc ảnh, chụp nhiều
/// trang). Chạy hoàn toàn trên máy qua Google Play Services.
class ScannerService {
  /// Trả về danh sách đường dẫn ảnh JPEG, hoặc danh sách rỗng nếu người dùng
  /// huỷ.
  static Future<List<String>> scan({required int pageLimit}) async {
    final scanner = DocumentScanner(
      options: DocumentScannerOptions(
        documentFormats: const {DocumentFormat.jpeg},
        pageLimit: pageLimit,
        mode: ScannerMode.full,
        isGalleryImport: false,
      ),
    );
    try {
      final result = await scanner.scanDocument();
      return result.images ?? const [];
    } on PlatformException catch (e) {
      if ((e.message ?? '').toLowerCase().contains('cancel')) return const [];
      rethrow;
    } finally {
      await scanner.close();
    }
  }
}
