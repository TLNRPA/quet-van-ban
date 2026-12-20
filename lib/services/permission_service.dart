import 'package:permission_handler/permission_handler.dart';

/// Xin quyền camera và bộ nhớ, trả về true nếu được phép.
class PermissionService {
  static Future<bool> camera() async {
    final status = await Permission.camera.request();
    return status.isGranted;
  }

  static Future<bool> cameraPermanentlyDenied() =>
      Permission.camera.isPermanentlyDenied;

  /// Android 12 trở xuống cần quyền đọc bộ nhớ để mở ảnh/tập tin. Từ Android
  /// 13 trình chọn ảnh/tập tin của hệ thống không cần quyền này, nên kết quả
  /// "bị từ chối" ở đó không chặn việc nhập.
  static Future<PermissionStatus> storage() => Permission.storage.request();

  static Future<void> openSettings() => openAppSettings();
}
